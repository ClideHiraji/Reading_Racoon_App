extends ChoiceStyle
## Fishing: paper fish swim slowly in the river, each carrying a word or a picture.
## Tap the right fish and the hook drops down and reels it up. The fish swim to a spot and
## wait there, so speed never matters.
## Content: a tap-choice item with words or pictures.

const WATER := Vector2(640, 420)
const FISH := Vector2(230, 120)
const COLORS := [Color("f2a65a"), Color("7cc4c4"), Color("f3c94b"), Color("c69be0")]
## Where each fish ends its swim, for 2, 3 or 4 fish.
const RESTS := {
	2: [Vector2(40, 90), Vector2(370, 250)],
	3: [Vector2(20, 50), Vector2(390, 140), Vector2(120, 270)],
	4: [Vector2(10, 30), Vector2(400, 60), Vector2(30, 250), Vector2(390, 280)],
}

var _water: Control
var _line_to := Vector2.ZERO
var _line_len := 0.0:
	set(v):
		_line_len = v
		if _water:
			_water.queue_redraw()


func build(item: Dictionary) -> void:
	var top := target(130.0)
	if top:
		add_child(top)
	_water = Control.new()
	_water.custom_minimum_size = WATER
	_water.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_water.draw.connect(_draw_water)
	add_child(_water)
	var choices: Array = item.choices
	var rests: Array = RESTS[clampi(choices.size(), 2, 4)]
	for i in choices.size():
		var c: Dictionary = choices[i]
		var f := _Fish.new()
		f.color = COLORS[i % COLORS.size()]
		f.word = str(c.get("label", ""))
		f.picture = str(c.get("picture", "")) if Icons.has_picture(str(c.get("picture", ""))) else ""
		f.size = FISH
		f.pivot_offset = FISH / 2
		f.tooltip_text = f.word if f.word != "" else "Catch me"
		f.pressed.connect(pick.bind(str(c.id)))
		_water.add_child(f)
		_cards[str(c.id)] = f
		var rest: Vector2 = rests[i]
		var from_left := i % 2 == 0
		f.flip = not from_left
		f.position = Vector2(-FISH.x - 40 if from_left else WATER.x + 40, rest.y)
		var t := f.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_property(f, "position:x", rest.x, 1.6 + i * 0.3)
		t.tween_callback(_bob.bind(f, i))


func _bob(f: Control, i: int) -> void:
	var t := f.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	t.tween_property(f, "position:y", f.position.y - 8, 1.1 + i * 0.15)
	t.tween_property(f, "position:y", f.position.y, 1.1 + i * 0.15)


## The hook comes down to the fish and reels it up out of the water.
func picked(id: String) -> void:
	var f: Control = _cards[id]
	_line_to = Vector2(f.position.x + FISH.x / 2, 0)
	var down := f.position.y + 30
	var t := create_tween()
	t.tween_property(self, "_line_len", down, 0.35)
	await t.finished
	var up := create_tween().set_parallel()
	up.tween_property(self, "_line_len", 0.0, 0.4)
	up.tween_property(f, "position:y", -FISH.y * 0.6, 0.4)
	await up.finished


func unpicked(id: String) -> void:
	var f: Control = _cards[id]
	var rests: Array = RESTS[clampi(_cards.size(), 2, 4)]
	var i := _cards.keys().find(id)
	create_tween().tween_property(f, "position:y", (rests[i] as Vector2).y, 0.4)


func _draw_water() -> void:
	var r := Rect2(Vector2.ZERO, WATER)
	var sb := PaperBox.new()
	sb.bg_color = Palette.pale(Palette.TEAL, 0.55)
	sb.set_corner_radius_all(30)
	_water.draw_style_box(sb, r)
	for k in 3:
		var y := 90.0 + k * 120.0
		var pts := PackedVector2Array()
		for s in 33:
			var x := WATER.x * s / 32.0
			pts.append(Vector2(x, y + sin(s * 0.8 + k) * 6.0))
		_water.draw_polyline(pts, Color(1, 1, 1, 0.35), 4.0, true)
	if _line_len > 0.0:
		var hook := _line_to + Vector2(0, _line_len)
		_water.draw_line(_line_to, hook, Palette.INK, 3.0, true)
		_water.draw_arc(hook + Vector2(-8, 0), 9, 0, PI, 10, Palette.INK, 4.0, true)


func mark(c: Control, right: bool) -> void:
	(c as _Fish).color = Palette.RIGHT if right else Palette.ALMOST


## A paper fish you can tap, with a word or a picture on its side.
class _Fish extends Button:
	var color := Color.ORANGE:
		set(v):
			color = v
			queue_redraw()
			if _label:
				_label.add_theme_color_override("font_color", Palette.text_on(color))
	var word := ""
	var picture := ""
	var flip := false
	var _label: Label

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		custom_minimum_size = size
		var box := CenterContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.position = Vector2(size.x * (0.22 if flip else 0.1), 0)
		box.size = Vector2(size.x * 0.68, size.y)
		add_child(box)
		if picture != "":
			box.add_child(Icons.picture_rect(picture, size.y * 0.7))
		elif word != "":
			_label = Kit.word_label(word, 40 if word.length() <= 5 else 30)
			_label.add_theme_color_override("font_color", Palette.text_on(color))
			box.add_child(_label)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var body := DropZone._oval(Vector2(w * (0.55 if flip else 0.45), h / 2), w * 0.38, h * 0.42)
		var tail_x := w * 0.08 if not flip else w * 0.92
		var root_x := w * 0.14 if not flip else w * 0.86
		var tail := PackedVector2Array([Vector2(root_x, h / 2), Vector2(tail_x - (10 if not flip else -10), h * 0.18),
				Vector2(tail_x - (10 if not flip else -10), h * 0.82)])
		Smooth.polygon(self, DropZone._shift(body, Vector2(0, 6)), Palette.SHADOW)
		Smooth.polygon(self, tail, color.darkened(0.15))
		Smooth.polygon(self, body, color)
		var eye := Vector2(w * (0.76 if not flip else 0.24), h * 0.4)
		Smooth.circle(self, eye, 7, Palette.INK)
		Smooth.circle(self, eye + Vector2(-2, -2), 2.5, Color.WHITE)
