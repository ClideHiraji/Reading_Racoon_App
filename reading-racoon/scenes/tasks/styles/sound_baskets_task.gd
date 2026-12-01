extends SceneStyle
## Sound Baskets: Racoon walks along the river with his basket beside him; its tag shows the sound. Things lie
## on the grass ahead. Put the one that starts with the sound into the basket: drag it there or tap it. It
## hangs over the basket, then drops in. Right: the basket hops with a happy face and keeps it, the rest fades
## and Racoon walks on. Wrong: the basket shakes with a sad face and tosses it back.
## Content: a tap-choice item whose answers all have pictures and whose audio is a sound.
## Debug by hand: _face.texture shows which basket face is up.

const THING_PX := {"laptop": 120.0, "phone": 150.0}
const BASKET_PX := 210.0   # its width in the art's pixels

var _zone: DropZone
var _basket: Control   # the basket picture, its face, and the sound tag
var _face: TextureRect


func build(item: Dictionary) -> void:
	make_field()
	add_grass_things(_px())
	_basket = Control.new()
	_basket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(_basket)
	_face = Icons.picture_rect("basket_calm", 10.0)
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_basket.add_child(_face)
	var audio: Dictionary = item.get("audio", {})
	var tag := Kit.label(str(audio.get("value", item.get("word", ""))), 38, Palette.INK, true)
	tag.name = "Tag"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF   # wrapping made the tag a thin strip
	var paper := PanelContainer.new()
	paper.name = "TagPaper"
	paper.add_theme_stylebox_override("panel", _tag_box())
	paper.add_child(tag)
	_basket.add_child(paper)
	_zone = DropZone.new()
	_zone.shape = "spot"
	_zone.modulate.a = 0.0
	_zone.dropped.connect(_on_drop)
	field.add_child(_zone)
	field.move_child(_zone, 0)   # under the things, so it never takes their taps


static func _tag_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.CARD
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	return sb


func _px() -> float:
	return THING_PX["laptop" if Kit.landscape() else "phone"] * k()


func layout() -> void:
	var who := racoon()
	var bw := BASKET_PX * k()
	var bh := bw * 250.0 / 300.0
	var s := stage()
	var ground := to_field(s.ground_at(0.0)).y if s else field.size.y - 20.0
	var bx := (to_field(who.get_global_rect().end).x + 10.0 * k()) if (s and who) else 20.0
	_basket.position = Vector2(bx, ground - bh + 6.0 * k())
	_basket.size = Vector2(bw, bh)
	_basket.pivot_offset = Vector2(bw / 2.0, bh)
	var paper: Control = _basket.get_node("TagPaper")
	paper.position = Vector2(bw / 2.0 - paper.size.x / 2.0, -6.0 * k())
	_zone.position = _basket.position - Vector2(0, 40.0 * k())
	_zone.size = _basket.size + Vector2(0, 40.0 * k())
	var over := to_field(who.get_global_rect().end).x + 10.0 * k() if (s and who) else bx   # the upper row can go over the basket
	lay_on_grass(bx + bw + 40.0 * k(), _px(), func(_id): return false, over)


var _dropped := false   # this pick came from a drag onto the basket (no trip over it)


func _on_drop(id: String) -> void:
	_dropped = true
	pick(id)   # picked() reads _dropped before its first wait
	_dropped = false


func _set_face(face: String) -> void:
	_face.texture = Icons.picture_tex("basket_" + face)


## Over the basket, into it, then the basket reacts: right, a happy hop and he walks on; wrong, a sad shake
## and the thing is tossed out and flies back to its spot.
func picked(id: String) -> void:
	var b: Control = _cards[id]
	var ok := id == str(_item.get("answer", ""))
	_zone.accepting = false
	b.modulate = Color.WHITE
	b.set_meta("busy", true)
	b.z_index = 5
	(shades[id] as Control).hide()
	var mouth := _basket.position + Vector2(_basket.size.x / 2.0, _basket.size.y * 0.25)
	await move_to(b, mouth - Vector2(0, _px() * 0.5), 0.0 if _dropped else 0.38, 0.7)   # a drag is already there
	var t := b.create_tween().set_parallel()
	t.tween_property(b, "position", mouth + Vector2(0, _basket.size.y * 0.2) - b.size / 2.0, 0.42)
	t.tween_callback(pop.bind("drop")).set_delay(0.35)   # as it lands in the basket
	t.tween_property(b, "scale", Vector2(0.3, 0.3), 0.42)
	t.tween_property(b, "modulate:a", 0.0, 0.42)
	await t.finished
	if not is_inside_tree():
		return
	if ok:
		_set_face("happy")
		var hop := _basket.create_tween()
		hop.tween_property(_basket, "position:y", _basket.position.y - 26.0 * k(), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hop.tween_property(_basket, "position:y", _basket.position.y, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		await hop.finished
		walk_after = id   # he walks on after his praise (leave())
	else:
		_set_face("sad")
		var shake := _basket.create_tween()
		for a in [-9.0, 8.0, -6.0, 4.0, 0.0]:
			shake.tween_property(_basket, "rotation_degrees", a, 0.1)
		await shake.finished
		b.modulate.a = 1.0
		await move_to(b, _basket.position + Vector2(_basket.size.x + 60.0 * k(), -60.0 * k()), 0.38, 0.7)
		await move_to(b, spots[id], 0.45, 1.0)
		_set_face("calm")
		(shades[id] as Control).show()
		b.remove_meta("busy")
		b.z_index = 0
		_zone.accepting = true
