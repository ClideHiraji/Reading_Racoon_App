extends VBoxContainer
## Put-it-in-order task: build a word from syllable tiles (or from letter tiles: Letter Jumble),
## a sentence from word tiles, or put story events in order.
## Tap a tile to put it in the next empty slot, or drag it to any slot (a full slot
## gives its tile back). Tap a placed tile to take it back.
## The answer is the tile keys joined with "|", sent once every slot is full.
## On the grove path: Letter Jumble lays the found thing beside the word (laptop) or under it (phone), and
## Syllable Train becomes a station (see "the station" below).

signal answered(answer: String, ms: int)

const ANDIKA := preload("res://assets/fonts/Andika-Bold.ttf")
const SPEECH := preload("res://scripts/autoload/speech.gd")
## Story Shuffle's cue words beside the slots, like Grade 1 sequencing boards: 3 events read
## FIRST, NEXT, LAST; 4 add THEN; 5 add AFTER THAT. Filipino and Bisaya use the DepEd Una / Sunod / Huli words.
const CUES := {
	"en": ["FIRST", "NEXT", "THEN", "AFTER THAT", "LAST"],
	"fil": ["UNA", "SUNOD", "PAGKATAPOS", "SAKA", "HULI"],
	"bis": ["UNA", "SUNOD", "DAYON", "HUMAN", "KATAPUSAN"],
}

var _item := {}
var _variant := "sentence"         # syllables | letters | sentence | sequence
var look := ""                     # "train": Syllable Train's engine and rails (set before setup)
var _slot_box: Container
var _slots: Array[Control] = []
var _placed: Array = []            # tile key per slot, "" when empty
var _tiles := {}                   # key -> ChunkyButton
var _started := 0
var _locked := false
var _over := false                 # the question is over (right, or the answer shown): leave() moves on


func setup(item: Dictionary) -> void:
	_item = item
	_variant = item.get("variant", "sentence")
	_started = Time.get_ticks_msec()
	var path := SceneStage.of(self) != null
	var station := path and look == "train" and _variant == "syllables"
	if station:
		_build_station()
	elif item.has("picture") and path:   # the thing Racoon found lies on the path: no card
		%Stage.add_child(Icons.picture_rect(str(item.picture), 150))
	elif item.has("picture"):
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
	if look == "train" and not station:
		%SlotsHolder.add_child(_rails())
	if not station:
		%SlotsHolder.add_child(slot_box)
	if look == "train" and not station:
		slot_box.add_child(_engine())
	for i in tiles.size():
		var slot := _slot(i)
		if station:
			slot.fill = PART   # a placed part rides in its car in the same light wood
			_train.add_child(_Car.new(slot))
		elif _variant == "sequence":
			slot_box.add_child(_cue_row(cue(i, tiles.size(), str(item.get("language", "en"))), i, slot))
		else:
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
		if station:   # each part waits in its own wooden box
			var box := _PartBox.new(b)
			_field.add_child(box)
			_boxes.append(box)
		else:
			tile_box.add_child(b)
		_tiles[key] = b
	if station:
		_arrive.call_deferred()
	elif path and _variant == "letters":
		_found_layout()


## Letter Jumble on the path: laptop, the found thing left of the word (its letters under the boxes); phone, the
## letters, the boxes, then the thing at the bottom, on the path.
func _found_layout() -> void:
	%TilesHolder.custom_minimum_size.y = %TilesHolder.get_combined_minimum_size().y   # no jump when all are placed
	if not Kit.landscape():
		move_child(%TilesHolder, 0)
		move_child(%Stage, -1)
		return
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	add_child(row)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 22)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	%Stage.reparent(row, false)
	row.add_child(col)
	%SlotsHolder.reparent(col, false)
	%TilesHolder.reparent(col, false)


func _box() -> Container:
	if SceneStage.of(self):   # on the path the word stays on one line (the lesson sizes it to sit beside Racoon)
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 12)
		return h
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
	if look == "train":
		b.face_color = PART   # the train's parts are light wood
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


## The cue word for event `i` of `n` in the item's language: the last slot always says LAST.
static func cue(i: int, n: int, language: String) -> String:
	var words: Array = CUES[SPEECH.base_lang(language)]
	return words[-1] if i == n - 1 else words[mini(i, words.size() - 2)]


## A story event's slot with its cue on the left: the number and FIRST / NEXT / LAST on a mango tag.
func _cue_row(word: String, i: int, slot: Control) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var tag := PanelContainer.new()
	tag.name = "Cue"
	tag.add_theme_stylebox_override("panel", Kit.box(Palette.MANGO, 20, 4, Vector4(10, 6, 10, 6)))
	tag.custom_minimum_size = Vector2(150, 0)
	var l := Kit.word_label("%d
%s" % [i + 1, word], 30 if word.length() <= 6 else 22)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag.add_child(l)
	row.add_child(tag)
	slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slot)
	return row


## An empty slot: a dashed paper outline.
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
			s.custom_minimum_size = Vector2(480, 96)   # its cue tag stands beside it
	s.set_hint("")
	return s


func _on_tile(key: String) -> void:
	if _locked:
		return
	var i := _placed.find("")
	if i >= 0:
		_place(i, key)
		_sound("snap")   # a drag sounds in its slot (DropSlot); a tap sounds here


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
		_sound("tap")


## Second try: every tile goes back so the child can build it again (at the station, back in its box).
func try_again(_chosen: String) -> void:
	for i in _slots.size():
		_placed[i] = ""
		_slots[i].clear()
		_slots[i].accepting = true
	for b in _tiles.values():
		b.visible = true
		b.modulate.a = 1.0
	for box in _boxes:
		Kit.pop(box, 1.06)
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
	_over = true
	if chosen == answer and _field == null and SceneStage.of(self) and %Stage.visible:   # on the path: he picks it up
		_pick_up(%Stage)
	if look == "train" and chosen == answer and _field == null:
		# Right: the train toots off down the rails.
		_sound("train")
		var t := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_interval(0.5)
		t.tween_property(_slot_box, "position:x", _slot_box.position.x + 900.0, 0.9)


## Plays a sound (looked up: tests load this task without the autoloads).
func _sound(sound: String) -> void:
	var sfx := get_node_or_null("/root/Sfx") if is_inside_tree() else null
	if sfx:
		sfx.play(sound)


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


## When the question is over (the lesson calls this after Racoon speaks): on the path he walks on and the word
## stays behind; at the station the train drives off instead.
func leave() -> void:
	if not _over:
		return
	_over = false
	if _field:
		await _drive(-1.0)
	elif SceneStage.of(self):
		await SceneStage.of(self).walk_past(self)


## The found thing flies into Racoon's paws and shrinks away.
func _pick_up(thing: Control) -> void:
	await get_tree().create_timer(0.7).timeout
	var who := get_tree().get_first_node_in_group(&"buddy") as Control if is_inside_tree() else null
	if who == null:
		return
	thing.pivot_offset = thing.size / 2.0
	var t := thing.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(thing, "global_position", who.get_global_rect().get_center() - thing.size / 2.0, 0.45)
	t.tween_property(thing, "scale", Vector2(0.3, 0.3), 0.45)
	t.tween_property(thing, "modulate:a", 0.0, 0.45)


# --- the station: Syllable Train on the grove path ----------------------------------------------------
# The train stands on a rail in the grass just above the soil path; the rail runs across the screen. Each part
# waits in its own wooden box on the path and the picture is on a wooden sign. Laptop: the sign stands on the
# path left of the boxes (in front of the rail), the engine is bigger. Phone: the sign stands in the grass behind
# the train, the boxes sit right of Racoon two to a row, and a long train lets its engine run off the left edge.
# Right: after the praise the train drives off to the left (engine first); the next one rolls in from the
# right. Smoke puffs while it moves. Positions are the canvas's (the scene art's pixels).
# Debug by hand: call _layout_station() after changing a number; _train.position is where it stands.

const PART := Color("dcae78")
const RAIL_LAPTOP := 470.0    # the rail's bottom, art px from the top
const RAIL_PHONE := 870.0
const DRIVE_TIME := 1.1

var _field: Control
var _train: HBoxContainer     # the engine and its cars (each slot rides in a car)
var _engine_node: Control
var _boxes: Array[Control] = []
var _sign: Control
var _smoke: CPUParticles2D
var _rail_y := 0.0            # the rail's top in the field's pixels, and its thickness
var _rail_h := 0.0
var _home := Vector2.ZERO     # where the train stands
var _driving := false


func _build_station() -> void:
	for n: Control in [%Stage, %SlotsHolder, %TilesHolder]:
		n.hide()
	_field = Control.new()
	_field.name = "Station"
	_field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_field)
	_field.resized.connect(_layout_station)
	_field.draw.connect(func():   # the rail, across the whole screen
		var left := (_field.get_global_transform().affine_inverse() * Vector2.ZERO).x
		var w := get_viewport_rect().size.x / _field.get_global_transform().get_scale().x
		_field.draw_rect(Rect2(left, _rail_y, w, _rail_h), Wood.EDGE))
	_sign = Wood.sign(Wood.picture(str(_item.get("picture", "")), 150), 70)
	_field.add_child(_sign)
	_train = HBoxContainer.new()
	_train.add_theme_constant_override("separation", 6)
	_train.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_train.modulate.a = 0.0   # shown when it rolls in
	_field.add_child(_train)
	var f := 1.3 if Kit.landscape() else 1.0
	_engine_node = _Engine.new(f)
	_train.add_child(_engine_node)
	_smoke = _puffs()
	_smoke.position = Vector2(42, 8) * f   # the chimney's top
	_engine_node.add_child(_smoke)
	if Kit.landscape():
		_sign.z_index = 1   # the sign stands on the path in front of the rail and the train


## Places the train, the rail, the boxes and the sign from the canvas numbers (art px), on this screen.
func _layout_station() -> void:
	var s := SceneStage.of(self)
	if _field == null or s == null or _field.size.y < 10.0:
		return
	var k := s.art_scale()
	var fk := _field.get_global_transform().get_scale().x
	var to_field := func(x: float, y: float) -> Vector2:
		return _field.get_global_transform().affine_inverse() * (s.get_global_transform() * Vector2(x * k, y * k))
	var W := s.size.x / k
	var train := _train.get_combined_minimum_size()
	var sign := _sign.get_combined_minimum_size()
	var part := Vector2.ZERO
	for b in _boxes:
		part = part.max(b.get_combined_minimum_size())
	var n := _boxes.size()
	var sc := 1.0           # the station's own scale (a laptop shrinks it to fit under the question)
	var at := Vector2.ZERO  # the train's top-left, art px
	var rail_b := RAIL_PHONE
	if Kit.landscape():
		rail_b = RAIL_LAPTOP
		var top := (s.get_global_transform().affine_inverse() * _field.global_position).y / k
		var x0 := 40.0 + 210.0 + 30.0   # right of Racoon
		var x1 := W - 40.0
		var rail_up := train.y + 12.0
		var lead := sign.x + 40.0
		var bw := n * part.x * 0.9 + (n - 1) * 18.0
		var cont := Vector2(lead + maxf(train.x, bw), rail_up + 14.0 + part.y * 0.9)
		sc = minf(1.0, minf((x1 - x0) / cont.x, minf((705.0 - top) / cont.y, (rail_b - top) / rail_up)))
		var ox := x0 + ((x1 - x0) - cont.x * sc) / 2.0
		var oy := rail_b - rail_up * sc
		at = Vector2(ox + lead * sc, oy)
		var bx := ox + (lead + maxf(0.0, (train.x - bw) / 2.0)) * sc
		var by := oy + (rail_up + 14.0) * sc
		for i in n:
			_put(_boxes[i], to_field.call(bx + i * (part.x * 0.9 + 18.0) * sc, by), 0.9 * sc * k / fk)
		_put(_sign, to_field.call(ox, oy + (cont.y - sign.y) * sc), sc * k / fk)
	else:
		at = Vector2(minf(22.0, W - 22.0 - train.x), rail_b - 12.0 - train.y)
		var cars_x := at.x + _engine_node.get_combined_minimum_size().x + 6.0
		var cars_w := train.x - (cars_x - at.x)
		var sx := clampf(cars_x + cars_w / 2.0 - sign.x / 2.0, 22.0, W - 22.0 - sign.x)
		_put(_sign, to_field.call(sx, at.y - sign.y + 40.0), k / fk)   # behind the train, in the grass
		var cols := 2 if n > 2 else n
		for i in n:
			_put(_boxes[i], to_field.call(262.0 + (i % cols) * (part.x + 18.0), 905.0 + floorf(float(i) / cols) * (part.y + 18.0)), k / fk)
	_home = to_field.call(at.x, at.y)
	_train.size = train
	_train.scale = Vector2.ONE * sc * k / fk
	if not _driving:
		_train.position = _home
	_rail_y = (to_field.call(0.0, rail_b - 12.0 * sc) as Vector2).y
	_rail_h = 12.0 * sc * k / fk
	_field.queue_redraw()


func _put(n: Control, p: Vector2, scale: float) -> void:
	n.size = n.get_combined_minimum_size()
	n.position = p
	n.scale = Vector2(scale, scale)


## The new train rolls in from the right, puffing.
func _arrive() -> void:
	await get_tree().process_frame   # the field gets its size first
	if not is_inside_tree():
		return
	_layout_station()
	_driving = true
	_train.position.x = _home.x + get_viewport_rect().size.x
	_train.modulate.a = 1.0
	await _drive(1.0)


## Drives the train in to its place (dir 1), or off out of the frame to the left (dir -1).
func _drive(dir: float) -> void:
	if dir < 0.0:
		_sound("train")   # only leaving: it arrives while Racoon reads the question
	_driving = true
	_smoke.emitting = true
	var left := (_field.get_global_transform().affine_inverse() * Vector2.ZERO).x
	var to := _home.x if dir > 0.0 else left - _train.size.x * _train.scale.x - 40.0
	var t := _train.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if dir > 0.0 else Tween.EASE_IN)
	t.tween_property(_train, "position:x", to, DRIVE_TIME)
	await t.finished
	_smoke.emitting = false
	_driving = false


## Smoke puffs over the chimney while the train moves: soft white circles that rise, grow and fade.
func _puffs() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	var g := GradientTexture2D.new()
	g.width = 64
	g.height = 64
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.set_color(0, Color(Palette.CARD, 0.95))
	g.gradient.set_color(1, Color(Palette.CARD, 0.0))
	p.texture = g
	p.emitting = false
	p.amount = 8
	p.lifetime = 0.55
	p.local_coords = false   # the puffs stay behind as the train moves
	p.direction = Vector2(-0.35, -1.0)
	p.spread = 12.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 110.0
	p.initial_velocity_max = 140.0
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(0, 0.3))
	p.scale_amount_curve.add_point(Vector2(1, 1.0))
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	return p


## The engine, drawn like the canvas: the chimney in front (left), the cab at the back. `f` scales it.
class _Engine:
	extends Control

	var f := 1.0

	func _init(scale_by: float) -> void:
		f = scale_by
		custom_minimum_size = Vector2(230, 216) * f
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_END

	func _r(x: float, y: float, w: float, h: float, c: Color, rad := 12.0) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(int(rad * f))
		draw_style_box(sb, Rect2(Vector2(x, y) * f, Vector2(w, h) * f))

	func _draw() -> void:
		_r(0, 66, 230, 130, Palette.SHADOW, 16)
		_r(0, 60, 230, 130, Palette.ORANGE, 16)
		_r(130, 0, 100, 90, Palette.CORAL_DEEP)
		_r(20, 14, 44, 56, Palette.CORAL_DEEP, 6)
		_r(150, 18, 60, 40, Palette.SKY, 8)
		for x in [52.0, 168.0]:
			Smooth.circle(self, Vector2(x, 188) * f, 28 * f, Palette.YELLOW)
			Smooth.circle(self, Vector2(x, 188) * f, 19 * f, Palette.INK)


## A car under one slot: a blue base and two wheels; the slot rides on top.
class _Car:
	extends Control

	var _slot: Control

	func _init(slot: Control) -> void:
		_slot = slot
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_END
		add_child(slot)
		slot.position = Vector2(12, 0)
		slot.resized.connect(_fit)
		_fit()

	func _fit() -> void:
		custom_minimum_size = _slot.get_combined_minimum_size() + Vector2(24, 70)
		_slot.size = _slot.get_combined_minimum_size()
		queue_redraw()

	func _draw() -> void:
		var h := _slot.get_combined_minimum_size().y
		var sb := StyleBoxFlat.new()
		sb.bg_color = Palette.BAY_DEEP
		sb.set_corner_radius_all(10)
		draw_style_box(sb, Rect2(0, h - 4, size.x, 44))
		for x in [38.0, size.x - 38.0]:
			Smooth.circle(self, Vector2(x, h + 50), 20, Palette.YELLOW)
			Smooth.circle(self, Vector2(x, h + 50), 13, Palette.INK)


## A wooden box holding one part on the path (it stays, empty, when its part is placed).
class _PartBox:
	extends Control

	func _init(tile: Control) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tile)
		tile.position = Vector2(12, 12)
		custom_minimum_size = tile.get_combined_minimum_size() + Vector2(24, 24)
		tile.resized.connect(func(): custom_minimum_size = tile.get_combined_minimum_size() + Vector2(24, 24))

	func _draw() -> void:
		Wood.draw(self, Rect2(Vector2.ZERO, size))
