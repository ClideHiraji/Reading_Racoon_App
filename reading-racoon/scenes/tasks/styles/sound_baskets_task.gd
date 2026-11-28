extends ChoiceStyle
## Sound Baskets: picture cards fall from the sky and land in a row. The basket wears the
## sound (or word) to listen for; drag the right picture into it, or tap it.
## The cards land and wait, so speed never matters.
## Content: a tap-choice item whose answers all have pictures.

const CARD := Vector2(180, 180)

var _basket: DropZone


func build(item: Dictionary) -> void:
	var audio: Dictionary = item.get("audio", {})
	_basket = DropZone.new()
	_basket.shape = "basket"
	_basket.caption = str(audio.get("value", item.get("word", "")))
	_basket.custom_minimum_size = Vector2(320, 230)
	_basket.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_basket.dropped.connect(pick)
	if item.has("picture") and audio.is_empty():
		var card_top := PictureCard.new()
		card_top.setup(str(item.picture), str(item.get("word", "")), 120.0)
		card_top.set_meta("target", true)
		add_child(card_top)
	elif not audio.is_empty():
		add_child(speaker_card(str(audio.value), lang(), 44))
	add_child(_basket)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	var i := 0
	for c in item.choices:
		var b := card(c, CARD, true)
		b.pressed.connect(pick.bind(str(c.id)))
		# The card sits in a plain box, so the row doesn't undo its fall.
		var spot := Control.new()
		spot.custom_minimum_size = CARD + Vector2(0, 10)
		spot.add_child(b)
		b.size = CARD
		row.add_child(spot)
		_cards[str(c.id)] = b
		# Each card drops in from above, one after another, then waits.
		b.modulate.a = 0.0
		var t := b.create_tween()
		t.tween_interval(0.15 + i * 0.25)
		t.tween_property(b, "modulate:a", 1.0, 0.05)
		t.parallel().tween_property(b, "position:y", 0.0, 0.5).from(-260.0) \
				.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		i += 1


func picked(id: String) -> void:
	_basket.accepting = false
	await fly(_cards[id], _basket.get_global_rect().get_center() + Vector2(0, 40))


func unpicked(id: String) -> void:
	_basket.accepting = true
	(_cards[id] as Control).modulate.a = 0.4
