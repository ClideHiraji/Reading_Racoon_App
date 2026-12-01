extends Control
## The learning path: one storybook "page" per world, with a paper-cut scene of a Butuan place,
## skill bars, then a winding trail of lessons, a treasure chest and a trophy.
## BKT decides when a world is cleared and the next one opens; this screen only shows it.

## On a laptop Racoon stands in a column this wide beside the map.
const SIDE_W := 300.0

@onready var scroll: ScrollContainer = %Scroll
@onready var content: VBoxContainer = %Content

var _guide: Raccoon
var _bubble: SpeechBubble
static var _last_stone := {}   # world -> the stone Racoon stood on last time (he hops from it to the next)
var _focus_trail: WorldTrail
var _focus_idx := -1


func _ready() -> void:
	if not GameState.guard():   # Adventure's hours; otherwise back to the hub
		return
	# The way-home story first, when one is waiting (the opening, a guardian, the homecoming).
	var stories := GameState.pending_stories()
	if not stories.is_empty():
		GameState.play_stories.call_deferred(stories)
		return
	# Only when run from the editor: a debug build on a class tablet must not let a child
	# wipe their progress with one tap.
	%Reset.visible = OS.has_feature("editor")
	%Reset.pressed.connect(_on_reset)
	%HomeButton.pressed.connect(GameState.go_home)   # the hub holds the Closet
	%HomeButton.add_to_group("back_button")   # Android Back and Escape
	_fit_shape()
	_add_story_button()
	GameState.wallet_changed.connect(_update_top_bar)
	_update_top_bar()
	var timer := Timer.new()
	timer.wait_time = 20.0
	timer.autostart = true
	timer.timeout.connect(func():
		if GameState.guard():
			_update_top_bar())
	add_child(timer)
	await _build()
	if GameState.needs_pretest():
		scroll.scroll_vertical = 0
		_say(GameState.talk("path_start_top"), "happy")
		return
	_scroll_to_focus()
	var chest_waiting := GameState.path.chest_ready(GameState.lesson_world)
	_say(GameState.line("chest" if chest_waiting else "path_hello"), "happy")


## The top bar clears a notch. On a laptop the map sits in the middle of the screen.
func _fit_shape() -> void:
	var safe := Kit.insets()
	var bar: StyleBoxFlat = $TopBar.get_theme_stylebox("panel").duplicate()
	bar.content_margin_top += safe.top
	$TopBar.add_theme_stylebox_override("panel", bar)
	$TopBar.offset_bottom += safe.top
	scroll.offset_top += safe.top
	if not Kit.landscape():
		return
	# A laptop: the map in the middle, as wide as before; Racoon stands on it beside his lesson, like on a phone.
	var side := (40 + SIDE_W + 48) / 2.0
	scroll.offset_left = side
	scroll.offset_right = -side


func _build() -> void:
	for c in content.get_children():
		c.queue_free()
	_guide = null
	_bubble = null
	_focus_trail = null
	content.add_child(_spacer(28))
	if GameState.needs_pretest():
		content.add_child(_margin(_test_card("pre"), 24, 0))
		content.add_child(_spacer(20))
	elif GameState.post_test_ready():
		content.add_child(_margin(_test_card("post"), 24, 0))
		content.add_child(_spacer(20))
	for level in range(1, SkillCatalog.MAX_LEVEL + 1):
		_add_world(level)
	content.add_child(_spacer(140))
	# A drag that starts on a card, a banner or Racoon must still scroll the map (like the Closet):
	# nothing on the map keeps the touch to itself; buttons still get their taps.
	for n in content.find_children("*", "Control", true, false):
		if (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	await get_tree().process_frame
	await get_tree().process_frame


func _add_world(level: int) -> void:
	var info := SkillCatalog.world(level)
	var has_content := level <= GameState.content_max_level()
	var unlocked := GameState.world_unlocked(level)
	var cleared := unlocked and GameState.world_cleared(level)
	var color: Color = info.color if unlocked else Palette.PAPER_DEEP.darkened(0.15)
	content.add_child(_margin(_banner(level, info, has_content, unlocked), 24, 0))
	var trail := WorldTrail.new()
	# Before the pre-test every lesson stays locked; the START is on the test card.
	var nodes_open := unlocked and not GameState.needs_pretest()
	var layout := GameState.path.layout(level, nodes_open, cleared)
	for n in layout:   # each lesson stop shows its game style's picture
		if n.kind == "lesson":
			n["picture"] = str(GameStyles.info(GameStyles.for_lesson(level, n.node)).get("icon", ""))
	trail.setup(layout, color, info.scene)
	trail.node_pressed.connect(_on_node_pressed.bind(level))
	content.add_child(trail)
	trail.dark = not unlocked   # locked: dark and untappable until the world before is finished
	if _focus_trail == null and unlocked:
		var idx := 0 if not nodes_open else trail.focus_index()
		if idx < 0 and (level == GameState.model.highest_unlocked or level == GameState.content_max_level()):
			idx = trail.nodes.size() - 1
		if idx >= 0:
			_place_guide(trail, idx, level)


## The raccoon stands beside the node to play, on the side with more room,
## with its speech bubble underneath.
func _place_guide(trail: WorldTrail, idx: int, level := 0) -> void:
	_focus_trail = trail
	_focus_idx = idx
	_guide = Raccoon.new()
	_guide.custom_minimum_size = Vector2(160, 160)
	_guide.size = Vector2(160, 160)
	_bubble = SpeechBubble.new()
	_bubble.tail = "up"
	trail.add_child(_guide)
	trail.add_child(_bubble)
	# Racoon stands on the stepping stone beside the lesson to play; after a lesson he hops from the last one.
	var from: int = _last_stone.get(level, idx)
	_last_stone[level] = idx
	trail.resized.connect(func():
		var feet := trail.rock_spot(idx)
		_guide.position = feet - Vector2(80, 150)
		_bubble.position = Vector2(clampf(feet.x - 84, 16, trail.size.x - 320), feet.y + 30)
		if from != idx and not _guide.has_meta("hopped"):
			_guide.set_meta("hopped", true)
			var old := trail.rock_spot(from) - Vector2(80, 150)
			var mid := (old + _guide.position) / 2.0 - Vector2(0, 90)
			var to := _guide.position
			_guide.position = old
			var t := _guide.create_tween().set_trans(Tween.TRANS_QUAD)
			t.tween_interval(0.5)
			t.tween_property(_guide, "position", mid, 0.3).set_ease(Tween.EASE_OUT)
			t.tween_property(_guide, "position", to, 0.3).set_ease(Tween.EASE_IN))


## Read positions now, after layout has settled (earlier values can be stale).
func _scroll_to_focus() -> void:
	if _focus_trail:
		var y := _focus_trail.position.y + _focus_trail.node_center(_focus_idx).y
		scroll.scroll_vertical = int(y - scroll.size.y * 0.45)


# --- World banner: a storybook page header ---------------------------------------------

func _banner(level: int, info: Dictionary, has_content: bool, unlocked: bool) -> Control:
	var color: Color = info.color
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _paper_box(Palette.CARD, 30, 8))
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	card.add_child(v)

	var scenery := PaperScenery.new()
	scenery.scene = info.scene
	scenery.fade = 0.0 if unlocked else 0.85
	scenery.custom_minimum_size = Vector2(0, 170)
	v.add_child(scenery)
	var ribbon_bg: Color = color if unlocked else Palette.INK_SOFT
	var ribbon := _pill("LEVEL %d" % level, ribbon_bg, Palette.text_on(ribbon_bg), 22)
	ribbon.position = Vector2(20, 18)
	scenery.add_child(ribbon)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	v.add_child(_margin(body, 26, 20))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.add_child(_icon_disc(info.icon, color if unlocked else Palette.INK_SOFT, 64))
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", -4)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(_label(info.name, 40, Palette.INK, true))
	var sub := "Coming soon" if not has_content else (
			"Level %d" % level if unlocked else "Finish Level %d to open" % (level - 1))
	titles.add_child(_label(sub, 24, Palette.INK_SOFT))
	head.add_child(titles)
	if not unlocked:
		head.add_child(Icons.rect("lock", 46, Palette.INK_SOFT))
	body.add_child(head)
	# Skill bars are for teachers (their dashboard has them), so the banner stays slim.
	return card


## The tests sit at the top of the map and start only when the child taps START:
## the "Reading Adventure" pre-test before any lesson, and "Big Reading Day",
## the post-test, once the teacher opens it.
func _test_card(kind: String) -> Control:
	var pre := kind == "pre"
	var card := PanelContainer.new()
	card.name = "PreTestCard" if pre else "PostTestCard"
	var sb := _paper_box(Palette.SKY if pre else Palette.PLUM_LIGHT, 28, 8)
	sb.set_content_margin_all(24)
	card.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.add_child(_icon_disc("book" if pre else "trophy", Palette.BLUE if pre else Palette.PLUM, 84))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(_label("Reading Adventure!" if pre else "Big Reading Day!", 38, Palette.INK, true))
	titles.add_child(_label(GameState.talk("path_pretest_label") if pre
			else "Show your teacher how much you've grown.", 24, Palette.INK))
	head.add_child(titles)
	v.add_child(head)
	# What's coming, in pictures, and no hearts.
	var kinds := HBoxContainer.new()
	kinds.add_theme_constant_override("separation", 12)
	for k in [["ear", "Sounds", Palette.TEAL], ["pencil", "Letters", Palette.BAY_DEEP],
			["stories", "Stories", Palette.CORAL_DEEP]]:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", _flat(Palette.CARD, 20))
		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 2)
		tile.add_child(tv)
		var icon := Icons.rect(k[0], 52, k[2])
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tv.add_child(icon)
		var name_l := _label(k[1], 24, Palette.INK, true)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(name_l)
		kinds.add_child(tile)
	v.add_child(kinds)
	var hearts := HBoxContainer.new()
	hearts.add_theme_constant_override("separation", 10)
	hearts.add_child(Icons.rect("heart", 34, Palette.PAPER_DEEP.darkened(0.1)))
	var no_hearts := _label("No hearts today. Just try your best!", 26, Palette.INK, true)
	no_hearts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no_hearts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hearts.add_child(no_hearts)
	v.add_child(hearts)
	var go := ChunkyButton.new()
	go.name = "Start"
	go.text = "START"
	go.face_color = Palette.ORANGE
	go.icon_name = "play"
	go.icon_px = 44
	go.add_theme_font_size_override("font_size", 40)
	go.custom_minimum_size = Vector2(0, 120)
	go.pressed.connect(func():
		Speech.stop()
		GameState.start_assessment(kind))
	v.add_child(go)
	return card


func _on_node_pressed(n: Dictionary, node: PathNode, level: int) -> void:
	var world_name: String = SkillCatalog.world(level).name
	if level > GameState.content_max_level():
		_say(GameState.talk("path_soon", [world_name]), "thinking")
		return
	if GameState.needs_pretest():
		_say(GameState.talk("path_first_top"), "thinking")
		_shake(node)
		create_tween().tween_property(scroll, "scroll_vertical", 0, 0.4)
		return
	match n.kind:
		"lesson":
			if n.state == "locked":
				_say(GameState.talk("path_finish_above"), "thinking")
				_shake(node)
				return
			Speech.stop()
			GameState.start_lesson(level, n.node, n.state in ["bonus", "bonus_done"])
		"chest":
			match n.state:
				"ready":
					var coins := GameState.open_chest(level)
					Sfx.play("coin")
					var at := scroll.scroll_vertical
					await _build()
					scroll.scroll_vertical = at
					_say(GameState.talk("path_treasure", [coins]), "celebrate")
					_coins_popup(coins)   # only the first time: an open chest says nothing again
				"open":
					pass   # already opened: no message again
				_:
					_say(GameState.talk("path_chest_two"), "thinking")
					_shake(node)
		"trophy":
			if n.state == "won":   # a button that plays the world's guardian scene again (no new rewards)
				Sfx.play("fanfare")
				var how := "finish" if GameState.path.world(level).done > 0 else "skip"
				GameState.play_stories(["guardian_%d_%s" % [level, how]])
			else:
				_say(GameState.talk("path_trophy"), "encourage")


## The chest's one pop-up: the coins it gave. Tapping anywhere on it closes it.
func _coins_popup(coins: int) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.23, 0.16, 0.12, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var card := PanelContainer.new()
	card.name = "ChestCard"
	var box := _paper_box(Palette.CARD, 32, 8)
	box.set_content_margin_all(36)   # the coins and OK keep off the card's edge
	card.add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	card.add_child(col)
	var coins_pic := Icons.picture_rect("coins", 120.0)
	coins_pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(coins_pic)
	var l := _label(GameState.talk("path_treasure", [coins]), 40, Palette.INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# A wrapping label in a CenterContainer has no width of its own: give it one, or each word stacks.
	l.custom_minimum_size.x = minf(480.0, get_viewport_rect().size.x - 160.0)
	col.add_child(l)
	var ok := ChunkyButton.new()
	ok.text = "OK"
	ok.face_color = Palette.ORANGE
	ok.custom_minimum_size = Vector2(220, 90)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ok)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(card)
	dim.add_child(center)
	ok.pressed.connect(dim.queue_free)
	Kit.pop(card, 1.08)


func _say(text: String, mood: String) -> void:
	if _guide:
		_guide.set_mood(mood)
	if _bubble:
		_bubble.say(text)


func _shake(node: Control) -> void:
	var x := node.position.x
	var t := create_tween()
	for d in [12.0, -12.0, 8.0, 0.0]:
		t.tween_property(node, "position:x", x + d, 0.05)


## A storybook button in the top bar: the opening story again (only after the pre-test, once it was told).
func _add_story_button() -> void:
	if GameState.needs_pretest() or not GameState.story.seen.has("opening"):
		return
	var b := ChunkyButton.new()
	b.name = "StoryButton"
	b.icon_name = "stories"
	b.icon_px = 44
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.face_color = Palette.BLUE
	b.radius = 26
	b.custom_minimum_size = Vector2(88, 88)
	b.tooltip_text = "Watch the story again"
	b.pressed.connect(func(): GameState.play_stories(["opening"]))
	%HomeButton.get_parent().add_child(b)
	%HomeButton.get_parent().move_child(b, %HomeButton.get_index() + 1)


func _update_top_bar() -> void:
	var top := mini(GameState.model.highest_unlocked, maxi(GameState.content_max_level(), 1))
	var info := SkillCatalog.world(top)
	%WorldIcon.texture = Icons.tex(info.icon)
	%WorldDisc.add_theme_stylebox_override("panel", _flat(info.color, 30))
	%WorldName.text = info.name
	%WorldLevel.text = "LEVEL %d" % top
	var d := GameState.access_decision()
	if d.status == "after_school":
		# After-school play has a daily limit with a countdown.
		%WorldLevel.text += "  ·  %d MIN LEFT" % d.minutes_left
	%Coins.text = str(GameState.wallet.coins)
	%Xp.text = str(GameState.wallet.xp)


func _on_reset() -> void:
	GameState.reset_progress()
	_update_top_bar()
	await _build()
	scroll.scroll_vertical = 0
	_say(GameState.talk("path_fresh"), "happy")


# --- Small builders ----------------------------------------------------------------------

func _paper_box(col: Color, r: int, lift: int) -> PaperBox:
	var sb := _flat(col, r)
	sb.shadow_color = Color(Palette.SHADOW, 0.2)
	sb.shadow_offset = Vector2(0, lift)
	sb.shadow_size = 1
	return sb


func _flat(col: Color, r: int) -> PaperBox:
	var sb := PaperBox.new()   # cut from paper
	sb.bg_color = col
	sb.set_corner_radius_all(r)
	sb.anti_aliasing = true
	return sb


func _pill(text: String, bg: Color, fg: Color, fs: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _paper_box(bg, 16, 4)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 4
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var l := _label(text, fs, fg, true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(l)
	return p


func _icon_disc(icon: String, color: Color, px: float) -> Control:
	var p := PanelContainer.new()
	var sb := _paper_box(color, int(px / 2), 4)
	sb.set_content_margin_all(px * 0.18)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(Icons.rect(icon, px * 0.64, Palette.text_on(color)))
	return p


func _label(text: String, fs: int, col: Color, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	if bold:
		l.theme_type_variation = &"TitleLabel"
		l.add_theme_font_size_override("font_size", fs)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _margin(child: Control, h: int, v: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", h)
	m.add_theme_constant_override("margin_right", h)
	m.add_theme_constant_override("margin_top", v)
	m.add_theme_constant_override("margin_bottom", v)
	m.add_child(child)
	return m


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
