class_name Rampart
extends Node3D

# the castle as seen from behind: the deck with the catapult, and the blocks along its edge that
# show how much of the wall is left

const WIDE := 3.9
const FRONT := 0.55
const BACK := 4.7
const TOP := 1.45
const BLOCKS := 10
const AT := Vector3(0, TOP, 2.25)
const SIZE := 0.88
const FOOT := Vector3(0, 0.36, 0.1)
const CUP := Vector3(0, 1.72, -0.34)
const READY := 1.12
const PULLED := 1.42
const THROWN := -0.2
const THROW_TIME := 0.09

var _blocks: Array[MeshInstance3D] = []
var _falls: Array[float] = []
var _wheels: Array[MeshInstance3D] = []
var _base := Node3D.new()
var _arm := Node3D.new()
var _loads: Dictionary = {}
var _gunner: MeshInstance3D
var _thrown := 1.0
var _angle := READY
var _turn := 0.0
var _clock := 0.0


func build() -> void:
	_put(self, CastleFactory.castle(WIDE, FRONT, BACK, TOP), Vector3.ZERO)
	for i in BLOCKS:
		_blocks.append(_put(self, CastleFactory.merlon(), _block_at(i)))
		_falls.append(0.0)
	for side: float in [-1.0, 1.0]:
		for i in 3:
			_wheels.append(_put(self, CastleFactory.big_wheel(), Vector3(side * (WIDE + 0.32), 0.62, FRONT + 1.5 + i * 1.35)))
	_base.position = AT
	_base.scale = Vector3.ONE * SIZE
	add_child(_base)
	_put(_base, CastleFactory.frame(), Vector3.ZERO)
	_arm.position = FOOT
	_base.add_child(_arm)
	_put(_arm, CastleFactory.arm(), Vector3.ZERO)
	for load: Siege.Load in Siege.LOADS:
		_loads[load] = _put(_arm, CastleFactory.shot(load), CUP)
	_gunner = _put(self, CastleFactory.gunner(), AT + Vector3(-1.6, 0.02, 0.3))
	_gunner.rotation.y = PI * 0.75


# in world coordinates
func cup() -> Vector3:
	return AT + Basis(Vector3.UP, _turn) * (FOOT + Basis(Vector3.RIGHT, 0.35) * CUP) * SIZE


func fling() -> void:
	_thrown = 0.0


func shake_block(ratio: float) -> void:
	var last := clampi(ceili(ratio * BLOCKS) - 1, 0, BLOCKS - 1)
	_blocks[last].position.y = _block_at(last).y + 0.16


func show_castle(siege: Siege, pull: Vector2, distance: float, speed: float, delta: float) -> void:
	_clock += delta
	for wheel in _wheels:
		wheel.rotation.x = -fposmod(distance / 0.62, TAU)
	position.y = sin(distance * 1.7) * 0.035 * minf(speed * 0.4, 1.0)
	var aim := atan2(Siege.target_of(pull).x, Siege.target_of(pull).y + AT.z) if pull.y > 0.0 else 0.0
	_turn = lerp_angle(_turn, -aim, 1.0 - exp(-delta * 14.0))
	_base.rotation.y = _turn
	_thrown += delta
	if _thrown < THROW_TIME:
		_angle = lerpf(PULLED, THROWN, _thrown / THROW_TIME)
	elif siege.reload > 0.0:
		# wound back by the time it is ready
		var done := 1.0 - siege.reload / siege.reload_time
		_angle = lerpf(THROWN, READY, smoothstep(0.1, 0.95, done))
	else:
		_angle = lerpf(_angle, lerpf(READY, PULLED, pull.y), 1.0 - exp(-delta * 16.0))
	_arm.rotation.x = _angle
	for load: Siege.Load in _loads:
		_loads[load].visible = load == siege.load and siege.reload < siege.reload_time * 0.25 and _thrown > THROW_TIME
	_gunner.position.y = AT.y + 0.02 + (absf(sin(_clock * 9.0)) * 0.14 if siege.reload > 0.0 else 0.0)
	_show_blocks(siege.gate / Siege.GATE, delta)


func _show_blocks(ratio: float, delta: float) -> void:
	var standing := ceili(ratio * BLOCKS)
	for i in BLOCKS:
		var home := _block_at(i)
		# they go from both ends towards the middle and come back the same way
		_falls[i] = move_toward(_falls[i], 0.0 if i < standing else 1.0, delta * 2.6)
		var fall := _falls[i]
		_blocks[i].visible = fall < 1.0
		var hop := lerpf(_blocks[i].position.y, home.y, 1.0 - exp(-delta * 12.0))
		_blocks[i].position = Vector3(home.x, hop if fall == 0.0 else home.y - fall * fall * 1.7, home.z - fall * 0.9)
		_blocks[i].rotation.x = -fall * 1.6


# numbered from the middle outwards
func _block_at(i: int) -> Vector3:
	var side := 1.0 if i % 2 else -1.0
	return Vector3(side * (i / 2 + 0.5) * 0.7, TOP, FRONT + 0.22)


func _put(on: Node3D, mesh: ArrayMesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	on.add_child(node)
	return node
