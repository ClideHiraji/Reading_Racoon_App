extends ChoiceStyle
## Picture Crossword: two or three words cross on a small grid; each word's picture is its clue.
## The word being filled glows; tap letters in the tray to fill it, then the next word glows.
## A letter shared by two words is filled once. Once every square is full, that answers.
## Tap a full word's square to clear that word and try it again.
## Content: task_type "crossword" with "words": [{word, picture, row, col, down}], "letters"
## (the tray) and "answer" (the words joined with "|").

const CELL := 84.0

var _words: Array = []
var _cells := {}             # Vector2i -> {label, panel}
var _letters := {}           # Vector2i -> letter the child put there
var _active := 0
var _clues: Array[Control] = []


func build(item: Dictionary) -> void:
	_words = item.words
	var clues := HBoxContainer.new()
	clues.alignment = BoxContainer.ALIGNMENT_CENTER
	clues.add_theme_constant_override("separation", 20)
	clues.set_meta("target", true)
	add_child(clues)
	for i in _words.size():
		var w: Dictionary = _words[i]
		var clue := PanelContainer.new()
		clue.add_theme_stylebox_override("panel", Kit.box(Palette.CARD, 20, 5, Vector4(10, 8, 10, 8)))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		clue.add_child(h)
		h.add_child(Kit.label(str(i + 1), 34, Palette.INK_SOFT, true))
		h.add_child(Icons.picture_rect(str(w.picture), 90))
		clues.add_child(clue)
		_clues.append(clue)
	var rows := 0
	var cols := 0
	for w in _words:
		var n := str(w.word).length()
		rows = maxi(rows, int(w.row) + (n if w.down else 1))
		cols = maxi(cols, int(w.col) + (1 if w.down else n))
	var board := Control.new()
	board.custom_minimum_size = Vector2(cols, rows) * CELL
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(board)
	for i in _words.size():
		for cell in _word_cells(i):
			if _cells.has(cell):
				continue
			var p := PanelContainer.new()
			p.add_theme_stylebox_override("panel", Kit.box(Palette.CARD, 12, 4))
			p.position = Vector2(cell.y, cell.x) * CELL
			p.size = Vector2(CELL - 6, CELL - 6)
			p.custom_minimum_size = p.size
			p.mouse_filter = Control.MOUSE_FILTER_STOP
			p.gui_input.connect(_on_cell_input.bind(cell))
			var l := Kit.word_label("", 46)
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			p.add_child(l)
			board.add_child(p)
			_cells[cell] = {"label": l, "panel": p}
	var tray := HFlowContainer.new()
	tray.alignment = FlowContainer.ALIGNMENT_CENTER
	tray.add_theme_constant_override("h_separation", 10)
	tray.add_theme_constant_override("v_separation", 10)
	tray.custom_minimum_size.x = 560.0
	add_child(tray)
	for letter in item.get("letters", []):
		var b := ChunkyButton.new()
		b.text = str(letter)
		b.face_color = Palette.BLUE
		b.radius = 18
		b.lift = 6
		b.custom_minimum_size = Vector2(90, 90)
		b.add_theme_font_override("font", ANDIKA)
		b.add_theme_font_size_override("font_size", 48)
		b.pressed.connect(_put.bind(str(letter)))
		tray.add_child(b)
	_cards[str(item.answer)] = board
	_glow()


## The squares of word `i`, in reading order.
func _word_cells(i: int) -> Array[Vector2i]:
	var w: Dictionary = _words[i]
	var out: Array[Vector2i] = []
	for k in str(w.word).length():
		out.append(Vector2i(int(w.row) + (k if w.down else 0), int(w.col) + (0 if w.down else k)))
	return out


func _put(letter: String) -> void:
	if _locked:
		return
	for cell in _word_cells(_active):
		if not _letters.has(cell):
			_letters[cell] = letter
			(_cells[cell].label as Label).text = letter
			pop("scratch")
			break
	# On to the next word that still has empty squares; answer when none is left.
	for k in _words.size():
		var i := (_active + k) % _words.size()
		if _word_cells(i).any(func(c): return not _letters.has(c)):
			_active = i
			_glow()
			return
	_locked = true
	answered.emit(_current(), Time.get_ticks_msec() - _started)


func _on_cell_input(event: InputEvent, cell: Vector2i) -> void:
	if _locked or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	for i in _words.size():
		if cell in _word_cells(i):
			_clear_word(i)
			_active = i
			_glow()
			return


func _clear_word(i: int) -> void:
	for cell in _word_cells(i):
		_letters.erase(cell)
		(_cells[cell].label as Label).text = ""


func _current() -> String:
	var out := []
	for i in _words.size():
		out.append("".join(_word_cells(i).map(func(c): return str(_letters.get(c, "")))))
	return "|".join(out)


## The word being filled, and its clue, glow yellow.
func _glow() -> void:
	var now := _word_cells(_active)
	for cell in _cells:
		var col := Palette.pale(Palette.MANGO, 0.55) if cell in now else Palette.CARD
		(_cells[cell].panel as PanelContainer).add_theme_stylebox_override("panel", Kit.box(col, 12, 4))
	for i in _clues.size():
		_clues[i].modulate.a = 1.0 if i == _active else 0.6


func try_again(_chosen: String) -> void:
	for i in _words.size():
		_clear_word(i)
	_active = 0
	_glow()
	_started = Time.get_ticks_msec()
	_locked = false


## Every square shows its right letter: green where the child had it, orange where not.
func show_result(_chosen: String, _answer: String) -> void:
	_locked = true
	for i in _words.size():
		var word := str(_words[i].word)
		var cells := _word_cells(i)
		for k in cells.size():
			var right := word[k]
			var ok := str(_letters.get(cells[k], "")) == right
			(_cells[cells[k]].label as Label).text = right
			(_cells[cells[k]].panel as PanelContainer).add_theme_stylebox_override("panel",
					Kit.box(Palette.pale(Palette.RIGHT if ok else Palette.ALMOST, 0.5), 12, 4))
	for c in _clues:
		c.modulate.a = 1.0


func answer_text(answer: String) -> String:
	return answer.replace("|", ", ")
