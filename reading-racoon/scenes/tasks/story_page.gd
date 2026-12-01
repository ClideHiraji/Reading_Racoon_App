class_name StoryPage
extends VBoxContainer
## A story page (levels 3-5): a paper card with the story's setting as a Butuan landscape,
## the title and the passage in Andika. The child reads (or listens), then taps "I read it!".
## PLAY / STOP lets the child hear it or read alone. The words scroll, so the buttons stay on screen.
## Passages are at most 60 / 100 / 130 words for levels 3 / 4 / 5.

signal done

const ANDIKA_BOLD := preload("res://assets/fonts/Andika-Bold.ttf")

var _text: ReadAlong
var _play: ChunkyButton


## `autoplay` false: the page waits for PLAY (the story peeked at again from the book button).
func setup(passage: Dictionary, button_text: String = "I READ IT!", autoplay := true) -> void:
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
		if autoplay:
			_text.play()
		_show_playing())
	_text.done.connect(_show_playing)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	_play = ChunkyButton.new()
	_play.name = "PlayButton"
	_play.icon_px = 44
	_play.face_color = Palette.BLUE
	_play.radius = 28
	_play.custom_minimum_size = Vector2(220, 120)
	_play.pressed.connect(func():
		if _text.playing():
			_text.stop()
		else:
			_text.play()
		_show_playing())
	row.add_child(_play)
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


## PLAY while quiet, STOP while Racoon reads.
func _show_playing() -> void:
	var on := _text.playing()
	_play.text = "STOP" if on else "PLAY"
	_play.icon_name = "pause" if on else "play"
	_play.tooltip_text = "Stop reading" if on else "Read to me"


## Stops the reading (the page is closing).
func stop() -> void:
	_text.stop()
