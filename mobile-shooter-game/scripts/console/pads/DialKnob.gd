class_name DialKnob
extends Control

# a combination dial without an end stop. games take the turns made since they last asked

const RADIUS := 104.0
const SHADOW := 26.0
# this close to the middle a stroke says little about the angle
const HUB := 26.0
# turns a second, a tap on a key moves it a little and holding it gets faster
const KEY_SPEED := Vector2(0.1, 0.62)
const KEY_RAMP := 0.9
# a red mark on the shell to read it against
const POINTER := 12.0

const DialShader := preload("res://shaders/dial.gdshader")
const SocketShader := preload("res://shaders/socket.gdshader")

var touch_index := -1

var _turns := 0.0
var _angle := 0.0
var _last := Vector2.ZERO
var _key_time := 0.0
var _ink := Color.WHITE
var _socket := BakedRect.new()
var _dial := ColorRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ONE * RADIUS * 2.0
	pivot_offset = size * 0.5
	_socket.shader = SocketShader
	_socket.size = size
	_socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_socket)
	_dial.size = size + Vector2.ONE * SHADOW * 2.0
	_dial.position = -Vector2.ONE * SHADOW
	_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial.material = MaterialFactory.shader(DialShader, {&"size": _dial.size.x, &"radius": RADIUS - 9.0})
	add_child(_dial)


func _process(delta: float) -> void:
	var keys := ControlPad.axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT) if touch_index < 0 else 0.0
	_key_time = _key_time + delta if keys != 0.0 else 0.0
	if keys != 0.0:
		turn(keys * lerpf(KEY_SPEED.x, KEY_SPEED.y, clampf(_key_time / KEY_RAMP - 0.2, 0.0, 1.0)) * delta)


func _draw() -> void:
	var tip := Vector2(size.x * 0.5, 2.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-POINTER, -POINTER * 1.2), tip + Vector2(POINTER, -POINTER * 1.2)]), _ink)


func paint(shell: Color, disc: Color, ink: Color) -> void:
	_socket.set_uniforms({&"shell": shell, &"arrows": false})
	var material: ShaderMaterial = _dial.material
	material.set_shader_parameter(&"color", disc)
	material.set_shader_parameter(&"mark", Color("f2ead6") if disc.get_luminance() < 0.45 else Color("26282d"))
	material.set_shader_parameter(&"first", Color("ff6a4a") if disc.get_luminance() < 0.45 else Color("c8281a"))
	_ink = ink
	queue_redraw()


# at is measured on this control. it turns with the thumb from wherever it was grabbed
func press(index: int, at: Vector2) -> void:
	touch_index = index
	_last = at - size * 0.5


func drag(at: Vector2) -> void:
	var now := at - size * 0.5
	if minf(now.length(), _last.length()) > HUB:
		turn(_last.angle_to(now) / TAU)
	else:
		turn(_last.cross(now) / (HUB * HUB) / TAU)
	_last = now


func release() -> void:
	touch_index = -1


# whole turns, clockwise is positive
func turn(turns: float) -> void:
	_turns += turns
	_angle = fposmod(_angle + turns * TAU, TAU)
	(_dial.material as ShaderMaterial).set_shader_parameter(&"angle", _angle)


func take() -> float:
	var taken := _turns
	_turns = 0.0
	return taken


# puts it where the game's dial stands, without counting as a turn
func set_turns(turns: float) -> void:
	_angle = fposmod(turns * TAU, TAU)
	(_dial.material as ShaderMaterial).set_shader_parameter(&"angle", _angle)
