class_name FlipSwitch
extends Control

# a toggle switch. it stays where it was put, a tap anywhere on it throws it to the other side

signal flipped

const SLOT := Vector2(162, 108)
const AREA := Vector2(174, 140)
const SPRING := 420.0
const DAMPING := 26.0
const PUSH_FADE := 5.0

const FlipShader := preload("res://shaders/flip.gdshader")

# 0 to the left, 1 to the right
var side := 0

var _shown := -1.0
var _speed := 0.0
var _push := 0.0
var _slot := BakedRect.new()
var _lever := ColorRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = AREA
	pivot_offset = AREA * 0.5
	_slot.shader = FlipShader
	_slot.size = SLOT
	_slot.position = (AREA - SLOT) * 0.5
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.set_uniforms({&"is_slot": true})
	add_child(_slot)
	_lever.size = AREA
	_lever.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lever.material = MaterialFactory.shader(FlipShader, {&"size": AREA, &"is_slot": false})
	add_child(_lever)


func _process(delta: float) -> void:
	var target := side * 2.0 - 1.0
	if _shown == target and _speed == 0.0 and _push == 0.0:
		return
	delta = minf(delta, 0.02)
	_speed += ((target - _shown) * SPRING - _speed * DAMPING) * delta
	_shown = clampf(_shown + _speed * delta, -1.1, 1.1)
	if absf(_shown - target) < 0.004 and absf(_speed) < 0.1:
		_shown = target
		_speed = 0.0
	_push = maxf(_push - delta * PUSH_FADE, 0.0)
	(_lever.material as ShaderMaterial).set_shader_parameter(&"lean", _shown)
	(_lever.material as ShaderMaterial).set_shader_parameter(&"push", _push)


func paint(shell: Color, cap: Color) -> void:
	_slot.set_uniforms({&"shell": shell})
	(_lever.material as ShaderMaterial).set_shader_parameter(&"color", cap)


func flip() -> void:
	side = 1 - side
	_push = 1.0
	flipped.emit()
