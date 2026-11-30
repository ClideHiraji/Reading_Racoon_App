extends Control
## The way-home story as storybook pages: one paper scene, its pictures and one line per page,
## read aloud when its clip is recorded. Tap NEXT (or the page) to turn; SKIP ends it.
## Plays GameState.story_queue (the opening, a guardian's finish or skip, the homecoming),
## marks each story seen, and goes back to the path.
## Debug by hand: GameState.play_stories(["opening"]) opens it from anywhere.

const WEATHER := {"clouds": Color(0.35, 0.38, 0.45, 0.28), "storm": Color(0.12, 0.16, 0.28, 0.5),
		"morning": Color(1.0, 0.85, 0.55, 0.16), "night": Color(0.08, 0.1, 0.3, 0.45)}

var _pages: Array = []
var _i := -1
var _scenery: PaperScenery
var _sky: ColorRect
var _rain: Control
var _stage: HBoxContainer
var _buddy: Raccoon
var _bubble: SpeechBubble
var _next: ChunkyButton
var _rain_t := 0.0


func _ready() -> void:
	if not GameState.guard():
		return
	_pages = GameState.story_pages(GameState.story_queue)
	_scenery = PaperScenery.new()
	_scenery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scenery)
	_sky = ColorRect.new()
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sky)
	_rain = Control.new()
	_rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain.draw.connect(_draw_rain)
	add_child(_rain)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 28)
	add_child(m)
	Kit.fit_safe(m)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	m.add_child(col)
	var top := HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(top)
	var skip := ChunkyButton.new()
	skip.text = "SKIP"
	skip.face_color = Palette.CARD
	skip.radius = 22
	skip.custom_minimum_size = Vector2(170, 80)
	skip.pressed.connect(_finish)
	skip.add_to_group("back_button")   # Android Back and Escape skip too
	top.add_child(skip)
	_stage = HBoxContainer.new()
	_stage.alignment = BoxContainer.ALIGNMENT_CENTER
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.add_theme_constant_override("separation", 24)
	col.add_child(_stage)
	var talk := HBoxContainer.new()
	talk.add_theme_constant_override("separation", 12)
	col.add_child(talk)
	_buddy = Raccoon.new()
	_buddy.custom_minimum_size = Vector2(260, 260) if Kit.landscape() else Vector2(200, 200)
	talk.add_child(_buddy)
	_bubble = SpeechBubble.new()
	_bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	talk.add_child(_bubble)
	if Kit.landscape():   # the bubble stays near him instead of crossing the whole screen
		_bubble.size_flags_horizontal = Control.SIZE_FILL
		_bubble.custom_minimum_size.x = 620.0
	_next = ChunkyButton.new()
	_next.text = "NEXT"
	_next.icon_name = "arrow_right"
	_next.face_color = Palette.ORANGE
	_next.radius = 28
	_next.custom_minimum_size = Vector2(260, 110)
	_next.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next.pressed.connect(_turn)
	if Kit.landscape():   # beside the bubble, so the pictures keep the height and stand lower
		_next.size_flags_vertical = Control.SIZE_SHRINK_END
		talk.add_child(_next)
	else:
		col.add_child(_next)
	if _pages.is_empty():
		_finish.call_deferred()
		return
	_turn()


func _process(delta: float) -> void:
	if _rain.visible:
		_rain_t += delta
		_rain.queue_redraw()


func _turn() -> void:
	_i += 1
	if _i >= _pages.size():
		_finish()
		return
	var p: Dictionary = _pages[_i]
	Sfx.play("page")
	_scenery.scene = str(p.get("scene", "river"))
	var weather := str(p.get("weather", ""))
	_sky.color = WEATHER.get(weather, Color(0, 0, 0, 0))
	_rain.visible = weather == "storm"
	for c in _stage.get_children():
		c.queue_free()
	var pics: Array = p.get("pictures", [])
	var big := 260.0 if pics.size() <= 2 else 150.0
	for k in pics.size():
		var name := str(pics[k])
		if not Icons.has_picture(name):
			continue
		var px := big if k == 0 or pics.size() > 2 else big * 0.7
		# Each picture bobs inside a plain box, so the row doesn't undo its move.
		var box := Control.new()
		box.custom_minimum_size = Vector2(px, px + 20)
		box.size_flags_vertical = Control.SIZE_SHRINK_END   # on the ground, not floating in the sky
		_stage.add_child(box)
		var r := Icons.picture_rect(name, px)
		r.size = Vector2(px, px)
		r.position = Vector2(0, 10)
		box.add_child(r)
		var t := r.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		t.tween_property(r, "position:y", -10.0, 1.2 + k * 0.2).as_relative()
		t.tween_property(r, "position:y", 10.0, 1.2 + k * 0.2).as_relative()
	var who := str(p.get("who", "buddy"))
	_buddy.set_mood("happy" if who == "buddy" else "thinking")
	if who == "buddy" and weather != "storm":
		_buddy.play("hop_around" if _i == 0 else "giggle")
	var text := GameState.named(str(p.get("text", "")))
	_bubble.say(text)
	Speech.say(text, str(p.get("lang", "en")))
	_next.text = "NEXT" if _i < _pages.size() - 1 else "LET'S GO!"


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_turn()


func _draw_rain() -> void:
	var w := _rain.size.x
	var h := _rain.size.y
	for k in 60:
		var x := fmod(k * 97.0 + _rain_t * 60.0, w)
		var y := fmod(k * 53.0 + _rain_t * 700.0, h)
		_rain.draw_line(Vector2(x, y), Vector2(x - 8, y + 34), Color(0.85, 0.9, 1.0, 0.55), 3.0, true)


func _finish() -> void:
	Speech.stop()
	GameState.stories_done()
	get_tree().change_scene_to_file("res://scenes/path/learning_path.tscn")
