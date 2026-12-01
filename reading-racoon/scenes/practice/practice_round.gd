extends Control
## One Practice level (1-10) of a game style: its rounds with the lesson's task screens,
## just for fun. No hearts, no BKT. A right answer glows green, a wrong one shows the answer,
## and the next round comes by itself. Round dots in the header; stars at the end.
## The level's items come from content/<track>/practice.json (PracticePool.level_items).

const TASKS := {
	"tap_choice": preload("res://scenes/tasks/tap_choice_task.tscn"),
	"drag_letter": preload("res://scenes/tasks/drag_letter_task.tscn"),
	"order_tiles": preload("res://scenes/tasks/order_tiles_task.tscn"),
	"spin_words": preload("res://scenes/tasks/spin_words_task.tscn"),
}

var _game := {}
var _items: Array = []
var _i := -1
var _right := 0
var _started := 0
var _shown_passage := ""
var _holder: FitBox
var _prompt: Label
var _dots: HBoxContainer
var _results: Array = []
var _raccoon: Raccoon
var _bubble: SpeechBubble
var _task: Node
var _speak_button: ChunkyButton


func _ready() -> void:
	if not GameState.guard_free_play():
		return
	_started = Time.get_ticks_msec()
	_game = PracticePool.game(GameState.practice_game)
	var column := Kit.page(self)
	_dots = Kit.game_header(column, "%s %d" % [str(_game.get("name", "Practice")), GameState.practice_level],
			_back).dots
	# On a laptop Racoon stands in a column beside the prompt and the task, like in a lesson.
	var wide := Kit.landscape()
	var main: Control = column
	var side: Control = column
	if wide:
		var body := HBoxContainer.new()
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_theme_constant_override("separation", 24)
		column.add_child(body)
		side = VBoxContainer.new()
		side.custom_minimum_size = Vector2(280, 0)
		side.alignment = BoxContainer.ALIGNMENT_END
		side.add_theme_constant_override("separation", 30)
		body.add_child(side)
		main = VBoxContainer.new()
		main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		main.add_theme_constant_override("separation", 18)
		body.add_child(main)
	var prompt_card := Kit.card(16)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	prompt_card.add_child(row)
	var speak := ChunkyButton.new()
	speak.face_color = Palette.BLUE
	speak.icon_name = "speaker"
	speak.icon_px = 40
	speak.expand_icon = true
	speak.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speak.radius = 48
	speak.lift = 5
	speak.custom_minimum_size = Vector2(96, 96)
	speak.pressed.connect(_speak)
	row.add_child(speak)
	_speak_button = speak
	_prompt = Kit.label("", 30, Palette.INK, true)
	_prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prompt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_prompt)
	main.add_child(prompt_card)
	_holder = FitBox.new()   # a big task shrinks to fit instead of falling off
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(_holder)
	_raccoon = Raccoon.new()
	_raccoon.add_to_group(&"buddy")   # Feed the Buddy flies the food to him
	_bubble = SpeechBubble.new()
	_bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if wide:
		_bubble.tail = "down"
		_bubble.tail_x = 100.0
		side.add_child(_bubble)
		_raccoon.custom_minimum_size = Vector2(180, 180)
		_raccoon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		side.add_child(_raccoon)
	else:
		var talk := HBoxContainer.new()
		talk.add_theme_constant_override("separation", 12)
		_raccoon.custom_minimum_size = Vector2(120, 120)
		talk.add_child(_raccoon)
		_bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		talk.add_child(_bubble)
		column.add_child(talk)
	_items = PracticePool.level_items(GameState.practice_data, str(_game.get("id", "")),
			GameState.practice_level).duplicate(true)
	await get_tree().process_frame
	_next()


func _next() -> void:
	_i += 1
	if _task:
		_task.queue_free()
		_task = null
	if _i >= _items.size():
		_finish()
		return
	Kit.show_rounds(_dots, _items.size(), _results)
	_drop_hear_button()   # the last round's ear; the new one comes with the task (after a story, if any)
	var item: Dictionary = _items[_i]
	var pid := str(item.get("passage", ""))
	if pid != "" and pid != _shown_passage:
		_shown_passage = pid
		var page := StoryPage.new()
		page.setup(GameState.bank.passage(pid))
		page.done.connect(_start)
		_task = page
		_holder.add_child(page)
		var p := GameState.bank.passage(pid)
		_prompt.text = str(p.get("title", "Story"))   # the page reads itself aloud
		return
	_start()


func _start() -> void:
	if _task:
		_task.queue_free()
	var item: Dictionary = _items[_i]
	var style := str(_game.get("id", ""))
	if GameStyles.shows(style, item):
		_task = GameStyles.make(style, item)
	else:
		_task = TASKS.get(item.task_type, TASKS.tap_choice).instantiate()
	_holder.add_child(_task)
	_task.setup(item)
	# The ear beside the speaker replays just the word or sound to listen to.
	_drop_hear_button()
	var ear := ChoiceStyle.hear_button(item, _task)
	if ear:
		_speak_button.add_sibling(ear)
	_task.answered.connect(_on_answered)
	_prompt.text = item.prompt
	Speech.new_question()
	_speak()


func _drop_hear_button() -> void:
	var old := _speak_button.get_parent().get_node_or_null("HearButton")
	if old:
		old.free()   # now, not at frame end: the next round's ear takes the same name


func _speak() -> void:
	if _i < _items.size():
		var item: Dictionary = _items[_i]
		Speech.say(str(item.get("tts_text", item.get("prompt", ""))), str(item.get("language", "en")))


func _on_answered(answer: String, _ms: int) -> void:
	var item: Dictionary = _items[_i]
	var right := str(item.answer)
	var ok := answer == right
	_task.show_result(answer, right)
	_results.append("right" if ok else "almost")
	Kit.show_rounds(_dots, _items.size(), _results)
	if ok:
		_right += 1
		Sfx.play("correct")
		GameState.learn_words(Collection.words_from_item(item), "game")
		_say(GameState.line("correct"), "happy")
	else:
		Sfx.play("wrong")
		_say(GameState.talk("practice_almost"), "encourage")
	await get_tree().create_timer(1.6 if ok else 2.4).timeout
	if is_inside_tree():
		_next()


func _say(text: String, mood: String) -> void:
	_raccoon.set_mood(mood)
	_bubble.say(text)


func _finish() -> void:
	_prompt.text = "All done!"
	var seconds := (Time.get_ticks_msec() - _started) / 1000.0
	var result := GameState.finish_practice(str(_game.get("id", "")), _right, _items.size(), seconds,
			GameState.practice_level)
	Kit.reward(self, GameState.talk("reward_round", [_right, _items.size()]), result, _back)


func _back() -> void:
	Speech.stop()
	GameState.practice_return = true
	get_tree().change_scene_to_file("res://scenes/practice/practice.tscn")
