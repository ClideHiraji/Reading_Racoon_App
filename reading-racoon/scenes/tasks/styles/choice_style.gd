class_name ChoiceStyle
extends BoxContainer
## The base of the game styles that show a tap-choice item: the child picks one answer.
## Each style lays its answers out in its own little scene (a plate, a basket, fish,
## rocks...) and puts each answer's node in `_cards`; picking, the second try and the result
## colours live here. A tap always answers, and nothing moves so fast that speed decides.
## Debug by hand: print(_cards.keys()) shows the answer ids a style drew.

signal answered(answer: String, ms: int)

const ANDIKA := preload("res://assets/fonts/Andika-Bold.ttf")

var _item := {}
var _cards := {}            # answer id -> its node (the lesson points at the right one)
var _started := 0
var _locked := false


func setup(item: Dictionary) -> void:
	_item = item
	_started = Time.get_ticks_msec()
	vertical = true
	alignment = BoxContainer.ALIGNMENT_CENTER
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 22)
	build(item)
	if Kit.landscape():
		_side_by_side()


## Laptop: the first child (the speaker card or picture) on the left, the rest in a column beside it.
func _side_by_side() -> void:
	if get_child_count() < 2 or not get_child(0).has_meta("target"):
		return
	var first: Control = get_child(0)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for c in get_children().slice(1):
		remove_child(c)
		col.add_child(c)
	vertical = false
	add_theme_constant_override("separation", 40)
	first.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(col)


## The style's layout. Put each answer's node in `_cards` and call pick(id) when it's chosen.
func build(_data: Dictionary) -> void:
	pass


## The style's own move before the answer counts (a card flies into the bowl...).
func picked(_id: String) -> void:
	pass


## The style puts a tried answer back where it was.
func unpicked(_id: String) -> void:
	pass


func pick(id: String) -> void:
	if _locked or not _cards.has(id) or (_cards[id] as Control).has_meta("tried"):
		return
	_locked = true
	var ms := Time.get_ticks_msec() - _started
	await picked(id)
	if is_inside_tree():
		answered.emit(id, ms)


## Second try: the answer tried fades and can't be picked again.
func try_again(chosen: String) -> void:
	if _cards.has(chosen):
		var c: Control = _cards[chosen]
		c.set_meta("tried", true)
		if c is BaseButton:
			(c as BaseButton).disabled = true
		create_tween().tween_property(c, "modulate:a", 0.4, 0.2)
		unpicked(chosen)
	_started = Time.get_ticks_msec()
	_locked = false


## The chosen answer and the right one in colour; the right one always green.
func show_result(chosen: String, answer: String) -> void:
	_locked = true
	for id in _cards:
		var c: Control = _cards[id]
		if c is BaseButton:
			(c as BaseButton).disabled = true
		if id == answer or id == chosen:
			c.modulate.a = 1.0
			mark(c, id == answer)
		else:
			c.modulate.a = 0.45
	if _cards.has(answer):
		Kit.pop(_cards[answer])


## Colours one answer right (green) or almost (orange).
func mark(c: Control, right: bool) -> void:
	var col := Palette.RIGHT if right else Palette.ALMOST
	if c is ChunkyButton:
		var b := c as ChunkyButton
		b.card_style = false
		b.face_color = col
		_ink(b, Palette.text_on(col))
	else:
		c.self_modulate = col.lightened(0.3)


## The answer as words, for the answer sheet after a wrong second try.
func answer_text(answer: String) -> String:
	for c in _item.get("choices", []):
		if str(c.id) == answer:
			return str(c.get("label", c.get("say", c.id)))
	return answer


# --- Helpers the styles share --------------------------------------------------------

## The item's language for its words ("bis", "fil" or "en").
func lang() -> String:
	return str(_item.get("language", "en"))


## What to look for: a speaker card when the item has a word, sound or letter to hear,
## else its picture and word, else nothing. Until a clip is recorded the word is written.
func target(px: float = 150.0) -> Control:
	var audio: Dictionary = _item.get("audio", {})
	if not audio.is_empty():
		return speaker_card(str(audio.get("value", "")), lang())
	var word := str(_item.get("sentence", _item.get("word", "")))
	if _item.has("picture") or word != "":
		var card := PictureCard.new()
		card.setup(str(_item.get("picture", "")), word, px)
		card.set_meta("target", true)
		return card
	return null


## A blue paper card with a speaker and the word: a tap reads it (when its clip exists).
static func speaker_card(text: String, language: String, fs: int = 56) -> ChunkyButton:
	var b := ChunkyButton.new()
	b.face_color = Palette.BLUE
	b.radius = 28
	b.lift = 6
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = "Hear it"
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 14)
	b.add_child(row)
	var icon := Icons.rect("speaker", 46, Palette.text_on(Palette.BLUE))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var l := Kit.word_label(text, fs)
	l.add_theme_color_override("font_color", Palette.text_on(Palette.BLUE))
	row.add_child(l)
	var w := ANDIKA.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	b.custom_minimum_size = Vector2(maxf(220.0, w + 120.0), 110)
	b.set_meta("target", true)
	b.pressed.connect(func():
		var speech := b.get_node_or_null("/root/Speech")   # not the autoload name: this is static
		if speech:
			speech.say(text, language))
	return b


## The ear button beside the question's speaker: it replays only the word, sound or syllable to listen to
## (the item's "audio"), not the whole question. null when the item has none, its clip isn't recorded, or the
## task already shows its own "Hear it" card. Silent ear? Check that the word's clip is in assets/voice.
static func hear_button(item: Dictionary, task: Node = null) -> ChunkyButton:
	var text := str(item.get("audio", {}).get("value", ""))
	var language := str(item.get("language", "en"))
	var speech: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Speech")
	if text == "" or speech == null or not speech.has_line(text, language):
		return null
	if task and task.find_children("*", "ChunkyButton", true, false).any(func(c): return c.tooltip_text == "Hear it"):
		return null
	var b := ChunkyButton.new()
	b.name = "HearButton"
	b.face_color = Palette.ORANGE
	b.icon_name = "ear"
	b.icon_px = 48
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.radius = 48
	b.lift = 6
	b.custom_minimum_size = Vector2(96, 96)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = "Hear the word"
	b.pressed.connect(func(): speech.say(text, language))
	return b


## A paper answer card: its picture, its word, or both. `drag` makes it a tile you can drag.
static func card(c: Dictionary, px: Vector2, drag: bool = false, word_px: int = 44) -> ChunkyButton:
	var b: ChunkyButton = LetterTile.new() if drag else ChunkyButton.new()
	if drag:
		(b as LetterTile).letter = str(c.id)
	b.card_style = true
	b.radius = 26
	b.lift = 7
	b.custom_minimum_size = px
	b.tooltip_text = str(c.get("label", "")) if c.has("label") else "Pick me"
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_bottom = -8
	box.add_theme_constant_override("separation", 2)
	b.add_child(box)
	var picture := str(c.get("picture", ""))
	if Icons.exists(picture):
		var count := int(c.get("repeat", 1))
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", -6)
		var size := minf(px.x, px.y) * (0.62 if c.has("label") else 0.78) / (1.0 if count == 1 else 1.6)
		for i in count:
			row.add_child(Icons.picture_rect(picture, size))
		box.add_child(row)
	if c.has("label"):
		var text := str(c.label)
		var fs := word_px
		if not text.contains(" "):   # one long word shrinks to fit instead of breaking ("kasingkasing")
			var w := ANDIKA.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, word_px).x
			if w > px.x - 24.0:
				fs = maxi(20, int(word_px * (px.x - 24.0) / w))
		var l := Kit.word_label(text, fs)
		l.name = "Word"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.contains(" ") else TextServer.AUTOWRAP_OFF
		box.add_child(l)
	return b


## Recolours a card's tinted icons and words so they read on its new colour.
static func _ink(node: Node, col: Color) -> void:
	for child in node.get_children():
		if child is TextureRect and child.self_modulate != Color.WHITE:
			child.self_modulate = col
		elif child is Label:
			child.add_theme_color_override("font_color", col)
		_ink(child, col)


## Flies a copy of `from` to a point on screen and shrinks it away (a card into a bowl...).
func fly(from: Control, to: Vector2, seconds: float = 0.45) -> void:
	var copy := from.duplicate(DUPLICATE_SCRIPTS) as Control
	copy.top_level = true
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(copy)
	copy.size = from.size
	copy.global_position = from.global_position
	copy.pivot_offset = from.size / 2
	from.modulate.a = 0.0
	var t := copy.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(copy, "global_position", to - from.size / 2, seconds)
	t.tween_property(copy, "scale", Vector2(0.3, 0.3), seconds)
	await t.finished
	copy.queue_free()


## A little pop, or the game's own sound (Sfx.SOUNDS: "click", "splash" ...). Looked up by path: tests load
## these scripts without the autoloads.
func pop(sound := "pop") -> void:
	var sfx := get_node_or_null("/root/Sfx") if is_inside_tree() else null
	if sfx:
		sfx.play(sound)


## The buddy on screen (lesson or Practice), or null.
func buddy() -> Raccoon:
	return get_tree().get_first_node_in_group(&"buddy") as Raccoon
