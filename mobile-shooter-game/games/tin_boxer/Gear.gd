class_name Gear
extends Node3D

# our side of the ring: a pot lid on a rail with three places, and a glove on shears in each corner

const SPREAD := 0.78
const RAIL_AT := Vector3(0, 0.5, 3.75)
const LID_SIZE := 0.82
const LID_AT := Vector3(0, 1.08, 3.75)
const HOME := Vector3(0.95, 0.72, 4.2)
const WARN := Color("ff8a3a")
const DARK := Color("3a2c22")

var _lid := MeshInstance3D.new()
var _lamps: Array[MeshInstance3D] = []
var _gloves: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _x := 0.0
var _kick := 0.0
var _time := 0.0


func build() -> void:
	var rail := MeshInstance3D.new()
	rail.mesh = BoxerFactory.rail(SPREAD)
	rail.material_override = MaterialFactory.lit()
	rail.position = RAIL_AT
	add_child(rail)
	_lid.mesh = BoxerFactory.lid()
	_lid.material_override = MaterialFactory.lit()
	_lid.scale = Vector3.ONE * LID_SIZE
	add_child(_lid)
	for i in 3:
		var lamp := MeshInstance3D.new()
		lamp.mesh = MeshFactory.cube(0.16)
		lamp.position = RAIL_AT + Vector3((i - 1) * SPREAD, -0.02, 0.14)
		add_child(lamp)
		_lamps.append(lamp)
	for i in 2:
		var arm := MeshInstance3D.new()
		arm.mesh = BoxerFactory.shears()
		arm.material_override = MaterialFactory.lit()
		add_child(arm)
		_arms.append(arm)
		var glove := MeshInstance3D.new()
		glove.mesh = BoxerFactory.glove(true)
		glove.material_override = MaterialFactory.lit()
		add_child(glove)
		_gloves.append(glove)


func block() -> void:
	_kick = 1.0


func lid_place() -> Vector3:
	return _lid.position


func show_bout(bout: Bout, foe: Challenger, delta: float) -> void:
	_time += delta
	_kick = maxf(_kick - delta * 5.0, 0.0)
	_x = lerpf(_x, bout.guard * SPREAD, 1.0 - exp(-delta * 24.0))
	var is_up := bout.is_guard_up()
	# comes up to meet the blow, and drops while we punch
	var lift := 0.4 * float(bout.mood in [Bout.Mood.AIMING, Bout.Mood.STRIKING]) if is_up else -0.35
	_lid.position = Vector3(_x, lerpf(_lid.position.y, LID_AT.y + lift, 1.0 - exp(-delta * 18.0)), LID_AT.z + _kick * 0.3)
	_lid.rotation = Vector3(0.1 + _kick * 0.35, 0, -_x * 0.1)
	var is_threat := bout.mood in [Bout.Mood.AIMING, Bout.Mood.STRIKING]
	for i in 3:
		var is_lit := is_threat and bout.side == i - 1 and fmod(_time, 0.2) < 0.13
		_lamps[i].material_override = MaterialFactory.unshaded(WARN if is_lit else DARK)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var home := HOME * Vector3(side, 1, 1)
		var t := bout.gloves[i] / Bout.PUNCH_TIME
		var out := 0.0
		if t < 1.0:
			var lands := Bout.PUNCH_LANDS / Bout.PUNCH_TIME
			out = t / lands if t < lands else 1.0 - smoothstep(0.0, 1.0, (t - lands) / (1.0 - lands))
		var at := home.lerp(foe.cheek(int(side)), out)
		at.y += sin(_time * 3.0 + i * 2.0) * 0.02
		var from := home + Vector3(side * 0.25, -0.5, 1.0)
		var span := at - from
		_gloves[i].transform = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(side, 1, 1) * 0.9), at)
		_arms[i].transform = Transform3D(Basis.looking_at(-span.normalized(), Vector3.UP) * Basis.from_scale(Vector3(0.34, 0.6, span.length())), from)
