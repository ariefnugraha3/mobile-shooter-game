class_name RallyCar
extends Node3D

# the player's car, model only. TinRally moves it

const WHEELS := [Vector3(-0.84, 0, -1.22), Vector3(0.84, 0, -1.22), Vector3(-0.84, 0, 1.22), Vector3(0.84, 0, 1.22)]
const FLASH_TIME := 0.06

var _body := MeshInstance3D.new()
var _brake := MeshInstance3D.new()
var _wheels: Array[MeshInstance3D] = []
var _spin := 0.0
var _flash_left := 0.0
var _is_wrecked := false
var _wreck_tilt := 1.0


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


# brief white hit-flash on impact, see art_and_sound_style_guide.md
func flash() -> void:
	_flash_left = FLASH_TIME
	_body.material_override = MaterialFactory.unshaded(Color.WHITE)


func wreck(side: float) -> void:
	_is_wrecked = true
	_wreck_tilt = 1.0 if side >= 0.0 else -1.0
	_brake.visible = false
	# knock one front wheel crooked as the car breaks down
	_wheels[0 if _wreck_tilt > 0.0 else 1].rotation = Vector3(0.3, _wreck_tilt * 0.75, _wreck_tilt * 0.45)


func repair() -> void:
	_is_wrecked = false
	_flash_left = 0.0
	_body.material_override = MaterialFactory.lit()
	_body.position = Vector3.ZERO
	_body.rotation = Vector3.ZERO
	for i in 4:
		_wheels[i].rotation = Vector3.ZERO


# bump is how rough the ground is, 0 to 1; rattle grows when health is critical
func pose(steer: float, speed: float, push: float, is_braking: bool, bump: float, delta: float, rattle := 0.0) -> void:
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		if _flash_left <= 0.0:
			_body.material_override = MaterialFactory.lit()
	var follow := minf(delta * 9.0, 1.0)
	if _is_wrecked:
		_body.rotation.z = lerpf(_body.rotation.z, _wreck_tilt * 0.24, follow)
		_body.rotation.x = lerpf(_body.rotation.x, 0.14, follow)
		_body.position.y = lerpf(_body.position.y, -0.14, follow)
		_brake.visible = false
		return
	_spin = fmod(_spin - speed / CarFactory.WHEEL_RADIUS * delta, TAU)
	for i in 4:
		_wheels[i].rotation = Vector3(_spin, -steer * 0.45 if i < 2 else 0.0, 0)
	var shake := sin(_spin * 3.0) * rattle * 0.035 if speed > 1.0 else 0.0
	_body.rotation.z = lerpf(_body.rotation.z, steer * minf(speed / 30.0, 1.0) * 0.07 + shake, follow)
	_body.rotation.x = lerpf(_body.rotation.x, push * 0.035, follow)
	_body.position.y = absf(sin(_spin * 0.5)) * bump * 0.12
	_brake.visible = is_braking
