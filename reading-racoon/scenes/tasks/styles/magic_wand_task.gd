extends ChoiceStyle
## Magic Wand Swap: a word and its picture, with one letter glowing. Drag a new letter onto
## it (or tap the letter) and the wand turns the word, and its picture, into a new one:
## bata -> baka. Without an old word it's the missing letter with a wand's sparkle.
## Content: a drag-letter item ("pattern" with one "_"), optional "from_word" / "from_picture".
## On the grove path Racoon found the thing: on a phone the letters go on top and the thing lies at the bottom,
## on the path (a laptop keeps the thing left of the word); right, he picks it up.

var _slot: DropSlot
var _picture: Control
var _holder: CenterContainer


func build(item: Dictionary) -> void:
	_holder = CenterContainer.new()
	_holder.resized.connect(func(): _holder.pivot_offset = _holder.size / 2)
	add_child(_holder)
	var first := str(item.get("from_picture", item.get("picture", "")))
	_show_picture(first)
	_holder.set_meta("target", true)
	var pattern: Array = Array(item.pattern) if item.pattern is Array else Array(str(item.pattern).split(""))
	var old := str(item.get("from_word", ""))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	for i in pattern.size():
		var ch := str(pattern[i])
		if ch == "_":
			_slot = DropSlot.new()
			_slot.dropped.connect(pick)
			if old.length() == pattern.size():
				_slot.set_hint(old[i])   # the letter the wand will change, faint
			_slot.set_color(Palette.PLUM)
			row.add_child(_slot)
		else:
			row.add_child(_letter_box(ch))
	var tiles := HBoxContainer.new()
	tiles.alignment = BoxContainer.ALIGNMENT_CENTER
	tiles.add_theme_constant_override("separation", 16)
	add_child(tiles)
	for c in item.choices:
		var t := LetterTile.new()
		t.letter = str(c.id)
		t.text = str(c.get("label", c.id))
		t.face_color = Palette.PLUM
		t.lift = 9
		t.custom_minimum_size = Vector2(120, 130)
		t.add_theme_font_override("font", ANDIKA)
		t.add_theme_font_size_override("font_size", 72)
		t.pressed.connect(pick.bind(str(c.id)))
		tiles.add_child(t)
		_cards[str(c.id)] = t
	if SceneStage.of(self) and not Kit.landscape():
		move_child(tiles, 0)
		move_child(_holder, -1)


func _show_picture(name: String) -> void:
	if _picture:
		_picture.queue_free()
	_picture = Icons.picture_rect(name, 170) if Icons.exists(name) else Control.new()
	_holder.add_child(_picture)


func picked(id: String) -> void:
	_slot.accepting = false
	_slot.show_letter(str(_cards[id].text))
	(_cards[id] as Control).modulate.a = 0.0


func unpicked(_id: String) -> void:
	_slot.clear()
	_slot.set_color(Palette.PLUM)
	_slot.accepting = true


## Right: the wand's sparkle and the new picture. Wrong: the right letter in green.
func show_result(chosen: String, answer: String) -> void:
	super(chosen, answer)
	_slot.show_letter(str(_cards[answer].text) if _cards.has(answer) else answer)
	_slot.set_color(Palette.RIGHT)
	var now := str(_item.get("picture", ""))
	if now != "" and now != str(_item.get("from_picture", now)):
		var t := create_tween()
		t.tween_property(_holder, "scale", Vector2(0.1, 0.1), 0.18)
		t.tween_callback(_show_picture.bind(now))
		t.tween_property(_holder, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	if chosen == answer:
		pop("sparkle")
	var spark := Icons.picture_rect("sparkles", 90)
	spark.position = Vector2(-50, -30)
	_holder.add_child(spark)
	if chosen == answer and SceneStage.of(self) and buddy():   # on the path: he picks the thing up
		await get_tree().create_timer(0.7).timeout
		if is_inside_tree():
			fly(_holder, buddy().get_global_rect().get_center())


func _letter_box(ch: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Palette.CARD, 20, 6))
	p.custom_minimum_size = Vector2(110, 130)
	var l := Label.new()
	l.text = ch
	l.theme_type_variation = &"ReadWord"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p
