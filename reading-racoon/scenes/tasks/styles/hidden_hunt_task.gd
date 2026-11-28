extends ChoiceStyle
## Hidden Picture Hunt: a busy paper scene of the world, with the answers hiding among
## its trees, clouds and fish. Listen for the word and tap the picture.
## The answers have no labels; the word to find is on the speaker card.
## Content: a tap-choice item whose answers all have pictures.

const FIELD := Vector2(640, 440)
const PIC := 118.0
## Where answers and decoys hide in the field (left, top). Answers take the first spots.
const SPOTS := [Vector2(40, 60), Vector2(450, 40), Vector2(250, 250), Vector2(500, 290),
		Vector2(60, 300), Vector2(260, 40), Vector2(400, 170), Vector2(130, 180)]
const DECOYS := ["tree", "cloud", "palm", "sun", "waves", "mountain"]


func build(item: Dictionary) -> void:
	var top := _word_card(item)
	if top:
		add_child(top)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Kit.box(Palette.CARD, 28, 6, Vector4(10, 10, 10, 10)))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(frame)
	var field := Control.new()
	field.custom_minimum_size = FIELD
	field.clip_contents = true
	frame.add_child(field)
	var scenery := PaperScenery.new()
	scenery.scene = _scene_name()
	scenery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(scenery)
	var choices: Array = item.choices.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(item.get("id", "")))
	var spots := SPOTS.duplicate()
	for i in range(spots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = spots[i]
		spots[i] = spots[j]
		spots[j] = tmp
	var n := 0
	for c in choices:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.tooltip_text = "Is it here?"
		b.custom_minimum_size = Vector2(PIC, PIC)
		b.size = Vector2(PIC, PIC)
		b.position = spots[n]
		b.rotation_degrees = rng.randf_range(-12, 12)
		b.pivot_offset = b.size / 2
		var pic := Icons.picture_rect(str(c.picture), PIC)
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(pic)
		b.pressed.connect(pick.bind(str(c.id)))
		field.add_child(b)
		_cards[str(c.id)] = b
		n += 1
	# Scenery pictures that aren't answers, half hidden, to look through.
	var used := choices.map(func(c): return str(c.picture))
	for d in DECOYS:
		if n >= spots.size():
			break
		if d in used or not Icons.has_picture(d):
			continue
		var r := Icons.picture_rect(d, PIC * 0.8)
		r.position = spots[n] + Vector2(10, 10)
		r.size = Vector2(PIC, PIC) * 0.8
		r.modulate.a = 0.55
		field.add_child(r)
		field.move_child(r, 1)   # behind the answers
		n += 1


## The word to find, on a speaker card (never the picture, or it gives the answer away).
func _word_card(item: Dictionary) -> Control:
	var audio: Dictionary = item.get("audio", {})
	var text := str(audio.get("value", item.get("word", "")))
	if text == "":
		var right: Dictionary = {}
		for c in item.choices:
			if str(c.id) == str(item.answer):
				right = c
		text = str(right.get("say", right.get("label", "")))
	return speaker_card(text, lang()) if text != "" else null


func _scene_name() -> String:
	return SkillCatalog.world(int(_item.get("level", 2))).scene


func mark(c: Control, right: bool) -> void:
	var ring := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Palette.RIGHT if right else Palette.ALMOST
	sb.set_border_width_all(8)
	sb.set_corner_radius_all(int(PIC))
	ring.add_theme_stylebox_override("panel", sb)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.offset_left = -12
	ring.offset_top = -12
	ring.offset_right = 12
	ring.offset_bottom = 12
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(ring)
