class_name QuestionBank
extends RefCounted
## Task items and stories from content/<track>/levels_<n>.json, one file per map level.
## Each item has sub_skill, level, competency, language, task_type and answer.
## Story questions point to a passage by id.
## Two language tracks: "bridge" (Bisaya, Filipino, then English) and "english".

const TRACKS := ["bridge", "english"]
const LEVEL_FILE := "res://content/%s/levels_%d.json"

var items: Array = []
var passages := {}
var track := "bridge"


## The lesson files of a track, levels 1-5.
static func files(p_track: String) -> Array:
	return range(1, SkillCatalog.MAX_LEVEL + 1).map(func(l): return LEVEL_FILE % [p_track, l])


## Loads one file, or every lesson file of the bank's track.
func load_file(path: String = "") -> bool:
	items.clear()
	passages.clear()
	var ok := true
	for p in ([path] if path != "" else files(track)):
		ok = _load_one(p) and ok
	return ok


func _load_one(path: String) -> bool:
	if not FileAccess.file_exists(path):
		push_error("QuestionBank: missing %s" % path)
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or not data.has("items"):
		push_error("QuestionBank: %s has no items array" % path)
		return false
	_add_items(data.items)
	for id in data.get("passages", {}):
		passages[id] = data.passages[id]
		passages[id].id = id
	return true


func load_items(list: Array) -> void:
	items.clear()
	_add_items(list)


func _add_items(list: Array) -> void:
	for it in list:
		it.level = int(it.level)
		it.recovery = bool(it.get("recovery", false))
		items.append(it)


func passage(id: String) -> Dictionary:
	return passages.get(id, {})


## An item by id ({} if unknown).
func item(id: String) -> Dictionary:
	for it in items:
		if it.id == id:
			return it
	return {}


## Highest map level with any content (higher worlds show "coming soon").
func max_level() -> int:
	var top := 0
	for it in items:
		top = maxi(top, it.level)
	return top


## Picks an item for (skill, level). Prefers items not in `avoid` (used this lesson)
## and never repeats `last_id` if there is another choice.
## With `prefer_passage`, that story's questions come first, so the child
## answers them together instead of re-reading.
## Rescue picks use normal items when there are no rescue items.
## `prefer` (a lesson's game style) picks among the items it likes when there are any.
func pick(skill: String, level: int, recovery: bool, avoid: Array = [], last_id: String = "",
		rng: RandomNumberGenerator = null, prefer_passage: String = "",
		prefer: Callable = Callable(), only_preferred := false, difficulty := 0) -> Dictionary:
	var pool := _matching(skill, level, recovery)
	if pool.is_empty() and recovery:
		pool = _matching(skill, level, false)
	if only_preferred and prefer.is_valid():   # nothing else, even when it means repeating one
		pool = pool.filter(prefer)
	if pool.is_empty():
		return {}
	# An easy or hard version of a question already asked counts as asked ("base" = the question's id).
	var fresh := pool.filter(func(it): return not avoid.has(it.id) and not avoid.has(str(it.get("base", it.id))))
	if fresh.is_empty():
		fresh = pool.filter(func(it): return it.id != last_id)
	if fresh.is_empty():
		fresh = pool
	if prefer_passage != "":
		var same := fresh.filter(func(it): return it.get("passage", "") == prefer_passage)
		if not same.is_empty():
			fresh = same
	if prefer.is_valid():
		var liked := fresh.filter(prefer)
		if not liked.is_empty():
			fresh = liked
	if difficulty > 0:   # easy 1, medium 2, hard 3: the closest the pool has (an item without one counts as 2)
		var gap := func(it): return absi(int(it.get("difficulty", 2)) - difficulty)
		var best: int = fresh.map(gap).min()
		fresh = fresh.filter(func(it): return gap.call(it) == best)
	var i := rng.randi_range(0, fresh.size() - 1) if rng else randi_range(0, fresh.size() - 1)
	return fresh[i]


## Number of choices for the guess rate (0 = not a choice item; ordering tasks keep the table rate).
static func num_choices(entry: Dictionary) -> int:
	return entry.get("choices", []).size()


## The key for a tile in an ordering task: its id, or its text.
static func tile_key(tile) -> String:
	return str(tile.id) if tile is Dictionary else str(tile)


func _matching(skill: String, level: int, recovery: bool) -> Array:
	return items.filter(func(it): return it.sub_skill == skill and it.level == level \
			and it.recovery == recovery)
