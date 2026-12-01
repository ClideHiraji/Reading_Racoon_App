class_name DropZone
extends DropSlot
## A place to drop a dragged answer card: the buddy's plate, a woven basket, or a dashed spot
## in a scene (Read It, Make It Happen). It takes a LetterTile like any DropSlot.
## Tapping it does nothing; tapping a card sends that card here.

@export_enum("plate", "basket", "spot") var shape := "plate"
var caption := ""            # drawn on the basket's front ("m", "ba")


func _init() -> void:
	super()
	drop_sound = ""   # the basket, Racoon or the scene: each game sounds its own landing
	_label.hide()
	mouse_filter = Control.MOUSE_FILTER_PASS


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var c := r.get_center()
	match shape:
		"plate":
			var rx := size.x * 0.48
			var ry := size.y * 0.36
			Smooth.polygon(self, _oval(c + Vector2(0, 10), rx, ry), Palette.SHADOW)
			Smooth.polygon(self, _oval(c, rx, ry), Palette.CARD)
			Smooth.polygon(self, _oval(c, rx * 0.7, ry * 0.62), Palette.pale(Palette.MANGO, 0.75))
		"basket":
			var top := size.y * 0.3
			var body := PackedVector2Array([Vector2(size.x * 0.06, top), Vector2(size.x * 0.94, top),
					Vector2(size.x * 0.82, size.y), Vector2(size.x * 0.18, size.y)])
			Smooth.polygon(self, _shift(body, Vector2(0, 8)), Palette.SHADOW)
			Smooth.polygon(self, body, Palette.NIPA)
			for i in 4:   # woven bands
				var y := top + (size.y - top) * (0.2 + i * 0.22)
				draw_line(Vector2(size.x * 0.12, y), Vector2(size.x * 0.88, y), Palette.NIPA_DEEP, 4.0, true)
			draw_arc(Vector2(c.x, top), size.x * 0.34, PI, TAU, 24, Palette.NIPA_DEEP, 10.0, true)
			if caption != "":
				var font := ANDIKA
				var fs := 54
				var w := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				var tag := Rect2(Vector2(c.x - w / 2 - 18, top + 14), Vector2(w + 36, 70))
				var sb := PaperBox.new()
				sb.bg_color = Palette.CARD
				sb.set_corner_radius_all(16)
				draw_style_box(sb, tag)
				draw_string(font, Vector2(c.x - w / 2, top + 66), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
						Palette.INK)
		_:
			super()


static func _oval(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _shift(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + by)
	return out
