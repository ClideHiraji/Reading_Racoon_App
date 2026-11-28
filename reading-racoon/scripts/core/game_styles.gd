class_name GameStyles
extends RefCounted
## Game styles: how a question looks. Each lesson features one style, and each style is also
## a Practice game with 10 levels. A style only changes the look: the item's skill, answer and
## scoring stay the same, so BKT reads every look the same way.
## Debug by hand: GameStyles.accepts("bingo", item) says if a lesson can show that item as Bingo.

## Styles drawn by their own script in scenes/tasks/styles/.
const DIR := "res://scenes/tasks/styles/%s_task.gd"
## Styles that reuse a lesson task scene.
const SCENES := {
	"rhyme_pop": "res://scenes/tasks/rhyme_pop_task.tscn",
	"word_catch": "res://scenes/tasks/word_catch_task.tscn",
	"spin_words": "res://scenes/tasks/spin_words_task.tscn",
	"syllable_train": "res://scenes/tasks/order_tiles_task.tscn",
	"sentence_builder": "res://scenes/tasks/order_tiles_task.tscn",
	"story_shuffle": "res://scenes/tasks/order_tiles_task.tscn",
}

## name, Racoon's one-line how-to, Practice skill tag, picture.
const STYLES := {
	"feed_buddy": {"name": "Feed the Buddy", "line": "Give your buddy the right picture to eat",
			"skill": "Sounds", "icon": "apple"},
	"sound_baskets": {"name": "Sound Baskets", "line": "Drop the right picture in the basket",
			"skill": "Sounds", "icon": "basket"},
	"rhyme_pop": {"name": "Rhyme Pop", "line": "Pop the balloon that rhymes", "skill": "Sounds", "icon": "bee"},
	"sound_boxes": {"name": "Sound Boxes", "line": "One stone for each part you hear",
			"skill": "Sounds", "icon": "box"},
	"fishing": {"name": "Fishing", "line": "Catch the fish with the right word", "skill": "Sounds",
			"icon": "fish"},
	"hidden_hunt": {"name": "Hidden Picture Hunt", "line": "Find the picture hiding in the grove",
			"skill": "Words", "icon": "tree"},
	"magic_wand": {"name": "Magic Wand Swap", "line": "Change one letter to make a new word",
			"skill": "Letters", "icon": "sparkles"},
	"spin_words": {"name": "Spin the Words", "line": "Spin to make new words", "skill": "Letters",
			"icon": "repeat"},
	"word_catch": {"name": "Word Catch", "line": "Catch the word you hear", "skill": "Words", "icon": "hand"},
	"syllable_train": {"name": "Syllable Train", "line": "Hook the parts to make a word",
			"skill": "Letters", "icon": "bus"},
	"piko": {"name": "Piko", "line": "Hop on the part you hear", "skill": "Letters", "icon": "piko"},
	"combo_lock": {"name": "Combination Lock", "line": "Turn the rings to open the lock",
			"skill": "Letters", "icon": "lock"},
	"bingo": {"name": "Bingo", "line": "Mark the word and make a line", "skill": "Words", "icon": "star"},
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
	"echo_reading": {"name": "Echo Reading", "line": "Read it out loud, then hear yourself",
			"skill": "Reading", "icon": "speaker"},
}

## The featured style of each world's 5 lessons (world 1 = Agusan River ... 5 = Mount Mayapay).
const WORLD_LESSONS := {
	1: ["feed_buddy", "sound_baskets", "rhyme_pop", "sound_boxes", "fishing"],
	2: ["hidden_hunt", "magic_wand", "spin_words", "word_catch", "syllable_train"],
	3: ["piko", "combo_lock", "bingo", "sentence_builder", "what_next"],
	4: ["read_make", "story_detective", "story_shuffle", "word_search", "crossword"],
	5: ["echo_reading", "what_next", "story_detective", "sentence_builder", "story_shuffle"],
}

## Styles that change the story page, not the question.
const PAGE_STYLES := ["echo_reading"]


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
		"feed_buddy":
			return plain and pictures
		"hidden_hunt":   # "find the word you hear": vocabulary only, never a rhyme
			return plain and pictures and str(item.get("sub_skill", "")) == SkillCatalog.VOCAB
		"sound_baskets":   # the basket wears a first sound
			return plain and pictures and str(item.get("audio", {}).get("kind", "")) == "sound"
		"rhyme_pop", "fishing":
			return plain and (pictures or labels)
		"word_catch":
			return plain and labels
		"bingo":
			return plain and labels and choices.all(func(c): return str(c.label).length() <= 10)
		"piko":   # syllables and letters, not sight words
			return t == "tap_choice" and not story and labels and n >= 2 and n <= 6 \
					and str(item.get("sub_skill", "")) == SkillCatalog.PHONICS \
					and choices.all(func(c): return str(c.label).length() <= 4 and not c.has("picture"))
		"sound_boxes":
			return item.has("count")
		"magic_wand":
			return t == "drag_letter"
		"spin_words", "combo_lock", "word_search", "crossword":
			return t == style
		"syllable_train":
			return t == "order_tiles" and variant == "syllables"
		"sentence_builder":
			return t == "order_tiles" and variant == "sentence"
		"story_shuffle":
			return t == "order_tiles" and variant == "sequence"
		"what_next", "story_detective":
			return t == "tap_choice" and n >= 2 and (story or item.has("clues")) \
					and str(item.get("sub_skill", "")) == SkillCatalog.LIT_COMP
		"read_make":
			return t == "tap_choice" and n >= 2 and choices.all(func(c): return c.has("spot"))
		"echo_reading":
			return story or t == "echo"
	return false


## True when the style draws the question itself (page styles only change the story page).
static func shows(style: String, item: Dictionary) -> bool:
	if style == "echo_reading":
		return str(item.get("task_type", "")) == "echo"
	return accepts(style, item)


## A new task node for `item` in `style`. Same calls as the lesson task scenes:
## setup(item), signal answered(answer, ms), try_again(chosen), show_result(chosen, answer).
static func make(style: String, item: Dictionary) -> Control:
	var task: Control
	if SCENES.has(style):
		task = (load(SCENES[style]) as PackedScene).instantiate()
	else:
		task = (load((DIR % ("echo" if style == "echo_reading" else style))) as GDScript).new()
	if style == "syllable_train":
		task.set("look", "train")
	return task
