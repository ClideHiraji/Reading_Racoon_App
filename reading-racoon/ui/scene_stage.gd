class_name SceneStage
extends Control
## The walking riverside scene behind some lessons (GameStyles.SCENES): a sky fade, then three SVG layers
## (assets/scenes/<scene>_<laptop|phone>_<back|trees|ground>.svg, made by tools/scene-art) repeated side by
## side, each scrolling at its own speed, and moving water (ui/river_water.gdshader).
## Racoon and his bubble stand in it (the lesson moves them here); a game style places him with stand()
## and moves the journey on with walk() or slide(). The scroll stays for the whole lesson.
## Debug by hand: change `scroll` in the remote inspector and the layers slide.

## Each layer and how fast it moves compared with the ground (far hills slowest).
const LAYERS := [["back", 0.3], ["trees", 0.7], ["ground", 1.0]]
## (trees' foot, meadow top, shore, water top) as fractions of the height. Same as tools/scene-art BANDS.
const BANDS := {
	"meadow_laptop": [0.34, 0.35, 0.78, 0.82],
	"meadow_phone": [0.39, 0.40, 0.79, 0.81],
	"riverbank_laptop": [0.56, 0.57, 0.60, 0.62],
	"riverbank_phone": [0.46, 0.47, 0.50, 0.52],
}
## Where Racoon's feet stand, as a fraction of the height (on the grass, just above the shore).
const FEET := {"meadow_laptop": 0.73, "meadow_phone": 0.77, "riverbank_laptop": 0.60, "riverbank_phone": 0.50}
## One walk, in the art's pixels.
const STEP := {"laptop": 520.0, "phone": 300.0}
const WALK_TIME := 1.2
const SKY_TOP := Color("bfe8c8")
const SKY_BOTTOM := Color("9ad8ab")

var scene := "meadow"
## How far the journey has gone, in the art's pixels (the ground moves 1:1, the far layers slower).
var scroll := 0.0:
	set(v):
		scroll = v
		queue_redraw()
		if _water:
			(_water.material as ShaderMaterial).set_shader_parameter("scroll", v)
var buddy: Control   # Racoon, once the lesson moves him here
var _tex: Array[Texture2D] = []
var _water: ColorRect


func setup(scene_name: String) -> void:
	scene = scene_name
	add_to_group(&"scene_stage")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tex.clear()
	for l in LAYERS:
		_tex.append(load("res://assets/scenes/%s_%s.svg" % [_key(), l[0]]))
	_water = ColorRect.new()
	_water.name = "Water"
	_water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://ui/river_water.gdshader")
	_water.material = m
	add_child(_water)
	resized.connect(_fit)
	_fit()


func _shape() -> String:
	return "laptop" if Kit.landscape() else "phone"


func _key() -> String:
	return "%s_%s" % [scene, _shape()]


## A band's line in this node's pixels: 0 trees' foot, 1 meadow top, 2 shore, 3 water top.
func band(i: int) -> float:
	return BANDS[_key()][i] * size.y


## The art's scale on this screen (the layers are drawn to the screen's height).
func art_scale() -> float:
	return size.y / maxf(1.0, _tex[0].get_height()) if not _tex.is_empty() else 1.0


## Where feet stand on the grass at `x` (this node's pixels), as a global point.
func ground_at(x: float) -> Vector2:
	return get_global_transform() * Vector2(x, FEET[_key()] * size.y)


func _fit() -> void:
	if _water:
		var top := band(3) + 14.0 * art_scale()
		_water.position = Vector2(0, top)
		_water.size = Vector2(size.x, size.y - top)
		(_water.material as ShaderMaterial).set_shader_parameter("px_size", _water.size / art_scale())
	if buddy:
		stand(buddy.position.x + buddy.size.x / 2.0)


func _draw() -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
			PackedColorArray([SKY_TOP, SKY_TOP, SKY_BOTTOM, SKY_BOTTOM]))
	var k := art_scale()
	for i in _tex.size():
		var t := _tex[i]
		if t == null:
			continue
		var w := t.get_width() * k
		var x := -fposmod(scroll * float(LAYERS[i][1]) * k, w)
		while x < size.x:
			draw_texture_rect(t, Rect2(x, 0, w, size.y), false)
			x += w


## Puts Racoon on the grass with his middle at `x` (this node's pixels). Returns his rect (global).
func stand(x: float, px := 0.0) -> Rect2:
	if buddy == null:
		return Rect2()
	var h := px if px > 0.0 else (190.0 if Kit.landscape() else 230.0) * art_scale()
	buddy.size = Vector2(h, h)
	buddy.position = Vector2(x - h / 2.0, FEET[_key()] * size.y - h)
	return buddy.get_global_rect()


## One walk on along the river: the scene scrolls one step while Racoon bobs in place.
func walk(seconds := WALK_TIME) -> void:
	await slide(STEP[_shape()], seconds)


## Scrolls the scene by `art_px` (the art's pixels) in `seconds`; Racoon bobs as he walks.
func slide(art_px: float, seconds := WALK_TIME) -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(self, "scroll", scroll + art_px, seconds)
	if buddy:
		var y := buddy.position.y
		var bob := create_tween().set_loops(maxi(1, int(seconds / 0.4)))
		bob.tween_property(buddy, "position:y", y - 10.0, 0.2)
		bob.tween_property(buddy, "position:y", y, 0.2)
	await t.finished


## How far one walk moves the ground on screen (for things lying on the grass to move with it).
func step_on_screen() -> float:
	return STEP[_shape()] * art_scale()
