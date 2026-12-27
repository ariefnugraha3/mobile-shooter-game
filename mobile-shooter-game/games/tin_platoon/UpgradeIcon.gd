class_name UpgradeIcon
extends Control

var id: StringName:
	set(value):
		if id != value:
			id = value
			queue_redraw()


# drawn on a 64x64 grid at half size, centred in the control
func _draw() -> void:
	draw_set_transform((size * 0.5).floor() - Vector2(16, 16), 0.0, Vector2(0.5, 0.5))
	var ink := UiStyle.INK
	var hot := UiStyle.AMBER
	match id:
		&"fire_rate":
			for i in 3:
				_bullet(Vector2(12 + i * 20, 32), 34.0 - absf(i - 1) * 10.0, hot)
		&"move_speed":
			for i in 3:
				var x := 10.0 + i * 16.0
				draw_polyline([Vector2(x, 12), Vector2(x + 14, 32), Vector2(x, 52)], ink if i < 2 else hot, 6.0)
		&"bullet_speed":
			_bullet(Vector2(44, 32), 40.0, hot)
			for i in 3:
				draw_polyline([Vector2(6 + i % 2 * 6, 20 + i * 12), Vector2(28, 20 + i * 12)], ink, 4.0)
		&"damage":
			var star := PackedVector2Array()
			for i in 16:
				star.append(Vector2(32, 32) + Vector2.from_angle(TAU * i / 16.0) * (30.0 if i % 2 == 0 else 15.0))
			draw_colored_polygon(star, UiStyle.RED)
			draw_circle(Vector2(32, 32), 9.0, hot)
		&"repair":
			draw_rect(Rect2(24, 8, 16, 48), ink)
			draw_rect(Rect2(8, 24, 48, 16), ink)
		&"max_hp":
			for i in 6:
				draw_rect(Rect2(6 + i % 3 * 18, 14 + i / 3 * 20, 14, 16), hot if i < 5 else ink)
		&"barrel":
			for x: float in [18.0, 38.0]:
				draw_rect(Rect2(x, 8, 9, 36), ink)
			draw_rect(Rect2(12, 40, 41, 16), hot)


func _bullet(center: Vector2, length: float, color: Color) -> void:
	var half := length * 0.5
	draw_colored_polygon([
		center + Vector2(-5, half), center + Vector2(-5, -half + 8), center + Vector2(0, -half),
		center + Vector2(5, -half + 8), center + Vector2(5, half)], color)
