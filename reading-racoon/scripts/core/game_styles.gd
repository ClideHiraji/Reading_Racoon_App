class_name GameStyles
extends RefCounted
## Game styles: how a question looks. Each lesson features one style, and each style is also
## a Practice game with 10 levels. A style only changes the look: the item's skill, answer and
## scoring stay the same, so BKT reads every look the same way.
## Debug by hand: GameStyles.accepts("feed_buddy", item) says if a lesson can show that item as Feed the Buddy.

## Styles drawn by their own script in scenes/tasks/styles/.
const DIR := "res://scenes/tasks/styles/%s_task.gd"
## Styles that reuse a lesson task scene.
const TASK_SCENES := {
	"word_catch": "res://scenes/tasks/word_catch_task.tscn",
	"spin_words": "res://scenes/tasks/spin_words_task.tscn",
	"syllable_train": "res://scenes/tasks/order_tiles_task.tscn",
	"jumble": "res://scenes/tasks/order_tiles_task.tscn",
	"sentence_builder": "res://scenes/tasks/order_tiles_task.tscn",
	"story_shuffle": "res://scenes/tasks/order_tiles_task.tscn",
}

## name, Racoon's one-line how-to, Practice skill tag, picture.
const STYLES := {
	"feed_buddy": {"name": "Feed the Buddy", "line": "Racoon is hungry: feed him the right food",
			"skill": "Sounds", "icon": "apple"},
	"sound_baskets": {"name": "Sound Baskets", "line": "Drop the right picture in the basket",
			"skill": "Sounds", "icon": "basket"},
	"rhyme_pop": {"name": "Rhyme Pop", "line": "Pop the balloon that rhymes", "skill": "Sounds", "icon": "bee"},
	"sound_boxes": {"name": "Sound Boxes", "line": "One stone for each syllable you hear",
			"skill": "Sounds", "icon": "box"},
	"fishing": {"name": "Fishing", "line": "Catch the fish with the right word", "skill": "Sounds",
			"icon": "fish"},
	"river_hop": {"name": "River Hop", "line": "Hop across the river on the right rocks", "skill": "Sounds",
			"icon": "waves"},
	"magic_wand": {"name": "Magic Wand Swap", "line": "Change one letter to make a new word",
			"skill": "Letters", "icon": "sparkles"},
	"spin_words": {"name": "Spin the Words", "line": "Spin to make new words", "skill": "Letters",
			"icon": "repeat"},
	"word_catch": {"name": "Word Catch", "line": "Catch the word you hear", "skill": "Words", "icon": "hand"},
	"syllable_train": {"name": "Syllable Train", "line": "Hook the syllables to make a word",
			"skill": "Letters", "icon": "bus"},
	"jumble": {"name": "Letter Jumble", "line": "Put the letters in order to spell the word",
			"skill": "Words", "icon": "pencil"},
	"combo_lock": {"name": "Combination Lock", "line": "Find the right combination to make the word",
			"skill": "Letters", "icon": "lock"},
	"sentence_builder": {"name": "Sentence Builder", "line": "Put the words in order", "skill": "Reading",
			"icon": "pencil"},
	"what_next": {"name": "What Happens Next?", "line": "Pick what happens next in the story",
			"skill": "Stories", "icon": "bulb"},
	"read_make": {"name": "Read It, Make It Happen", "line": "Read it, then make it happen",
			"skill": "Stories", "icon": "house"},
	"story_detective": {"name": "Story Detective", "line": "Read the clues and solve the case",
			"skill": "Stories", "icon": "magnifier"},
	"story_shuffle": {"name": "Story Shuffle", "line": "Put the story in order", "skill": "Stories",
			"icon": "stories"},
	"word_search": {"name": "Word Search", "line": "Find the hidden word", "skill": "Words", "icon": "book"},
	"crossword": {"name": "Picture Crossword", "line": "Fill in the words from the pictures",
			"skill": "Words", "icon": "wordbook"},
	"word_match": {"name": "Word Match", "line": "Draw a line from each word to its picture",
			"skill": "Reading", "icon": "notebook"},
}

## The featured style of each world's 5 lessons (world 1 = Agusan River ... 5 = Mount Mayapay).
## Inside a world the lessons go by skill, easiest first: phonological awareness, phonics, vocabulary,
## fluency, comprehension. The world's story lesson stays last (River Hop, Syllable Train).
const WORLD_LESSONS := {
	1: ["feed_buddy", "rhyme_pop", "sound_baskets", "fishing", "river_hop"],
	2: ["sound_boxes", "magic_wand", "spin_words", "jumble", "syllable_train"],
	3: ["combo_lock", "word_match", "word_catch", "sentence_builder", "what_next"],
	4: ["word_search", "crossword", "read_make", "story_detective", "story_shuffle"],
	5: ["read_make", "sentence_builder", "what_next", "story_detective", "story_shuffle"],
}

## Feed the Buddy feeds Racoon, so every choice must be food (tools/content-gen FOOD is the same list).
const FOOD := ["apple", "banana", "coconut", "corn", "grapes", "mango", "pear", "pumpkin", "tomato", "watermelon"]
## Food that grows on trees falls from them in Feed the Buddy; the rest comes up from the ground.
const TREE_FOOD := ["apple", "banana", "coconut", "mango", "pear", "grapes"]

## Lessons that ask only the questions written for their game (the item's "variant" is the game), so every
## question in the lesson, the rescue too, is worded for that game. The content generator makes them.
## What Next and Story Detective each read their own folk tales (tools/content-gen/folk_stories.py).
const OWN_QUESTIONS := ["feed_buddy", "sound_baskets", "fishing", "river_hop", "what_next", "story_detective"]

## Styles that play on a walking scene with Racoon inside the task (see SceneStage). World 2 walks the mango
## grove's soil path.
const SCENES := {"feed_buddy": "meadow", "sound_baskets": "meadow", "rhyme_pop": "meadow",
		"fishing": "riverbank", "river_hop": "riverbank",
		"sound_boxes": "grove", "magic_wand": "grove", "spin_words": "grove", "jumble": "grove",
		"syllable_train": "grove"}


static func info(style: String) -> Dictionary:
	return STYLES.get(style, {})


static func for_lesson(world: int, node: int) -> String:
	var list: Array = WORLD_LESSONS.get(world, [])
	return "" if list.is_empty() else str(list[node % list.size()])


## Where a style first shows up on the path: {world, node}, the first lesson that features it.
static func first_lesson(style: String) -> Dictionary:
	for w in range(1, SkillCatalog.MAX_LEVEL + 1):
		var i: int = WORLD_LESSONS[w].find(style)
		if i >= 0:
			return {"world": w, "node": i}
	return {}


## True when `style` can show `item` (a lesson then prefers it).
static func accepts(style: String, item: Dictionary) -> bool:
	var t := str(item.get("task_type", ""))
	var variant := str(item.get("variant", ""))
	var choices: Array = item.get("choices", [])
	var n := choices.size()
	var story := item.has("passage")
	var pictures := n > 0 and choices.all(func(c): return Icons.has_picture(str(c.get("picture", ""))))
	var labels := n > 0 and choices.all(func(c): return str(c.get("label", "")) != "")
	var plain := t == "tap_choice" and not story and n >= 2 and n <= 4 and not item.has("count") \
			and not choices.any(func(c): return c.has("spot") or c.has("repeat"))
	match style:
		"feed_buddy":   # only food: Racoon eats it (food to pick, or one food and the letter it starts with)
			return plain and ((pictures and choices.all(func(c): return FOOD.has(str(c.get("picture", ""))))) \
					or (labels and FOOD.has(str(item.get("picture", "")))))
		"river_hop":   # a picture on each rock
			return plain and pictures
		"sound_baskets":   # the basket wears a first sound
			return plain and pictures and str(item.get("audio", {}).get("kind", "")) == "sound"
		"rhyme_pop":   # the picture to rhyme with stands on the grass
			return plain and (pictures or labels) and item.has("picture") and str(item.get("competency", "")) == "RL1PA-I-3"
		"fishing":
			return plain and (pictures or labels)
		"word_catch":
			return plain and labels
		"sound_boxes":
			return item.has("count")
		"magic_wand":
			return t == "drag_letter"
		"spin_words", "combo_lock", "word_search", "crossword", "word_match":
			return t == style
		"syllable_train":
			return t == "order_tiles" and variant == "syllables"
		"jumble":   # spell the pictured word from its jumbled letters
			return t == "order_tiles" and variant == "letters"
		"sentence_builder":
			return t == "order_tiles" and variant == "sentence"
		"story_shuffle":
			return t == "order_tiles" and variant == "sequence"
		"what_next", "story_detective":
			return t == "tap_choice" and n >= 2 and (story or item.has("clues")) \
					and str(item.get("sub_skill", "")) == SkillCatalog.LIT_COMP
		"read_make":
			return t == "tap_choice" and n >= 2 and choices.all(func(c): return c.has("spot"))
	return false


## True when the style draws the question itself.
static func shows(style: String, item: Dictionary) -> bool:
	return accepts(style, item)


## True when a lesson in `style` takes `item`: the style can show it and, for OWN_QUESTIONS, it was written
## for that game.
static func lesson_takes(style: String, item: Dictionary) -> bool:
	return accepts(style, item) and (not OWN_QUESTIONS.has(style) or str(item.get("variant", "")) == style)


## The walking scene a style plays on ("meadow", "riverbank"), or "" for the world's usual landscape.
static func scene_of(style: String) -> String:
	return str(SCENES.get(style, ""))


## A new task node for `item` in `style`. Same calls as the lesson task scenes:
## setup(item), signal answered(answer, ms), try_again(chosen), show_result(chosen, answer).
static func make(style: String, item: Dictionary) -> Control:
	var task: Control
	if TASK_SCENES.has(style):
		task = (load(TASK_SCENES[style]) as PackedScene).instantiate()
	else:
		task = (load(DIR % style) as GDScript).new()
	if style == "syllable_train":
		task.set("look", "train")
	return task
