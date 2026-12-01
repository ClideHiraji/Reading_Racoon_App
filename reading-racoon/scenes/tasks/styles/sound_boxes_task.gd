extends ChoiceStyle
## Sound Boxes (Elkonin boxes), World 3: read or hear the word, then one stone in a box for each part. Tap a box:
## Racoon throws a stone from his paw into the next empty box (a tap on a full box takes stones out). Then DONE.
## Right: the full boxes turn green and the stones fade. Wrong: the full boxes shake red, the stones jump out
## and fade, and the boxes are empty again for the second try. The boxes are small wooden crates; the stone
## sits on top so it stays visible. Laptop: a row with DONE under it. Phone: a column with DONE beside it.
## Content: an item with "count": "syllables" | "sounds"; its answer is the number.
## Debug by hand: _filled is how many stones are in.

const BOXES := 4
const BOX := Vector2(140, 140)
const WOOD := Color("e3ad6e")
const WOOD_LINE := Color("c88c4e")
const RIM := Color("8a5a2b")

var _filled := 0
var _boxes: Array[Control] = []
var _go: ChunkyButton
var _tint := Color(0, 0, 0, 0)   # green or red while the boxes react
var _stones_out := false         # the stones jumped out (wrong): don't draw them
var _busy := false               # a stone is flying or the boxes are reacting: taps wait


func build(_item_data: Dictionary) -> void:
	var land := Kit.landscape()
	var holder: BoxContainer = HBoxContainer.new() if land else VBoxContainer.new()
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.add_theme_constant_override("separation", 22)
	for i in BOXES:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.custom_minimum_size = BOX
		b.pivot_offset = BOX / 2.0
		b.tooltip_text = "Put a stone here"
		b.draw.connect(_draw_box.bind(b, i))
		b.pressed.connect(_on_box.bind(i))
		holder.add_child(b)
		_boxes.append(b)
		_cards[str(i + 1)] = b   # the lesson points at the box that matches the answer
	_go = ChunkyButton.new()
	_go.icon_name = "check"
	_go.text = "DONE"
	_go.face_color = Palette.ORANGE
	_go.radius = 28
	_go.custom_minimum_size = Vector2(300 if land else 230, 110)
	_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_go.disabled = true
	_go.pressed.connect(func(): pick(str(_filled)))
	if SceneStage.of(self):   # on the grove path: the check button (a check mark only) centred under the boxes
		_go.text = ""
		_go.custom_minimum_size = Vector2(160 if land else 130, 110)
		add_child(holder)
		add_child(_go)
	elif land:
		add_child(holder)
		add_child(_go)
	else:
		var side := HBoxContainer.new()
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_theme_constant_override("separation", 40)
		side.add_child(holder)
		side.add_child(_go)
		add_child(side)


## A tap: a stone flies from Racoon's paw into the next empty box; a tap on a full box takes stones out.
func _on_box(i: int) -> void:
	if _locked or _busy:
		return
	if i < _filled:
		_filled = i
		_go.disabled = _filled == 0
		for b in _boxes:
			b.queue_redraw()
		return
	if _filled >= BOXES:
		return
	var box := _boxes[_filled]
	_busy = true
	await _throw_into(box)
	_busy = false
	if not is_inside_tree():
		return
	_filled = mini(_filled + 1, BOXES)
	_go.disabled = false
	pop("drop")   # the stone lands in its box
	for b in _boxes:
		b.queue_redraw()
	Kit.pop(box, 1.06)


## The stone flies from Racoon's paw (he leans as he throws) to the box.
func _throw_into(box: Control) -> void:
	var who := buddy()
	var from := box.get_global_rect().get_center() + Vector2(-200, -120)
	if who:
		var r := who.get_global_rect()
		from = r.position + r.size * Vector2(0.75, 0.42)
		var lean := who.create_tween()
		lean.tween_property(who, "rotation_degrees", 8.0, 0.12)
		lean.tween_property(who, "rotation_degrees", 0.0, 0.3)
	var stone := _Stone.new()
	stone.top_level = true
	stone.size = Vector2(46, 32)
	add_child(stone)
	stone.global_position = from - stone.size / 2.0
	var t := stone.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(stone, "global_position", box.get_global_rect().get_center() - stone.size / 2.0, 0.42)
	await t.finished
	stone.queue_free()


func _draw_box(b: Button, i: int) -> void:
	var r := Rect2(Vector2(8, 14), BOX - Vector2(16, 20))
	var face := _tint if _tint.a > 0.0 and i < _filled else WOOD
	var line := face.darkened(0.15) if _tint.a > 0.0 and i < _filled else WOOD_LINE
	b.draw_rect(Rect2(r.position + Vector2(0, 5), r.size), Color(Palette.SHADOW, 0.25))
	b.draw_rect(r, face)
	for k in 4:   # planks
		var y := r.position.y + r.size.y * (k + 1) / 5.0
		b.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), line, 4.0)
	b.draw_rect(r, RIM, false, 5.0)
	b.draw_rect(Rect2(r.position + Vector2(-4, -6), Vector2(r.size.x + 8, 16)), RIM)   # the top rim
	if i < _filled and not _stones_out:   # the stone sits on top of the box so it stays visible
		var c := r.get_center() + Vector2(0, -4)
		Smooth.polygon(b, DropZone._oval(c + Vector2(0, 5), 34, 24), Palette.SHADOW)
		Smooth.polygon(b, DropZone._oval(c, 34, 24), Color("8d8a86"))
		Smooth.polygon(b, DropZone._oval(c + Vector2(-8, -6), 12, 6), Color("b3afaa"))


## DONE: right, the full boxes go green and the stones fade; wrong, they shake red and the stones jump out.
func picked(id: String) -> void:
	_go.disabled = true
	_busy = true
	var ok := id == str(_item.get("answer", ""))
	_tint = Palette.pale(Palette.RIGHT, 0.4) if ok else Palette.pale(Palette.ALMOST.lerp(Color.RED, 0.4), 0.3)
	for b in _boxes:
		b.queue_redraw()
	if not ok:
		var t := create_tween().set_parallel()
		for i in _filled:
			var b := _boxes[i]
			var shake := b.create_tween()
			for a in [-7.0, 6.0, -4.0, 3.0, 0.0]:
				shake.tween_property(b, "rotation_degrees", a, 0.09)
		t.tween_interval(0.5)
		await t.finished
		_stones_out = true
		for b in _boxes:
			b.queue_redraw()
	await get_tree().create_timer(0.45 if not ok else 0.7).timeout
	_busy = false


## Second try: the boxes are empty and plain again, and DONE waits for new stones.
func try_again(_chosen: String) -> void:
	_filled = 0
	_tint = Color(0, 0, 0, 0)
	_stones_out = false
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
	_stones_out = chosen == answer   # right: the stones faded away; wrong: show the right number of stones
	_tint = Palette.pale(Palette.RIGHT, 0.4)
	for i in _boxes.size():
		var b := _boxes[i]
		b.disabled = true
		b.queue_redraw()


func answer_text(answer: String) -> String:
	return answer


## A small flying stone.
class _Stone:
	extends Control

	func _draw() -> void:
		var c := size / 2.0
		Smooth.polygon(self, DropZone._oval(c, size.x / 2.0, size.y / 2.0), Color("8d8a86"))
		Smooth.polygon(self, DropZone._oval(c + Vector2(-size.x * 0.15, -size.y * 0.2), size.x * 0.18, size.y * 0.15), Color("b3afaa"))
