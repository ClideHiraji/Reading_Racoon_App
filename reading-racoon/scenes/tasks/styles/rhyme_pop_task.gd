extends SceneStyle
## Rhyme Pop on the meadow: the picture (no word; tap it to hear its word again, a pointing hand shows how)
## stands on the grass, the rhyme balloons float over the meadow on strings and sway in the wind, and Racoon
## stands with a pebble. Tap a balloon: he throws the pebble, it pops (burst pieces and a pop). Wrong: that
## balloon is gone. Right: its word drops into his hands, the other balloons drift up and fade, he walks on.
## Content: a rhyme item (a picture and word, answers with words and maybe pictures).
## Debug by hand: _balloons[id].position / rotation show a balloon's sway.

const COLOURS := [Color("74a6cb"), Color("e9801f"), Color("ffc918"), Color("6aab4c")]

var _balloons := {}   # answer id -> Balloon
var _picture: ChunkyButton
var _hand: TextureRect
var _pebble: Control
var _word: Control     # the caught word card


func build(item: Dictionary) -> void:
	make_field()
	_picture = ChunkyButton.new()
	_picture.card_style = true
	_picture.radius = 18
	var pic := Icons.picture_rect(str(item.get("picture", "")), 150.0)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.add_child(pic)
	_picture.tooltip_text = "Hear it again"
	_picture.pressed.connect(func():
		_hand.hide()
		var speech := get_node_or_null("/root/Speech")   # looked up: tests load styles without the autoloads
		if speech:
			speech.say(str(item.get("word", item.get("audio", {}).get("value", ""))), lang()))
	field.add_child(_picture)
	_hand = Icons.picture_rect("point_hand", 64.0)
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(_hand)
	var bob := _hand.create_tween().set_loops()
	bob.tween_property(_hand, "position:y", 10.0, 0.5).as_relative().set_trans(Tween.TRANS_SINE)
	bob.tween_property(_hand, "position:y", -10.0, 0.5).as_relative().set_trans(Tween.TRANS_SINE)
	var i := 0
	for c in item.choices:
		var id := str(c.id)
		var b := PopBalloon.new()
		b.colour = COLOURS[i % COLOURS.size()]
		b.setup(c)
		b.pressed.connect(pick.bind(id))
		field.add_child(b)
		_balloons[id] = b
		_cards[id] = b
		i += 1
	_pebble = Shade.new()   # a little grey stone (drawn like a shadow, then tinted)
	_pebble.modulate = Color(2.2, 2.0, 1.9, 0.0)
	field.add_child(_pebble)
	_word = PanelContainer.new()
	_word.add_theme_stylebox_override("panel", _word_box())
	var l := Kit.word_label(_answer_word(), 32)
	_word.add_child(l)
	_word.modulate.a = 0.0
	field.add_child(_word)


static func _word_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.RIGHT
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	return sb


func _answer_word() -> String:
	var c := choice(str(_item.get("answer", "")))
	return str(c.get("label", c.get("say", "")))


func layout() -> void:
	var s := stage()
	var kk := k()
	var land := Kit.landscape()
	var ground := to_field(s.ground_at(0.0)).y if s else field.size.y - 20.0
	if s:   # Racoon stands just right of the picture
		s.stand(s.size.x * (0.27 if land else 0.17))
	var who := racoon()
	var pw := (210.0 if land else 190.0) * kk
	var ph := pw * 1.1
	_picture.size = Vector2(pw, ph)
	_picture.position = Vector2(20.0 * kk, (ground - ph) if land else (ground - ph - 320.0 * kk))
	_hand.size = Vector2(64.0, 64.0) * kk
	_hand.position = _picture.position + Vector2(pw * 0.45, ph - 30.0 * kk)
	var bw := (160.0 if land else 140.0) * kk
	var ids: Array = _balloons.keys()
	var left := (to_field(who.get_global_rect().end).x + 40.0 * kk) if (s and who) else pw + 60.0 * kk
	for i in ids.size():
		var b: PopBalloon = _balloons[ids[i]]
		b.size = Vector2(bw, bw * 1.1 + 60.0 * kk)   # the balloon and its string
		var p: Vector2
		if land:
			var room := (field.size.x - left - 20.0) / ids.size()
			p = Vector2(left + room * (i + 0.5) - bw / 2.0, ground - b.size.y - (40.0 + (i % 2) * 28.0) * kk)
		else:
			var room := (field.size.x - left - 20.0) / 2.0
			p = Vector2(left + room * (i % 2 + 0.5) - bw / 2.0, ground - b.size.y - (1 - i / 2) * b.size.y * 1.05)
		if not b.has_meta("gone"):
			b.position = p
		b.home = p
		b.pivot_offset = Vector2(bw / 2.0, b.size.y)   # it sways around the end of its string
		b.sway()
	_pebble.size = Vector2(30, 30) * kk


## The pebble flies from his paw to the balloon; it pops. Right: its word drops into his hands.
func picked(id: String) -> void:
	var b: PopBalloon = _balloons[id]
	var ok := id == str(_item.get("answer", ""))
	var who := racoon()
	b.still()
	var hand := field.size / 2.0
	if who:
		var r := who.get_global_rect()
		hand = to_field(r.position + r.size * Vector2(0.72, 0.45))
		var lean := who.create_tween()
		lean.tween_property(who, "rotation_degrees", -8.0, 0.15)
		lean.tween_property(who, "rotation_degrees", 0.0, 0.3)
	var target := b.position + Vector2(b.size.x / 2.0, b.size.x * 0.55)
	_pebble.position = hand - _pebble.size / 2.0
	_pebble.modulate.a = 1.0
	var t := _pebble.create_tween()
	t.tween_property(_pebble, "position", target - _pebble.size / 2.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await t.finished
	_pebble.modulate.a = 0.0
	b.burst()
	pop("balloon")
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return
	if ok:
		_word.position = target - _word.size / 2.0
		_word.modulate.a = 1.0
		var drop := _word.create_tween()
		drop.tween_property(_word, "position", hand + Vector2(-_word.size.x / 2.0, 40.0 * k()), 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		await drop.finished
		walk_after = id   # he walks on after his praise (leave())


## After the praise: the other balloons drift up and fade, the picture fades, and he walks on.
func leave() -> void:
	if walk_after == "":
		return
	var id := walk_after
	walk_after = ""
	for other in _balloons:
		if other != id and not (_balloons[other] as PopBalloon).has_meta("gone"):
			var up := (_balloons[other] as Control).create_tween().set_parallel()
			up.tween_property(_balloons[other], "position:y", -60.0 * k(), SceneStage.WALK_TIME).as_relative()
			up.tween_property(_balloons[other], "modulate:a", 0.0, SceneStage.WALK_TIME * 0.7)
	_picture.create_tween().tween_property(_picture, "modulate:a", 0.0, 0.5)
	var s := stage()
	if s:
		await s.walk()


## A wrong balloon is popped and gone (it can't be picked again).
func unpicked(_id: String) -> void:
	pass


func try_again(chosen: String) -> void:
	if _cards.has(chosen):
		(_cards[chosen] as Control).set_meta("tried", true)
		(_cards[chosen] as Control).hide()
	_started = Time.get_ticks_msec()
	_locked = false


## A balloon on a string: its picture and word inside, swaying in the wind until it's picked.
class PopBalloon:
	extends BaseButton

	var colour := Color.WHITE
	var home := Vector2.ZERO
	var _sway: Tween

	func setup(c: Dictionary) -> void:
		focus_mode = Control.FOCUS_NONE
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.name = "Box"
		add_child(box)
		var picture := str(c.get("picture", ""))
		if Icons.has_picture(picture):
			box.add_child(Icons.picture_rect(picture, 70.0))
		if c.has("label"):
			box.add_child(Kit.word_label(str(c.label), 32))
		resized.connect(func():
			box.position = Vector2(0, 0)
			box.size = Vector2(size.x, size.x * 1.05))

	func _draw() -> void:
		var w := size.x
		var h := w * 1.1
		var pts := PackedVector2Array()
		for i in 40:
			var a := TAU * i / 40.0
			pts.append(Vector2(w / 2.0 + cos(a) * w / 2.0, h / 2.0 + sin(a) * h / 2.0))
		draw_colored_polygon(pts, colour)
		draw_line(Vector2(w / 2.0, h), Vector2(w / 2.0, size.y), Color(0.23, 0.16, 0.12, 0.55), 3.0, true)

	## Swaying in the wind (each balloon at its own pace), around the end of its string.
	func sway() -> void:
		if _sway or has_meta("gone"):
			return
		var pace := randf_range(3.0, 4.6)
		_sway = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_sway.tween_property(self, "rotation_degrees", 7.0, pace / 2.0)
		_sway.tween_property(self, "rotation_degrees", -7.0, pace / 2.0)

	func still() -> void:
		if _sway:
			_sway.kill()
			_sway = null
		rotation_degrees = 0.0

	## Pops: a quick swell and burst pieces in its colour, then it's gone.
	func burst() -> void:
		set_meta("gone", true)
		disabled = true
		var bits := CPUParticles2D.new()
		bits.one_shot = true
		bits.amount = 18
		bits.lifetime = 0.5
		bits.explosiveness = 1.0
		bits.spread = 180.0
		bits.initial_velocity_min = 160.0
		bits.initial_velocity_max = 260.0
		bits.gravity = Vector2(0, 400)
		bits.scale_amount_min = 4.0
		bits.scale_amount_max = 7.0
		bits.color = colour
		bits.position = Vector2(size.x / 2.0, size.x * 0.55)
		get_parent().add_child(bits)
		bits.position += position
		bits.emitting = true
		bits.finished.connect(bits.queue_free)
		var t := create_tween().set_parallel()
		t.tween_property(self, "scale", Vector2(1.4, 1.4), 0.15)
		t.tween_property(self, "modulate:a", 0.0, 0.15)
