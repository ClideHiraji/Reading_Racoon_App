class_name PracticePool
extends RefCounted
## Practice games: just for fun, no hearts, no tests, no BKT changes.
## Every lesson game style is a Practice game with 10 levels of its own words, from
## content/<track>/practice.json. A game opens once its first lesson is reached on the path,
## and its levels open one after another (finishing a level opens the next).
## The teacher sees them as "practice" events.
## Debug by hand: PracticePool.level_items(GameState.practice_data, "river_hop", 1) lists a level.

const LEVELS := 10
const SKILLS := ["Sounds", "Letters", "Words", "Reading", "Stories"]


## One Practice game per style, in the order the path meets them:
## [{id, name, line, skill, icon, world, node}].
static func games() -> Array:
	var out := []
	var seen := {}
	for w in range(1, SkillCatalog.MAX_LEVEL + 1):
		for style in GameStyles.WORLD_LESSONS[w]:
			if seen.has(style):
				continue
			seen[style] = true
			var g: Dictionary = GameStyles.info(style).duplicate()
			g.merge({"id": style, "world": w, "node": GameStyles.WORLD_LESSONS[w].find(style)})
			out.append(g)
	return out


static func game(id: String) -> Dictionary:
	for g in games():
		if g.id == id:
			return g
	return {}


## The track's Practice file: {games: {style: [10 levels of items]}, passages: {...}}.
static func load_data(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("PracticePool: missing %s" % path)
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if typeof(data) == TYPE_DICTIONARY else {}


## The items of one level (1-10), [] when there is none.
static func level_items(data: Dictionary, id: String, level: int) -> Array:
	var levels: Array = data.get("games", {}).get(id, [])
	return levels[level - 1] if level >= 1 and level <= levels.size() else []


## Open once the child has reached the game's first lesson on the path (its world is open and
## that lesson is done, or is the next one), and the game has content.
## `reached(world, node)` answers for the child's path.
static func unlocked(id: String, data: Dictionary, reached: Callable) -> bool:
	var g := game(id)
	return not g.is_empty() and not level_items(data, id, 1).is_empty() and bool(reached.call(g.world, g.node))


## What a locked game card says: where on the path it opens.
static func lock_text(id: String) -> String:
	var g := game(id)
	if g.is_empty():
		return "Coming soon"
	return "%s %d" % [SkillCatalog.world(g.world).name, int(g.node) + 1]


## A level is open when it's the first or the one before it is finished (has stars).
static func level_open(stars: Array, level: int) -> bool:
	return level == 1 or (level - 2 < stars.size() and int(stars[level - 2]) > 0)


## Stars for a finished level: all right = 3, one wrong = 2, else 1.
static func stars_for(correct: int, total: int) -> int:
	if total > 0 and correct >= total:
		return 3
	return 2 if correct >= total - 1 else 1


## The Reading Garden's stage (0-4) from how many Practice levels are finished.
static func garden_stage(finished: int) -> int:
	for stage in [4, 3, 2, 1]:
		if finished >= [0, 2, 5, 10, 20][stage]:
			return stage
	return 0


## Words with a picture, one per word: [{word, picture, lang}] (Memory Match).
static func picture_words(bank: QuestionBank, max_level: int) -> Array:
	var seen := {}
	var out := []
	for it in bank.items.filter(func(i): return int(i.level) <= max_level):
		for w in Collection.words_from_item(it):
			var key := Collection.clean_word(w.word)
			if not seen.has(key) and Icons.exists(w.picture):
				seen[key] = true
				out.append({"word": key, "picture": w.picture, "lang": w.lang})
	return out


## `n` random items, no repeats.
static func pick(list: Array, n: int, rng: RandomNumberGenerator) -> Array:
	var pool := list.duplicate()
	var out := []
	while out.size() < n and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


## Coins for a finished game: one per right answer, 2 to 5.
static func coins_for(correct: int) -> int:
	return clampi(correct, 2, 5)
