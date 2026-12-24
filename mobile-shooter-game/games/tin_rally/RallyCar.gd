class_name RallyCar
extends Node3D

# the player's car, model only. TinRally moves it

const WHEELS := [Vector3(-0.84, 0, -1.22), Vector3(0.84, 0, -1.22), Vector3(-0.84, 0, 1.22), Vector3(0.84, 0, 1.22)]

var _body := MeshInstance3D.new()
var _brake := MeshInstance3D.new()
var _wheels: Array[MeshInstance3D] = []
var _spin := 0.0


func _init() -> void:
	_body.mesh = CarFactory.player()
	_body.material_override = MaterialFactory.lit()
	add_child(_body)
	_brake.mesh = CarFactory.brake_lights()
	_brake.material_override = MaterialFactory.unshaded(Color("ff6a4a"))
	_brake.visible = false
	_body.add_child(_brake)
	for at: Vector3 in WHEELS:
		var wheel := MeshInstance3D.new()
		wheel.mesh = CarFactory.wheel()
		wheel.material_override = MaterialFactory.lit()
		wheel.position = at + Vector3.UP * CarFactory.WHEEL_RADIUS
		add_child(wheel)
		_wheels.append(wheel)
	var shadow := MeshInstance3D.new()
	shadow.mesh = MeshFactory.disc(1.0)
	shadow.material_override = MaterialFactory.unshaded(Color(0, 0, 0, 0.32))
	shadow.scale = Vector3(1.2, 1.0, 2.3)
	shadow.position.y = 0.05
	add_child(shadow)


# bump is how rough the ground is, 0 to 1
func pose(steer: float, speed: float, push: float, is_braking: bool, bump: float, delta: float) -> void:
	_spin = fmod(_spin - speed / CarFactory.WHEEL_RADIUS * delta, TAU)
	for i in 4:
		_wheels[i].rotation = Vector3(_spin, -steer * 0.45 if i < 2 else 0.0, 0)
	var follow := minf(delta * 9.0, 1.0)
	_body.rotation.z = lerpf(_body.rotation.z, steer * minf(speed / 30.0, 1.0) * 0.07, follow)
	_body.rotation.x = lerpf(_body.rotation.x, push * 0.035, follow)
	_body.position.y = absf(sin(_spin * 0.5)) * bump * 0.12
	_brake.visible = is_braking
