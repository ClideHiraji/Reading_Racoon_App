class_name WorldTrail
extends Control
## One world's winding trail: PathNodes on an S-curve, joined by dotted footsteps,
## with faded paper cut-outs of that world's scenery along the edges. Beside each lesson stop is a stepping
## stone where Racoon stands (rock_spot). World 1 has its own background: the river runs through every stop,
## with grass and flowers on its banks and a forest down both sides (drawn here, no pictures).
## A locked world is dark and takes no taps (dark = true).

signal node_pressed(n: Dictionary, node: PathNode)

const ROW_H := 210.0
const SWING := 150.0
const RIVER_HALF := 95.0   # World 1: half the river's width; the stops sit on it
const TREE_DARK := Color("3f8f4a")
const TREE_MID := Color("4e9e55")
const TREE_LIGHT := Color("63b066")
const DECOR := {
	"river": ["waves", "cloud", "fish"],
	"grove": ["tree", "palm", "pear"],
	"village": ["hut", "tree", "hen"],
	"bay": ["boat", "waves", "fish"],
	"mountain": ["mountain", "tree", "cloud"],
}

var nodes: Array[PathNode] = []
var _layout: Array = []
var _scene := "river"
var _color := Palette.TEAL
var _focus := -1
## A locked world: shown dark, and its stops take no taps until the world before it is finished.
var dark := false:
	set(v):
		dark = v
		modulate = Color(0.45, 0.45, 0.52) if v else Color.WHITE
		for n in nodes:
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE if v else Control.MOUSE_FILTER_PASS
			n.disabled = v


func setup(layout: Array, world_color: Color, scene: String) -> void:
	_layout = layout
	_color = world_color
	_scene = scene
	custom_minimum_size = Vector2(0, ROW_H * layout.size() + 20)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in layout.size():
		var n: Dictionary = layout[i]
		var node := PathNode.new()
		node.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(node)
		node.picture = str(n.get("picture", ""))
		node.setup(n.kind, n.state, world_color)
		node.pressed.connect(func(): node_pressed.emit(n, node))
		nodes.append(node)
		if _focus < 0 and n.state in ["current", "practice", "ready"]:
			_focus = i
	resized.connect(_place)


func focus_index() -> int:
	return _focus


func row_offset(i: int) -> float:
	return sin(i * 0.95 + 0.6) * SWING


func node_center(i: int) -> Vector2:
	return Vector2(size.x / 2 + row_offset(i), ROW_H * i + ROW_H / 2 + 10)


func _place() -> void:
	for i in nodes.size():
		var node := nodes[i]
		node.position = node_center(i) - node.disc_center()
	queue_redraw()


## Where Racoon's feet stand beside a stop: on its stepping stone, on the side with more room. In World 1 the
## stone is on the river bank right beside the stop.
func rock_spot(i: int) -> Vector2:
	var c := node_center(i)
	if _scene == "river":
		var side := -1.0 if c.x > size.x / 2.0 else 1.0
		return Vector2(c.x + side * (RIVER_HALF + 70.0), c.y + 40.0)
	return Vector2(100.0 if row_offset(i) >= 0.0 else size.x - 100.0, c.y + 64.0)


## World 1: the river's middle at height y. It runs through every stop and curves smoothly between them.
func river_x(y: float) -> float:
	var n := _layout.size()
	if n == 0:
		return size.x / 2.0
	var f := clampf((y - ROW_H / 2.0 - 10.0) / ROW_H, 0.0, n - 1.0)
	var i := int(f)
	var t := f - i
	t = t * t * (3.0 - 2.0 * t)
	return lerpf(node_center(i).x, node_center(mini(i + 1, n - 1)).x, t)


func _draw() -> void:
	var river := _scene == "river"
	if river:
		_draw_river()
	var decor: Array = DECOR.get(_scene, ["cloud"])
	for i in _layout.size():
		if str(_layout[i].kind) == "lesson":   # its stepping stone
			var r := rock_spot(i)
			Smooth.polygon(self, DropZone._oval(r + Vector2(0, 6), 62, 18), Palette.SHADOW)
			Smooth.polygon(self, DropZone._oval(r, 62, 18), Color("a59d92"))
			Smooth.polygon(self, DropZone._oval(r + Vector2(-14, -5), 24, 6), Color("bdb6ac"))
			continue
		if river or i == _focus:   # World 1 has its forest instead of the cut-outs
			continue
		var off := row_offset(i)
		var x := size.x * (0.14 if off > 0 else 0.86)
		var icon: String = decor[i % decor.size()]
		Icons.draw(self, icon, Vector2(x, node_center(i).y + 10), 84, Palette.pale(_color, 0.8))
	for i in range(1, _layout.size()):
		var done: bool = _layout[i - 1].state in ["done", "open", "bonus_done"]
		_dots(node_center(i - 1), node_center(i), Palette.MANGO if done else Palette.PAPER_DEEP.darkened(0.08))


## World 1: meadow, the river through the stops, flowers on both banks, then the forest from the top down
## (each lower row overlaps the one behind it, so it looks dense). Drawn once with circles: no texture memory.
## Debug by hand: change RIVER_HALF or the 64 / 50 tree spacing below and look at the map.
func _draw_river() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.pale(Palette.LEAF, 0.82))
	var water := PackedVector2Array()
	var other := PackedVector2Array()
	for k in int(size.y / 20.0) + 2:
		var y := minf(k * 20.0, size.y)
		water.append(Vector2(river_x(y) - RIVER_HALF, y))
		other.append(Vector2(river_x(y) + RIVER_HALF, y))
	other.reverse()
	water.append_array(other)
	draw_colored_polygon(water, Palette.pale(Palette.TEAL, 0.45))
	for y in range(30, int(size.y) - 10, 50):
		for side: float in [-1.0, 1.0]:
			var mid := river_x(y)
			var f := Vector2(mid + side * (RIVER_HALF + 24.0 + 16.0 * _jit(y, side)), y + 10.0 * _jit(side, y))
			draw_circle(f, 6.0, Color.WHITE)
			draw_circle(f, 2.5, Palette.MANGO)
			var x := mid + side * (RIVER_HALF + 125.0)   # the forest starts past the grass and Racoon's stones
			while x > 20.0 and x < size.x - 20.0:
				_tree(Vector2(x + 14.0 * _jit(x, y), y + 10.0 * _jit(y, x)))
				x += side * 64.0


func _tree(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(-5, 10), Vector2(10, 22)), Color("8a5a2b"))
	draw_circle(p + Vector2(0, 2), 30.0, TREE_DARK)
	draw_circle(p + Vector2(-17, 10), 21.0, TREE_MID)
	draw_circle(p + Vector2(17, 10), 21.0, TREE_MID)
	draw_circle(p + Vector2(-7, -8), 15.0, TREE_LIGHT)


## A steady "random" -1..1 from two numbers, so the forest looks the same every time.
static func _jit(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0


## Footstep dots along a gentle curve between two node centers.
func _dots(a: Vector2, b: Vector2, col: Color) -> void:
	var mid := (a + b) / 2 + Vector2((a.x - b.x) * 0.25, 0)
	var steps := 7
	for s in range(1, steps):
		var t := float(s) / steps
		var p := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
		draw_circle(p + Vector2(0, 3), 7, Color(Palette.SHADOW, 0.12))
		draw_circle(p, 7, col)
