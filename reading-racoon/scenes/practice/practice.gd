extends Control
## Practice games: just for fun, no hearts and no tests.
## Every lesson game style is a game here. A game opens once its first lesson is reached on
## the path; locked cards say where. Tap an open game to see its 10 levels: each opens when
## the one before it is finished, and keeps its best stars (1-3).
## Racoon's Reading Garden grows beside him as levels get finished.

const SKILL_COLORS := {"Sounds": Palette.TEAL, "Letters": Palette.BAY_DEEP, "Words": Palette.NIPA,
		"Reading": Palette.PLUM, "Stories": Palette.CORAL_DEEP}
const LOCKED := Color("efe9d2")

var _list: GridContainer
var _bubble: SpeechBubble
var _game := {}      # the game whose levels are showing, {} for the game list


func _ready() -> void:
	if not GameState.guard_free_play():
		return
	var column := Kit.page(self)
	Kit.header(column, "Practice", _on_back)
	var talk := HBoxContainer.new()
	talk.add_theme_constant_override("separation", 12)
	column.add_child(talk)
	var raccoon := Raccoon.new()
	raccoon.custom_minimum_size = Vector2(100, 100) if Kit.landscape() else Vector2(130, 130)
	talk.add_child(raccoon)
	_bubble = SpeechBubble.new()
	_bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bubble.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	talk.add_child(_bubble)
	var garden := ReadingGarden.new()
	garden.stage = PracticePool.garden_stage(_finished_levels())
	garden.custom_minimum_size = Vector2(110, 130)
	garden.tooltip_text = "Racoon's Reading Garden"
	talk.add_child(garden)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list = GridContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("h_separation", 18)
	_list.add_theme_constant_override("v_separation", 18)
	scroll.add_child(_list)
	column.add_child(scroll)
	# Back from a level: its game's levels again.
	var back_to := PracticePool.game(GameState.practice_game) if GameState.practice_return else {}
	GameState.practice_return = false
	if back_to.is_empty():
		_show_games()
		_bubble.say(GameState.talk("practice_hello_bubble"))
		Speech.say(GameState.talk("practice_hello"))
	else:
		_show_levels(back_to)


func _on_back() -> void:
	if _game.is_empty():
		GameState.go_home()
	else:
		_show_games()


func _clear() -> void:
	for c in _list.get_children():
		c.queue_free()


func _finished_levels() -> int:
	var n := 0
	for g in GameState.practice:
		for s in GameState.practice[g]:
			n += 1 if int(s) > 0 else 0
	return n


## The child's path has reached a world's lesson (it's done, or the next one to play).
func _reached(world: int, node: int) -> bool:
	if GameState.needs_pretest() or not GameState.world_unlocked(world):
		return false
	return GameState.world_cleared(world) or GameState.path.world(world).done >= node


func _show_games() -> void:
	_game = {}
	_clear()
	_list.columns = 3 if Kit.landscape() else 2
	var games := PracticePool.games()
	# Work out once whether each game is open, then open games first.
	var open := {}
	for g in games:
		open[g.id] = PracticePool.unlocked(g.id, GameState.practice_data, _reached)
	# Open games first, each group in the order the path meets them (sort_custom isn't stable).
	for g in games.filter(func(x): return open[x.id]) + games.filter(func(x): return not open[x.id]):
		_list.add_child(_card(g, open[g.id]))


func _card(g: Dictionary, open: bool) -> Control:
	var color: Color = SKILL_COLORS.get(g.skill, Palette.BLUE)
	var b := ChunkyButton.new()
	b.card_style = true
	b.radius = 28
	var wide := Kit.landscape()
	# On a laptop: disc, name and tag (about 200 px) inside the stitches, which sit 12 px in.
	b.custom_minimum_size = Vector2(0, 224 if wide else 286)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = g.name
	b.pressed.connect(_open.bind(g, open))
	if open:
		b.stitched = true   # an open game's card is sewn round, like a felt patch
	else:
		# A locked card lies flat on the page.
		b.card_style = false
		b.face_color = LOCKED
		b.lift = 0
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 12
	v.offset_right = -12
	v.add_theme_constant_override("separation", 8 if wide else 12)
	b.add_child(v)
	var disc := PanelContainer.new()
	disc.add_theme_stylebox_override("panel", Kit.box(Palette.pale(color, 0.8) if open else LOCKED.darkened(0.06), 70))
	disc.custom_minimum_size = Vector2(96, 96) if wide else Vector2(140, 140)
	disc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_px := 72 if wide else 92
	var icon := Icons.picture_rect(g.icon, icon_px, color.darkened(0.1)) if open \
			else Icons.rect("lock", icon_px, Color("b5a88c"))
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disc.add_child(icon)
	v.add_child(disc)
	var name_label := Kit.label(g.name, 30, Palette.INK if open else Color("6b5a49"), true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_label)
	var tag_text: String = _stars_text(g.id) if open else PracticePool.lock_text(g.id)
	var tag_color: Color = color if open else Color("b5a88c")
	var tag := Kit.label(tag_text, 22, Palette.readable(tag_color.darkened(0.25), Palette.pale(tag_color, 0.8)), true)
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("normal", Kit.box(Palette.pale(tag_color, 0.8), 12, 0, Vector4(14, 4, 14, 6)))
	v.add_child(tag)
	return b


## "Sounds · 7 stars": the game's skill and the stars won so far.
func _stars_text(id: String) -> String:
	var total := 0
	for s in GameState.practice.get(id, []):
		total += int(s)
	var g := PracticePool.game(id)
	return str(g.skill) if total == 0 else "%s  %d / %d stars" % [g.skill, total, PracticePool.LEVELS * 3]


func _open(g: Dictionary, open: bool) -> void:
	if not open:
		Speech.say(GameState.talk("practice_locked", [g.name]))
		return
	_show_levels(g)


## The game's 10 levels: finished ones show their stars, the next one is open, the rest locked.
func _show_levels(g: Dictionary) -> void:
	_game = g
	_clear()
	_list.columns = 5 if Kit.landscape() else 3
	var stars: Array = GameState.practice.get(g.id, [])
	_bubble.say(str(g.line))
	var color: Color = SKILL_COLORS.get(g.skill, Palette.BLUE)
	for n in range(1, PracticePool.LEVELS + 1):
		var open := PracticePool.level_open(stars, n)
		var got := int(stars[n - 1]) if n - 1 < stars.size() else 0
		var b := ChunkyButton.new()
		b.card_style = open
		b.radius = 24
		b.custom_minimum_size = Vector2(0, 170)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "Level %d" % n
		if not open:
			b.face_color = LOCKED
			b.lift = 0
		b.pressed.connect(_play.bind(g, n, open))
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.add_theme_constant_override("separation", 6)
		b.add_child(v)
		if open:
			var num := Kit.label(str(n), 56, Palette.readable(color.darkened(0.2)), true)
			num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			num.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(num)
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_theme_constant_override("separation", 2)
			for k in 3:
				var s := Icons.picture_rect("star", 34)
				s.modulate.a = 1.0 if k < got else 0.22
				row.add_child(s)
			v.add_child(row)
		else:
			var lock := Icons.rect("lock", 56, Color("b5a88c"))
			lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			v.add_child(lock)
		_list.add_child(b)


func _play(g: Dictionary, level: int, open: bool) -> void:
	if not open:
		_bubble.say(GameState.talk("practice_level_locked", [level - 1]))
		return
	if not GameState.guard_free_play():
		return
	Speech.stop()
	GameState.practice_game = g.id
	GameState.practice_level = level
	GameState.practice_words = []
	get_tree().change_scene_to_file("res://scenes/practice/practice_round.tscn")
