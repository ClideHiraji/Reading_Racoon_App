extends Node
## Global game state (autoload "GameState"): the child's model, path, wallet and content.
## Saved to the device after every answer.
## A student signs in once per device with their login code. Each student has their
## own profile and event queue, so a shared tablet never mixes data.

signal wallet_changed
signal outfit_changed
## The student picked a different buddy or talk language.
signal buddy_changed

const LINES_PATH := "res://content/companion_lines.json"
## The buddy's lines in Filipino and Bisaya. English is companion_lines.json.
const LINES_BY_LANG := {"fil": "res://content/companion_lines.fil.json", "bis": "res://content/companion_lines.bis.json"}
## What the buddy says on the menus, in each talk language.
const TALK_PATH := "res://content/talk.json"
## The two buddies: the boy Roco and the girl Rina, each with their own recorded voice.
## Both wear the same Closet items.
const BUDDIES := {"roco": {"name": "Roco"}, "rina": {"name": "Rina"}}
## Languages the buddy can talk in. Lessons keep their own language.
const TALK_LANGS := {"en": "English", "fil": "Filipino", "bis": "Bisaya"}

var model := StudentModel.new()
var path := PathProgress.new()
var bank := QuestionBank.new()
var store: SaveStore
var wallet := {"xp": 0, "coins": 0}
## Closet items earned on today's first visit, for the hub's "Hello, new day!" card.
var new_day_items: Array = []
var flags: Array = []
var lines := {}
var _lines_by_lang := {}
var _talk := {}
## This student's buddy and talk language: {"who": "roco" | "rina" | "" (not picked yet),
## "lang": "en" | "fil" | "bis"}. Saved in their profile.
var buddy := {"who": "", "lang": "en"}
## Racoon's outfit and the items bought in the shop.
var wardrobe := Wardrobe.new()
## Pre/post-test records: {"pre": {date, correct, total, scores, placed_level}, "post": ...}
var assessments := {}
## Flags the teacher controls on the server (GET /api/config), e.g. post_test_open.
var settings := {"post_test_open": false}
## Play-time limits: the schedule saved from the server, the server-minus-device
## clock offset (seconds), and the last time the device saw.
var access := {"schedule": {}, "server_offset": 0, "last_seen": 0}
## Minutes played today: Adventure after school (`minutes`, its daily cap) and
## Practice, Library and Watch outside Reading time (`free_minutes`).
var usage := {"date": "", "minutes": 0.0, "free_minutes": 0.0}
## This device's sign-in with the server: {"token", "student_name", "student_id"}.
## Kept in its own file, outside any student's profile.
var device := {}
## Stickers, My Word Book, days played, today's goals, finished books.
var collection := Collection.new()
## Library books and Watch & Listen items (built-in + from the teacher).
var media := MediaLibrary.new()
## This child's language track, from the language they picked for the buddy: English =
## "english" (all questions in English), Filipino or Bisaya = "bridge" (mother tongue
## first, then English). It stays the same from the pre-test to the post-test.
var track := "bridge"
var _loaded_track := ""
## Practice levels: {game id: [stars of level 1, level 2, ...]} (0 = not finished yet).
var practice := {}
## The Practice games' levels for this track (content/<track>/practice.json).
var practice_data := {}
## The way-home story for this track, and how far the child is in it:
## {"seen": ["opening", "guardian_1_finish"...], "charms": [1, 2...]}.
var story_data := {}
var story := {"seen": [], "charms": []}
var story_queue: Array = []   # stories the storybook is telling now
## Set before opening a screen inside a section: which game, book or song.
var practice_game := ""
var practice_level := 1
var practice_return := false   # back from a level: Practice shows that game's levels
## Memory Match with the child's own words from My Word Book (empty = game words).
var practice_words: Array = []
var open_book := ""
var open_media := ""

## Screens whose time counts against Adventure's after-school cap and the
## free-play timer. Root node names.
const ADVENTURE_SCENES := ["LearningPath", "Lesson", "LessonComplete", "StoryBook"]
const FREE_PLAY_SCENES := ["Practice", "MemoryMatch", "PracticeRound",
		"Library", "Reader", "Watch", "Player"]
const HUB_SCENE := "res://scenes/hub/hub.tscn"
## Choose your buddy and language: shown before Home until the student has picked.
const BUDDY_SCENE := "res://scenes/buddy/choose_buddy.tscn"
## Loads the screens in the background; null in headless test runs.
var preloader: ScenePreloader
## The screens a child opens first, most likely first. A screen's scripts compile on
## its first visit (Home takes about 0.5 s on a laptop, seconds on a cheap phone),
## so warm_scenes() loads them while the start screen waits for a tap.
const WARM_SCENES := [HUB_SCENE, "res://scenes/path/learning_path.tscn",
		"res://scenes/lesson/lesson.tscn", "res://scenes/lesson/lesson_complete.tscn",
		"res://scenes/practice/practice.tscn", "res://scenes/library/library.tscn",
		"res://scenes/watch/watch.tscn"]
var _warm: Array[Resource] = []   # kept so they stay loaded for the run
var _warming := false
var _usage_tick := 0.0
var _decision := {}
var _free_decision := {}
var _decision_age := 99.0
var _debug_now := {}

## Why the hub was opened instead of a section ("adventure_closed",
## "free_limit"), so Racoon can explain. Read once by the hub.
var notice := ""
## The unbuilt section the "coming soon" page shows (HubSections id).
var soon_section := ""

## Set by the path before opening a lesson.
var lesson_world := 1
var lesson_node := 0
var lesson_as_bonus := false
## "lesson", or "pre" / "post" for the Reading Adventure tests.
var lesson_mode := "lesson"
## Tests set this to make item picks repeatable; -1 = random.
var lesson_seed := -1
## Set by the lesson for the lesson-complete screen.
var last_summary := {}

var _args := {}


func _ready() -> void:
	_args = _parse_args()
	device = SaveStore.read_json(_device_path())
	store = SaveStore.new(_args.get("profile", _profile_name()))
	media.load_all()
	var data = JSON.parse_string(FileAccess.get_file_as_string(LINES_PATH))
	lines = data if typeof(data) == TYPE_DICTIONARY else {}
	for lang in LINES_BY_LANG:
		var more = JSON.parse_string(FileAccess.get_file_as_string(LINES_BY_LANG[lang]))
		_lines_by_lang[lang] = more if typeof(more) == TYPE_DICTIONARY else {}
	var talk_data = JSON.parse_string(FileAccess.get_file_as_string(TALK_PATH))
	_talk = talk_data if typeof(talk_data) == TYPE_DICTIONARY else {}
	load_profile()
	if _args.has("fresh"):
		reset_progress()
	_debug_hooks()
	# Load the screens in the background once the start screen is up,
	# so a first visit doesn't freeze (not in headless test runs).
	if DisplayServer.get_name() != "headless":
		preloader = ScenePreloader.new()
		preloader.name = "ScenePreloader"
		add_child(preloader)
		_start_preloading.call_deferred()


func _start_preloading() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	preloader.start()


func load_profile() -> void:
	var data := store.load_profile()
	model.from_dict(data.get("model", {}))
	path.from_dict(data.get("path", {}))
	var w: Dictionary = data.get("wallet", {})
	wallet = {"xp": int(w.get("xp", 0)), "coins": int(w.get("coins", 0))}
	flags = data.get("flags", [])
	assessments = data.get("assessments", {})
	settings.merge(data.get("settings", {}), true)
	wardrobe.from_dict(data.get("wardrobe", {}))
	collection.from_dict(data.get("collection", {}))
	access.merge(data.get("access", {}), true)
	usage = {"date": "", "minutes": 0.0, "free_minutes": 0.0}
	usage.merge(data.get("usage", {}), true)
	if data.has("bkt_params"):
		model.params = SyncProtocol.params_from_config({"bkt": {"skills": data.bkt_params}})
	track = str(data.get("track", "bridge")) if str(data.get("track", "")) in QuestionBank.TRACKS else "bridge"
	practice = data.get("practice", {})
	for gone in ["bingo", "piko", "hidden_hunt"]:   # games that left; their old stars would show a game that no longer exists
		practice.erase(gone)
	story = {"seen": [], "charms": []}
	story.merge(data.get("story", {}), true)
	var b: Dictionary = data.get("buddy", {})
	buddy = {"who": str(b.get("who", "")) if BUDDIES.has(str(b.get("who", ""))) else "",
		"lang": str(b.get("lang", "en")) if TALK_LANGS.has(str(b.get("lang", "en"))) else "en"}
	_follow_language()
	use_buddy_voice()
	_check_clock()


func save_profile() -> void:
	store.save_profile({
		"version": 1,
		"model": model.to_dict(),
		"path": path.to_dict(),
		"wallet": wallet,
		"flags": flags,
		"assessments": assessments,
		"settings": settings,
		"wardrobe": wardrobe.to_dict(),
		"collection": collection.to_dict(),
		"access": access,
		"usage": usage,
		"bkt_params": model.params,
		"buddy": buddy,
		"track": track,
		"practice": practice,
		"story": story,
	})


## The lessons, Practice levels and story of the child's track (only when the track changed).
func _load_content() -> void:
	if _loaded_track == track:
		return
	_loaded_track = track
	bank.track = track
	bank.load_file()
	practice_data = PracticePool.load_data("res://content/%s/practice.json" % track)
	for id in practice_data.get("passages", {}):   # Practice's story games read them like lessons do
		bank.passages[id] = practice_data.passages[id]
		bank.passages[id].id = id
	var s = JSON.parse_string(FileAccess.get_file_as_string("res://content/%s/story.json" % track))
	story_data = s if typeof(s) == TYPE_DICTIONARY else {}


## The track follows the picked language: English = "english", Filipino or Bisaya = "bridge".
## Fixed while the study runs: from the pre-test to the post-test it stays the track the
## pre-test was taken in. A pre-test with no track (the dev menu's skip) doesn't fix it.
## Then loads the track's content.
func _follow_language() -> void:
	var pre: Dictionary = assessments.get("pre", {})
	var pre_track := str(pre.get("track", ""))
	if pre_track in QuestionBank.TRACKS and not assessments.has("post"):
		track = pre_track
	elif buddy_chosen():
		track = "english" if talk_language() == "en" else "bridge"
	_load_content()


# --- Sign-in --------------------------------------------------------------------------

func signed_in() -> bool:
	return str(device.get("token", "")) != ""


func student_name() -> String:
	return str(device.get("student_name", ""))


## Called by Sync after a good login: remember the device's student and
## switch to that student's own profile and event queue.
func sign_in(token: String, child_name: String, student_id: int) -> void:
	device = {"token": token, "student_name": child_name, "student_id": student_id}
	SaveStore.write_json(_device_path(), device)
	if not _args.has("profile"):
		store = SaveStore.new(_profile_name())
		load_profile()
	outfit_changed.emit()
	wallet_changed.emit()


## "Switch student": only when everything is saved to the server, so nothing is lost.
## Returns false (and changes nothing) while answers or the save-file copy are still waiting:
## the next laptop this child uses downloads that copy.
func sign_out() -> bool:
	if store.queue_size() > 0 or not profile_uploaded():
		return false
	device = {}
	DirAccess.remove_absolute(_device_path())
	if not _args.has("profile"):
		store = SaveStore.new(_profile_name())
		load_profile()
	return true


## True when the server has this exact save file (or there's none yet).
## To check by hand: compare profile_s<id>_server.json's hash with the profile's sha256.
func profile_uploaded() -> bool:
	if not FileAccess.file_exists(store.profile_path):
		return true
	var text := FileAccess.get_file_as_string(store.profile_path)
	return str(SaveStore.read_json(store.server_copy_path).get("hash", "")) == text.sha256_text()


## The server now holds the save file as it was when `text` was read (Sync after
## PUT /api/student/profile, or after taking the server's copy at sign-in).
func mark_profile_uploaded(text: String, saved_at: String, at_store: SaveStore = null) -> void:
	var s := at_store if at_store else store
	SaveStore.write_json(s.server_copy_path, {"hash": text.sha256_text(), "saved_at": saved_at})


## Another laptop saved newer progress for this child (Sync got 409): it replaces this save.
## Returns false if the file can't be written; then nothing changes.
func take_profile(copy: Dictionary, saved_at: String) -> bool:
	if not store.save_profile(copy):
		return false
	mark_profile_uploaded(FileAccess.get_file_as_string(store.profile_path), saved_at)
	load_profile()
	outfit_changed.emit()
	wallet_changed.emit()
	return true


## The server no longer accepts the token (401): ask for the code again, but keep the
## same student's profile and unsent answers; they upload after signing in.
func forget_token() -> void:
	device.token = ""
	SaveStore.write_json(_device_path(), device)


## user://device.json (tests and debug profiles get their own file).
func _device_path() -> String:
	return "user://device_%s.json" % _args.profile if _args.has("profile") else "user://device.json"


func _profile_name() -> String:
	return "s%d" % int(device.student_id) if device.has("student_id") else ""


func reset_progress() -> void:
	model.reset()
	path = PathProgress.new()
	wallet = {"xp": 0, "coins": 0}
	flags = []
	assessments = {}
	wardrobe = Wardrobe.new()
	collection = Collection.new()
	buddy = {"who": "", "lang": "en"}
	track = "bridge"   # no language picked yet
	_load_content()
	practice = {}
	story = {"seen": [], "charms": []}
	use_buddy_voice()
	save_profile()
	outfit_changed.emit()


## Highest map level with content; worlds above it show "coming soon".
func content_max_level() -> int:
	return bank.max_level()


func world_cleared(level: int) -> bool:
	return model.is_level_complete(level)


func world_unlocked(level: int) -> bool:
	return level <= model.highest_unlocked and level <= content_max_level()


func start_lesson(world: int, node: int, as_bonus: bool) -> void:
	if not guard():
		return
	lesson_mode = "lesson"
	lesson_world = world
	lesson_node = node
	lesson_as_bonus = as_bonus
	get_tree().change_scene_to_file("res://scenes/lesson/lesson.tscn")


## The Reading Adventure: "pre" before the first lesson, "post" when the teacher
## opens it at the end of the study.
func start_assessment(kind: String) -> void:
	if not guard():
		return
	lesson_mode = kind
	lesson_world = 1
	get_tree().change_scene_to_file("res://scenes/lesson/lesson.tscn")


func needs_pretest() -> bool:
	return not assessments.has("pre")


func post_test_ready() -> bool:
	return bool(settings.get("post_test_open", false)) and assessments.has("pre") \
			and not assessments.has("post")


## A LessonSession, or an AssessmentSession for the pre/post-test (same functions).
## Both work on a copy of the model: if the child stops halfway, nothing is kept
## and they play it again from the start.
func new_session() -> RefCounted:
	if lesson_mode in ["pre", "post"]:
		return AssessmentSession.new(model.copy(), lesson_mode, null, track)
	var s := LessonSession.new(model.copy(), bank, lesson_world, lesson_seed)
	s.style = GameStyles.for_lesson(lesson_world, lesson_node)
	return s


## A finished lesson or test: keep its BKT states and queue its events for sync.
## The model's BKT numbers stay ours, in case /api/config changed them.
func record(session: RefCounted) -> void:
	model.from_dict(session.model.to_dict())
	store.hold()   # the session's events go to disk in one write
	for ev in session.drain_events():
		store.queue_event(ev.type, ev.payload)
	store.release()
	save_profile()


func finish_lesson(session: RefCounted) -> void:
	if session is AssessmentSession:
		_finish_assessment(session)
		return
	store.hold()   # the answers, words, sticker and goal: one write, not one each
	record(session)
	last_summary = session.summary()
	if not session.ended_early:
		path.complete_lesson(lesson_world, lesson_node, lesson_as_bonus)
	wallet.xp += last_summary.xp
	wallet.coins += last_summary.coins
	for f in session.flags:
		flags.append(f)
	store.queue_event("lesson_end", {"level": lesson_world, "node": lesson_node,
			"correct": last_summary.correct, "total": last_summary.total,
			"stars": last_summary.stars, "second_try": last_summary.second_try})
	# The words practiced go to My Word Book; a sticker a day; today's goal.
	var practiced := []
	for r in session.results:
		if r.solved:
			practiced.append_array(Collection.words_from_item(bank.item(r.id)))
	learn_words(practiced, "lesson")
	var rewards := {"coins": 0, "stickers": []}
	if not session.ended_early:
		_add_sticker(rewards, "adventure", true)
		_add_goal(rewards, "lesson")
		grant_items(rewards)
	last_summary["rewards"] = rewards
	wallet.coins += int(rewards.coins)
	store.release()
	save_profile()
	wallet_changed.emit()
	_sync_soon()


## Upload right after a lesson or test while the Wi-Fi is likely still on.
func _sync_soon() -> void:
	var sync := get_node_or_null("/root/Sync")
	if sync:
		sync.request_soon()


## A lesson or test is on screen: Sync waits so nothing stutters.
func in_lesson() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.name == "Lesson"


func _finish_assessment(session: AssessmentSession) -> void:
	record(session)   # also stores the placement (pre) made by the session
	last_summary = session.summary()
	assessments[session.kind] = {"date": last_summary.date, "correct": last_summary.correct,
			"total": last_summary.total, "scores": last_summary.scores,
			"passed": last_summary.passed, "placed_level": last_summary.placed_level, "track": track}
	if session.kind == "pre":
		path = PathProgress.new()
	wallet.xp += last_summary.xp
	wallet.coins += last_summary.coins
	lesson_mode = "lesson"
	save_profile()
	wallet_changed.emit()
	_sync_soon()


# --- Practice, Library, Watch & Listen rewards ---------------------------------------
# Each finish_* returns {coins, stickers: [ids], goals_done} for Kit.reward().
# Practice never changes BKT: its results are logged for the teacher only.

## A Practice game finished: coins for the right answers, a games sticker once a
## day, and today's "play a game" goal. A Practice level (1-10) also keeps its best stars,
## which opens the next level.
func finish_practice(game: String, correct: int, total: int, seconds: float, level: int = 0) -> Dictionary:
	var r := {"coins": PracticePool.coins_for(correct), "stickers": []}
	if level > 0:
		var stars: Array = practice.get(game, [])
		while stars.size() < PracticePool.LEVELS:
			stars.append(0)
		r["stars"] = PracticePool.stars_for(correct, total)
		stars[level - 1] = maxi(int(stars[level - 1]), r.stars)
		practice[game] = stars
	store.hold()
	_add_sticker(r, "games", true)
	_add_goal(r, "game")
	collection.counts["games"] = int(collection.counts.get("games", 0)) + 1
	grant_items(r)
	store.queue_event("practice", {"game": game, "correct": correct, "total": total,
			"seconds": roundi(seconds), "level": level})
	store.release()
	return _pay(r)


## A Library book read to the end: a books sticker and its words the first time,
## and today's "read a story" goal.
func finish_book(id: String, questions_right: int, questions_total: int, seconds: float) -> Dictionary:
	var first := collection.finish(id, today())
	var book := media.book(id)
	var r := {"coins": 5 if first else 2, "stickers": []}
	store.hold()
	if first:
		_add_sticker(r, "books", false)
	var lang := Collection.lang_of(str(book.get("language", "en")))
	learn_words(book.get("words", []).map(func(w): return {"word": w.word, "picture": w.picture,
			"lang": lang}), "book")
	_add_goal(r, "story")
	grant_items(r)
	store.queue_event("book", {"id": id, "first": first, "questions_right": questions_right,
			"questions_total": questions_total, "seconds": roundi(seconds)})
	store.release()
	return _pay(r)


## A song, read-along or video played to the end: a watch sticker the first
## time, and today's "lesson or song" goal.
func finish_media(id: String, check_right: bool, seconds: float) -> Dictionary:
	var first := collection.finish(id, today())
	var r := {"coins": 3 if first else 1, "stickers": []}
	store.hold()
	if first:
		_add_sticker(r, "watch", false)
	_add_goal(r, "lesson")
	grant_items(r)
	store.queue_event("media", {"id": id, "first": first, "check_right": check_right,
			"seconds": roundi(seconds)})
	store.release()
	return _pay(r)


## The first visit of a day earns a days sticker ("" if not new or all collected).
func new_day() -> String:
	if not collection.mark_day(today()):
		return ""
	var r := {"stickers": []}
	_add_sticker(r, "days", false)
	new_day_items = grant_items()
	save_profile()
	return r.stickers[0] if not r.stickers.is_empty() else ""


## How far the child has come, for the Closet's earned items: lessons and worlds from the
## path, books from the Library, days played, stickers, Practice games and all-goals days.
func earn_progress() -> Dictionary:
	var lessons := 0
	var worlds := 0
	for level in range(1, SkillCatalog.MAX_LEVEL + 1):
		var w := path.world(level)
		lessons += int(w.done) + w.bonus.size()
		if int(w.done) >= PathProgress.LESSONS_PER_WORLD:
			worlds += 1
	var books := 0
	for id in collection.finished:
		if not media.book(str(id)).is_empty():
			books += 1
	return {"lessons": lessons, "worlds": worlds, "books": books, "days": collection.days.size(),
			"stickers": collection.count(), "games": int(collection.counts.get("games", 0)),
			"goal_days": maxi(int(collection.counts.get("goal_days", 0)), collection.count("goals"))}


## Gives every earned Closet item whose goal is now reached. They're added to
## r.items for Kit.reward(), and returned.
func grant_items(r: Dictionary = {}) -> Array:
	var got := wardrobe.grant_earned(earn_progress())
	for id in got:
		store.queue_event("item_earned", {"item": id, "tier": Wardrobe.ITEMS[id].tier})
	if not got.is_empty():
		r["items"] = r.get("items", []) + got
		save_profile()
	return got


## Adds words to My Word Book ([{word, picture, lang}]); returns how many were new.
func learn_words(list: Array, from: String) -> int:
	var added := 0
	store.hold()
	for w in list:
		if collection.add_word(str(w.word), str(w.get("picture", "")), str(w.get("lang", "en")),
				from, today()):
			added += 1
			store.queue_event("word", {"word": Collection.clean_word(str(w.word)), "lang": w.get("lang", "en"),
					"from": from})
	store.release()
	return added


func _add_sticker(r: Dictionary, group: String, once_a_day: bool) -> void:
	var id := collection.earn_once_a_day(group, today()) if once_a_day else collection.earn(group, today())
	if id != "":
		r.stickers.append(id)
		store.queue_event("sticker", {"id": id, "group": group})


## Marks a goal; finishing all three gives a goals sticker and 10 coins.
func _add_goal(r: Dictionary, goal: String) -> void:
	var g := collection.complete_goal(goal, today())
	if not g.new:
		return
	store.queue_event("goal", {"date": today(), "goal": goal, "all_done": g.all})
	if g.all:
		r["goals_done"] = true
		r.coins = int(r.get("coins", 0)) + 10
		collection.counts["goal_days"] = int(collection.counts.get("goal_days", 0)) + 1
		_add_sticker(r, "goals", false)


func _pay(r: Dictionary) -> Dictionary:
	wallet.coins += int(r.coins)
	save_profile()
	wallet_changed.emit()
	_sync_soon()
	return r


# --- Play-time limits ----------------------------------------------------------------

## The school's clock time (its time zone, not the device's), fixed by the last known
## server offset, so a wrong device clock can't open the game early.
func now_dict() -> Dictionary:
	if not _debug_now.is_empty():
		return _debug_now
	var unix := Time.get_unix_time_from_system() + float(access.server_offset)
	return AccessPolicy.school_clock(unix, access.schedule, Time.get_time_zone_from_system().get("bias", 0))


func today() -> String:
	var n := now_dict()
	return "%04d-%02d-%02d" % [n.year, n.month, n.day]


func minutes_used_today() -> float:
	if usage.date != today():
		usage = {"date": today(), "minutes": 0.0, "free_minutes": 0.0}
	return float(usage.minutes)


func free_minutes_today() -> float:
	minutes_used_today()
	return float(usage.get("free_minutes", 0.0))


## Adventure: lessons and the pre/post-test follow the school schedule.
func access_decision() -> Dictionary:
	return AccessPolicy.decide(access.schedule, now_dict(), minutes_used_today())


## The hub and its collections: open unless it's night.
func hub_decision() -> Dictionary:
	return AccessPolicy.hub(access.schedule, now_dict())


## Practice, Library and Watch & Listen: the shared free-play timer.
func free_play_decision() -> Dictionary:
	return AccessPolicy.free_play(access.schedule, now_dict(), free_minutes_today())


## "7:30 AM", when Adventure opens next ("" before the first sync).
func adventure_opens_text() -> String:
	var at := AccessPolicy.adventure_opens(access.schedule, now_dict(), minutes_used_today())
	return AccessPolicy.clock_text(at) if at != "" else ""


## Call before opening Adventure: true if it's open now. Otherwise Racoon explains
## on the hub (other sections stay open), or the lock screen shows at night.
## Never closes the app.
func guard() -> bool:
	var d := access_decision()
	if AccessPolicy.is_open(d):
		return true
	store.queue_event("access", {"status": d.status, "time": Time.get_datetime_string_from_system()})
	_bounce("adventure_closed")
	return false


## Call when the hub or a collection opens: false (and the lock screen) at night.
func guard_hub() -> bool:
	if AccessPolicy.is_open(hub_decision()):
		return true
	get_tree().change_scene_to_file("res://scenes/lock/lock_screen.tscn")
	return false


## Call before opening Practice, Library or Watch & Listen.
func guard_free_play() -> bool:
	var d := free_play_decision()
	if AccessPolicy.is_open(d):
		return true
	store.queue_event("access", {"status": d.status, "time": Time.get_datetime_string_from_system()})
	_bounce("free_limit")
	return false


## Back to the hub with a reason, or the lock screen when the hub is asleep too.
func _bounce(reason: String) -> void:
	if not AccessPolicy.is_open(hub_decision()):
		get_tree().change_scene_to_file("res://scenes/lock/lock_screen.tscn")
		return
	notice = reason
	var scene := get_tree().current_scene
	if scene != null and scene.name == "Hub":
		scene.call("show_notice")
	else:
		get_tree().change_scene_to_file(HUB_SCENE)


## Opens a hub section by HubSections id, using its time rule. Adventure always opens
## the map; before the pre-test the map offers it at the top and keeps lessons closed.
## Unbuilt sections show the "coming soon" page.
func open_section(id: String) -> void:
	var info := HubSections.get_info(id)
	match str(info.get("kind", "")):
		"adventure":
			if not guard():
				return
		"free":
			if not guard_free_play():
				return
		_:
			if not guard_hub():
				return
	if HubSections.is_built(id):
		get_tree().change_scene_to_file(info.scene)
	else:
		soon_section = id
		get_tree().change_scene_to_file("res://scenes/hub/coming_soon.tscn")


## Loads WARM_SCENES one at a time on a background thread, so the start screen stays
## smooth and Home is ready first. Starts once the start screen is up (starting sooner
## made its first frames slow). Opening a screen that's still loading just waits for it.
func warm_scenes() -> void:
	if _warming:
		return
	_warming = true
	await get_tree().create_timer(0.5).timeout
	for p: String in WARM_SCENES:
		if ResourceLoader.has_cached(p) or ResourceLoader.load_threaded_request(p) != OK:
			continue
		while ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
			_warm.append(ResourceLoader.load_threaded_get(p))


func go_home() -> void:
	Speech.stop()
	if guard_hub():
		get_tree().change_scene_to_file(HUB_SCENE)


## Counts Adventure's after-school minutes and the free-play minutes while those
## screens are open (not on the hub or lock screens). The decisions refresh every
## few seconds, not every frame.
func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var adventure := ADVENTURE_SCENES.has(scene.name)
	var free := FREE_PLAY_SCENES.has(scene.name)
	if not adventure and not free:
		return
	_decision_age += delta
	if _decision_age >= 5.0:
		_decision_age = 0.0
		_decision = access_decision()
		_free_decision = free_play_decision()
	if adventure and AccessPolicy.counts_minutes(_decision):
		minutes_used_today()
		usage.minutes = float(usage.minutes) + delta / 60.0
	elif free and AccessPolicy.counts_minutes(_free_decision):
		usage.free_minutes = free_minutes_today() + delta / 60.0
	else:
		return
	_usage_tick += delta
	if _usage_tick >= 60.0:
		_usage_tick = 0.0
		store.queue_event("usage", {"date": usage.date, "minutes": snappedf(usage.minutes, 0.1),
				"free_minutes": snappedf(free_minutes_today(), 0.1)})
		save_profile()


# --- Server data (Sync autoload) -------------------------------------------------------

## GET /api/config: BKT numbers and flags the teacher controls.
func apply_server_config(cfg: Dictionary) -> void:
	model.params = SyncProtocol.params_from_config(cfg)
	if cfg.has("post_test_open"):
		settings.post_test_open = bool(cfg.post_test_open)
	set_server_time(str(cfg.get("server_time", "")))
	save_profile()


## GET /api/access/student/status: save the schedule for offline use.
func apply_access(body: Dictionary) -> void:
	if typeof(body.get("schedule")) == TYPE_DICTIONARY:
		access.schedule = body.schedule
	if body.has("post_test_open"):   # the teacher opens it per class (it comes after /api/config, so it wins)
		settings.post_test_open = bool(body.post_test_open)
	set_server_time(str(body.get("server_time", "")))
	save_profile()


func set_server_time(server_time: String) -> void:
	if server_time != "":
		access.server_offset = SyncProtocol.clock_offset(server_time, Time.get_unix_time_from_system())


## Logs a device clock that jumped backwards, for the admin.
func _check_clock() -> void:
	var now := int(Time.get_unix_time_from_system())
	var last := int(access.get("last_seen", 0))
	if last > 0 and now < last - 300:
		store.queue_event("flag", {"type": "clock_jump", "from": last, "to": now})
	access.last_seen = maxi(now, last)


## Shop. Returns Wardrobe.buy's result: bought, owned, poor or unknown.
func buy_item(id: String) -> String:
	var result := wardrobe.buy(id, wallet)
	if result == "bought":
		store.queue_event("purchase", {"item": id, "price": Wardrobe.ITEMS[id].price,
				"coins_left": wallet.coins})
		_outfit_saved()
		wallet_changed.emit()
	return result


func wear_item(id: String) -> void:
	if wardrobe.wear(id):
		_outfit_saved()


func take_off(slot: String) -> void:
	wardrobe.take_off(slot)
	_outfit_saved()


func _outfit_saved() -> void:
	store.queue_event("outfit", {"equipped": wardrobe.equipped.duplicate()})
	save_profile()
	outfit_changed.emit()


func open_chest(world: int) -> int:
	if not path.open_chest(world):
		return 0
	wallet.coins += PathProgress.CHEST_COINS
	store.queue_event("chest", {"level": world, "coins": PathProgress.CHEST_COINS})
	save_profile()
	wallet_changed.emit()
	return PathProgress.CHEST_COINS


## A random buddy line for a state, from the built-in lines, in the student's
## talk language (English where a line isn't translated yet).
func line(state: String) -> String:
	var options: Array = _lines_by_lang.get(talk_language(), {}).get(state, [])
	if options.is_empty():
		options = lines.get(state, [])
	if options.is_empty():
		return ""
	return _named(str(options[randi_range(0, options.size() - 1)]))


## What the buddy says on a menu (content/talk.json), in the student's talk language,
## with %s / %d filled from `args`.
func talk(key: String, args: Array = []) -> String:
	var table: Dictionary = _talk.get(talk_language(), {})
	var text := str(table.get(key, _talk.get("en", {}).get(key, key)))
	text = _named(text)
	return text % args if not args.is_empty() else text


func _named(text: String) -> String:
	return text.replace("{buddy}", buddy_name())


func named(text: String) -> String:
	return _named(text)


# --- The way-home story (storybook pages) ----------------------------------------------------

## Stories waiting to be told, in order: the opening (the first time the map opens after the
## pre-test is finished), a guardian for each world cleared (its finish line if the child played
## there, its skip line if the pre-test placed them past it), and the homecoming after Mount Mayapay.
## Before the pre-test is finished there is no story at all, like the lessons on the map.
func pending_stories() -> Array:
	var out := []
	if story_data.is_empty() or needs_pretest():
		return out
	var seen: Array = story.seen
	if not seen.has("opening"):
		out.append("opening")
	for g in story_data.get("guardians", []):
		var w := int(g.world)
		if world_cleared(w) and not seen.has("guardian_%d" % w):
			out.append("guardian_%d_%s" % [w, "finish" if path.world(w).done > 0 else "skip"])
	if world_cleared(SkillCatalog.MAX_LEVEL) and not seen.has("homecoming"):
		out.append("homecoming")
	return out


## The pages of the stories in `ids` ("opening", "guardian_2_skip", "homecoming"...).
func story_pages(ids: Array) -> Array:
	var out := []
	for id in ids:
		var parts := str(id).split("_")
		if parts[0] == "guardian" and parts.size() == 3:
			for g in story_data.get("guardians", []):
				if int(g.world) == int(parts[1]):
					out.append_array(g.get(parts[2], []))
		else:
			out.append_array(story_data.get(str(id), []))
	return out



## Opens the storybook for `ids`; it comes back to the path when they're told (or skipped).
func play_stories(ids: Array) -> void:
	story_queue = ids
	get_tree().change_scene_to_file("res://scenes/story/story_book.tscn")


## The queued stories are told: mark them seen and give each guardian's charm.
func stories_done() -> void:
	for id in story_queue:
		var parts := str(id).split("_")
		var key := str(id) if parts[0] != "guardian" else "guardian_" + parts[1]
		if not story.seen.has(key):
			story.seen.append(key)
		if parts[0] == "guardian" and not story.charms.has(int(parts[1])):
			story.charms.append(int(parts[1]))
	story_queue = []
	save_profile()
	outfit_changed.emit()   # the buddy puts on the new charm


## The charms the buddy wears: the guardians' pictures for the worlds cleared, in order.
func charm_pictures() -> Array:
	var out := []
	for g in story_data.get("guardians", []):
		if story.charms.has(int(g.world)):
			out.append(str(g.charm))
	return out


## A menu line in a chosen language for a chosen buddy (the buddy chooser's previews).
func talk_as(key: String, lang: String, who: String) -> String:
	var table: Dictionary = _talk.get(lang, {})
	var text := str(table.get(key, _talk.get("en", {}).get(key, key)))
	return text.replace("{buddy}", str(BUDDIES.get(who, BUDDIES.roco).name))


# --- The buddy and talk language -------------------------------------------------

## "roco" or "rina" (Roco until the student picks).
func buddy_id() -> String:
	return str(buddy.who) if BUDDIES.has(str(buddy.who)) else "roco"


func buddy_name() -> String:
	return str(BUDDIES[buddy_id()].name)


func buddy_chosen() -> bool:
	return BUDDIES.has(str(buddy.who))


## "en", "fil" or "bis": what the buddy speaks and the menus say.
func talk_language() -> String:
	return str(buddy.lang) if TALK_LANGS.has(str(buddy.lang)) else "en"


func set_buddy(who: String, lang: String) -> void:
	buddy = {"who": who if BUDDIES.has(who) else "roco", "lang": lang if TALK_LANGS.has(lang) else "en"}
	_follow_language()
	use_buddy_voice()
	save_profile()
	buddy_changed.emit()


## The voice follows the buddy: Roco's or Rina's recordings. `who` borrows another buddy's
## voice for a moment (the buddy chooser's previews); empty = the student's own.
func use_buddy_voice(who: String = "") -> void:
	if not is_inside_tree():
		return   # a unit test's own GameState
	var id := who if BUDDIES.has(who) else buddy_id()
	var speech := get_node_or_null("/root/Speech")
	if speech:
		speech.buddy = id   # whose recorded clips play


# --- Debug hooks (desktop testing only) ---------------------------------------
# Usage: Godot.exe --path reading-racoon -- --profile=demo --fresh
#        --scene=res://scenes/lesson/lesson.tscn --shot=user://shot.png --shot-delay=1.5

func _parse_args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.trim_prefix("--").split("=", true, 1)
		out[parts[0]] = parts[1] if parts.size() > 1 else ""
	return out


func _debug_hooks() -> void:
	if not OS.is_debug_build():
		return
	if _args.has("demo"):
		_seed_demo()
	# --schedule  uses the default school schedule; --now=<weekday 0-6>:<HH>:<MM> fakes the clock.
	if _args.has("schedule"):
		access.schedule = AccessPolicy.DEFAULTS.duplicate()
	if _args.has("now"):
		var p: PackedStringArray = str(_args.now).split(":")
		_debug_now = {"year": 2026, "month": 10, "day": 21, "weekday": int(p[0]),
				"hour": int(p[1]), "minute": int(p[2]), "second": 0}
	if _args.has("scene"):
		get_tree().change_scene_to_file.call_deferred(_args.scene)
	if _args.has("shot"):
		await get_tree().create_timer(float(_args.get("shot-delay", "1.5"))).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png(_args.shot)
		print("Saved screenshot to ", ProjectSettings.globalize_path(_args.shot))
		get_tree().quit()


func _seed_demo() -> void:
	path.world(1).done = 2
	wallet = {"xp": 120, "coins": 25}
	for i in 3:
		model.record(SkillCatalog.PA, 1, true, 3)
	last_summary = {"level": 1, "correct": 7, "total": 8, "accuracy": 0.875, "stars": 2,
			"xp": 70, "coins": 30, "level_up": true, "ended_early": false,
			"results": [{"correct": true}, {"correct": true}, {"correct": false},
				{"correct": true}, {"correct": true}, {"correct": true},
				{"correct": true}, {"correct": true}]}
