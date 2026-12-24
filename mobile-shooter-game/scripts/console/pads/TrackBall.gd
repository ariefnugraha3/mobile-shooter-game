class_name TrackBall
extends Control

# a big ball that turns any way under the thumb, and goes on turning for a while when it is let go

const RADIUS := 106.0
const RING := 17.0
const SHADOW := 24.0
# seconds in which it loses two thirds of its spin
const GLIDE := 1.5
# pixels a second at its surface
const MOST := 1900.0
const FOLLOW := 26.0
const KEY_SPIN := 1150.0
const KEY_PUSH := 5200.0
const PUSH_SPEED := 14.0

const BallShader := preload("res://shaders/ball.gdshader")
const SocketShader := preload("res://shaders/socket.gdshader")

var touch_index := -1
# how fast its surface moves, y is down as on the screen
var spin := Vector2.ZERO
var is_held: bool:
	get:
		return touch_index >= 0

var _last := Vector2.ZERO
var _moved := Vector2.ZERO
var _turn := Basis.from_euler(Vector3(0.5, 0.3, 0.4))
var _push := 0.0
var _socket := BakedRect.new()
var _ball := ColorRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ONE * (RADIUS + RING) * 2.0
	pivot_offset = size * 0.5
	_socket.shader = SocketShader
	_socket.size = size
	_socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_socket)
	_ball.size = Vector2.ONE * (RADIUS + SHADOW) * 2.0
	_ball.position = (size - _ball.size) * 0.5
	_ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ball.material = MaterialFactory.shader(BallShader, {&"size": _ball.size.x, &"radius": RADIUS, &"turn": _turn})
	add_child(_ball)


func _process(delta: float) -> void:
	var keys := Vector2(ControlPad.axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT), ControlPad.axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN))
	if is_held:
		spin = spin.lerp(_moved / maxf(delta, 0.001), 1.0 - exp(-delta * FOLLOW)).limit_length(MOST)
		_moved = Vector2.ZERO
	elif keys != Vector2.ZERO:
		spin = spin.move_toward(keys.limit_length(1.0) * KEY_SPIN, KEY_PUSH * delta)
	else:
		spin *= exp(-delta / GLIDE)
	if spin.length() < (1.0 if is_held else 12.0):
		spin = Vector2.ZERO
	if spin != Vector2.ZERO:
		_turn = (Basis(Vector3(-spin.y, spin.x, 0).normalized(), spin.length() / RADIUS * delta) * _turn).orthonormalized()
		(_ball.material as ShaderMaterial).set_shader_parameter(&"turn", _turn)
	var push := float(is_held)
	if _push != push:
		_push = move_toward(_push, push, delta * PUSH_SPEED)
		(_ball.material as ShaderMaterial).set_shader_parameter(&"push", _push)


func paint(shell: Color, ball: Color) -> void:
	_socket.set_uniforms({&"shell": shell})
	var material: ShaderMaterial = _ball.material
	material.set_shader_parameter(&"color", ball)
	material.set_shader_parameter(&"band", Color("f4ecd8") if ball.get_luminance() < 0.6 else ball.darkened(0.5))


func press(index: int, at: Vector2) -> void:
	touch_index = index
	_last = at
	_moved = Vector2.ZERO


func drag(at: Vector2) -> void:
	_moved += at - _last
	_last = at


func release() -> void:
	touch_index = -1


func stop() -> void:
	release()
	spin = Vector2.ZERO
