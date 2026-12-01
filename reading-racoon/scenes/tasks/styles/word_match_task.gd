extends ChoiceStyle
## Word Match: words on the left, their pictures (mixed up) on the right. Tap a word, then its
## picture (or the picture first), and a line joins them. Once every word has a line, that answers.
## Tap a joined word again to move its line. On the second try the right lines stay (green) and
## only the wrong ones go.
## Content: task_type "word_match" with "pairs": [{id, picture, label}] and "answer" (the pair ids
## joined with "|", in pairs order).
## Debug by hand: print(_links) shows word index -> picture id joined so far.

const LINE_W := 8.0

var _pairs: Array = []
var _words: Array[ChunkyButton] = []
var _pics := {}               # picture id -> its card
var _links := {}              # word index -> picture id
var _kept := {}               # word index -> true once a right line is locked in (second try)
var _sel_word := -1
var _sel_pic := ""
var _lines: Control
var _result := false          # show_result: lines in green / orange


func build(item: Dictionary) -> void:
	_pairs = item.pairs
	var wide := Kit.landscape()
	var n := _pairs.size()
	var card_h := (92.0 if n > 3 else 116.0) if wide else (124.0 if n > 3 else 140.0)
	var word_w := 250.0 if wide else 240.0
	var holder := MarginContainer.new()
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(holder)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 200 if wide else 130)
	holder.add_child(row)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for col in [left, right]:
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 16 if wide else 22)
		row.add_child(col)
	for i in n:
		var b := card({"id": str(_pairs[i].id), "label": str(_pairs[i].label)}, Vector2(word_w, card_h), false, 46)
		b.pressed.connect(_tap_word.bind(i))
		left.add_child(b)
		_words.append(b)
	for p in _mixed():
		var b := card({"id": str(p.id), "picture": str(p.picture)}, Vector2(card_h, card_h))
		b.tooltip_text = "Pick me"
		b.pressed.connect(_tap_pic.bind(str(p.id)))
		right.add_child(b)
		_pics[str(p.id)] = b
	# The lines sit on top of the cards' gap; they don't catch taps.
	_lines = Control.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.draw.connect(_draw_lines)
	holder.add_child(_lines)
	row.sort_children.connect(_lines.queue_redraw)
	_cards[str(item.answer)] = holder


## The pictures in a mixed-up order that is the same every time for this item,
## and never the words' own order.
func _mixed() -> Array:
	var out := _pairs.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(_item.get("id", "")))
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = out[i]
		out[i] = out[j]
		out[j] = t
	if out.size() > 1 and out.map(func(p): return p.id) == _pairs.map(func(p): return p.id):
		out.push_back(out.pop_front())
	return out


func _tap_word(i: int) -> void:
	if _locked or _kept.has(i):
		return
	_sel_word = i
	_glow()
	pop("tap")
	if _sel_pic != "":
		_join(i, _sel_pic)


func _tap_pic(id: String) -> void:
	if _locked or _kept_pic(id):
		return
	_sel_pic = id
	_glow()
	pop("tap")
	if _sel_word >= 0:
		_join(_sel_word, id)


func _kept_pic(id: String) -> bool:
	for i in _kept:
		if _links.get(i, "") == id:
			return true
	return false


## One line per word and one per picture: a new line takes the place of an old one.
func _join(i: int, id: String) -> void:
	for k in _links.keys():
		if _links[k] == id:
			_links.erase(k)
	_links[i] = id
	_sel_word = -1
	_sel_pic = ""
	_glow()
	_lines.queue_redraw()
	pop("scratch")   # the pencil line
	if _links.size() == _pairs.size():
		_locked = true
		answered.emit(_current(), Time.get_ticks_msec() - _started)


func _current() -> String:
	var out := []
	for i in _pairs.size():
		out.append(str(_links.get(i, "")))
	return "|".join(out)


## The picked word or picture glows yellow; locked-in right ones are green.
func _glow() -> void:
	for i in _words.size():
		_paint(_words[i], Palette.RIGHT if _kept.has(i) else (Palette.pale(Palette.MANGO, 0.55) if i == _sel_word else Color.TRANSPARENT))
	for id in _pics:
		_paint(_pics[id], Palette.RIGHT if _kept_pic(id) else (Palette.pale(Palette.MANGO, 0.55) if id == _sel_pic else Color.TRANSPARENT))


## TRANSPARENT puts the plain paper card back.
func _paint(b: ChunkyButton, col: Color) -> void:
	if col == Color.TRANSPARENT:
		b.card_style = true
		_ink(b, Palette.INK)
	else:
		b.card_style = false
		b.face_color = col
		_ink(b, Palette.text_on(col))


func _draw_lines() -> void:
	for i in _links:
		var id: String = _links[i]
		if not _pics.has(id):
			continue
		var col := Palette.BLUE
		if _kept.has(i):
			col = Palette.RIGHT
		elif _result:
			col = Palette.ALMOST   # shown by the game, the child didn't have it
		var a := _edge(_words[i], true)
		var b := _edge(_pics[id], false)
		_lines.draw_line(a, b, col, LINE_W, true)
		_lines.draw_circle(a, LINE_W, col)
		_lines.draw_circle(b, LINE_W, col)


## The middle of a card's right edge (a word) or left edge (a picture), in the lines' space.
func _edge(c: Control, right_side: bool) -> Vector2:
	var r := c.get_global_rect()
	var p := Vector2(r.end.x if right_side else r.position.x, r.get_center().y)
	return _lines.get_global_transform().affine_inverse() * p


## Second try: the right lines stay and lock in green, the wrong ones go.
func try_again(_chosen: String) -> void:
	for i in _links.keys():
		if _links[i] == str(_pairs[i].id):
			_kept[i] = true
		else:
			_links.erase(i)
	_sel_word = -1
	_sel_pic = ""
	_glow()
	_lines.queue_redraw()
	_started = Time.get_ticks_msec()
	_locked = false


## Every word gets its right line: green where the child had it, orange where not.
func show_result(_chosen: String, _answer: String) -> void:
	_locked = true
	_result = true
	var had := _links.duplicate()
	for i in _pairs.size():
		var ok := str(had.get(i, "")) == str(_pairs[i].id)
		_links[i] = str(_pairs[i].id)
		mark(_words[i], ok)
		mark(_pics[str(_pairs[i].id)], ok)
		if ok:
			_kept[i] = true
	_lines.queue_redraw()


func answer_text(_answer: String) -> String:
	return ", ".join(_pairs.map(func(p): return str(p.label)))
