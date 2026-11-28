extends ChoiceStyle
## What Happens Next?: the story on a strip of two paper panels, the second one a "?".
## Pick a panel below and it slides into the "?" to finish the strip.
## Content: a tap-choice story question (literal comprehension) with a passage.

const PANEL := Vector2(250, 190)

var _blank: PanelContainer


func build(item: Dictionary) -> void:
	var strip := HBoxContainer.new()
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 16)
	add_child(strip)
	var first := PanelContainer.new()
	first.add_theme_stylebox_override("panel", Kit.box(Palette.CARD, 20, 6, Vector4(8, 8, 8, 8)))
	first.custom_minimum_size = PANEL
	var scene := PaperScenery.new()
	scene.scene = _passage_scene()
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	first.add_child(scene)
	strip.add_child(first)
	_blank = PanelContainer.new()
	_blank.add_theme_stylebox_override("panel", Kit.box(Palette.pale(Palette.MANGO, 0.8), 20, 0, Vector4(8, 8, 8, 8)))
	_blank.custom_minimum_size = PANEL
	var q := Kit.label("?", 96, Palette.MANGO_DEEP, true)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_blank.add_child(q)
	strip.add_child(_blank)
	var choices: Array = item.choices
	var pictures := choices.all(func(c): return Icons.exists(str(c.get("picture", ""))))
	var grid := GridContainer.new()
	grid.columns = 1 if not pictures else mini(choices.size(), 3)
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(grid)
	for c in choices:
		var size := Vector2(200, 180) if pictures else Vector2(620, _row_h(str(c.get("label", ""))))
		var b := card(c, size, false, 40 if pictures else 32)
		b.pressed.connect(pick.bind(str(c.id)))
		grid.add_child(b)
		_cards[str(c.id)] = b


static func _row_h(text: String) -> float:
	return 96.0 if text.length() <= 30 else 140.0


func _passage_scene() -> String:
	var bank: QuestionBank = get_node("/root/GameState").bank
	var p := bank.passage(str(_item.get("passage", "")))
	return str(p.get("scene", SkillCatalog.world(int(_item.get("level", 3))).scene))


## The chosen panel's picture fills the "?".
func picked(id: String) -> void:
	var b: Control = _cards[id]
	await fly(b, _blank.get_global_rect().get_center(), 0.35)
	b.modulate.a = 1.0
	var c := _choice(id)
	for child in _blank.get_children():
		child.hide()
	if Icons.exists(str(c.get("picture", ""))):
		var pic := Icons.picture_rect(str(c.picture), 130)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_blank.add_child(pic)
	else:
		var l := Kit.label(str(c.get("label", "")), 26)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_blank.add_child(l)


func unpicked(_id: String) -> void:
	for child in _blank.get_children():
		if child.visible:
			child.queue_free()
		else:
			child.show()


func _choice(id: String) -> Dictionary:
	for c in _item.choices:
		if str(c.id) == id:
			return c
	return {}
