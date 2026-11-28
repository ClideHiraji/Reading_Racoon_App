extends ChoiceStyle
## Read It, Make It Happen: read a sentence ("Ang pusa ay nasa ilalim ng mesa"), then drag the
## cat where the sentence says: on, under, beside or inside the table. Tapping a spot works too.
## Content: a tap-choice item with "sentence", "mover" (the picture you move), "picture" (the
## thing it goes by) and choices that each have a "spot": on | under | beside | inside.

const STAGE := Vector2(620, 420)
const ANCHOR := 190.0
const MOVER := Vector2(130, 130)
## Where each spot sits round the middle picture, as its centre.
const SPOTS := {"on": Vector2(310, 88), "under": Vector2(310, 360), "beside": Vector2(520, 230),
		"inside": Vector2(310, 236), "front": Vector2(110, 300)}

var _stage: Control
var _mover: LetterTile
var _zones := {}         # answer id -> DropZone


func build(item: Dictionary) -> void:
	var sentence := Kit.word_label(str(item.get("sentence", "")), 44)
	sentence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sentence.custom_minimum_size = Vector2(600, 0)
	sentence.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(sentence)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Kit.box(Palette.CARD, 28, 6, Vector4(8, 8, 8, 8)))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(frame)
	_stage = Control.new()
	_stage.custom_minimum_size = STAGE
	frame.add_child(_stage)
	var anchor := Icons.picture_rect(str(item.get("picture", "box")), ANCHOR)
	anchor.position = Vector2(310, 230) - Vector2(ANCHOR, ANCHOR) / 2
	anchor.size = Vector2(ANCHOR, ANCHOR)
	_stage.add_child(anchor)
	for c in item.choices:
		var z := DropZone.new()
		z.shape = "spot"
		z.custom_minimum_size = MOVER
		z.size = MOVER
		z.position = SPOTS.get(str(c.spot), Vector2(110, 120)) - MOVER / 2
		z.mouse_filter = Control.MOUSE_FILTER_STOP
		z.tooltip_text = str(c.get("label", c.spot))
		z.dropped.connect(func(_l): pick(str(c.id)))
		z.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				pick(str(c.id)))
		_stage.add_child(z)
		_zones[str(c.id)] = z
		_cards[str(c.id)] = z
	if str(item.get("picture", "")) in ["box", "house", "hut", "chest"]:
		_stage.move_child(anchor, _stage.get_child_count() - 1)   # "inside" hides behind its front
		anchor.modulate.a = 0.92
	# The picture to move waits in the corner.
	_mover = LetterTile.new()
	_mover.letter = "mover"
	_mover.card_style = true
	_mover.radius = 24
	_mover.custom_minimum_size = MOVER
	_mover.size = MOVER
	_mover.position = Vector2(20, 20)
	_mover.tooltip_text = "Move me"
	var pic := Icons.picture_rect(str(item.get("mover", "cat")), MOVER.x * 0.8)
	pic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_mover.add_child(pic)
	_stage.add_child(_mover)


## The picture hops to the spot the child chose.
func picked(id: String) -> void:
	for z in _zones.values():
		(z as DropZone).accepting = false
	_mover.modulate.a = 1.0
	var to: Vector2 = (_zones[id] as Control).position
	var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_mover, "position", to, 0.35)
	await t.finished


func unpicked(_id: String) -> void:
	for z in _zones.values():
		(z as DropZone).accepting = not (z as Control).has_meta("tried")
	create_tween().tween_property(_mover, "position", Vector2(20, 20), 0.3)


func show_result(chosen: String, answer: String) -> void:
	super(chosen, answer)
	if _zones.has(answer):
		_mover.modulate.a = 1.0
		create_tween().tween_property(_mover, "position", (_zones[answer] as Control).position, 0.3)
	for id in _zones:
		var z: DropZone = _zones[id]
		z.set_color(Palette.RIGHT if id == answer else Palette.ALMOST)


func mark(_c: Control, _right: bool) -> void:
	pass   # the spot's outline turns green or orange in show_result
