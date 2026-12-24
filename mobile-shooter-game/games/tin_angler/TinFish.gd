class_name TinFish
extends Node3D

# one clockwork fish. below the surface only its shadow and its key can be seen

enum Mode { ROAMING, CURIOUS, FLEEING, HOOKED, CAUGHT }

const SHADOW := Color("1b333a")
const SHADOW_Y := 0.05
const ROAM_SPEED := 0.8
const COME_SPEED := 2.4
const FLEE_SPEED := 6.5
const TURN_SPEED := 2.4
const KEY_SPEED := 15.0
# meshes are built about this long
const MESH_LENGTH := {
	FishBook.Kind.MINNOW: 1.3, FishBook.Kind.PERCH: 1.6, FishBook.Kind.TROUT: 1.85, FishBook.Kind.CARP: 2.1, FishBook.Kind.PIKE: 2.65,
	FishBook.Kind.EEL: 2.6, FishBook.Kind.CATFISH: 2.8, FishBook.Kind.SWORDFISH: 3.7,
}

var kind := FishBook.Kind.MINNOW
var mode := Mode.ROAMING
# 0 is the lightest of its kind, 1 the heaviest
var bulk := 0.5
var kilos := 1.0
var heading := 0.0
var goal := Vector2.ZERO
var is_swimming := false

var _wiggle := 0.0
var _risen := 0.0
var _key_turn := 0.0
var _body := MeshInstance3D.new()
var _shadow := MeshInstance3D.new()
var _winder := MeshInstance3D.new()


func _init() -> void:
	for node: MeshInstance3D in [_shadow, _body, _winder]:
		node.material_override = MaterialFactory.lit()
		add_child(node)
	_shadow.material_override = MaterialFactory.unshaded(SHADOW)
	_winder.mesh = FishFactory.winder()
	visible = false


func appear(as_kind: FishBook.Kind, at: Vector2) -> void:
	kind = as_kind
	mode = Mode.ROAMING
	bulk = randf()
	var kilos_from: Vector2 = FishBook.SPECS[kind].kilos
	kilos = lerpf(kilos_from.x, kilos_from.y, bulk * bulk)
	heading = randf() * TAU
	goal = at
	position = Vector3(at.x, 0, at.y)
	rotation = Vector3.ZERO
	is_swimming = true
	visible = true
	_risen = 0.0
	scale = Vector3.ONE * 0.01
	_body.mesh = FishFactory.fish(kind)
	_shadow.mesh = _body.mesh
	var size: float = FishBook.SPECS[kind].length / MESH_LENGTH[kind] * lerpf(0.88, 1.2, bulk)
	_body.scale = Vector3.ONE * size
	_shadow.scale = Vector3(size, 0.01, size)
	_winder.scale = Vector3.ONE * lerpf(0.75, 1.15, clampf(size * FishBook.SPECS[kind].length / 3.0, 0.0, 1.0))
	show_below()


func leave() -> void:
	is_swimming = false
	visible = false


func spot() -> Vector2:
	return Vector2(position.x, position.z)


func points() -> int:
	return roundi(FishBook.SPECS[kind].points * lerpf(0.7, 1.4, bulk) / 10.0) * 10


# shadow and key only
func show_below() -> void:
	_body.visible = false
	_shadow.visible = true
	_shadow.position.y = SHADOW_Y
	_winder.position.y = 0.0


# height of its middle over the water
func show_above(height: float) -> void:
	_body.visible = true
	_body.position.y = height
	_shadow.visible = height > 0.4
	_winder.position.y = height + _back()


# the key turns with the given share of its speed, backwards while it winds up
func spin(delta: float, pace: float) -> void:
	_key_turn = fposmod(_key_turn + delta * KEY_SPEED * pace, TAU)
	_winder.rotation.y = _key_turn


func swim(delta: float) -> void:
	var way := goal - spot()
	var speed: float = {Mode.ROAMING: ROAM_SPEED, Mode.CURIOUS: COME_SPEED, Mode.FLEEING: FLEE_SPEED}.get(mode, 0.0)
	if way.length() > 0.05:
		turn_to(delta, way.angle(), 3.0 if mode == Mode.FLEEING else 1.0)
	# slows down in front of its goal
	speed *= clampf(way.length() / 0.8, 0.0, 1.0)
	var ahead := Vector2(sin(-heading), -cos(heading))
	if mode != Mode.ROAMING:
		ahead = way.normalized()
	position += Vector3(ahead.x, 0, ahead.y) * speed * delta
	# comes up from the deep and goes back there
	_risen = minf(_risen + delta * 1.6, 1.0)
	if mode == Mode.FLEEING:
		_risen = minf(_risen, maxf(way.length() / 4.0, 0.01))
	wag(delta, 3.0 + speed * 2.0, 0.16)
	scale = Vector3.ONE * _risen
	spin(delta, 0.1 + speed * 0.08)


# angle on the plane, x to the right and z towards the camera
func turn_to(delta: float, angle: float, haste := 1.0) -> void:
	heading = rotate_toward(heading, -angle - PI * 0.5, delta * TURN_SPEED * haste)


func wag(delta: float, pace: float, width: float) -> void:
	_wiggle = fposmod(_wiggle + delta * pace, TAU)
	rotation.y = heading + sin(_wiggle) * width


func _back() -> float:
	return {FishBook.Kind.CARP: 0.3, FishBook.Kind.CATFISH: 0.18, FishBook.Kind.EEL: 0.1, FishBook.Kind.SWORDFISH: 0.24}.get(kind, 0.14) * _body.scale.y
