class_name SceneStyle
extends ChoiceStyle
## The base of the styles that play on the walking riverside scene (SceneStage): Feed the Buddy, Sound Baskets,
## Rhyme Pop, Fishing, River Hop. The answers are things placed on the scene itself (food on the grass,
## balloons, fish, rocks), so they live in one free-placement field instead of a row of cards.
## In a lesson the scene and Racoon come from the lesson (group "scene_stage"); in Practice there is no scene,
## so `stage()` is null and the style lays the things out in its own field.
## Debug by hand: print(stage(), field.size) to see which layout a style is using.

var field: Control   # everything the style draws, placed by hand (positions in this node's pixels)


func _ready() -> void:
	resized.connect(_relayout)


## Makes the field; call first in build().
func make_field() -> void:
	field = Control.new()
	field.name = "Field"
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(field)
	field.resized.connect(_relayout)


## The lesson's walking scene, or null (Practice).
func stage() -> SceneStage:
	return get_tree().get_first_node_in_group(&"scene_stage") as SceneStage if is_inside_tree() else null


## Racoon on screen: the scene's, else the buddy beside the task (Practice), else null.
func racoon() -> Control:
	var s := stage()
	if s and s.buddy:
		return s.buddy
	return buddy()


## A global point in the field's pixels.
func to_field(global_point: Vector2) -> Vector2:
	return field.get_global_transform().affine_inverse() * global_point


## How big the scene's art is drawn on this screen (1 when there's no scene).
func k() -> float:
	var s := stage()
	return s.art_scale() if s else 1.0


func _relayout() -> void:
	if field and field.size.x > 2.0 and field.size.y > 120.0:   # wait for the real size (the first pass is tiny)
		layout()


## The style places its things here (called again when the screen size changes).
func layout() -> void:
	pass


## Moves a node so its middle is at `p` (field pixels), over `seconds` (0 = at once).
func move_to(node: Control, p: Vector2, seconds := 0.45, scale := 1.0) -> void:
	node.pivot_offset = node.size / 2.0
	if seconds <= 0.0:
		node.position = p - node.size / 2.0
		node.scale = Vector2(scale, scale)
		return
	var t := node.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(node, "position", p - node.size / 2.0, seconds)
	t.tween_property(node, "scale", Vector2(scale, scale), seconds)
	await t.finished


# --- Things lying on the grass (Feed the Buddy, Sound Baskets) --------------------------------------

var spots := {}     # answer id -> where the thing lies (its middle, field pixels)
var shades := {}    # answer id -> its shadow on the grass
var _arrived := false


## Makes a picture button (and its shadow) for each choice, `px` big, tapping picks it.
func add_grass_things(px: float) -> void:
	for c in _item.choices:
		var id := str(c.id)
		var shade := Shade.new()
		field.add_child(shade)
		shades[id] = shade
		var b := picture_button(c, px)
		b.pressed.connect(pick.bind(id))
		field.add_child(b)
		_cards[id] = b


## Puts the things on the grass, from x = `left` (field pixels) to the right edge: one row on a laptop,
## two rows on a phone (more than two things). The upper row starts at `upper_left` when given (it can go
## over something low, like the basket); the lower row gets only as many as fit. Plays their arrival once.
func lay_on_grass(left: float, px: float, from_tree: Callable, upper_left := -1.0) -> void:
	var ids: Array = _cards.keys()
	var s := stage()
	var ground := to_field(s.ground_at(0.0)).y if s else field.size.y - 20.0
	var n := ids.size()
	var low := clampi(mini(n / 2, int((field.size.x - left - 20.0) / (px * 1.05))), 1, n - 1) if n > 1 else 1
	var up_left := upper_left if upper_left >= 0.0 else left
	for i in n:
		var id: String = ids[i]
		var p: Vector2
		if Kit.landscape() or n <= 2:
			var room := (field.size.x - left - 20.0) / n
			p = Vector2(left + room * (i + 0.5), ground - px / 2.0 - (12.0 if i % 2 == 0 else 0.0) * k())
		elif i < n - low:   # upper row
			var room := (field.size.x - up_left - 20.0) / (n - low)
			p = Vector2(up_left + room * (i + 0.5), ground - px / 2.0 - px * 1.15)
		else:
			var room := (field.size.x - left - 20.0) / low
			p = Vector2(left + room * (i - (n - low) + 0.5), ground - px / 2.0)
		spots[id] = p
		var b: Control = _cards[id]
		b.size = Vector2(px, px)
		if not b.has_meta("busy"):
			if b.has_meta("arrive") and b.get_meta("home", p).distance_to(p) > 1.0:
				(b.get_meta("arrive") as Tween).kill()   # the screen changed size mid-arrival: just land it
				b.remove_meta("arrive")
				b.modulate.a = 1.0
				b.scale = Vector2.ONE
			b.set_meta("home", p)
			move_to(b, p, 0.0)
		var shade: Control = shades[id]
		shade.size = Vector2(px * 0.8, 22.0 * k())
		shade.position = Vector2(p.x - px * 0.4, p.y + px / 2.0 - 12.0 * k())
	if not _arrived:
		_arrived = true
		_arrive(from_tree)


## Once per question: things from a tree fall and bounce, the rest come up from the grass.
func _arrive(from_tree: Callable) -> void:
	var i := 0
	for id in _cards:
		var b: Control = _cards[id]
		var falls: bool = from_tree.call(id)
		var end := b.position
		b.pivot_offset = b.size / 2.0
		b.modulate.a = 0.0
		if falls:
			b.position.y -= 280.0 * k()
		else:
			b.scale = Vector2(0.2, 0.2)
		var t := b.create_tween().set_parallel()
		b.set_meta("arrive", t)
		t.finished.connect(func(): b.remove_meta("arrive"))
		t.tween_property(b, "modulate:a", 1.0, 0.2).set_delay(0.15 * i)
		if falls:
			t.tween_property(b, "position", end, 0.9).set_delay(0.15 * i).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		else:
			t.tween_property(b, "scale", Vector2.ONE, 0.6).set_delay(0.15 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		i += 1


## A right answer sets this; the lesson calls leave() after Racoon's praise, and only then he walks on
## (so he speaks first, then walks).
var walk_after := ""


## Called by the lesson after the praise, before the next question (or the end).
func leave() -> void:
	if walk_after == "":
		return
	var kept := walk_after
	walk_after = ""
	await walk_on(kept)


## After a right answer: the other things fade and stay behind on the grass while Racoon walks on.
func walk_on(kept: String) -> void:
	var s := stage()
	if s == null:
		return
	var dx := s.step_on_screen()
	for id in _cards:
		if id == kept:
			continue
		for n: Control in [_cards[id], shades.get(id)]:
			if n != null:   # a letter card has no shadow
				stay_behind(n, dx)
	await s.walk()


## A thing left on the grass: it slides back `dx` pixels with the ground while he walks, and fades.
func stay_behind(n: Control, dx: float) -> void:
	var t := n.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(n, "position:x", n.position.x - dx, SceneStage.WALK_TIME)
	t.tween_property(n, "modulate:a", 0.0, SceneStage.WALK_TIME * 0.6)


## The choice with this id.
func choice(id: String) -> Dictionary:
	for c in _item.get("choices", []):
		if str(c.id) == id:
			return c
	return {}


## Right: the thing is used up and the rest is gone, so nothing to colour. Wrong (second try): the colours.
func show_result(chosen: String, answer: String) -> void:
	if chosen == answer:
		_locked = true
		return
	super(chosen, answer)


## A picture button with no paper behind it (food on the grass, a thing to pick up). `drag` makes it a tile.
static func picture_button(c: Dictionary, px: float, drag: bool = true) -> ChunkyButton:
	var plain := c.duplicate()
	plain.erase("label")   # a listening task: no word under the picture
	var b := card(plain, Vector2(px, px), drag)
	b.bare = true
	return b


## The result colours for things with no paper: a tint instead of a coloured card.
func mark(c: Control, right: bool) -> void:
	c.modulate = (Palette.RIGHT if right else Palette.ALMOST).lightened(0.35)


## A soft round shadow on the grass under a thing.
class Shade:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			pts.append(size / 2.0 + Vector2(cos(a) * size.x / 2.0, sin(a) * size.y / 2.0))
		draw_colored_polygon(pts, Color(0.12, 0.32, 0.16, 0.25))
