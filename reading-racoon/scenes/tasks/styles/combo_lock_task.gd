extends ChoiceStyle
## Combination Lock: a padlock with one ring of syllables per part (2, or 3 for the hard words). Turn each
## ring with its arrows until the parts make the word you heard, then tap the lock to open it.
## The answer is the syllables joined with "|" ("o|so", "pa|ru|ro").
## Content: task_type "combo_lock" with "rings": [[8 syllables], ...] and "picture".

var _rings: Array = []          # each ring's syllables
var _at: Array[int] = []        # which syllable each ring shows
var _labels: Array[Label] = []
var _word: Label
var _lock: ChunkyButton
var _open := false


func build(item: Dictionary) -> void:
	var top := target(130.0)
	if top:
		add_child(top)
	_rings = item.rings
	var answer := str(item.answer).split("|")
	var body := PanelContainer.new()
	body.add_theme_stylebox_override("panel", Kit.box(Palette.MANGO, 34, 8, Vector4(26, 22, 26, 22)))
	body.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	body.add_child(row)
	for r in _rings.size():
		var ring: Array = _rings[r]
		# Never start on the answer.
		var start := (ring.find(answer[r]) + 3) % ring.size() if r < answer.size() else 0
		_at.append(start)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		row.add_child(col)
		col.add_child(_arrow(true, r, -1))
		var face := PanelContainer.new()
		face.add_theme_stylebox_override("panel", Kit.box(Palette.CARD, 18, 4))
		face.custom_minimum_size = Vector2(170, 120)
		var l := Kit.word_label(str(ring[start]), 60)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		face.add_child(l)
		col.add_child(face)
		_labels.append(l)
		col.add_child(_arrow(false, r, 1))
		_cards[str(r)] = face
	_word = Kit.word_label("", 64)
	add_child(_word)
	_lock = ChunkyButton.new()
	_lock.icon_name = "lock"
	_lock.text = "OPEN"
	_lock.face_color = Palette.ORANGE
	_lock.radius = 28
	_lock.custom_minimum_size = Vector2(300, 110)
	_lock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_lock.pressed.connect(_try_open)
	add_child(_lock)
	_show_word()


## An up or down arrow (drawn, since the icons only point sideways): turns that ring one step.
func _arrow(up: bool, ring: int, step: int) -> ChunkyButton:
	var b := ChunkyButton.new()
	var tri := Control.new()
	tri.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tri.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tri.draw.connect(func():
		var c := tri.size / 2 - Vector2(0, 3)
		var d := -1.0 if up else 1.0
		Smooth.polygon(tri, PackedVector2Array([c + Vector2(-22, -10 * d), c + Vector2(22, -10 * d),
				c + Vector2(0, 14 * d)]), Palette.CARD))
	b.add_child(tri)
	b.face_color = Palette.MANGO_DEEP
	b.radius = 18
	b.lift = 4
	b.custom_minimum_size = Vector2(170, 64)
	b.tooltip_text = "Turn the ring"
	b.pressed.connect(_turn.bind(ring, step))
	return b


func _turn(ring: int, step: int) -> void:
	if _locked:
		return
	var n: int = (_rings[ring] as Array).size()
	_at[ring] = (_at[ring] + step + n) % n
	_labels[ring].text = str(_rings[ring][_at[ring]])
	pop("click")
	_show_word()


func _show_word() -> void:
	var parts := []
	for r in _rings.size():
		parts.append(str(_rings[r][_at[r]]))
	_word.text = "".join(parts)


func _current() -> String:
	var parts := []
	for r in _rings.size():
		parts.append(str(_rings[r][_at[r]]))
	return "|".join(parts)


func _try_open() -> void:
	if _locked:
		return
	_locked = true
	answered.emit(_current(), Time.get_ticks_msec() - _started)


func try_again(_chosen: String) -> void:
	_started = Time.get_ticks_msec()
	_locked = false


## The rings turn to the answer; the lock opens when the child got it.
func show_result(chosen: String, answer: String) -> void:
	_locked = true
	var parts := answer.split("|")
	for r in mini(parts.size(), _rings.size()):
		var i: int = (_rings[r] as Array).find(parts[r])
		if i >= 0:
			_at[r] = i
			_labels[r].text = parts[r]
	_show_word()
	_word.add_theme_color_override("font_color", Palette.readable(Palette.RIGHT))
	_lock.disabled = true
	_lock.icon_name = "check" if chosen == answer else "lock"
	_lock.face_color = Palette.RIGHT if chosen == answer else Palette.ALMOST
	_lock.text = "OPEN!" if chosen == answer else answer.replace("|", "")


func answer_text(answer: String) -> String:
	return answer.replace("|", "")
