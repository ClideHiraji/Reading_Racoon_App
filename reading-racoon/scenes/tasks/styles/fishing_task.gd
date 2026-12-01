extends SceneStyle
## Fishing on the river bank: Racoon stands on the bank with a fishing rod and a bucket. Paper fish swim in the
## river, each in its own part of it (so they never cover each other), wandering and turning smoothly to face
## the way they swim; the word on a fish never mirrors. Tap the fish with the word you heard: the line flies to
## it where it is now and hooks it, Racoon reels it up. Right: he keeps it in his bucket. Wrong: he throws it
## away (it's gone) and the other fish keep swimming.
## Content: a tap-choice item with words or pictures.
## Debug by hand: a fish's "zone" meta is the box it swims in (field pixels).

const FISH := Vector2(230, 120)
const COLORS := [Color("f2a65a"), Color("7cc4c4"), Color("f3c94b"), Color("c69be0")]
const SPEED := 70.0   # how fast the fish swim (art pixels a second)

var _bucket: Panel
var _tip := Vector2.ZERO     # the rod's tip (field pixels)
var _hand := Vector2.ZERO    # where Racoon holds the rod
var _line_end := Vector2.ZERO:   # where the fishing line ends (its float, or the hooked fish)
	set(v):
		_line_end = v
		if field:
			field.queue_redraw()
var _hooked := false


func build(item: Dictionary) -> void:
	make_field()
	field.draw.connect(_draw_rod)
	_bucket = Panel.new()
	_bucket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.BLUE
	sb.border_color = Palette.INK
	sb.set_border_width_all(4)
	sb.corner_radius_bottom_left = 24
	sb.corner_radius_bottom_right = 24
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	_bucket.add_theme_stylebox_override("panel", sb)
	field.add_child(_bucket)
	var choices: Array = item.choices
	for i in choices.size():
		var c: Dictionary = choices[i]
		var f := Fish.new()
		f.color = COLORS[i % COLORS.size()]
		f.word = str(c.get("label", ""))
		f.picture = str(c.get("picture", "")) if Icons.has_picture(str(c.get("picture", ""))) else ""
		f.tooltip_text = f.word if f.word != "" else "Catch me"
		f.pressed.connect(pick.bind(str(c.id)))
		field.add_child(f)
		_cards[str(c.id)] = f


func layout() -> void:
	var s := stage()
	var kk := k()
	var land := Kit.landscape()
	if s:
		s.stand(s.size.x * (0.5 if land else 0.27))   # phone: room for the bucket on his left
	var who := racoon()
	var r := who.get_global_rect() if who else Rect2(field.get_global_transform() * Vector2(20, 20), Vector2(120, 120))
	var dir := -1.0 if land else 1.0   # the rod points up-left on a laptop, up-right on a phone
	_hand = to_field(r.position + r.size * Vector2(0.75 if dir > 0 else 0.25, 0.5))   # the paw on the rod's side
	var rod := (190.0 if land else 170.0) * kk
	_tip = _hand + Vector2(dir * rod * cos(deg_to_rad(35.0)), -rod * sin(deg_to_rad(35.0)))
	if not _hooked:
		_line_end = _tip + Vector2(0, 80.0 * kk)
	var bw := 80.0 * kk
	_bucket.size = Vector2(bw, 62.0 * kk)
	var rr := Rect2(to_field(r.position), r.size)
	_bucket.position = Vector2(rr.end.x + 10.0 * kk if land else rr.position.x - bw - 10.0 * kk, rr.end.y - _bucket.size.y)
	# the river: from the water's edge (or the lower part of the field) to the bottom
	var top := to_field(Vector2(0, s.get_global_transform().origin.y + s.band(3))).y if s else field.size.y * 0.4
	var bub := s.get_node_or_null("Bubble") as Control if s else null
	if bub and to_field(bub.get_global_rect().end).y > top:   # his bubble sits on the river: the fish swim below it
		top = maxf(top, to_field(bub.get_global_rect().end).y - 20.0 * kk)
	var water := Rect2(Vector2(20.0 * kk, top + 30.0 * kk), Vector2(field.size.x - 40.0 * kk, field.size.y - top - 40.0 * kk))
	var ids: Array = _cards.keys()
	var rows := 2 if ids.size() > 2 else 1
	var fs := FISH * kk * minf(1.0, water.size.y / rows / (FISH.y * kk))   # smaller fish when the river is short
	for i in ids.size():
		var f: Fish = _cards[ids[i]]
		f.size = fs
		f.custom_minimum_size = fs
		f.pivot_offset = fs / 2.0
		# its own part of the river: left / right, top / bottom
		var zw := water.size.x / 2.0
		var zh := water.size.y / (2.0 if ids.size() > 2 else 1.0)
		var zone := Rect2(water.position + Vector2((i % 2) * zw, (i / 2) * zh), Vector2(zw, zh))
		f.set_meta("zone", zone)
		if f.has_meta("stop"):
			continue
		if not zone.grow(fs.x).has_point(f.position):   # new, or the screen changed size: start inside its zone
			if f.has_meta("tween"):
				(f.get_meta("tween") as Tween).kill()
			f.position = zone.position + Vector2(randf_range(0, maxf(1.0, zone.size.x - fs.x)), randf_range(0, maxf(1.0, zone.size.y - fs.y)))
		if not f.has_meta("swimming"):
			_swim(f)
	field.queue_redraw()


## A fish wanders in its zone: to a new spot, turning smoothly first when it changes direction.
func _swim(f: Fish) -> void:
	f.set_meta("swimming", true)
	while is_instance_valid(f) and f.is_inside_tree() and not f.has_meta("stop"):
		var zone: Rect2 = f.get_meta("zone")
		var to := zone.position + Vector2(randf_range(0, maxf(1.0, zone.size.x - f.size.x)), randf_range(0, maxf(1.0, zone.size.y - f.size.y)))
		var left := to.x < f.position.x
		if left != f.flip:
			var turn := f.create_tween()
			turn.tween_property(f, "scale:x", 0.1, 0.25)
			turn.tween_callback(func(): f.flip = left)
			turn.tween_property(f, "scale:x", 1.0, 0.25)
			await turn.finished
		if not is_instance_valid(f) or f.has_meta("stop"):
			return
		if not (f.get_meta("zone") as Rect2).grow(f.size.x).has_point(to):
			continue   # the screen changed size during the turn: pick a spot in the new zone
		var t := f.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(f, "position", to, maxf(1.0, f.position.distance_to(to) / (SPEED * k())))
		f.set_meta("tween", t)
		await t.finished


func _draw_rod() -> void:
	var kk := k()
	field.draw_line(_hand, _tip, Color("7a5233"), 8.0 * kk, true)
	field.draw_line(_tip, _line_end, Color("fffef4"), 3.0 * kk, true)
	if not _hooked:
		field.draw_circle(_line_end, 11.0 * kk, Color("e2574c"))
		field.draw_circle(_line_end + Vector2(0, 3.0 * kk), 7.0 * kk, Color("fffef4"))


## Cast to the fish where it is now, reel it up; right: into the bucket; wrong: thrown away.
func picked(id: String) -> void:
	var f: Fish = _cards[id]
	var ok := id == str(_item.get("answer", ""))
	f.set_meta("stop", true)
	if f.has_meta("tween"):
		(f.get_meta("tween") as Tween).kill()
	f.scale = Vector2.ONE
	_hooked = true
	var mouth := f.position + Vector2(f.size.x * (0.2 if f.flip else 0.8), f.size.y / 2.0)
	var cast := create_tween()
	cast.tween_property(self, "_line_end", mouth, 0.45)
	await cast.finished
	pop("splash")   # the hook goes in
	var reel := create_tween().set_parallel()
	var hang := _tip + Vector2(0, 40.0 * k())
	reel.tween_property(self, "_line_end", hang, 0.55)
	reel.tween_property(f, "position", hang - Vector2(f.size.x / 2.0, 0), 0.55)
	reel.tween_property(f, "rotation_degrees", 70.0 if f.flip else -70.0, 0.55)
	await reel.finished
	if not is_inside_tree():
		return
	_hooked = false
	_line_end = _tip + Vector2(0, 80.0 * k())
	if ok:
		var into := create_tween().set_parallel()
		into.tween_property(f, "position", _bucket.position + _bucket.size / 2.0 - f.size / 2.0, 0.55)
		into.tween_property(f, "scale", Vector2(0.32, 0.32), 0.55)
		into.tween_property(f, "rotation_degrees", 0.0, 0.55)
		await into.finished
	else:
		var dir := -1.0 if Kit.landscape() else 1.0
		var away := create_tween().set_parallel()
		away.tween_property(f, "position", f.position + Vector2(dir * 520.0, -320.0) * k(), 0.55)
		away.tween_property(f, "rotation_degrees", 200.0, 0.55)
		away.tween_property(f, "modulate:a", 0.0, 0.55)
		await away.finished


## A thrown-away fish is gone; the others keep swimming and can be picked.
func try_again(chosen: String) -> void:
	if _cards.has(chosen):
		(_cards[chosen] as Control).set_meta("tried", true)
		(_cards[chosen] as Control).hide()
	_started = Time.get_ticks_msec()
	_locked = false


func show_result(chosen: String, answer: String) -> void:
	for f in _cards.values():
		f.set_meta("stop", true)
	super(chosen, answer)


func mark(c: Control, right: bool) -> void:
	(c as Fish).color = Palette.RIGHT if right else Palette.ALMOST


## A paper fish you can tap, with a word or a picture on its side. `flip` turns its body to face left; the word
## stays readable.
class Fish extends Button:
	var color := Color.ORANGE:
		set(v):
			color = v
			queue_redraw()
			if _label:
				_label.add_theme_color_override("font_color", Palette.text_on(color))
	var word := ""
	var picture := ""
	var flip := false:
		set(v):
			flip = v
			queue_redraw()
			if _box:
				_box.position = Vector2(size.x * (0.22 if flip else 0.1), 0)
	var _label: Label
	var _box: CenterContainer

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		_box = CenterContainer.new()
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_box)
		if picture != "":
			_box.add_child(Icons.picture_rect(picture, 84.0))
		elif word != "":
			_label = Kit.word_label(word, 40 if word.length() <= 5 else 30)
			_label.add_theme_color_override("font_color", Palette.text_on(color))
			_box.add_child(_label)
		resized.connect(func():
			_box.position = Vector2(size.x * (0.22 if flip else 0.1), 0)
			_box.size = Vector2(size.x * 0.68, size.y))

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
