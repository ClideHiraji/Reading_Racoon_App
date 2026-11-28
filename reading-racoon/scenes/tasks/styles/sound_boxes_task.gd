extends ChoiceStyle
## Sound Boxes (Elkonin boxes): say the word, then drop one stone in a box for each part you
## hear (syllables, or sounds). Tap a box to put a stone in or take it out, then tap the
## check. The answer is the number of stones.
## Content: an item with "count": "syllables" | "sounds"; its answer is the number.

const BOXES := 4
const BOX := Vector2(130, 130)

var _filled := 0
var _boxes: Array[Control] = []
var _go: ChunkyButton
var _tint := Color(0, 0, 0, 0)   # the result colour of the boxes that count


func build(item: Dictionary) -> void:
	var top := target(150.0)
	if top:
		add_child(top)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	for i in BOXES:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.custom_minimum_size = BOX
		b.tooltip_text = "Put a stone here"
		b.draw.connect(_draw_box.bind(b, i))
		b.pressed.connect(_on_box.bind(i))
		row.add_child(b)
		_boxes.append(b)
		_cards[str(i + 1)] = b   # the lesson points at the box that matches the answer
	_go = ChunkyButton.new()
	_go.icon_name = "check"
	_go.text = "DONE"
	_go.face_color = Palette.ORANGE
	_go.radius = 28
	_go.custom_minimum_size = Vector2(300, 110)
	_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_go.disabled = true
	_go.pressed.connect(func(): pick(str(_filled)))
	add_child(_go)


## A stone goes in the next empty box; a tap on a full box takes the last stone out.
func _on_box(i: int) -> void:
	if _locked:
		return
	_filled = i if i < _filled else mini(_filled + 1, BOXES)
	_go.disabled = _filled == 0
	pop()
	for b in _boxes:
		b.queue_redraw()
	Kit.pop(_boxes[i], 1.06)


func _draw_box(b: Button, i: int) -> void:
	var r := Rect2(Vector2(6, 6), BOX - Vector2(12, 12))
	var sb := PaperBox.new()
	sb.bg_color = _tint if _tint.a > 0.0 and i < _filled else Palette.CARD
	sb.set_corner_radius_all(18)
	sb.border_color = Palette.NIPA
	sb.set_border_width_all(4)
	sb.shadow_color = Color(Palette.SHADOW, 0.2)
	sb.shadow_offset = Vector2(0, 5)
	sb.shadow_size = 1
	b.draw_style_box(sb, r)
	if i < _filled:   # a flat river stone
		var c := r.get_center()
		Smooth.polygon(b, DropZone._oval(c + Vector2(0, 5), 34, 24), Palette.SHADOW)
		Smooth.polygon(b, DropZone._oval(c, 34, 24), Color("8d8a86"))
		Smooth.polygon(b, DropZone._oval(c + Vector2(-8, -6), 12, 6), Color("b3afaa"))


## Pick already counted the stones; the check button stays down.
func picked(_id: String) -> void:
	_go.disabled = true


## Second try: the stones come out and the check waits for new ones.
func try_again(_chosen: String) -> void:
	_filled = 0
	for b in _boxes:
		b.queue_redraw()
	_go.disabled = true
	_started = Time.get_ticks_msec()
	_locked = false


func show_result(chosen: String, answer: String) -> void:
	_locked = true
	_go.disabled = true
	var right := int(answer)
	_filled = right
	for i in _boxes.size():
		var b := _boxes[i]
		b.disabled = true
		b.self_modulate = Palette.pale(Palette.RIGHT if chosen == answer else Palette.ALMOST, 0.6) \
				if i < right else Color.WHITE
		b.queue_redraw()


func answer_text(answer: String) -> String:
	return answer
