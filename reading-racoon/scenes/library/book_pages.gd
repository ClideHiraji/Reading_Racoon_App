class_name BookPages
extends Control
## A printed-book view for teacher books made from a PDF: one page on a phone, two side by
## side on a laptop. Zoom with a pinch, the mouse wheel, a double tap or zoom_by(); drag to
## move around a zoomed page. A swipe (when not zoomed) asks the reader to turn the page.
## Page looks wrong? Check show_pages() got Texture2Ds (a String means "not downloaded yet").

signal swiped(step: int)

const MAX_ZOOM := 3.0
const MARGIN := 16.0
const PAPER_ASPECT := 0.75   # width / height of a page we have no picture for yet

var zoom := 1.0
var _book: HBoxContainer      # the page(s), scaled for zoom
var _shadow: Panel
var _aspects: Array[float] = []
var _book_size := Vector2.ZERO
var _offset := Vector2.ZERO   # how far a zoomed book is moved from the middle
var _touches := {}
var _pinch_from := 0.0
var _pinch_zoom := 1.0
var _swipe_from := Vector2.INF
var _mouse_down := false


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shadow = Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.set_corner_radius_all(6)
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 18
	box.shadow_offset = Vector2(0, 8)
	_shadow.add_theme_stylebox_override("panel", box)
	_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shadow)
	_book = HBoxContainer.new()
	_book.add_theme_constant_override("separation", 0)
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_book)
	resized.connect(_layout)


## pages: a Texture2D per page, or the page's words while its picture isn't downloaded.
func show_pages(pages: Array) -> void:
	for c in _book.get_children():
		_book.remove_child(c)
		c.queue_free()
	_aspects.clear()
	for i in pages.size():
		if i > 0:
			var gutter := ColorRect.new()
			gutter.color = Color(0, 0, 0, 0.18)
			gutter.custom_minimum_size = Vector2(2, 0)
			gutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_book.add_child(gutter)
		var p = pages[i]
		if p is Texture2D:
			var r := TextureRect.new()
			r.texture = p
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.stretch_mode = TextureRect.STRETCH_SCALE
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_book.add_child(r)
			_aspects.append(float(p.get_width()) / maxf(1.0, float(p.get_height())))
		else:
			var paper := PanelContainer.new()
			paper.add_theme_stylebox_override("panel", Kit.box(Palette.CARD, 0, 0, Vector4(24, 24, 24, 24)))
			paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var l := Kit.label(str(p) if str(p) != "" else "This page is still downloading.", 30, Palette.INK_SOFT)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			paper.add_child(l)
			_book.add_child(paper)
			_aspects.append(PAPER_ASPECT)
	zoom = 1.0
	_offset = Vector2.ZERO
	_layout()


func zoom_by(step: float) -> void:
	set_zoom(zoom + step)


func set_zoom(value: float) -> void:
	zoom = clampf(value, 1.0, MAX_ZOOM)
	if zoom == 1.0:
		_offset = Vector2.ZERO
	_layout()


## Fits the page(s) to the space, then applies the zoom and the move.
func _layout() -> void:
	if _aspects.is_empty() or size.x <= 0 or size.y <= 0:
		return
	var total := 0.0
	for a in _aspects:
		total += a
	var room := size - Vector2(MARGIN, MARGIN) * 2
	var h := minf(room.y, room.x / total)
	var children := _book.get_children().filter(func(c): return not (c is ColorRect))
	for i in children.size():
		children[i].custom_minimum_size = Vector2(floorf(h * _aspects[i]), h)
	_book_size = Vector2(floorf(h * total) + 2 * (children.size() - 1), h)
	_book.size = _book_size
	var reach := ((_book_size * zoom - size) / 2.0).max(Vector2.ZERO)
	_offset = _offset.clamp(-reach, reach)
	for node in [_book, _shadow]:
		node.size = _book_size
		node.pivot_offset = _book_size / 2.0
		node.scale = Vector2(zoom, zoom)
		node.position = (size - _book_size) / 2.0 + _offset


func _gui_input(event: InputEvent) -> void:
	# Fingers: pinch to zoom, drag a zoomed page, swipe to turn, double tap to zoom.
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			if _touches.size() == 2:
				_pinch_from = _spread()
				_pinch_zoom = zoom
				_swipe_from = Vector2.INF
			elif _touches.size() == 1:
				_swipe_from = event.position
			if event.double_tap:
				set_zoom(1.0 if zoom > 1.0 else 2.0)
				_swipe_from = Vector2.INF
		else:
			_touches.erase(event.index)
			if _touches.is_empty():
				_end_swipe(event.position)
		accept_event()
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() >= 2 and _pinch_from > 0.0:
			set_zoom(_pinch_zoom * _spread() / _pinch_from)
		elif zoom > 1.0:
			_offset += event.relative
			_layout()
		accept_event()
	# A real mouse (not the one Android makes up from touches): wheel, drag, double click.
	elif event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
				zoom_by(0.25)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
				zoom_by(-0.25)
			elif event.button_index == MOUSE_BUTTON_LEFT:
				if event.double_click:
					set_zoom(1.0 if zoom > 1.0 else 2.0)
					_mouse_down = false
				elif event.pressed:
					_mouse_down = true
					_swipe_from = event.position
				else:
					_mouse_down = false
					_end_swipe(event.position)
			accept_event()
		elif event is InputEventMouseMotion and _mouse_down and zoom > 1.0:
			_offset += event.relative
			_layout()
			accept_event()


func _end_swipe(at: Vector2) -> void:
	if _swipe_from == Vector2.INF:
		return
	var moved := at - _swipe_from
	_swipe_from = Vector2.INF
	if zoom == 1.0 and absf(moved.x) > 80.0 and absf(moved.x) > absf(moved.y) * 1.5:
		swiped.emit(1 if moved.x < 0 else -1)


func _spread() -> float:
	var points := _touches.values()
	return points[0].distance_to(points[1]) if points.size() >= 2 else 0.0
