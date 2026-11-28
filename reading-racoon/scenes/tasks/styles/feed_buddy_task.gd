extends ChoiceStyle
## Feed the Buddy: picture "food" cards sit by the buddy's plate. Drag the right one onto the
## plate (or tap it) and it flies into the buddy's mouth; he chews and giggles.
## Content: a tap-choice item whose answers all have pictures.

const CARD := Vector2(190, 190)

var _plate: DropZone


func build(item: Dictionary) -> void:
	var top := target(140.0)
	if top:
		add_child(top)
	_plate = DropZone.new()
	_plate.shape = "plate"
	_plate.custom_minimum_size = Vector2(420, 150)
	_plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_plate.dropped.connect(pick)
	add_child(_plate)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 18)
	row.add_theme_constant_override("v_separation", 18)
	add_child(row)
	for c in item.choices:
		var b := card(c, CARD, true)
		b.pressed.connect(pick.bind(str(c.id)))
		row.add_child(b)
		_cards[str(c.id)] = b


## The card flies from the plate into the buddy's mouth (or just onto the plate).
func picked(id: String) -> void:
	_plate.accepting = false
	var who := buddy()
	var mouth := _plate.get_global_rect().get_center()
	if who:
		var r := who.get_global_rect()
		mouth = r.position + r.size * Vector2(0.5, 0.42)
	await fly(_cards[id], mouth)
	if who and who.accepts_tap():
		who.play("giggle")


func unpicked(id: String) -> void:
	_plate.accepting = true
	(_cards[id] as Control).modulate.a = 0.4
