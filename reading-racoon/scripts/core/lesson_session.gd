class_name LessonSession
extends RefCounted
## One lesson (8 items) on map level `level`: picks items, scores answers, runs BKT,
## hearts and Racoon's Rescue, and tells the UI what to show.
## No UI code here, so the whole loop can be tested.
##
## Each question has two tries. Only the first try counts for BKT.
## A wrong first try: Racoon gives a hint and asks again.
## A wrong second try: show the answer and why.
## Every wrong try costs a heart. Only the rescue gives hearts back.
## The lesson works on a copy of the model, so quitting halfway changes nothing.

const LESSON_LENGTH := 8
const MAX_TRIES := 2
const XP_PER_CORRECT := 10
const XP_SECOND_TRY := 5
const COINS_PER_STAR := 5
const LEVEL_UP_COINS := 20
## The question's difficulty follows the child's P(L) for that skill: under EASY_P easy (1), under
## MEDIUM_P medium (2), else hard (3). The rescue always asks easy ones.
const EASY_P := 0.45
const MEDIUM_P := 0.75

enum Mode { NORMAL, RECOVERY }

var model: StudentModel
var bank: QuestionBank
var hearts := HeartSystem.new()
var rng := RandomNumberGenerator.new()
var level := 1
var mode := Mode.NORMAL
var style := ""                  # the lesson's featured game style (GameStyles); "" = none

var current: Dictionary = {}
var tries := 0                   # tries used on the current item
var answered := 0
var lesson_length := LESSON_LENGTH
## Normal items only: {id, skill, level, correct (first try), solved, tries, ms}
var results: Array = []
var used_ids: Array = []
var last_id := ""
var sticky_skill := ""           # after a wrong answer, stay on the same skill
var story := ""                  # passage id of the story being read
var level_up := false
var ended_early := false
var flags: Array = []            # warnings for the teacher
var events: Array = []           # GameState moves these into the sync queue

var rescue := {}                 # {skill, level, from_level, has_lower, answered, correct}
var _response := {}              # the current item's queued response payload (try 2)


func _init(p_model: StudentModel, p_bank: QuestionBank, p_level: int,
		rng_seed: int = -1) -> void:
	model = p_model
	bank = p_bank
	level = p_level
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()


func in_rescue() -> bool:
	return mode == Mode.RECOVERY


## 0..1 for the top progress bar.
func progress() -> float:
	return float(answered) / lesson_length


func next_item() -> Dictionary:
	var target: Dictionary
	var recovery_items := false
	if mode == Mode.RECOVERY:
		target = {"skill": rescue.skill, "level": rescue.level}
		recovery_items = not rescue.has_lower
	elif sticky_skill != "":
		target = model.target_for(sticky_skill, level)
	else:
		target = model.pick_target(level, rng)
	tries = 0
	_response = {}
	# Finish one story's questions before starting another, so the child
	# reads each story once even when other skills come in between.
	current = _pick(target.skill, target.level, recovery_items)
	if current.is_empty():
		# No content for that skill-level: fall back to any skill with items here.
		for skill in SkillCatalog.active_skills(level):
			current = bank.pick(skill, level, false, used_ids, last_id, rng)
			if not current.is_empty():
				break
	if not current.is_empty():
		used_ids.append(current.id)
		used_ids.append(str(current.get("base", current.id)))   # its easy and hard versions too
		last_id = current.id
		if current.has("passage"):
			story = current.passage
	return current


## True when the lesson's game can show `item` (GameStyles.lesson_takes).
func _likes(item: Dictionary) -> bool:
	return GameStyles.lesson_takes(style, item)


## Every question in a lesson (the rescue too) is one its game can show: from the skill BKT chose when the game
## has some, else another skill at that level, else at the lesson's level. Only when the game has no question
## at all does any question come (in its own look).
## Debug by hand: print(GameStyles.lesson_takes(style, current)) after next_item().
func _pick(skill: String, lvl: int, recovery: bool) -> Dictionary:
	var want := difficulty_for(skill, lvl)
	if style != "":
		var ways := [[skill, lvl, recovery], [skill, lvl, false]]
		for s in SkillCatalog.active_skills(lvl):
			ways.append([s, lvl, false])
		for s in SkillCatalog.active_skills(level):
			ways.append([s, level, false])
		for w in ways:
			var it := bank.pick(w[0], w[1], w[2], used_ids, last_id, rng, story, _likes, true, want)
			if not it.is_empty():
				return it
	return bank.pick(skill, lvl, recovery, used_ids, last_id, rng, story, Callable(), false, want)


## 1 easy, 2 medium, 3 hard for the next question of `skill` at `lvl`, from the child's P(L) there.
## Debug by hand: print(session.difficulty_for("phonics", 2)).
func difficulty_for(skill: String, lvl: int) -> int:
	if mode == Mode.RECOVERY:
		return 1
	var p: float = model.state(skill, lvl).p
	return 1 if p < EASY_P else (2 if p < MEDIUM_P else 3)


## Scores one try at the current item. Returns what the UI needs:
## correct, answer, hint (show Racoon's hint and try again), hearts, mood,
## level_up, mastered_now, try, and `next`: "retry" (same item again) |
## "continue" | "rescue_start" | "rescue_end" | "done" | "end_session".
func submit(answer, ms: int = 0) -> Dictionary:
	var item := current
	var correct := str(answer) == str(item.answer)
	tries += 1
	var rec := {"mastered_now": false, "level_up": false}
	if tries == 1:
		rec = _first_try(item, str(answer), correct, ms)
	else:
		# The second try is practice, not BKT evidence: it's added to the first
		# try's response event for the teacher.
		_response.retry_answer = str(answer)
		_response.retry_correct = correct
		_response.retry_ms = ms
	var out := {
		"correct": correct,
		"answer": item.answer,
		"hint": false,
		"mastered_now": rec.mastered_now,
		"level_up": false,
		"mood": "happy" if correct else "encourage",
		"skill": item.sub_skill,
		"try": tries,
		"next": "continue",
	}
	if mode == Mode.RECOVERY:
		_submit_rescue(correct, out)
	else:
		_submit_normal(item, correct, ms, rec.level_up, out)
	out.hearts = rescue.correct if mode == Mode.RECOVERY else hearts.hearts
	return out


## BKT update and the queued response for an item's first try.
func _first_try(item: Dictionary, answer: String, correct: bool, ms: int) -> Dictionary:
	var skill: String = item.sub_skill
	var item_level: int = item.level
	var choices := QuestionBank.num_choices(item)
	var rec := model.record(skill, item_level, correct, choices)
	# num_choices lets the server replay BKT with the same guess rate.
	# low_pl: p < 0.30 after a wrong answer (the thesis's hint rule), kept for the study;
	# the hint itself now shows after every wrong first try.
	_response = {"item_id": item.id, "skill": skill, "level": item_level, "answer": answer,
			"correct": correct, "response_ms": ms, "rescue": in_rescue(), "num_choices": choices,
			"low_pl": rec.hint}
	_event("response", _response)
	_event("bkt_state", {"skill": skill, "level": item_level, "p": rec.p_next,
			"posterior": rec.posterior, "attempts": rec.attempts,
			"mastered": model.state(skill, item_level).mastered})
	return rec


func _submit_normal(item: Dictionary, correct: bool, ms: int, level_up_now: bool,
		out: Dictionary) -> void:
	if level_up_now:
		level_up = true
		out.level_up = true
		out.mood = "celebrate"
		_event("level_up", {"to_level": model.highest_unlocked})
	match hearts.on_answer(correct):
		HeartSystem.Result.RECOVERY:
			_close_item(item, false, ms)
			_start_rescue(item.sub_skill, item.level)
			out.next = "rescue_start"
			return
		HeartSystem.Result.END_SESSION:
			_close_item(item, false, ms)
			ended_early = true
			_flag("rescue_limit", item.sub_skill, item.level, {})
			out.next = "end_session"
			return
	_event("hearts", {"hearts": hearts.hearts})
	if not correct and tries < MAX_TRIES:
		out.next = "retry"
		out.hint = true
		out.mood = "thinking"
		_response.hint = true
		return
	_close_item(item, correct, ms)
	sticky_skill = "" if correct else item.sub_skill
	if level_up or answered >= lesson_length:
		out.next = "done"


## The item is over (right, or out of tries): it counts toward the lesson.
func _close_item(item: Dictionary, solved: bool, ms: int) -> void:
	answered += 1
	results.append({"id": item.id, "skill": item.sub_skill, "level": item.level,
			"correct": solved and tries == 1, "solved": solved, "tries": tries, "ms": ms})


func _start_rescue(skill: String, from_level: int) -> void:
	var lower := from_level - 1
	var has_lower := lower >= SkillCatalog.min_level(skill)
	rescue = {"skill": skill, "level": lower if has_lower else from_level,
			"from_level": from_level, "has_lower": has_lower, "answered": 0, "correct": 0}
	mode = Mode.RECOVERY
	sticky_skill = ""
	_event("rescue_start", {"skill": skill, "level": from_level})


func _submit_rescue(correct: bool, out: Dictionary) -> void:
	rescue.answered += 1
	if correct:
		rescue.correct += 1
	if rescue.answered < HeartSystem.RECOVERY_ITEMS:
		return
	var full := hearts.finish_recovery(rescue.correct)
	out.rescue_full = full
	out.next = "rescue_end"
	mode = Mode.NORMAL
	if not full:
		# Partial rescue = drop one level.
		var demoted := -1
		if rescue.has_lower and model.demote(rescue.skill, rescue.level):
			demoted = rescue.level
		_flag("rescue_partial", rescue.skill, rescue.from_level,
				{"correct": rescue.correct, "demoted_level": demoted})
	_event("rescue_end", {"skill": rescue.skill, "correct": rescue.correct, "full": full})
	if answered >= lesson_length:
		out.next = "done"


## Totals for the lesson-complete screen. `correct` counts first tries;
## a second-try answer counts half (accuracy and XP).
func summary() -> Dictionary:
	var correct := 0
	var second_try := 0
	for r in results:
		if r.correct:
			correct += 1
		elif r.get("solved", false):
			second_try += 1
	var total := results.size()
	var accuracy := (correct + 0.5 * second_try) / total if total > 0 else 0.0
	var stars := 1
	if accuracy >= 0.9:
		stars = 3
	elif accuracy >= 0.7:
		stars = 2
	return {
		"level": level,
		"correct": correct,
		"second_try": second_try,
		"total": total,
		"accuracy": accuracy,
		"stars": stars,
		"xp": correct * XP_PER_CORRECT + second_try * XP_SECOND_TRY,
		"coins": stars * COINS_PER_STAR + (LEVEL_UP_COINS if level_up else 0),
		"level_up": level_up,
		"ended_early": ended_early,
		"results": results.duplicate(true),
	}


func drain_events() -> Array:
	var out := events
	events = []
	return out


func _flag(kind: String, skill: String, at_level: int, extra: Dictionary) -> void:
	var f := {"type": kind, "skill": skill, "level": at_level}
	f.merge(extra)
	flags.append(f)
	_event("flag", f)


func _event(kind: String, payload: Dictionary) -> void:
	events.append({"type": kind, "payload": payload})
