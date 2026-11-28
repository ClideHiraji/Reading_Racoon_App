extends ChoiceStyle
## Story Detective: a case file with clue cards. Tap the magnifier to turn over the next clue
## (each clue is one sentence to read), then point at who or what did it.
## Without clues the question's answers become the suspects' file cards.
## Content: a story question (literal comprehension) with optional "clues": ["...", "..."].

var _clues: Array = []
var _shown := 0
var _list: VBoxContainer
var _more: ChunkyButton


func build(item: Dictionary) -> void:
	_clues = item.get("clues", [])
	if not _clues.is_empty():
		var file := PanelContainer.new()
		file.add_theme_stylebox_override("panel", Kit.box(Palette.pale(Palette.NIPA, 0.75), 24, 6,
				Vector4(20, 16, 20, 16)))
		file.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		file.custom_minimum_size = Vector2(620, 0)
		add_child(file)
		_list = VBoxContainer.new()
		_list.add_theme_constant_override("separation", 10)
		file.add_child(_list)
		_more = ChunkyButton.new()
		_more.icon_name = "stories"
		_more.text = "NEXT CLUE"
		_more.face_color = Palette.BLUE
		_more.radius = 22
		_more.custom_minimum_size = Vector2(0, 90)
		_more.pressed.connect(_next_clue)
		_list.add_child(_more)
		_next_clue()
	var choices: Array = item.choices
	var pictures := choices.all(func(c): return Icons.exists(str(c.get("picture", ""))))
	var grid := GridContainer.new()
	grid.columns = mini(choices.size(), 3) if pictures else 1
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(grid)
	for c in choices:
		var b := card(c, Vector2(190, 190) if pictures else Vector2(620, 96), false, 40 if pictures else 32)
		b.pressed.connect(pick.bind(str(c.id)))
		grid.add_child(b)
		_cards[str(c.id)] = b


## Turns over the next clue card and reads it.
func _next_clue() -> void:
	if _shown >= _clues.size():
		return
	var text := str(_clues[_shown])
	var l := Kit.word_label(text, 34)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(560, 0)
	_list.add_child(l)
	_list.move_child(l, _shown)
	_shown += 1
	_more.visible = _shown < _clues.size()
	Kit.pop(l, 1.05)
	var speech := get_node_or_null("/root/Speech")
	if speech:
		speech.say(text, lang())
