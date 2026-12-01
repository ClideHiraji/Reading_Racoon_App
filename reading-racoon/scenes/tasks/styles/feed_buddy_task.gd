extends SceneStyle
## Feed the Buddy: Racoon is lost and hungry, walking along the river on the meadow. Food falls from the trees
## (or comes up from the ground) onto the grass in front of him. Drag the food you heard to him, or tap it: it
## goes to his hand and is checked there (green or orange). A drag that lands on him skips the trip to his hand.
## Right: he eats it, and after his praise the other food fades and he walks on. Wrong: he tosses it back.
## When the answer is shown instead, he walks on too and all the food stays behind.
## Letter questions: one food lies on the grass just right of him and its first letter is asked; the letters
## stand beside the food on a laptop and above it on a phone. Tap the right letter and he eats the food; a
## wrong letter fades.
## Content: a tap-choice item whose answers are all food (GameStyles.FOOD), or a food picture with letters.
## Debug by hand: `spots` holds where each food lies (field pixels); _food is the letter question's food.

const FOOD_PX := {"laptop": 130.0, "phone": 175.0}
const LETTER_PX := 110.0

var _zone: DropZone
var _dropped := false   # this pick came from a drag onto him (no trip to his hand)
var _food: Control      # letter questions: the food to eat


func build(item: Dictionary) -> void:
	make_field()
	if item.has("picture"):
		_build_letters(item)
		return
	add_grass_things(_px())
	_zone = DropZone.new()   # Racoon takes the food: a drop on him (or near him) counts
	_zone.shape = "spot"
	_zone.modulate.a = 0.0
	_zone.dropped.connect(_on_drop)
	field.add_child(_zone)


func _on_drop(id: String) -> void:
	_dropped = true
	pick(id)   # picked() reads _dropped before its first wait
	_dropped = false


## One food on the grass (not a choice) and a letter card for each choice.
func _build_letters(item: Dictionary) -> void:
	var shade := Shade.new()
	field.add_child(shade)
	shades["_food"] = shade
	_food = picture_button({"id": "_food", "picture": str(item.picture)}, _px(), false)
	_food.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(_food)
	for c in item.choices:
		var b := card(c, Vector2(LETTER_PX, LETTER_PX), false)
		b.pressed.connect(pick.bind(str(c.id)))
		field.add_child(b)
		_cards[str(c.id)] = b


func _px() -> float:
	return FOOD_PX["laptop" if Kit.landscape() else "phone"] * k()


func layout() -> void:
	var who := racoon()
	var left := 20.0
	if stage() and who:
		left = to_field(who.get_global_rect().end).x + 30.0 * k()
		if _zone:
			var r := who.get_global_rect()
			_zone.position = to_field(r.position)
			_zone.size = r.size
	if _food:
		_lay_letters(left)
		return
	lay_on_grass(left, _px(), func(id): return GameStyles.TREE_FOOD.has(str(choice(id).get("picture", ""))))


## The food on the grass just right of Racoon and the letters in a row: on a laptop to its right at its
## height (one group), on a phone above it (not over his head).
func _lay_letters(left: float) -> void:
	var s := stage()
	var px := _px()
	var ground := to_field(s.ground_at(0.0)).y if s else field.size.y - 20.0
	var at := Vector2(left + px / 2.0, ground - px / 2.0)
	_food.size = Vector2(px, px)
	if not _food.has_meta("busy"):
		move_to(_food, at, 0.0)
	var shade: Control = shades["_food"]
	shade.size = Vector2(px * 0.8, 22.0 * k())
	shade.position = Vector2(at.x - px * 0.4, at.y + px / 2.0 - 12.0 * k())
	var ids: Array = _cards.keys()
	var gap := 18.0 * k()
	var wide := Kit.landscape()
	var x0 := left + px + gap * 2.0 if wide else left
	var lp := minf(LETTER_PX * k(), (field.size.x - x0 - 20.0) / ids.size() - gap)
	var y := at.y - lp / 2.0 if wide else maxf(10.0, at.y - px / 2.0 - lp - 16.0 * k())
	for i in ids.size():
		var b: Control = _cards[ids[i]]
		b.custom_minimum_size = Vector2(lp, lp)
		b.size = Vector2(lp, lp)
		b.position = Vector2(x0 + i * (lp + gap), y)
	if not _arrived:   # the food drops in (or comes up), the letters pop in
		_arrived = true
		var tree := GameStyles.TREE_FOOD.has(str(_item.picture))
		_food.pivot_offset = _food.size / 2.0
		_food.modulate.a = 0.0
		var t := _food.create_tween().set_parallel()
		t.tween_property(_food, "modulate:a", 1.0, 0.2)
		if tree:
			_food.position.y -= 280.0 * k()
			t.tween_property(_food, "position:y", at.y - px / 2.0, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		else:
			_food.scale = Vector2(0.2, 0.2)
			t.tween_property(_food, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for i in ids.size():
			var b: Control = _cards[ids[i]]
			b.pivot_offset = b.size / 2.0
			b.scale = Vector2(0.2, 0.2)
			b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.35).set_delay(0.3 + 0.1 * i) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## To his hand, checked there; right: eaten, and he walks on after his praise; wrong: tossed back.
func picked(id: String) -> void:
	if _food:
		await _picked_letter(id)
		return
	var b: Control = _cards[id]
	var ok := id == str(_item.get("answer", ""))
	var who := racoon()
	var fly := 0.0 if _dropped else 0.45   # a drag already brought it to him
	_zone.accepting = false
	b.modulate = Color.WHITE   # a dragged tile hides itself while it's in the finger
	b.set_meta("busy", true)
	b.z_index = 5
	(shades[id] as Control).hide()
	if who == null:
		await move_to(b, field.size / 2.0, fly, 0.3)
		return
	var r := who.get_global_rect()
	await move_to(b, to_field(r.position + r.size * Vector2(0.5, 0.66)), fly, 0.6)
	b.modulate = (Palette.RIGHT if ok else Palette.ALMOST).lightened(0.35)
	await get_tree().create_timer(0.55).timeout
	if not is_inside_tree():
		return
	if ok:
		await _eat(b, r, who)
		walk_after = id   # he walks on after his praise (leave())
	else:
		b.modulate = Color.WHITE
		await move_to(b, spots[id], 0.45, 1.0)
		(shades[id] as Control).show()
		b.remove_meta("busy")
		b.z_index = 0
		_zone.accepting = true


## Letter questions: the letter turns green or orange; right, the food goes to his hand and he eats it.
func _picked_letter(id: String) -> void:
	var b: Control = _cards[id]
	var ok := id == str(_item.get("answer", ""))
	b.modulate = (Palette.RIGHT if ok else Palette.ALMOST).lightened(0.35)
	if not ok:
		var shake := b.create_tween()
		for a in [-7.0, 6.0, -4.0, 0.0]:
			shake.tween_property(b, "rotation_degrees", a, 0.08)
		await shake.finished
		return
	var who := racoon()
	(shades["_food"] as Control).hide()
	_food.set_meta("busy", true)
	_food.z_index = 5
	if who == null:
		return
	var r := who.get_global_rect()
	await move_to(_food, to_field(r.position + r.size * Vector2(0.5, 0.66)), 0.45, 0.6)
	if not is_inside_tree():
		return
	await _eat(_food, r, who)
	b.create_tween().tween_property(b, "modulate:a", 0.0, 0.4)   # the right letter goes with the food
	walk_after = id


## Into his mouth: small and gone, and he's happy.
func _eat(b: Control, r: Rect2, who: Control) -> void:
	var t := b.create_tween().set_parallel()
	t.tween_property(b, "position", to_field(r.position + r.size * Vector2(0.5, 0.4)) - b.size / 2.0, 0.55)
	t.tween_property(b, "scale", Vector2(0.12, 0.12), 0.55)
	t.tween_property(b, "modulate:a", 0.0, 0.55)
	t.tween_callback(pop.bind("crunch")).set_delay(0.4)   # as it reaches his mouth
	if who is Raccoon:
		(who as Raccoon).play("happy")
	await t.finished


## Answer shown after the second try: nothing was eaten, so he walks on after explaining (leave()) and every
## thing stays behind on the grass.
func show_result(chosen: String, answer: String) -> void:
	super(chosen, answer)
	if chosen != answer:
		walk_after = "_none"   # not a choice id, so no thing is kept


## The letter question's food, if he didn't eat it, stays behind too.
func walk_on(kept: String) -> void:
	var s := stage()
	if _food and s and not _food.has_meta("busy"):
		stay_behind(_food, s.step_on_screen())
		stay_behind(shades["_food"], s.step_on_screen())
	await super(kept)


## Wrong letter, second try: it fades and can't be picked (the tint is cleared first).
func try_again(chosen: String) -> void:
	if _food and _cards.has(chosen):
		(_cards[chosen] as Control).modulate = Color.WHITE
	super(chosen)
