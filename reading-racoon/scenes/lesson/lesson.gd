extends Control
## One lesson: close, progress bar and hearts on top, the prompt on a paper card,
## the task in the middle, and the raccoon on the world's paper-cut landscape.
## The rules live in LessonSession (scripts/core); this only shows them.
## A wrong first try greys out that choice and Racoon gives a hint (HintText).
## A wrong second try shows the answer and why on a paper sheet.
## No CONTINUE taps: Racoon says a short line and the lesson moves on by itself.
## Stopping halfway keeps nothing.
## Racoon acts out the lesson: he greets you, reads the question with you, thinks over a hint,
## points at the answer, cheers a level up, and nudges after a long quiet spell.
## He stays calm while you read.

## One scene per task_type in content/levels*.json.
const TASKS := {
	"tap_choice": preload("res://scenes/tasks/tap_choice_task.tscn"),
	"drag_letter": preload("res://scenes/tasks/drag_letter_task.tscn"),
	"order_tiles": preload("res://scenes/tasks/order_tiles_task.tscn"),
	"spin_words": preload("res://scenes/tasks/spin_words_task.tscn"),
	# Practice games as lesson tasks: a tap_choice item's "variant" picks the look.
	"rhyme_pop": preload("res://scenes/tasks/rhyme_pop_task.tscn"),
	"word_catch": preload("res://scenes/tasks/word_catch_task.tscn"),
}
const RESCUE_PAPER := Color("dcebf0")
## How long each kind of feedback stays before the lesson moves on (seconds).
## It also waits for Racoon to finish talking.
const PAUSE_TEST := 0.7
const PAUSE_RIGHT := 1.1
const PAUSE_BIG := 2.0
const PAUSE_SPEECH_CAP := 8.0
const HEART_PX := 46.0
const HEART_W := HEART_PX * 0.81   # the drawn heart's width in its slot
const SIDE_W := 300.0   # Racoon's column on a laptop
const NUDGE_AFTER := 20.0   # seconds on one question before Racoon points at it

## A LessonSession, or an AssessmentSession for the pre/post-test (same functions).
var session: RefCounted
var _testing := false
var _item := {}
var _task: Control
var _outcome := {}
var _shown_passage := ""
var _overlay_primary: Callable
var _overlay_secondary: Callable
var _waiting := false     # feedback is showing; the lesson moves on by itself
var _wait_id := 0
var _hearts_shown := -1   # hearts on screen, to see one come back
var _task_id := 0         # a new question, or an answer, cancels Racoon's waiting moves
var stage: SceneStage     # the walking scene, for the styles that have one (else null)

@onready var raccoon: Raccoon = %Raccoon
@onready var bubble: SpeechBubble = %Bubble
@onready var sheet: PanelContainer = %Sheet


func _ready() -> void:
	session = GameState.new_session()
	# Get the hearts and the lesson-complete star ready while the lesson runs,
	# so they play smoothly the first time on slow phones.
	AnimatedHeart.warm()
	AnimatedStar.warm()
	_fit_shape()
	_add_sheet_gap()
	raccoon.add_to_group(&"buddy")   # Feed the Buddy flies the food to him
	var world := SkillCatalog.world(GameState.lesson_world)
	%Scenery.scene = world.scene
	%CloseButton.pressed.connect(_on_close)
	%SpeakButton.pressed.connect(_speak)
	%StoryButton.pressed.connect(_peek_story)
	%ContinueButton.hide()
	%OverlayPrimary.pressed.connect(func(): _close_overlay(_overlay_primary))
	%OverlaySecondary.pressed.connect(func(): _close_overlay(_overlay_secondary))
	_update_hearts(HeartSystem.MAX_HEARTS)
	_testing = session is AssessmentSession
	var scene_name := GameStyles.scene_of(str(session.get("style"))) if not _testing else ""
	if scene_name != "":
		_enter_scene(scene_name)
	if _testing:
		# Reading Adventure test: no hearts, no right/wrong, just do your best.
		%Hearts.hide()
		_say(GameState.talk("lesson_test_hello"), "happy", "greet")
	else:
		_say(GameState.line("intro"), "happy", "greet")
	_next()


## Laptop layout: Racoon and his bubble in a column on the left, the prompt and task beside
## them. The answer sheet covers only the task's side so Racoon stays in view.
## Phones keep the portrait stack. Both keep clear of a notch.
func _fit_shape() -> void:
	var margin: MarginContainer = $Margin
	if Kit.landscape():
		var col: VBoxContainer = $Margin/VBox
		col.add_theme_constant_override("separation", 16)
		var body := HBoxContainer.new()
		body.name = "Body"
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_theme_constant_override("separation", 24)
		col.add_child(body)
		var side := VBoxContainer.new()
		side.name = "Side"
		side.custom_minimum_size = Vector2(SIDE_W, 0)
		side.alignment = BoxContainer.ALIGNMENT_END
		side.add_theme_constant_override("separation", 30)
		body.add_child(side)
		var main := VBoxContainer.new()
		main.name = "Main"
		main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		main.add_theme_constant_override("separation", 16)
		body.add_child(main)
		for n: Control in [%RescueBanner, $Margin/VBox/PromptCard, %TaskHolder]:
			n.reparent(main, false)
		bubble.tail = "down"
		bubble.tail_x = 110.0
		bubble.size_flags_vertical = Control.SIZE_SHRINK_END
		bubble.reparent(side, false)
		raccoon.custom_minimum_size = Vector2(200, 200)
		raccoon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		raccoon.reparent(side, false)
		$Margin/VBox/CompanionRow.queue_free()
		for edge in ["left", "right"]:
			margin.add_theme_constant_override("margin_" + edge, 40)
		margin.add_theme_constant_override("margin_top", 16)
		margin.add_theme_constant_override("margin_bottom", 10)
		%Scenery.offset_top = -190
		sheet.offset_left = 40 + SIDE_W + 12
		sheet.offset_top = -200   # just the answer and why, the choices stay in view
	Kit.fit_safe(margin)


## Some styles play on a walking riverside scene (GameStyles.SCENES): Racoon and his bubble move from the
## corner into the scene, where the style places him; the scene stays for the whole lesson.
func _enter_scene(scene_name: String) -> void:
	stage = SceneStage.new()
	stage.name = "SceneStage"
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stage)
	move_child(stage, %Scenery.get_index() + 1)
	%Scenery.hide()
	stage.setup(scene_name)
	raccoon.reparent(stage, false)
	bubble.reparent(stage, false)
	stage.buddy = raccoon
	raccoon.size_flags_horizontal = Control.SIZE_FILL
	if Kit.landscape():
		$Margin/VBox/Body/Side.hide()
		sheet.offset_left = 40
	else:
		$Margin/VBox/CompanionRow.hide()
	sheet.z_index = 2   # River Hop draws Racoon over the rocks (z 1): the answer card and the dialogs stay on top
	%Overlay.z_index = 2
	if str(session.get("style")) == "river_hop" or stage.on_path():
		raccoon.z_index = 1   # he stands on the rocks (or the path) in front of them (the rocks, the rail are in the task)
	stage.stand(_home_x())
	_queue_bubble()
	for n: Control in [stage, raccoon, bubble]:
		n.item_rect_changed.connect(_queue_bubble)
	if stage.on_path():
		%TaskHolder.resized.connect(_fit_path)


## Where Racoon stands in the scene when the style doesn't place him (on the path: his canvas spot).
func _home_x() -> float:
	if stage.on_path():
		var r: Vector2 = SceneStage.PATH_RACOON["laptop" if Kit.landscape() else "phone"]
		return (r.x + r.y / 2.0) * stage.art_scale()
	return stage.size.x * (0.13 if Kit.landscape() else 0.17)


## On the grove path (World 2) the task stands on the soil path right of Racoon, placed like the canvas (its
## numbers are the art's pixels). Laptop Magic Wand and Letter Jumble: Racoon and the found thing side by side,
## the pair in the middle. Sound Boxes: the check button hangs below the path (phone: the column right of his
## bubble). The train station places itself. A phone draws things up to 1.3x to use its tall screen.
## Debug by hand: print(%TaskHolder.area) to see where the task stands.
func _fit_path() -> void:
	if stage == null or _task == null or not stage.on_path():
		return
	var holder: FitBox = %TaskHolder
	var land := Kit.landscape()
	var k := stage.art_scale()
	var r: Vector2 = SceneStage.PATH_RACOON["laptop" if land else "phone"]
	var style := str(session.get("style"))
	stage.stand(_home_x())
	if _task.get("_field") != null:   # the train station
		holder.area = Rect2()
		return
	var to_holder := func(x: float, y: float) -> Vector2:
		return holder.get_global_transform().affine_inverse() * (stage.get_global_transform() * (Vector2(x, y) * k))
	var x0 := r.x + r.y + 30.0
	var x1 := stage.size.x / k - (40.0 if land else 22.0)
	var y0 := (stage.get_global_transform().affine_inverse() * holder.global_position).y / k
	var y1: float = SceneStage.FEET[stage.scene + ("_laptop" if land else "_phone")] * stage.size.y / k + 4.0
	var pair := land and style in ["magic_wand", "jumble"] and GameStyles.shows(style, _item)
	if pair:   # the found thing sits on the soil strip
		y0 = 425.0
		y1 = 655.0
	elif style == "sound_boxes":
		y1 = 705.0 if land else 1262.0
		if not land:
			x0 = r.x + 420.0 + 24.0
	holder.grow = 1.0 if land else 1.3
	var a := Rect2(to_holder.call(x0, y0), to_holder.call(x1, y1) - to_holder.call(x0, y0))
	if pair:
		var need := _task.get_combined_minimum_size()
		var w := need.x * minf(1.0, minf(a.size.x / need.x, a.size.y / need.y))
		var rx := (stage.size.x - (r.y + 30.0) * k - w) / 2.0   # Racoon's left edge, stage pixels
		stage.stand(rx + r.y / 2.0 * k)
		a.position.x = (to_holder.call((rx / k) + r.y + 30.0, y0) as Vector2).x
		a.size.x = w
	holder.area = a


## In the walking scenes the thing to hear is only the speaker in the question (never written), with a
## pointing hand under it until it's tapped once in this question. If it stays silent, its clip isn't
## recorded yet (docs/voice/needed-lines.json).
func _point_at_speaker() -> void:
	%SpeakButton.visible = true
	var hand: TextureRect = %SpeakButton.get_node_or_null("Point")
	if hand == null:
		hand = Icons.picture_rect("point_hand", 64.0)
		hand.name = "Point"
		hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%SpeakButton.add_child(hand)
		%SpeakButton.pressed.connect(func(): hand.hide())
		var bob := hand.create_tween().set_loops()
		bob.tween_property(hand, "position:y", 52.0, 0.5).set_trans(Tween.TRANS_SINE)
		bob.tween_property(hand, "position:y", 38.0, 0.5).set_trans(Tween.TRANS_SINE)
	hand.position = Vector2(24.0, 40.0)
	hand.show()


## The bubble sits on the river under Racoon (only scenery there), so it never covers the question or the
## choices; its tail points up at him. In River Hop he stands in the river among the rocks, so it goes over
## his head instead, no lower than the far bank. In Fishing on a laptop the river is short and full of fish,
## so it goes beside his head. It follows him when he moves (one move a frame at most).
var _bubble_queued := false


func _queue_bubble() -> void:
	if not _bubble_queued:
		_bubble_queued = true
		_place_bubble.call_deferred()


func _place_bubble() -> void:
	if stage == null:
		return
	var k := stage.art_scale()
	var w := (420.0 if Kit.landscape() else 520.0) * k
	bubble.custom_minimum_size = Vector2(w, 0)
	bubble.size = Vector2(w, 0)
	var who := raccoon.get_rect()
	var x := clampf(who.get_center().x - 90.0 * k, 22.0, stage.size.x - w - 22.0)
	bubble.position = Vector2(x, stage.band(3) + 26.0 * k)
	var style := str(session.get("style"))
	if stage.on_path():   # under his feet, below the soil path (a narrow one beside the phone's train boxes)
		var r: Vector2 = SceneStage.PATH_RACOON["laptop" if Kit.landscape() else "phone"]
		w = (380.0 if Kit.landscape() else (220.0 if style == "syllable_train" else 420.0)) * k
		bubble.custom_minimum_size = Vector2(w, 0)
		bubble.size = Vector2(w, 0)
		bubble.position = Vector2(who.get_center().x - r.y / 2.0 * k, minf(who.end.y + 22.0 * k, stage.size.y - bubble.size.y - 4.0))
	elif style == "river_hop":
		bubble.position.y = minf(who.position.y - 12.0 * k, stage.band(0) - 8.0 * k) - bubble.size.y
	elif style == "fishing" and Kit.landscape():
		bubble.position = Vector2(minf(who.end.x + 16.0 * k, stage.size.x - w - 22.0), who.position.y + 20.0 * k)
	_bubble_queued = false   # cleared last: moving the bubble here must not queue it again


## While the answer sheet is up, a gap under the task grows by as much as the sheet would cover,
## so the task shrinks above it and the right answer stays in view (long answers make it taller).
func _add_sheet_gap() -> void:
	var gap := Control.new()
	gap.name = "SheetGap"
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	%TaskHolder.add_sibling(gap)
	var below := [0.0]   # room under the task (Racoon's row on a phone), measured while the gap is 0
	var fit := func():
		if not sheet.visible:
			gap.custom_minimum_size.y = 0.0
			return
		if gap.custom_minimum_size.y == 0.0:
			below[0] = size.y - (gap.global_position.y + gap.size.y - global_position.y)
		# A sheet still laying out its words is briefly very tall: never count more than half the screen.
		var cover := minf(sheet.size.y, size.y * 0.5)
		gap.custom_minimum_size.y = maxf(0.0, cover - below[0] + 8.0)
	sheet.visibility_changed.connect(fit)
	sheet.resized.connect(fit)


func _next() -> void:
	Speech.new_question()   # stop what he was saying about the last question
	sheet.hide()
	_item = session.next_item()
	if _item.is_empty():
		push_error("Lesson: no content for level %d" % session.level)
		_finish()
		return
	if _task:
		_task.queue_free()
		_task = null
	if not _testing and not session.in_rescue():
		_update_hearts(session.hearts.hearts)
	_update_progress()
	_drop_hear_button()   # the last question's ear; the new one comes with the task (after a story, if any)
	%SpeakButton.visible = Speech.has_line(_item.get("tts_text", _item.get("prompt", "")), _lang())
	var hear := str(session.get("style")) in ["sound_boxes", "magic_wand", "jumble"]
	if (stage and not stage.on_path()) or hear:   # the thing to hear is the speaker in the question
		_point_at_speaker()
	%StoryButton.visible = _item.has("passage")
	var pid: String = _item.get("passage", "")
	if pid != "" and pid != _shown_passage:
		_show_story(pid)
	else:
		_start_task()


func _start_task() -> void:
	if _task:
		_task.queue_free()
	# The lesson's game style shows the question when it can; otherwise its own look.
	var style: String = session.style
	if style != "" and GameStyles.shows(style, _item):
		_task = GameStyles.make(style, _item)
	elif GameStyles.shows(str(_item.task_type), _item):   # an item with its own look (Word Search...)
		_task = GameStyles.make(str(_item.task_type), _item)
	else:
		_task = TASKS.get(str(_item.get("variant", "")), TASKS.get(_item.task_type, TASKS.tap_choice)).instantiate()
	%TaskHolder.add_child(_task)
	if stage:   # a question the scene's style can't show: Racoon goes back to his spot, the cards keep clear of him
		var own := _task is SceneStyle
		if not own:
			stage.stand(_home_x())
		%TaskHolder.left = 0.0 if own or stage.on_path() else maxf(0.0, raccoon.get_global_rect().end.x - %TaskHolder.get_global_rect().position.x + 12.0)
	_task.setup(_item)
	_add_hear_button()
	if stage and stage.on_path():
		_fit_path.call_deferred()
	_task.answered.connect(_on_answered)
	%Prompt.text = _item.prompt
	%StoryButton.visible = _item.has("passage")
	_speak()
	_task_id += 1
	_read_prompt(_task_id)
	_nudge_later(_task_id)


## Story first: the child reads (or listens to) the passage, then answers.
func _show_story(pid: String) -> void:
	var p: Dictionary = session.bank.passage(pid)
	_shown_passage = pid
	var page := StoryPage.new()
	page.setup(p, "I READ IT!")
	page.done.connect(_after_story)
	_task = page
	%TaskHolder.add_child(page)
	%StoryButton.visible = false
	%Prompt.text = p.get("title", "Story")   # the page reads itself aloud


## The story is done: its reading stops and its question starts.
func _after_story() -> void:
	Speech.new_question()
	_start_task()


## The book button: the story again over the question, quiet until the child taps PLAY.
## CLOSE (or Back) stops the reading at once, so it never talks over the choices.
## The words scroll inside the card, so CLOSE stays on screen for long stories.
var _peek: Control


func _peek_story() -> void:
	if _peek:
		return
	Speech.cut()   # the question's own reading stops while the story is open
	_peek = Control.new()
	_peek.name = "StoryPeek"
	_peek.z_index = 2
	_peek.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_peek)
	var dim := ColorRect.new()
	dim.color = Color(Palette.INK, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_peek.add_child(dim)   # also catches taps, so the choices under it can't be pressed
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 40)
	_peek.add_child(m)
	Kit.fit_safe(m)
	var page := StoryPage.new()
	page.setup(session.bank.passage(_item.get("passage", "")), "CLOSE", false)
	page.done.connect(_close_peek)
	m.add_child(page)


func _close_peek() -> void:
	if _peek == null:
		return
	Speech.cut()
	_peek.queue_free()
	_peek = null


func _speak() -> void:
	Speech.say(_item.get("tts_text", _item.get("prompt", "")), _lang())


## The ear beside the speaker replays just the word or sound to listen to (ChoiceStyle.hear_button).
func _add_hear_button() -> void:
	_drop_hear_button()
	var ear := ChoiceStyle.hear_button(_item, _task)
	if ear:
		%SpeakButton.add_sibling(ear)


func _drop_hear_button() -> void:
	var old: Node = %SpeakButton.get_parent().get_node_or_null("HearButton")
	if old:
		old.free()   # now, not at frame end: the next question's ear takes the same name


func _lang() -> String:
	return _item.get("language", "en")


func _on_answered(answer: String, ms: int) -> void:
	var was_rescue: bool = session.in_rescue()
	_task_id += 1
	# Nothing is saved until the lesson ends (GameState.finish_lesson()).
	_outcome = session.submit(answer, ms)
	var right := str(_outcome.answer)
	if _outcome.get("neutral", false):
		# Tests never reveal right or wrong: a word from Racoon, then the next one.
		_update_progress()
		Sfx.play("pop")
		_say(GameState.line("adventure_next"), "happy")
		_advance_after(PAUSE_TEST)
		return
	if _outcome.next == "retry":
		_try_again(answer)
		return
	_task.show_result(answer, right)
	Sfx.play("correct" if _outcome.correct else "wrong")
	_update_hearts(_outcome.hearts)
	_update_progress()

	if not _outcome.correct:
		# Out of tries (or out of hearts): the answer and why, then on we go.
		if _outcome.has("rescue_full"):
			_end_rescue_look()
		_show_answer(right)
		return
	var line := GameState.line("rescue_correct" if was_rescue else (
			"correct" if _outcome.try == 1 else "correct_retry"))
	var mood: String = _outcome.mood
	var moment := ""
	var pause := PAUSE_RIGHT
	if _outcome.mastered_now and not _outcome.level_up:
		line = "You won the %s crown!" % SkillCatalog.NAMES[_outcome.skill]
		mood = "celebrate"
		pause = PAUSE_BIG
	if _outcome.level_up:
		line = GameState.line("level_up")
		moment = "level_up"
		Sfx.play("fanfare")
		pause = PAUSE_BIG
	if _outcome.has("rescue_full"):
		_end_rescue_look()
		line = GameState.line("rescue_full" if _outcome.rescue_full else "rescue_partial")
		mood = "celebrate" if _outcome.rescue_full else "encourage"
		moment = "rescue_won" if _outcome.rescue_full else ""
		pause = PAUSE_BIG
	_say(line, mood, moment)
	Speech.say(line)
	_advance_after(pause)


## A wrong first try: no answer yet. The choice greys out, a heart goes, and Racoon
## gives this question's hint so the child can work it out.
func _try_again(answer: String) -> void:
	Sfx.play("wrong")
	_update_hearts(_outcome.hearts)
	var hint := HintText.hint(_item)
	_say(hint, "thinking", "hint", %Prompt.get_global_rect().get_center())
	Speech.say(hint, _lang())
	if _task.has_method("try_again"):
		_task.try_again(answer)
	else:
		_start_task()


## Moves on by itself after `seconds` and after Racoon stops talking.
## Waits while a card (the stop dialog, a story) is open.
## Calling _on_continue() first, as the tests do, cancels it.
func _advance_after(seconds: float) -> void:
	_waiting = true
	_wait_id += 1
	var id := _wait_id
	await get_tree().create_timer(seconds).timeout
	var cap := PAUSE_SPEECH_CAP
	while is_inside_tree() and id == _wait_id and (%Overlay.visible or (Speech.speaking() and cap > 0.0)):
		await get_tree().create_timer(0.15).timeout
		cap -= 0.15
	if is_inside_tree() and id == _wait_id and _waiting:
		_on_continue()


func _on_continue() -> void:
	if not _waiting:
		return
	_waiting = false
	_wait_id += 1
	match _outcome.get("next", "continue"):
		"rescue_start":
			_start_rescue_look()
		"done":
			await _leave_task()
			if is_inside_tree():
				_finish()
		"end_session":
			sheet.hide()
			_say(GameState.line("session_end"), "sleepy")
			_open_overlay("night", Palette.PLUM_LIGHT, GameState.talk("lets_rest"), GameState.line("session_end"), "OK",
					_finish)
		_:
			await _leave_task()
			if is_inside_tree():   # the child may have left during the walk
				_next()


## After Racoon's praise: a walking-scene style walks on now (he speaks first, then walks), before the next
## question or the end. On the grove path every task stays behind as he walks on. Other styles have nothing
## to do here.
func _leave_task() -> void:
	if _task and _task.has_method("leave"):
		sheet.hide()   # the answer sheet would cover him while he walks
		await _task.leave()
	elif _task and stage and stage.on_path():
		sheet.hide()
		await stage.walk_past(_task)


# --- Racoon's Rescue ------------------------------------------------------------------

func _start_rescue_look() -> void:
	sheet.hide()
	%Bg.material.set_shader_parameter("paper", RESCUE_PAPER)
	%RescueBanner.show()
	_update_rescue_label()
	var text := GameState.line("rescue_start")
	_say(text, "encourage", "rescue")
	Speech.say(text)
	_open_overlay("heart_plus", Palette.CORAL, GameState.talk("rescue_title"), GameState.talk("rescue_how"), "OK!", _next)


func _end_rescue_look() -> void:
	%Bg.material.set_shader_parameter("paper", Palette.PAPER)
	%RescueBanner.hide()


func _update_rescue_label() -> void:
	%RescueLabel.text = GameState.talk("rescue_label", [session.rescue.get("answered", 0), HeartSystem.RECOVERY_ITEMS])


# --- Answer sheet, hearts, progress -----------------------------------------------------

## A heart slot the size of the old heart icon, with an animated heart in the middle:
## it animates when it changes and shows a still end frame otherwise, so all hearts match.
func _heart_slot(heart: AnimatedHeart, slot_name: String) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(HEART_PX, HEART_PX)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.name = slot_name
	slot.add_child(heart)
	slot.resized.connect(func(): heart.center_on(slot.size * 0.5))
	return slot


## The paper sheet after a wrong second try: the answer, and why (HintText.explain),
## read aloud. It has no button; the lesson moves on once Racoon has explained.
func _show_answer(right: String) -> void:
	var shown: String = _task.answer_text(right) if _task.has_method("answer_text") else _choice_label(right)
	var why := HintText.explain(_item)
	var color := Palette.ALMOST
	var sb: StyleBoxFlat = sheet.get_theme_stylebox("panel").duplicate()
	sb.bg_color = Palette.pale(color, 0.78)
	sheet.add_theme_stylebox_override("panel", sb)
	var disc: StyleBoxFlat = %SheetDisc.get_theme_stylebox("panel").duplicate()
	disc.bg_color = color
	%SheetDisc.add_theme_stylebox_override("panel", disc)
	%SheetIcon.texture = Icons.tex("bulb")
	%SheetTitle.text = "The answer is: %s" % shown
	%SheetTitle.add_theme_color_override("font_color",
			Palette.readable(Palette.deep(color), sb.bg_color))
	%SheetDetail.text = why
	%SheetDetail.visible = true
	_say(GameState.line("incorrect"), "encourage", "answer", _answer_spot(right))
	Speech.say(why, _lang())
	sheet.show()
	_advance_after(clampf(1.2 + why.split(" ").size() * 0.32, 2.5, 6.0))
	await get_tree().process_frame
	var target := size.y - sheet.size.y
	sheet.position.y = size.y
	create_tween().tween_property(sheet, "position:y", target, 0.24) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _choice_label(id: String) -> String:
	for c in _item.get("choices", []):
		if str(c.id) == id:
			return str(c.get("label", c.get("say", id)))   # a picture answer says its word, never its file name
	return id


## A heart that comes back (at the end of the rescue) fills in with the
## Regain Heart animation. A lost heart (a wrong try) cracks and falls with Broken Heart,
## rightmost first. The rest show those animations' still end frames, full or empty.
func _update_hearts(count: int) -> void:
	var box: HBoxContainer = %Hearts
	for c in box.get_children():
		box.remove_child(c)   # out now, so the new slots keep their names
		c.queue_free()
	var from := _hearts_shown if _hearts_shown >= 0 else count
	for i in HeartSystem.MAX_HEARTS:
		if i >= from and i < count:
			box.add_child(_heart_slot(AnimatedHeart.make(HEART_W, (i - from) * 0.15, "regain"), "RegainedHeart"))
		elif i >= count and i < from:
			box.add_child(_heart_slot(AnimatedHeart.make(HEART_W, (from - 1 - i) * 0.15, "break"), "BrokenHeart"))
		else:
			box.add_child(_heart_slot(AnimatedHeart.still(HEART_W, i < count), "Heart"))
	_hearts_shown = count
	if session.in_rescue():
		_update_rescue_label()


func _update_progress() -> void:
	create_tween().tween_property(%Progress, "value", session.progress(), 0.3)


## Racoon says a line: a mood, or one of his lesson moments with a spot on screen to look
## or point at. His mouth moves while the bubble shows it.
func _say(text: String, mood: String, moment := "", spot := Vector2.INF) -> void:
	if moment != "":
		raccoon.mood = mood
		raccoon.moment(moment, spot)
	else:
		raccoon.set_mood(mood)
	raccoon.talk(clampf(text.split(" ", false).size() * 0.3, 0.8, 4.0))
	bubble.say(text)


## Racoon reads the question with you: his eyes follow the words (calm, no words of his own).
## He first finishes a move he's in the middle of, like his hello.
func _read_prompt(id: int) -> void:
	await get_tree().process_frame   # the label has its new size
	var waited := 0.0
	while is_inside_tree() and id == _task_id and raccoon.busy and waited < 4.0:
		await get_tree().create_timer(0.1).timeout
		waited += 0.1
	if not is_inside_tree() or id != _task_id or raccoon.busy:
		return
	var label: Label = %Prompt
	var r := label.get_global_rect()
	var px := label.get_theme_font_size("font_size")
	var w := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	w = minf(w * label.get_global_transform().get_scale().x, r.size.x)
	var y := r.get_center().y
	raccoon.read_along(Vector2(r.position.x, y), Vector2(r.position.x + w, y), label.text.split(" ", false).size())


## A long quiet spell on one question: Racoon points at it once, without a word.
func _nudge_later(id: int) -> void:
	await get_tree().create_timer(NUDGE_AFTER).timeout
	if is_inside_tree() and id == _task_id and not %Overlay.visible and not sheet.visible and not raccoon.busy:
		raccoon.moment("nudge", %TaskHolder.get_global_rect().get_center())


## Where the right answer is on screen, for Racoon to point at: its card or letter, else the task.
func _answer_spot(right: String) -> Vector2:
	for key in ["_cards", "_tiles"]:
		var found = _task.get(key) if _task else null
		if found is Dictionary and found.get(right) is Control:
			return (found[right] as Control).get_global_rect().get_center()
	return %TaskHolder.get_global_rect().get_center()


# --- Leaving -------------------------------------------------------------------------

## Stopping halfway keeps nothing: the session's copy of the model and its events
## are dropped, and the lesson or test starts over next time.
func _on_close() -> void:
	var what := "this Reading Adventure" if _testing else "this lesson"
	_open_overlay("raccoon", Palette.NIPA, "Stop now?",
			"If you stop, you will start %s again next time." % what, "KEEP PLAYING", func(): pass,
			"STOP", _leave)


func _leave() -> void:
	_close_peek()
	Speech.stop()
	_waiting = false
	_wait_id += 1
	if _testing:
		GameState.lesson_mode = "lesson"
	get_tree().change_scene_to_file("res://scenes/path/learning_path.tscn")


func _finish() -> void:
	Speech.stop()
	GameState.finish_lesson(session)
	var w: int = GameState.lesson_world
	# River Hop ends World 1's crossing: on the far bank the guardian meets Racoon, but only when the child
	# finished the world by playing it (a child the pre-test skipped gets the skip pages on the map instead).
	if stage and str(session.get("style")) == "river_hop" and GameState.world_cleared(w) 			and GameState.path.world(w).done > 0 and not GameState.story.seen.has("guardian_%d" % w):
		await _far_bank(w)
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/lesson/lesson_complete.tscn")


## The far bank: the scene walks on, the guardian flies in and talks, gives his charm (it lands on Racoon),
## and a glowing arrow shows the path to the next world. Marks the story told so the map won't repeat it.
func _far_bank(w: int) -> void:
	sheet.hide()
	await stage.walk()
	var id := "guardian_%d_finish" % w
	var picture := "firefly"
	for g in GameState.story_data.get("guardians", []):
		if int(g.world) == w:
			picture = str(g.get("picture", picture))
	var guardian := Icons.picture_rect(picture, 150.0)
	stage.add_child(guardian)
	guardian.position = Vector2(stage.size.x + 40.0, stage.size.y * 0.2)
	var spot := raccoon.position + Vector2(raccoon.size.x + 30.0, -40.0)
	var fly := guardian.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fly.tween_property(guardian, "position", spot, 1.2)
	await fly.finished
	for page in GameState.story_pages([id]):
		var text := GameState.named(str(page.get("text", "")))
		_say(text, "happy" if str(page.get("who", "")) == "buddy" else "celebrate")
		Speech.say(text, str(page.get("lang", _lang())))
		await get_tree().create_timer(2.5).timeout
		var cap := PAUSE_SPEECH_CAP
		while is_inside_tree() and Speech.speaking() and cap > 0.0:
			await get_tree().create_timer(0.15).timeout
			cap -= 0.15
	var charm := Icons.picture_rect(picture, 70.0)
	stage.add_child(charm)
	charm.position = guardian.position + Vector2(40, 40)
	var give := charm.create_tween().set_parallel()
	give.tween_property(charm, "position", raccoon.position + raccoon.size * Vector2(0.4, 0.45), 0.8)
	give.tween_property(charm, "modulate:a", 0.0, 0.8).set_delay(0.5)
	GameState.story_queue = [id]
	GameState.stories_done()   # marks it told and gives the charm (once)
	var arrow := Icons.rect("arrow_right", 120.0, Palette.MANGO)
	stage.add_child(arrow)
	arrow.position = Vector2(stage.size.x - 200.0, raccoon.position.y + raccoon.size.y * 0.3)
	var glow := arrow.create_tween().set_loops(3)
	glow.tween_property(arrow, "modulate:a", 0.35, 0.4)
	glow.tween_property(arrow, "modulate:a", 1.0, 0.4)
	await glow.finished


func _open_overlay(icon: String, icon_bg: Color, title: String, text: String, primary: String,
		on_primary: Callable, secondary: String = "", on_secondary: Callable = Callable()) -> void:
	%OverlayIcon.texture = Icons.tex(icon)
	var disc: StyleBoxFlat = %OverlayDisc.get_theme_stylebox("panel").duplicate()
	disc.bg_color = icon_bg
	%OverlayDisc.add_theme_stylebox_override("panel", disc)
	%OverlayTitle.text = title
	%OverlayText.text = text
	%OverlayPrimary.text = primary
	%OverlaySecondary.text = secondary
	%OverlaySecondary.visible = secondary != ""
	_overlay_primary = on_primary
	_overlay_secondary = on_secondary
	%Overlay.show()
	var card: Control = %OverlayCard
	card.pivot_offset = card.size / 2
	card.scale = Vector2(0.9, 0.9)
	create_tween().tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK) \
			.set_ease(Tween.EASE_OUT)


## Android Back or Escape: an open card takes its main answer (OK, or KEEP PLAYING
## on "Stop now?"); otherwise Back asks before stopping, like ✕.
func go_back() -> void:
	if _peek:
		_close_peek()
	elif %Overlay.visible:
		_close_overlay(_overlay_primary)
	else:
		_on_close()


func _close_overlay(action: Callable) -> void:
	%Overlay.hide()
	if action.is_valid():
		action.call()
