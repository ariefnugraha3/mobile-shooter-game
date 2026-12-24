class_name PartKey
extends Control

# a big key with the picture of a part on its cap. only its place changes when it goes down

signal tapped

const DEPTH := 7.0
const TRAVEL_SPEED := 12.0
const RIM := 7.0
const CREAM := Color("efe8d6")
const OUTLINE := Color("26282d")

const TileShader := preload("res://shaders/tile.gdshader")

var part: Parts.Kind
var key: Key

var _holders: Dictionary = {}
var _push := 0.0
var _was_down := false
var _well := BakedRect.new()
var _cap := BakedRect.new()
var _art := Art.new()


class Art extends Control:
	var part: Parts.Kind

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# the same outlines as on the order tickets, drawn sharp
	func _draw() -> void:
		var unit := minf(size.x / 15.5, size.y / 7.6)
		draw_set_transform(size * 0.5, 0.0, Vector2.ONE * unit)
		var paint: Color = Parts.COLORS[part]
		for pass_index in 2:
			var grow := 0.42 if pass_index == 0 else 0.0
			var tone := func(color: Color) -> Color: return PartKey.OUTLINE if pass_index == 0 else color
			match part:
				Parts.Kind.NUT:
					_shape([-6.5, -0.9, -5.0, -2.3, 5.0, -2.3, 6.5, -0.9, 6.5, 0.9, 5.0, 2.3, -5.0, 2.3, -6.5, 0.9], tone.call(paint), grow)
					if pass_index == 1:
						for x: float in [-2.4, 2.4]:
							draw_line(Vector2(x, -2.3), Vector2(x, 2.3), paint.darkened(0.42), 0.45)
				Parts.Kind.GEAR:
					_block(Rect2(-6.5, -1.3, 13, 2.6), tone.call(paint), grow)
					for i in 4:
						for y: float in [-2.8, 1.0]:
							_block(Rect2(-6.3 + i * 3.45, y, 2.2, 1.8), tone.call(paint), grow)
					if pass_index == 1:
						draw_circle(Vector2.ZERO, 0.95, paint.darkened(0.5))
				Parts.Kind.SPRING:
					for i in 4:
						var y := -2.4 + i * 1.6
						draw_line(Vector2(-5.6, y - 0.35), Vector2(5.6, y + 0.35), tone.call(paint), 0.85 + grow * 2.0)
					for i in 3:
						var side := 5.6 if i % 2 == 0 else -5.6
						draw_arc(Vector2(side, -1.6 + i * 1.6), 0.8, -PI * 0.5 if side > 0.0 else PI * 0.5, PI * 0.5 if side > 0.0 else PI * 1.5, 8, tone.call(paint), 0.85 + grow * 2.0)
				Parts.Kind.BATTERY:
					_block(Rect2(-6.0, -2.1, 10.4, 4.2), tone.call(paint), grow)
					_block(Rect2(-6.0, -2.1, 2.6, 4.2), tone.call(Parts.DARK), grow)
					_block(Rect2(4.4, -1.0, 1.7, 2.0), tone.call(Color("c9ced4")), grow)
					if pass_index == 1:
						draw_colored_polygon(PackedVector2Array([Vector2(1.2, -1.7), Vector2(-0.9, 0.3), Vector2(0.4, 0.3), Vector2(-0.2, 1.8), Vector2(2.1, -0.4), Vector2(0.8, -0.4)]), Parts.COLORS[Parts.Kind.BULB])
				Parts.Kind.MAGNET:
					var turned := PackedVector2Array()
					var inner := PackedVector2Array()
					for i in 13:
						var angle := PI + PI * i / 12.0
						turned.append(Vector2(cos(angle) * (5.2 + grow), sin(angle) * (4.2 + grow) + 1.2))
						inner.append(Vector2(cos(angle) * (2.4 - grow), sin(angle) * (1.7 - grow) + 1.2))
					inner.reverse()
					turned.append_array(inner)
					draw_colored_polygon(turned, tone.call(paint))
					for x: float in [-5.2, 2.4]:
						_block(Rect2(x, 1.1, 2.8, 1.9), tone.call(Color("f4f1e8")), grow)
				Parts.Kind.BULB:
					draw_circle(Vector2(0, -0.8), 2.7 + grow, tone.call(paint))
					_block(Rect2(-1.35, 1.3, 2.7, 1.8), tone.call(Color("8b929a")), grow)
					if pass_index == 1:
						draw_circle(Vector2(-0.9, -1.7), 0.7, Color.WHITE)
						draw_polyline(PackedVector2Array([Vector2(-0.9, 1.2), Vector2(-0.6, -0.4), Vector2(0, 0.3), Vector2(0.6, -0.4), Vector2(0.9, 1.2)]), Color("c07a1e"), 0.35)
						for i in 3:
							var angle := -0.9 + i * 0.9
							for side: float in [-1.0, 1.0]:
								var out := Vector2(cos(angle) * side, sin(angle)) + Vector2(0, -0.1)
								draw_line(Vector2(0, -0.8) + out * 3.7, Vector2(0, -0.8) + out * 4.9, Color("d99a1c"), 0.5)

	func _block(area: Rect2, color: Color, grow: float) -> void:
		draw_rect(area.grow(grow), color)

	# convex, given as x, y, x, y
	func _shape(numbers: Array, color: Color, grow: float) -> void:
		var points := PackedVector2Array()
		for i in range(0, numbers.size(), 2):
			var point := Vector2(numbers[i], numbers[i + 1])
			points.append(point + point.sign() * grow)
		draw_colored_polygon(points, color)


func _init(kind := Parts.Kind.NUT, shortcut := KEY_NONE) -> void:
	part = kind
	key = shortcut
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer: BakedRect in [_well, _cap]:
		layer.shader = TileShader
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_well.set_uniforms({&"is_well": true})
	_cap.set_uniforms({&"corner": 14.0})
	_art.part = kind
	_cap.add_child(_art)


func _process(delta: float) -> void:
	var is_down := Input.is_physical_key_pressed(key)
	if is_down != _was_down:
		_was_down = is_down
		hold(PadButton.KEYBOARD, is_down)
	var target := float(not _holders.is_empty())
	if _push != target:
		_push = move_toward(_push, target, delta * TRAVEL_SPEED)
		_sink()


func paint(shell: Color) -> void:
	_well.set_uniforms({&"color": shell})
	_cap.set_uniforms({&"color": shell.lerp(CREAM, 0.88)})


# goes down at once, so that a quick tap can be seen
func hold(index: int, held: bool) -> void:
	if held and not _holders.has(index):
		_holders[index] = true
		_push = 1.0
		_sink()
		tapped.emit()
	elif not held:
		_holders.erase(index)


func release() -> void:
	_holders.clear()


func _sink() -> void:
	_cap.position = Vector2(RIM, RIM - DEPTH * (1.0 - _push))
	_cap.self_modulate = Color.WHITE.darkened(0.16 * _push)


# children don't hear of a new size before they are in the tree, so it is told directly
func fit(area: Vector2) -> void:
	size = area
	pivot_offset = size * 0.5
	_well.size = size
	_cap.size = size - Vector2.ONE * RIM * 2.0
	_sink()
	_art.queue_redraw()
