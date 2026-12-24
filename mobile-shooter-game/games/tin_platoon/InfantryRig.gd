class_name InfantryRig
extends Node3D

const HIP_HEIGHT := 0.62
const FLASH_TIME := 0.06
const MUZZLE_TIME := 0.045

var _phase := 0.0
var _flash_left := 0.0
var _muzzle_left := 0.0

@onready var _upper: Node3D = $UpperRig
@onready var _body: MeshInstance3D = $UpperRig/Body
@onready var _muzzle: MeshInstance3D = $UpperRig/MuzzleFlash
@onready var _lower: Node3D = $LowerRig
@onready var _legs: Array[MeshInstance3D] = [$LowerRig/LegL, $LowerRig/LegR]
@onready var _shadow: MeshInstance3D = $Shadow


func setup(kind: MeshFactory.Kind) -> void:
	_body.mesh = MeshFactory.infantry_upper(kind)
	_body.material_override = MaterialFactory.lit()
	for leg in _legs:
		leg.mesh = MeshFactory.infantry_leg(kind)
		leg.material_override = MaterialFactory.lit()
	_shadow.mesh = MeshFactory.disc(0.46)
	_shadow.material_override = MaterialFactory.unshaded(Color(0, 0, 0, 0.32))
	_muzzle.mesh = MeshFactory.cube(0.26)
	_muzzle.material_override = MaterialFactory.unshaded(Color("fff2a8"))
	_muzzle.visible = false
	_flash_left = 0.0
	_muzzle_left = 0.0


func aim_at(direction: Vector3) -> void:
	_upper.rotation.y = atan2(-direction.x, -direction.z)


# returns true on the frame a foot lands
func stride(ground_velocity: Vector3, delta: float) -> bool:
	var speed := ground_velocity.length()
	if speed < 0.2:
		for leg in _legs:
			leg.rotation.x = lerpf(leg.rotation.x, 0.0, minf(delta * 12.0, 1.0))
		return false
	var heading := atan2(-ground_velocity.x, -ground_velocity.z)
	var direction := 1.0
	if absf(angle_difference(_upper.rotation.y, heading)) > PI * 0.6:
		heading += PI
		direction = -1.0
	_lower.rotation.y = lerp_angle(_lower.rotation.y, heading, minf(delta * 14.0, 1.0))
	var before := floori(_phase / PI)
	_phase += minf(speed, 9.0) * delta * 2.1 * direction
	var swing := sin(_phase) * 0.75
	_legs[0].rotation.x = swing
	_legs[1].rotation.x = -swing
	_upper.position.y = HIP_HEIGHT + absf(cos(_phase)) * 0.05
	return floori(_phase / PI) != before


func flash(color := Color.WHITE) -> void:
	_flash_left = FLASH_TIME
	_set_override(MaterialFactory.unshaded(color))


func muzzle_flash() -> void:
	_muzzle_left = MUZZLE_TIME
	_muzzle.visible = true
	_muzzle.rotation = Vector3(randf(), randf(), randf()) * TAU


func tick(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_set_override(MaterialFactory.lit())
	if _muzzle_left > 0.0:
		_muzzle_left -= delta
		_muzzle.visible = _muzzle_left > 0.0


# clears flashes so nothing freezes mid-blink
func settle() -> void:
	tick(1.0)


func _set_override(material: Material) -> void:
	_body.material_override = material
	for leg in _legs:
		leg.material_override = material
