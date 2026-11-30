extends VBoxContainer
## Put-it-in-order task: build a word from syllable tiles (or from letter tiles: Letter Jumble),
## a sentence from word tiles, or put story events in order.
## Tap a tile to put it in the next empty slot, or drag it to any slot (a full slot
## gives its tile back). Tap a placed tile to take it back.
## The answer is the tile keys joined with "|", sent once every slot is full.

signal answered(answer: String, ms: int)

const ANDIKA := preload("res://assets/fonts/Andika-Bold.ttf")

var _item := {}
var _variant := "sentence"         # syllables | letters | sentence | sequence
var look := ""                     # "train": Syllable Train's engine and rails (set before setup)
var _slot_box: Container
var _slots: Array[Control] = []
var _placed: Array = []            # tile key per slot, "" when empty
var _tiles := {}                   # key -> ChunkyButton
var _started := 0
var _locked := false


func setup(item: Dictionary) -> void:
	_item = item
	_variant = item.get("variant", "sentence")
	_started = Time.get_ticks_msec()
	if item.has("picture"):
		var card := PictureCard.new()
		card.setup(item.picture, "", 150.0, -2.0)
		%Stage.add_child(card)
	else:
		%Stage.hide()
	var tiles: Array = item.tiles.duplicate()
	var keys := tiles.map(func(t): return QuestionBank.tile_key(t))
	_placed.resize(tiles.size())
	_placed.fill("")
	var slot_box := _box()
	_slot_box = slot_box
	if look == "train":
		%SlotsHolder.add_child(_rails())
	%SlotsHolder.add_child(slot_box)
	if look == "train":
		slot_box.add_child(_engine())
	for i in tiles.size():
		var slot := _slot(i)
		slot_box.add_child(slot)
		_slots.append(slot)
	# Shuffle the tiles, but never show them already in the right order.
	var order := range(tiles.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(item.id)
	for attempt in 6:
		_shuffle(order, rng)
		if order != range(tiles.size()):
			break
	var tile_box := _box()
	%TilesHolder.add_child(tile_box)
	for i in order:
		var t = tiles[i]
		var key: String = keys[i]
		var b := _tile_button(t)
		b.pressed.connect(_on_tile.bind(key))
		tile_box.add_child(b)
		_tiles[key] = b


func _box() -> Container:
	if _variant == "sequence":
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 14)
		return v
	var f := HFlowContainer.new()
	f.alignment = FlowContainer.ALIGNMENT_CENTER
	f.add_theme_constant_override("h_separation", 12)
	f.add_theme_constant_override("v_separation", 14)
	return f


func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _tile_text(t) -> String:
	return str(t.text) if t is Dictionary else str(t)


func _tile_button(t) -> ChunkyButton:
	var b := LetterTile.new()
	b.letter = QuestionBank.tile_key(t)
	b.face_color = Palette.BLUE if _variant != "sequence" else Palette.CARD
	b.card_style = _variant == "sequence"
	b.lift = 8
	b.text = _tile_text(t)
	b.add_theme_font_override("font", ANDIKA)
	match _variant:
		"syllables":
			b.add_theme_font_size_override("font_size", 64)
			b.custom_minimum_size = Vector2(150, 120)
		"letters":
			b.add_theme_font_size_override("font_size", 64)
			b.custom_minimum_size = Vector2(110, 120)
		"sentence":
			b.add_theme_font_size_override("font_size", 44)
			b.custom_minimum_size = Vector2(110, 96)
		_:
			b.add_theme_font_size_override("font_size", 32)
			b.custom_minimum_size = Vector2(620, 96)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if t is Dictionary and t.has("picture"):
				b.full_color = true   # the picture in its own colours, drawn beside the words
				b.icon_name = str(t.picture)
				b.icon_px = 56
	return b


## An empty slot: a dashed paper outline, numbered for story events.
func _slot(i: int) -> Control:
	var s := DropSlot.new()
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	s.gui_input.connect(_on_slot_input.bind(i))
	s.dropped.connect(_on_drop.bind(i))
	match _variant:
		"syllables":
			s.custom_minimum_size = Vector2(150, 120)
		"letters":
			s.custom_minimum_size = Vector2(110, 120)
		"sentence":
			s.custom_minimum_size = Vector2(110, 96)
		_:
			s.custom_minimum_size = Vector2(620, 96)
	s.set_hint(str(i + 1) if _variant == "sequence" else "")
	return s


func _on_tile(key: String) -> void:
	if _locked:
		return
	var i := _placed.find("")
	if i >= 0:
		_place(i, key)


## A tile dragged to slot `i`; a tile already there goes back to the tray.
func _on_drop(key: String, i: int) -> void:
	if _locked:
		_tiles[key].modulate.a = 1.0
		return
	if _placed[i] != "":
		_tiles[_placed[i]].visible = true
	_place(i, key)


func _place(i: int, key: String) -> void:
	_placed[i] = key
	_tiles[key].visible = false
	_tiles[key].modulate.a = 1.0   # a dragged tile hid itself while in the finger
	_slots[i].show_tile(_tiles[key].text, _variant)
	if _placed.find("") < 0:
		_locked = true
		for s in _slots:
			s.accepting = false
		await get_tree().create_timer(0.35).timeout
		answered.emit("|".join(_same_text_as_answer()), Time.get_ticks_msec() - _started)


## The placed keys, but a tile that looks like the right one in its slot (the second "na" of banana,
## the second "the") counts as that one, so look-alike tiles can swap places.
func _same_text_as_answer() -> Array:
	var right := str(_item.answer).split("|")
	var texts := {}
	for t in _item.tiles:
		texts[QuestionBank.tile_key(t)] = _tile_text(t)
	var out := []
	for i in _placed.size():
		var k: String = _placed[i]
		out.append(right[i] if i < right.size() and texts.get(k, k) == texts.get(right[i], right[i]) else k)
	return out


func _on_slot_input(event: InputEvent, i: int) -> void:
	if _locked or _placed[i] == "":
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_tiles[_placed[i]].visible = true
		_placed[i] = ""
		_slots[i].clear()


## Second try: every tile goes back so the child can build it again.
func try_again(_chosen: String) -> void:
	for i in _slots.size():
		_placed[i] = ""
		_slots[i].clear()
		_slots[i].accepting = true
	for b in _tiles.values():
		b.visible = true
		b.modulate.a = 1.0
	_started = Time.get_ticks_msec()
	_locked = false


## Shows the right order in the slots: green where the child was right,
## mango where the tile was in the wrong place.
func show_result(chosen: String, answer: String) -> void:
	var right := answer.split("|")
	var mine := chosen.split("|")
	var texts := {}
	for t in _item.tiles:
		texts[QuestionBank.tile_key(t)] = _tile_text(t)
	for i in _slots.size():
		_slots[i].show_tile(texts.get(right[i], right[i]), _variant)
		_slots[i].set_color(Palette.RIGHT if i < mine.size() and mine[i] == right[i] else Palette.ALMOST)
	for b in _tiles.values():
		b.visible = false
	if look == "train" and chosen == answer:
		# Right: the train toots off down the rails.
		var t := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_interval(0.5)
		t.tween_property(_slot_box, "position:x", _slot_box.position.x + 900.0, 0.9)


## Syllable Train's engine, at the front of the cars.
func _engine() -> Control:
	var e := Control.new()
	e.custom_minimum_size = Vector2(150, 120)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e.draw.connect(func():
		var body := Rect2(Vector2(10, 40), Vector2(120, 60))
		var cab := Rect2(Vector2(70, 8), Vector2(60, 50))
		e.draw_rect(Rect2(body.position + Vector2(0, 6), body.size), Palette.SHADOW)
		e.draw_rect(body, Palette.CORAL)
		e.draw_rect(cab, Palette.CORAL_DEEP)
		e.draw_rect(Rect2(Vector2(84, 18), Vector2(32, 24)), Palette.SKY)
		e.draw_rect(Rect2(Vector2(22, 14), Vector2(20, 28)), Palette.INK_SOFT)
		for x in [36.0, 100.0]:
			Smooth.circle(e, Vector2(x, 104), 15, Palette.INK)
			Smooth.circle(e, Vector2(x, 104), 6, Palette.MANGO))
	return e


## Rails under the cars.
func _rails() -> Control:
	var r := Control.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.draw.connect(func():
		var y := r.size.y - 6
		r.draw_line(Vector2(0, y), Vector2(r.size.x, y), Palette.NIPA_DEEP, 6.0)
		var x := 10.0
		while x < r.size.x:
			r.draw_line(Vector2(x, y - 8), Vector2(x, y + 6), Palette.NIPA, 8.0)
			x += 40.0)
	return r


## The answer in words, for the feedback sheet.
func answer_text(answer: String) -> String:
	var texts := {}
	for t in _item.tiles:
		texts[QuestionBank.tile_key(t)] = _tile_text(t)
	var parts := Array(answer.split("|")).map(func(k): return texts.get(k, k))
	match _variant:
		"syllables":
			return "-".join(parts)
		"letters":
			return "".join(parts)
		"sequence":
			return "  ".join(range(parts.size()).map(func(i): return "%d. %s" % [i + 1, parts[i]]))
	return " ".join(parts)
