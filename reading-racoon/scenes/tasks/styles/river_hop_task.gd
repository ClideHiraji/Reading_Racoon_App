extends SceneStyle
## River Hop: help Racoon cross the river on stepping stones. He stands on his rock; the next rocks wait ahead
## in the river, each with a picture. Tap the rock with the word you heard: he hops onto it in an arc.
## Right: the other rocks fade, and the rock he landed on carries him back to the front spot (keeping its
## height) while the river scrolls by the same distance at the same pace, so the crossing is continuous.
## Wrong: the rock cracks, he falls into the shallow water and climbs back onto his rock; that rock sinks.
## The journey (how far, the front rock's height) stays for the whole lesson (stage meta "hop_y").
## Content: a tap-choice item whose answers all have pictures.
## Debug by hand: print(stage().get_meta("hop_y")) shows the height of the rock he stands on.

const SLIDE := 0.6   # seconds: the rock with Racoon and the river move together
## Where the next rocks wait (fractions of the screen) for a laptop and a phone.
const SPOTS := {
	"laptop": [Vector2(0.375, 0.78), Vector2(0.55, 0.93), Vector2(0.72, 0.78), Vector2(0.89, 0.93)],
	"phone": [Vector2(0.46, 0.66), Vector2(0.78, 0.73), Vector2(0.46, 0.83), Vector2(0.79, 0.91)],
}
const FRONT_X := {"laptop": 0.13, "phone": 0.15}

var _front: Rock   # the rock he stands on


func build(item: Dictionary) -> void:
	make_field()
	_front = Rock.new()
	_front.disabled = true
	field.add_child(_front)
	for c in item.choices:
		var r := Rock.new()
		r.setup(c)
		r.pressed.connect(pick.bind(str(c.id)))
		field.add_child(r)
		_cards[str(c.id)] = r


func _shape() -> String:
	return "laptop" if Kit.landscape() else "phone"


## The height (stage pixels) of the rock Racoon stands on; the first one sits in the middle of the river.
func _hop_y(s: SceneStage) -> float:
	if not s.has_meta("hop_y"):
		s.set_meta("hop_y", s.size.y * (0.86 if Kit.landscape() else 0.80))
	return float(s.get_meta("hop_y"))


func layout() -> void:
	var s := stage()
	var kk := k()
	var rw := 190.0 * kk
	var front := Vector2(field.size.x * 0.15, field.size.y * 0.8)
	if s:
		front = to_field(s.get_global_transform() * Vector2(s.size.x * FRONT_X[_shape()], _hop_y(s)))
		_stand_on(front)
	_front.size = Vector2(rw, rw * 0.35)
	_front.position = front - Vector2(rw / 2.0, rw * 0.1)
	var ids: Array = _cards.keys()
	for i in ids.size():
		var r: Rock = _cards[ids[i]]
		r.size = Vector2(rw, rw * 0.35 + 130.0 * kk)   # the rock and its picture card above it
		var f: Vector2 = SPOTS[_shape()][i % 4]
		var at := to_field(s.get_global_transform() * (s.size * f)) if s else field.size * f
		if not r.has_meta("busy"):
			r.position = at - Vector2(rw / 2.0, r.size.y - rw * 0.25)


## Puts Racoon's feet at `p` (field pixels).
func _stand_on(p: Vector2) -> void:
	var who := racoon()
	if who == null:
		return
	var g := field.get_global_transform() * p
	var local := (who.get_parent() as CanvasItem).get_global_transform().affine_inverse() * g
	who.position = local - Vector2(who.size.x / 2.0, who.size.y - 8.0 * k())


func _feet(r: Rock) -> Vector2:
	return r.position + Vector2(r.size.x / 2.0, r.size.y - r.size.x * 0.22)


## Hop in an arc onto the rock; then right: he waits on it for his praise, and leave() lets the rock carry him
## to the front while the river scrolls with it; wrong: it cracks, he falls in and climbs back.
func picked(id: String) -> void:
	var r: Rock = _cards[id]
	var ok := id == str(_item.get("answer", ""))
	var who := racoon()
	r.set_meta("busy", true)
	var start := _feet(_front)
	var land := _feet(r)
	r.hide_card()
	if who:
		var peak := Vector2((start.x + land.x) / 2.0, minf(start.y, land.y) - 150.0 * k())
		pop("hop")
		await _hop(who, peak, 0.26, Tween.EASE_OUT)
		await _hop(who, land, 0.3, Tween.EASE_IN)
		pop("step_soil")   # feet on the rock
	if not is_inside_tree():
		return
	if ok:
		walk_after = id   # the rock carries him on after his praise (leave())
	else:
		r.crack()
		await get_tree().create_timer(0.45).timeout
		if who:
			var fall := who.create_tween().set_parallel()
			fall.tween_property(who, "position:y", who.position.y + 90.0 * k(), 0.35)
			fall.tween_property(who, "modulate:a", 0.45, 0.35)
			r.create_tween().tween_property(r, "modulate:a", 0.0, 0.35)
			await fall.finished
			pop("splash")
			await get_tree().create_timer(0.3).timeout
			who.modulate.a = 1.0
			await _hop(who, start, 0.35, Tween.EASE_IN_OUT)


## After the praise: the other rocks fade, and the rock he stands on carries him to the front spot while the
## river scrolls by the same distance at the same pace.
func leave() -> void:
	if walk_after == "":
		return
	var id := walk_after
	walk_after = ""
	var r: Rock = _cards[id]
	var who := racoon()
	var s := stage()
	var land := _feet(r)
	for other in _cards:
		if other != id:
			(_cards[other] as Control).create_tween().tween_property(_cards[other], "modulate:a", 0.0, 0.3)
	_front.create_tween().tween_property(_front, "modulate:a", 0.0, 0.2)
	var dx := land.x - _feet(_front).x
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(r, "position:x", r.position.x - dx, SLIDE)
	if who:
		t.tween_property(who, "position:x", who.position.x - dx, SLIDE)
	if s:
		s.set_meta("hop_y", (s.get_global_transform().affine_inverse() * (field.get_global_transform() * land)).y)
		s.slide(dx / s.art_scale(), SLIDE)
	await t.finished


func _hop(who: Control, feet: Vector2, seconds: float, ease: Tween.EaseType) -> void:
	var g := field.get_global_transform() * feet
	var local := (who.get_parent() as CanvasItem).get_global_transform().affine_inverse() * g
	var t := who.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(ease)
	t.tween_property(who, "position", local - Vector2(who.size.x / 2.0, who.size.y - 8.0 * k()), seconds)
	await t.finished


## A cracked rock sank: it's gone and can't be picked again.
func try_again(chosen: String) -> void:
	if _cards.has(chosen):
		(_cards[chosen] as Control).set_meta("tried", true)
		(_cards[chosen] as Control).hide()
	_started = Time.get_ticks_msec()
	_locked = false


func mark(c: Control, right: bool) -> void:
	(c as Rock).tint(Palette.RIGHT if right else Palette.ALMOST)


## A grey stepping stone in the river, with the choice's picture on a card above it (the whole thing is a button).
class Rock extends BaseButton:
	var _card: PanelContainer
	var _cracked := false
	var _tint := Color(0, 0, 0, 0)

	func setup(c: Dictionary) -> void:
		focus_mode = Control.FOCUS_NONE
		_card = PanelContainer.new()
		_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.CARD
		sb.set_corner_radius_all(20)
		_card.add_theme_stylebox_override("panel", sb)
		_card.add_child(Icons.picture_rect(str(c.get("picture", "")), 96.0))
		add_child(_card)
		resized.connect(func():
			var cw := size.x * 0.58
			var h := size.x * 0.35   # the rock's height (see _draw)
			_card.position = Vector2((size.x - cw) / 2.0, size.y - h * 0.55 - cw)   # it sits on the rock
			_card.size = Vector2(cw, cw))

	func hide_card() -> void:
		if _card:
			_card.create_tween().tween_property(_card, "modulate:a", 0.0, 0.2)

	func crack() -> void:
		_cracked = true
		queue_redraw()
		var t := create_tween()
		for a in [-6.0, 5.0, -3.0, 0.0]:
			t.tween_property(self, "rotation_degrees", a, 0.08)

	func tint(col: Color) -> void:
		_tint = col
		queue_redraw()

	func _draw() -> void:
		var h := size.x * 0.35
		var c := Vector2(size.x / 2.0, size.y - h / 2.0)
		var pts := PackedVector2Array()
		for i in 32:
			var a := TAU * i / 32.0
			pts.append(c + Vector2(cos(a) * size.x / 2.0, sin(a) * h / 2.0))
		draw_colored_polygon(pts, Color("8f877c") if _cracked else Color("a59d92"))
		draw_line(c + Vector2(-size.x * 0.4, h * 0.2), c + Vector2(size.x * 0.4, h * 0.2), Color("8a8277"), 6.0, true)
		if _cracked:
			draw_line(c + Vector2(-size.x * 0.3, -h * 0.1), c + Vector2(size.x * 0.25, h * 0.15), Palette.INK, 4.0, true)
			draw_line(c + Vector2(0, -h * 0.3), c + Vector2(size.x * 0.12, h * 0.1), Palette.INK, 3.0, true)
		if _tint.a > 0.0 and _card:
			(_card.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = _tint.lightened(0.3)
