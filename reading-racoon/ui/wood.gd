class_name Wood
## Wooden things on the walking path: a planked board (signs, the boxes of parts at the train station) and a
## sign on a post stuck in the ground.
## Debug by hand: add Wood.sign(Wood.picture("cat", 150), 90) to any screen to see one.

const FACE := Color("c99561")
const LINE := Color("b27f4c")
const EDGE := Color("7a5233")


## A planked wooden board in `r`, drawn on `ci` (dark edge, soft shadow under it).
static func draw(ci: CanvasItem, r: Rect2) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = FACE
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(4)
	sb.border_color = EDGE
	sb.shadow_color = Palette.SHADOW
	sb.shadow_offset = Vector2(0, 5)
	sb.shadow_size = 1
	ci.draw_style_box(sb, r)
	var y := r.position.y + 25.0
	while y < r.end.y - 8.0:
		ci.draw_line(Vector2(r.position.x + 4.0, y), Vector2(r.end.x - 4.0, y), LINE, 3.0)
		y += 25.0


## A sign: `content` on a wooden board, on a post `post` px tall.
static func sign(content: Control, post: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var board := MarginContainer.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "top", "right", "bottom"]:
		board.add_theme_constant_override("margin_" + side, 16)
	board.draw.connect(func(): draw(board, Rect2(Vector2.ZERO, board.size)))
	board.add_child(content)
	v.add_child(board)
	var leg := Control.new()
	leg.custom_minimum_size = Vector2(18, post)
	leg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leg.draw.connect(func(): leg.draw_rect(Rect2(Vector2.ZERO, leg.size), EDGE))
	v.add_child(leg)
	return v


## A picture on a white sheet, for a picture sign (brown pictures still show on the wood).
static func picture(name: String, px: float) -> PanelContainer:
	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Palette.CARD
	sb.set_corner_radius_all(12)
	sheet.add_theme_stylebox_override("panel", sb)
	sheet.custom_minimum_size = Vector2(px, px)
	if Icons.exists(name):
		var pic := Icons.picture_rect(name, px - 10.0)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sheet.add_child(pic)
	return sheet
