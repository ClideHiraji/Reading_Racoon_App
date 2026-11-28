extends ChoiceStyle
## Bingo: a 3 x 3 card. The corners and the middle are free (already stamped with a star),
## and the words sit on the four edges. The buddy calls a word; stamp it, and since every
## edge square finishes a row or a column with two corners, the right word always makes BINGO.
## Content: a tap-choice item with 2-4 short words.

const CELL := Vector2(176, 132)
const FREE := [0, 2, 4, 6, 8]
const EDGES := [1, 3, 5, 7]
## The line each edge square finishes with the two corners beside it.
const LINES := {1: [0, 1, 2], 3: [0, 3, 6], 5: [2, 5, 8], 7: [6, 7, 8]}

var _cells := {}         # board index -> node
var _cell_of := {}       # answer id -> board index
var _banner: Label


func build(item: Dictionary) -> void:
	var top := _call_card(item)
	if top:
		add_child(top)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Kit.box(Palette.CORAL, 26, 8, Vector4(14, 14, 14, 14)))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(frame)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	frame.add_child(grid)
	var choices: Array = item.choices
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(item.get("id", "")))
	var edges := EDGES.duplicate()
	for i in range(edges.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = edges[i]
		edges[i] = edges[j]
		edges[j] = tmp
	var at := {}
	for k in choices.size():
		at[edges[k]] = choices[k]
	for i in 9:
		var cell: Control
		if i in FREE:
			cell = _free_cell()
		elif at.has(i):
			var c: Dictionary = at[i]
			var b := card(c, CELL, false, 40)
			b.radius = 16
			b.pressed.connect(pick.bind(str(c.id)))
			_cards[str(c.id)] = b
			_cell_of[str(c.id)] = i
			cell = b
		else:
			cell = _blank_cell()
		cell.custom_minimum_size = CELL
		grid.add_child(cell)
		_cells[i] = cell
	_banner = Kit.label("BINGO!", 64, Palette.readable(Palette.CORAL_DEEP), true)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	add_child(_banner)


## The word the buddy calls, on a speaker card.
func _call_card(item: Dictionary) -> Control:
	var audio: Dictionary = item.get("audio", {})
	var text := str(audio.get("value", item.get("word", "")))
	if text == "":
		for c in item.choices:
			if str(c.id) == str(item.answer):
				text = str(c.get("say", c.get("label", "")))
	if item.has("picture") and audio.is_empty():
		var card_top := PictureCard.new()
		card_top.setup(str(item.picture), str(item.get("word", "")), 110.0)
		card_top.set_meta("target", true)
		return card_top
	return speaker_card(text, lang()) if text != "" else null


func _free_cell() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Palette.pale(Palette.MANGO, 0.7), 16))
	var star := Icons.picture_rect("star", 70)
	star.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(star)
	return p


func _blank_cell() -> Control:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Kit.box(Palette.PAPER_DEEP, 16))
	return p


## A paper bean stamps the square.
func picked(id: String) -> void:
	var b: Control = _cards[id]
	var bean := Control.new()
	bean.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bean.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bean.draw.connect(func():
		Smooth.circle(bean, bean.size / 2 + Vector2(0, 4), 30, Palette.SHADOW)
		Smooth.circle(bean, bean.size / 2, 30, Color(Palette.CORAL, 0.85)))
	b.add_child(bean)
	pop()


func unpicked(id: String) -> void:
	var b: Control = _cards[id]
	if b.get_child_count() > 0:
		b.get_child(b.get_child_count() - 1).queue_free()


func show_result(chosen: String, answer: String) -> void:
	super(chosen, answer)
	if chosen != answer or not _cell_of.has(answer):
		return
	for i in LINES[_cell_of[answer]]:
		var cell: Control = _cells[i]
		cell.modulate = Color(1.1, 1.1, 0.85)
		Kit.pop(cell, 1.08)
	var t := create_tween()
	t.tween_property(_banner, "modulate:a", 1.0, 0.2)
	Kit.pop(_banner, 1.25)
