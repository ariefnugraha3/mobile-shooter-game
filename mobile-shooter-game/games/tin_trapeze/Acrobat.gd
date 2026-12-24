class_name Acrobat
extends Node3D

# the monkey. hangs, leans, rolls up in the air and bounces in the net

const SHOULDER := Vector3(0, 0.2, 0)
const HIP := Vector3(0, -0.32, 0)

var _arms: MeshInstance3D
var _legs: MeshInstance3D
var _tail: MeshInstance3D
var _turn := 0.0
var _tuck := 0.0
var _middle := Vector2.ZERO
var _time := 0.0


func build() -> void:
	position.z = Rigging.PLANE
	_add(TrapezeFactory.monkey(), Vector3.ZERO)
	_arms = _add(TrapezeFactory.arms(), SHOULDER)
	_legs = _add(TrapezeFactory.legs(), HIP)
	_tail = _add(TrapezeFactory.tail(), Vector3(-0.2, -0.26, 0))


func show_act(act: TrapezeAct, from: float, delta: float) -> void:
	_time += delta
	var tuck := 0.0
	var is_hanging := act.mode == TrapezeAct.Mode.HANG
	match act.mode:
		TrapezeAct.Mode.HANG:
			_turn = lerp_angle(_turn, act.rig().angle + act.lean * 0.12, 1.0 - exp(-delta * 16.0))
		TrapezeAct.Mode.FLY:
			var part := fposmod(act.turned + 0.08, 1.0)
			tuck = clampf(sin(part * PI) * 1.8 - 0.35, 0.0, 1.0)
			_turn = -act.turned * TAU + 0.5
			if act.is_held and act.closing <= 0.0:
				tuck = maxf(tuck, 0.5)
		TrapezeAct.Mode.FALL:
			tuck = 0.35 + 0.35 * sin(_time * 14.0)
			_turn = lerp_angle(_turn, -1.4, 1.0 - exp(-delta * 5.0))
	_tuck = lerpf(_tuck, tuck, 1.0 - exp(-delta * 18.0))
	var down := Vector2(sin(_turn), -cos(_turn)) if is_hanging else Vector2(0, -1)
	var middle := act.at + down * TrapezeFactory.ARM
	# glides over from hanging to flying instead of jumping
	_middle = middle if is_hanging and _middle.distance_to(middle) < 0.2 else _middle.lerp(middle, 1.0 - exp(-delta * 30.0))
	if _middle.distance_to(middle) > 3.0:
		_middle = middle
	position.x = _middle.x - from
	position.y = _middle.y
	rotation.z = _turn
	_arms.rotation.z = -_tuck * 2.0
	_legs.rotation.z = act.lean * 0.75 * float(is_hanging) + _tuck * 2.1
	_tail.rotation.z = sin(_time * 4.0) * 0.25 - (act.rig().speed * 0.18 if is_hanging else -0.5)


func _add(mesh: ArrayMesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	add_child(node)
	return node
