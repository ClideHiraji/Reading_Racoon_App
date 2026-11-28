extends ChoiceStyle
## Piko (hopscotch, a Laro ng Lahi): chalk squares with syllables or letters. Listen, then tap
## the square with the part you hear; the pamato stone hops onto it.
## Content: a tap-choice item with 2-6 short answers (syllables or letters), no pictures.

const TILE := Vector2(150, 118)
## Squares per row, bottom row first, for 2-6 answers.
const ROWS := {2: [1, 1], 3: [1, 2], 4: [1, 2, 1], 5: [1, 2, 1, 1], 6: [1, 2, 1, 2]}

var _court: Control
var _stone: Control


func build(item: Dictionary) -> void:
	var top := target(120.0)
	if top:
		add_child(top)
	var choices: Array = item.choices
	var rows: Array = ROWS[clampi(choices.size(), 2, 6)]
	_court = Control.new()
	_court.custom_minimum_size = Vector2(TILE.x * 2 + 24, TILE.y * rows.size() + 90)
	_court.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_court)
	var k := 0
	for r in rows.size():
		var y := (rows.size() - 1 - r) * TILE.y
		var per: int = rows[r]
		for j in per:
			if k >= choices.size():
				break
			var c: Dictionary = choices[k]
			var x := (TILE.x + 24) / 2.0 if per == 1 else j * (TILE.x + 24)
			var b := ChunkyButton.new()
			b.card_style = true
			b.lift = 5
			b.radius = 14
			b.face_color = Palette.CARD
			b.text = str(c.label)
			b.add_theme_font_override("font", ANDIKA)
			b.add_theme_font_size_override("font_size", 56)
			b.custom_minimum_size = TILE - Vector2(8, 8)
			b.size = TILE - Vector2(8, 8)
			b.position = Vector2(x, y)
			b.tooltip_text = b.text
			b.pressed.connect(pick.bind(str(c.id)))
			_court.add_child(b)
			_cards[str(c.id)] = b
			k += 1
	# The pamato waits in front of the bottom square.
	_stone = Control.new()
	_stone.size = Vector2(56, 40)
	_stone.position = Vector2((TILE.x * 2 + 24) / 2 - 28, rows.size() * TILE.y + 30)
	_stone.draw.connect(func():
		Smooth.polygon(_stone, DropZone._oval(Vector2(28, 26), 26, 14), Palette.SHADOW)
		Smooth.polygon(_stone, DropZone._oval(Vector2(28, 20), 26, 16), Color("8d8a86"))
		Smooth.polygon(_stone, DropZone._oval(Vector2(20, 15), 9, 5), Color("b9b5b0")))
	_court.add_child(_stone)


## The stone hops in an arc onto the square.
func picked(id: String) -> void:
	var tile: Control = _cards[id]
	var from := _stone.position
	var to := tile.position + tile.size / 2 - _stone.size / 2
	var t := create_tween()
	t.tween_method(func(p: float):
		_stone.position = from.lerp(to, p) + Vector2(0, -sin(p * PI) * 120.0), 0.0, 1.0, 0.5)
	await t.finished
	pop()
