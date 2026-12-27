class_name Parts
extends RefCounted

# what tin people eat. told apart by outline and by colour

enum Kind { NUT, GEAR, SPRING, BATTERY, MAGNET, BULB }

const NAMES := ["NUT", "GEAR", "SPRING", "BATTERY", "MAGNET", "BULB"]
const COLORS := [Color("aeb6bf"), Color("cf7f2e"), Color("3f83d6"), Color("4da04a"), Color("d8412f"), Color("f6e6a0")]
const DARK := Color("33373d")
const LIGHT := Color("efe6ce")
const OUTLINE := Color("26282d")


static func tone(kind: Kind, letter: String) -> Color:
	return DARK if letter == "o" else (LIGHT if letter == "w" else COLORS[kind])


# single shared icon renderer used by both the physical PartKey buttons and order tickets
static func draw_icon(canvas: CanvasItem, part: Kind, center: Vector2, area: Vector2) -> void:
	var unit := minf(area.x / 15.5, area.y / 7.6)
	canvas.draw_set_transform(center, 0.0, Vector2.ONE * unit)
	var paint: Color = COLORS[part]
	for pass_index in 2:
		var grow := 0.42 if pass_index == 0 else 0.0
		var color_of := func(color: Color) -> Color: return OUTLINE if pass_index == 0 else color
		match part:
			Kind.NUT:
				_shape(canvas, [-6.5, -0.9, -5.0, -2.3, 5.0, -2.3, 6.5, -0.9, 6.5, 0.9, 5.0, 2.3, -5.0, 2.3, -6.5, 0.9], color_of.call(paint), grow)
				if pass_index == 1:
					for x: float in [-2.4, 2.4]:
						canvas.draw_polyline(PackedVector2Array([Vector2(x, -2.3), Vector2(x, 2.3)]), paint.darkened(0.42), 0.45)
			Kind.GEAR:
				_block(canvas, Rect2(-6.5, -1.3, 13, 2.6), color_of.call(paint), grow)
				for i in 4:
					for y: float in [-2.8, 1.0]:
						_block(canvas, Rect2(-6.3 + i * 3.45, y, 2.2, 1.8), color_of.call(paint), grow)
				if pass_index == 1:
					canvas.draw_circle(Vector2.ZERO, 0.95, paint.darkened(0.5))
			Kind.SPRING:
				for i in 4:
					var y := -2.4 + i * 1.6
					canvas.draw_polyline(PackedVector2Array([Vector2(-5.6, y - 0.35), Vector2(5.6, y + 0.35)]), color_of.call(paint), 0.85 + grow * 2.0)
				for i in 3:
					var side := 5.6 if i % 2 == 0 else -5.6
					canvas.draw_arc(Vector2(side, -1.6 + i * 1.6), 0.8, -PI * 0.5 if side > 0.0 else PI * 0.5, PI * 0.5 if side > 0.0 else PI * 1.5, 8, color_of.call(paint), 0.85 + grow * 2.0)
			Kind.BATTERY:
				_block(canvas, Rect2(-6.0, -2.1, 10.4, 4.2), color_of.call(paint), grow)
				_block(canvas, Rect2(-6.0, -2.1, 2.6, 4.2), color_of.call(DARK), grow)
				_block(canvas, Rect2(4.4, -1.0, 1.7, 2.0), color_of.call(Color("c9ced4")), grow)
				if pass_index == 1:
					canvas.draw_colored_polygon(PackedVector2Array([Vector2(1.2, -1.7), Vector2(-0.9, 0.3), Vector2(0.4, 0.3), Vector2(-0.2, 1.8), Vector2(2.1, -0.4), Vector2(0.8, -0.4)]), COLORS[Kind.BULB])
			Kind.MAGNET:
				var turned := PackedVector2Array()
				var inner := PackedVector2Array()
				for i in 13:
					var angle := PI + PI * i / 12.0
					turned.append(Vector2(cos(angle) * (5.2 + grow), sin(angle) * (4.2 + grow) + 1.2))
					inner.append(Vector2(cos(angle) * (2.4 - grow), sin(angle) * (1.7 - grow) + 1.2))
				inner.reverse()
				turned.append_array(inner)
				canvas.draw_colored_polygon(turned, color_of.call(paint))
				for x: float in [-5.2, 2.4]:
					_block(canvas, Rect2(x, 1.1, 2.8, 1.9), color_of.call(Color("f4f1e8")), grow)
			Kind.BULB:
				canvas.draw_circle(Vector2(0, -0.8), 2.7 + grow, color_of.call(paint))
				_block(canvas, Rect2(-1.35, 1.3, 2.7, 1.8), color_of.call(Color("8b929a")), grow)
				if pass_index == 1:
					canvas.draw_circle(Vector2(-0.9, -1.7), 0.7, Color.WHITE)
					canvas.draw_polyline(PackedVector2Array([Vector2(-0.9, 1.2), Vector2(-0.6, -0.4), Vector2(0, 0.3), Vector2(0.6, -0.4), Vector2(0.9, 1.2)]), Color("c07a1e"), 0.35)
					for i in 3:
						var angle := -0.9 + i * 0.9
						for side: float in [-1.0, 1.0]:
							var out := Vector2(cos(angle) * side, sin(angle)) + Vector2(0, -0.1)
							canvas.draw_polyline(PackedVector2Array([Vector2(0, -0.8) + out * 3.7, Vector2(0, -0.8) + out * 4.9]), Color("d99a1c"), 0.5)
	canvas.draw_set_transform(Vector2.ZERO)


static func _block(canvas: CanvasItem, area: Rect2, color: Color, grow: float) -> void:
	canvas.draw_rect(area.grow(grow), color)


# convex, given as x, y, x, y
static func _shape(canvas: CanvasItem, numbers: Array, color: Color, grow: float) -> void:
	var points := PackedVector2Array()
	for i in range(0, numbers.size(), 2):
		var point := Vector2(numbers[i], numbers[i + 1])
		points.append(point + point.sign() * grow)
	canvas.draw_colored_polygon(points, color)
