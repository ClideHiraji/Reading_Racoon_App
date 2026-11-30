extends VBoxContainer
## "Spin the Words" (Phonics, word families): a picture, a paper wheel of first sounds
## and a fixed word ending. Spin the wheel (or tap a sound); the sound that stops at the
## pointer builds the word and answers right away (no Check button).
## While it turns, the word shows each sound passing the pointer: cat, hat, mat...
## On the grove path the picture is on a wooden sign, the wheel on a stand and the word on a sign, all stuck in
## the ground (laptop: in a row; phone: the picture sign above the wheel and the word).

signal answered(answer: String, ms: int)

const ANDIKA := preload("res://assets/fonts/Andika-Bold.ttf")

var _item := {}
var _wheel: SpinWheel
var _onset: Label
var _started := 0
var _locked := false


func setup(item: Dictionary) -> void:
	_item = item
	_started = Time.get_ticks_msec()
	var path := SceneStage.of(self) != null
	var land := Kit.landscape()
	var row: HBoxContainer = %Row
	if item.has("picture") and path:
		var pic := Wood.sign(Wood.picture(str(item.picture), 150 if land else 200), 90 if land else 60)
		if land:
			row.add_child(pic)
		else:
			%Stage.add_child(pic)
	elif item.has("picture"):
		var card := PictureCard.new()
		card.setup(item.picture, "", 150.0, 2.5)
		%Stage.add_child(card)
	_wheel = SpinWheel.new()
	_wheel.picked.connect(_on_picked)
	_wheel.turning.connect(_on_turning)
	if path:
		row.add_child(_on_stand(_wheel))
	else:
		row.add_child(_wheel)
		row.add_child(_pointer())
	var word := HBoxContainer.new()
	word.add_theme_constant_override("separation", 6)
	_onset = _word_piece("?", Color(Palette.MANGO_DEEP, 0.45))
	word.add_child(_onset.get_parent())
	word.add_child(_word_piece(str(item.rime), Palette.INK).get_parent())
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(Wood.sign(word, 120) if path else word)
	_wheel.setup(item.choices.map(func(c): return c.get("label", c.id)))
	if path:   # everything stands on the same ground line
		add_theme_constant_override("separation", 16)
		row.add_theme_constant_override("separation", 30)
		for c: Control in row.get_children():
			c.size_flags_vertical = Control.SIZE_SHRINK_END


## The wheel on its stand in the ground, the pointer at its right.
func _on_stand(wheel: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(wheel)
	top.add_child(_pointer())
	v.add_child(top)
	var stand := Control.new()
	stand.custom_minimum_size = Vector2(0, 74)
	stand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stand.draw.connect(func():
		var x := wheel.size.x / 2.0
		stand.draw_rect(Rect2(x - 10.0, 0, 20, 56), Wood.EDGE)
		stand.draw_rect(Rect2(x - 54.0, 56, 108, 18), Wood.EDGE))
	v.add_child(stand)
	return v


func _pointer() -> Control:
	var p := Control.new()
	p.custom_minimum_size = Vector2(36, 60)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.draw.connect(func():
		p.draw_colored_polygon(PackedVector2Array([Vector2(0, 30), Vector2(34, 6), Vector2(34, 54)]),
				Palette.INK))
	return p


func _word_piece(text: String, color: Color) -> Label:
	var card := PanelContainer.new()
	var sb := PaperBox.new()
	sb.bg_color = Palette.CARD
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(Palette.SHADOW, 0.16)
	sb.shadow_offset = Vector2(0, 6)
	sb.shadow_size = 1
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	card.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", ANDIKA)
	l.add_theme_font_size_override("font_size", 64)
	l.add_theme_color_override("font_color", color)
	card.add_child(l)
	return l


## The sound passing the pointer, in a soft color until the wheel stops (-1: none yet).
func _on_turning(i: int) -> void:
	if _locked:
		return
	_onset.text = "?" if i < 0 else str(_item.choices[i].get("label", _item.choices[i].id))
	_onset.add_theme_color_override("font_color", Color(Palette.MANGO_DEEP, 0.45 if i < 0 else 0.75))


func _on_picked(i: int) -> void:
	if _locked:
		return
	_locked = true
	_wheel.locked = true
	_wheel.turn_to(i)
	var c: Dictionary = _item.choices[i]
	_onset.text = c.get("label", c.id)
	_onset.add_theme_color_override("font_color", Palette.INK)
	await get_tree().create_timer(0.55).timeout
	answered.emit(str(c.id), Time.get_ticks_msec() - _started)


## Second try: the sound already tried is greyed out and the wheel turns again.
func try_again(chosen: String) -> void:
	for i in _item.choices.size():
		if str(_item.choices[i].id) == chosen:
			_wheel.grey_out(i)
	_onset.text = "?"
	_onset.add_theme_color_override("font_color", Color(Palette.MANGO_DEEP, 0.45))
	_started = Time.get_ticks_msec()
	_locked = false
	_wheel.locked = false


func show_result(chosen: String, answer: String) -> void:
	var right := answer
	for c in _item.choices:
		if str(c.id) == answer:
			right = c.get("label", c.id)
	_onset.text = right
	var ok := chosen == answer
	_onset.add_theme_color_override("font_color", Palette.readable(Palette.deep(Palette.RIGHT)))
	var card: PanelContainer = _onset.get_parent()
	var sb: PaperBox = card.get_theme_stylebox("panel").duplicate()
	sb.bg_color = Palette.pale(Palette.RIGHT if ok else Palette.ALMOST, 0.7)
	card.add_theme_stylebox_override("panel", sb)


func answer_text(answer: String) -> String:
	for c in _item.choices:
		if str(c.id) == answer:
			return "%s%s" % [c.get("label", c.id), _item.rime]
	return answer
