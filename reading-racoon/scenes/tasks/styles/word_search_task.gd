extends ChoiceStyle
## Word Search: a grid of letters with one word hiding across (left to right) or down.
## Tap its letters one after another; once the word's length is tapped in a straight line,
## that answers. A tap that breaks the line starts a new try from that letter.
## Content: task_type "word_search" with "grid" (rows of letters), "answer" (the word),
## "at": [row, col, down] (where it hides), optional "picture".

const CELL := 78.0

var _grid: Array = []
var _buttons := {}           # Vector2i(row, col) -> Button
var _picked: Array[Vector2i] = []
var _word: Label


func build(item: Dictionary) -> void:
	_grid = item.grid
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 18)
	head.set_meta("target", true)
	add_child(head)
	if Icons.has_picture(str(item.get("picture", ""))):
		head.add_child(Icons.picture_rect(str(item.picture), 110))
	head.add_child(speaker_card(str(item.answer), lang(), 52))
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Kit.box(Palette.CARD, 24, 6, Vector4(14, 14, 14, 14)))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(frame)
	var g := GridContainer.new()
	g.columns = str(_grid[0]).length()
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 4)
	frame.add_child(g)
	for r in _grid.size():
		var row := str(_grid[r])
		for c in row.length():
			var b := Button.new()
			b.text = row[c]
			b.focus_mode = Control.FOCUS_NONE
			b.custom_minimum_size = Vector2(CELL, CELL)
			b.add_theme_font_override("font", ANDIKA)
			b.add_theme_font_size_override("font_size", 44)
			_style(b, Palette.CARD)
			b.pressed.connect(_tap.bind(Vector2i(r, c)))
			g.add_child(b)
			_buttons[Vector2i(r, c)] = b
	var at: Array = item.get("at", [0, 0, 0])
	_cards[str(item.answer)] = _buttons.get(Vector2i(int(at[0]), int(at[1])), frame)
	_word = Kit.word_label("", 48)
	add_child(_word)


func _style(b: Button, col: Color) -> void:
	for s in ["normal", "hover", "pressed", "disabled"]:
		var sb := Kit.box(col, 14)
		b.add_theme_stylebox_override(s, sb)
	b.add_theme_color_override("font_color", Palette.text_on(col))
	b.add_theme_color_override("font_disabled_color", Palette.text_on(col))


func _tap(cell: Vector2i) -> void:
	if _locked or cell in _picked:
		return
	if not _picked.is_empty() and not _in_line(cell):
		for p in _picked:
			_style(_buttons[p], Palette.CARD)
		_picked.clear()
	_picked.append(cell)
	_style(_buttons[cell], Palette.MANGO)
	pop("scratch")
	var text := "".join(_picked.map(func(p): return str(_grid[p.x])[p.y]))
	_word.text = text
	if _picked.size() >= str(_item.answer).length():
		_locked = true
		answered.emit(text, Time.get_ticks_msec() - _started)


## The next letter goes on along the line: right of the last one, or under it.
func _in_line(cell: Vector2i) -> bool:
	var last: Vector2i = _picked[-1]
	var step := cell - last
	if _picked.size() == 1:
		return step == Vector2i(0, 1) or step == Vector2i(1, 0)
	return step == _picked[1] - _picked[0]


func try_again(_chosen: String) -> void:
	for p in _picked:
		_style(_buttons[p], Palette.CARD)
	_picked.clear()
	_word.text = ""
	_started = Time.get_ticks_msec()
	_locked = false


## The hidden word lights up green (orange letters show where the child looked).
func show_result(chosen: String, answer: String) -> void:
	_locked = true
	for p in _picked:
		_style(_buttons[p], Palette.ALMOST)
	var at: Array = _item.get("at", [0, 0, 0])
	var down := int(at[2]) == 1
	for i in answer.length():
		var cell := Vector2i(int(at[0]) + (i if down else 0), int(at[1]) + (0 if down else i))
		if _buttons.has(cell):
			_style(_buttons[cell], Palette.RIGHT)
	for b in _buttons.values():
		b.disabled = true
	_word.text = answer
	if chosen == answer:
		Kit.pop(_word, 1.2)


func answer_text(answer: String) -> String:
	return answer
