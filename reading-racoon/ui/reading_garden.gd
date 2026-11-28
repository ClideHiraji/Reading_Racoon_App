class_name ReadingGarden
extends Control
## Racoon's Reading Garden on the Practice page: a paper pot whose plant grows as Practice
## levels get finished (stage 0 seed, 1 sprout, 2 leaves, 3 bud, 4 flower). It only grows;
## nothing wilts or is lost. PracticePool.garden_stage() picks the stage.

@export_range(0, 4) var stage := 0:
	set(v):
		stage = v
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var base := Vector2(w / 2, h * 0.92)
	# The pot.
	var pot := PackedVector2Array([base + Vector2(-w * 0.3, -h * 0.3), base + Vector2(w * 0.3, -h * 0.3),
			base + Vector2(w * 0.22, 0), base + Vector2(-w * 0.22, 0)])
	Smooth.polygon(self, _moved(pot, Vector2(0, 5)), Palette.SHADOW)
	Smooth.polygon(self, pot, Palette.CORAL)
	draw_rect(Rect2(base + Vector2(-w * 0.34, -h * 0.36), Vector2(w * 0.68, h * 0.08)), Palette.CORAL_DEEP)
	var soil := base + Vector2(0, -h * 0.36)
	if stage == 0:
		Smooth.circle(self, soil + Vector2(0, -4), 6, Palette.NIPA_DEEP)
		return
	var top := soil + Vector2(0, -h * (0.12 + 0.11 * stage))
	draw_line(soil, top, Palette.LEAF_DEEP, 5.0, true)
	for i in mini(stage, 3):
		var y := lerpf(soil.y, top.y, 0.35 + 0.25 * i)
		var side := -1.0 if i % 2 == 0 else 1.0
		_leaf(Vector2(soil.x, y), side, 14.0 + 4.0 * i)
	if stage >= 3:
		var col := Palette.MANGO if stage == 4 else Palette.LEAF
		var r := 7.0 if stage == 3 else 10.0
		if stage == 4:
			for k in 6:
				Smooth.circle(self, top + Vector2.from_angle(TAU * k / 6.0) * 11.0, 8, Palette.CORAL)
		Smooth.circle(self, top, r, col)


func _leaf(at: Vector2, side: float, length: float) -> void:
	var tip := at + Vector2(side * length, -length * 0.5)
	var mid := (at + tip) / 2
	var n := (tip - at).orthogonal().normalized() * length * 0.28
	Smooth.polygon(self, PackedVector2Array([at, mid + n, tip, mid - n]), Palette.LEAF)


static func _moved(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + by)
	return out
