class_name StoryPage
extends VBoxContainer
## A story page (levels 3-5): a paper card with the story's setting as a Butuan landscape,
## the title and the passage in Andika. The child reads (or listens), then taps "I read it!".
## Passages are at most 60 / 100 / 130 words for levels 3 / 4 / 5.

signal done

const ANDIKA_BOLD := preload("res://assets/fonts/Andika-Bold.ttf")

var _text: ReadAlong


## `echo`: Echo Reading's record and play-back buttons under the story (not scored).
func setup(passage: Dictionary, button_text: String = "I READ IT!", echo: bool = false) -> void:
	add_theme_constant_override("separation", 18)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var card := PanelContainer.new()
	var sb := PaperBox.new()
	sb.bg_color = Palette.CARD
	sb.set_corner_radius_all(28)
	sb.shadow_color = Color(Palette.SHADOW, 0.2)
	sb.shadow_offset = Vector2(0, 8)
	sb.shadow_size = 1
	card.add_theme_stylebox_override("panel", sb)
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(card)
	# On a laptop the picture stands beside the words.
	var wide := Kit.landscape()
	var v := BoxContainer.new()
	v.vertical = not wide
	v.add_theme_constant_override("separation", 0)
	card.add_child(v)
	var scenery := PaperScenery.new()
	scenery.scene = passage.get("scene", "river")
	scenery.custom_minimum_size = Vector2(240, 0) if wide else Vector2(0, 170)
	v.add_child(scenery)
	var m := MarginContainer.new()
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 28)
	m.add_theme_constant_override("margin_top", 16)
	m.add_theme_constant_override("margin_bottom", 20)
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # beside the picture on a laptop, the words take the rest
	v.add_child(m)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	var title := Label.new()
	title.text = passage.get("title", "")
	title.add_theme_font_override("font", ANDIKA_BOLD)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Palette.readable(Palette.CORAL_DEEP))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(title)
	# The words light up as Racoon reads them, like the Library reader.
	var words := str(passage.get("text", "")).split(" ", false).size()
	_text = ReadAlong.new()
	_text.language = str(passage.get("language", "en"))
	_text.font_size = 36 if words <= 60 else 31
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_text)
	_text.ready.connect(func():
		_text.alignment = FlowContainer.ALIGNMENT_BEGIN
		_text.set_text(str(passage.get("text", "")))
		_text.play())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	if echo:
		var rec := EchoRecorder.new()
		rec.recorded.connect(_text.stop)
		row.add_child(rec)
	var again := ChunkyButton.new()
	again.icon_name = "speaker"
	again.icon_px = 52
	again.face_color = Palette.BLUE
	again.radius = 28
	again.tooltip_text = "Read to me"
	again.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	again.custom_minimum_size = Vector2(160, 120)
	again.pressed.connect(func():
		if _text.playing():
			_text.stop()
		else:
			_text.play())
	row.add_child(again)
	var go := ChunkyButton.new()
	go.text = button_text
	go.icon_name = "check"
	go.face_color = Palette.ORANGE   # green only means a right answer
	go.radius = 28
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.custom_minimum_size = Vector2(0, 120)
	go.pressed.connect(func():
		_text.stop()
		done.emit())
	row.add_child(go)
