class_name RocketView
extends Node3D

# the rocket shows what its gauges say: flame, nose, lean, window and steam. also what happens to it

const PUFFS := 70
const SMOKE := Color("a8a49c")
const SOOT := Color("4a4644")
const STEAM := Color("d4dadc")
const EMBER := Color("e8903a")
# how it lies in the picture, a bit from the side
const ASKEW := 0.35

var has_crashed := false

var _hull := _part(RocketFactory.hull())
var _nose := _part(RocketFactory.nose(2))
var _pane := _part(RocketFactory.pane(2))
var _pilot := _part(RocketFactory.pilot(false))
var _flames: Array[MeshInstance3D] = []
var _body := Node3D.new()
var _jumper := _part(RocketFactory.jumper())
var _stone := _part(RocketFactory.stone())
var _debris: Array[MeshInstance3D] = []
var _debris_speed: Array[Vector3] = []
var _smoke := MultiMeshInstance3D.new()
var _puffs: Array[Puff] = []
var _puff_count := PUFFS
var _next := 0
var _time := 0.0
var _burn := 0.0
var _exhaust := 0.0
var _leak := 0.0
var _wobble := 0.0
var _since_crash := 0.0


class Puff:
	var at := Vector3.ZERO
	var speed := Vector3.ZERO
	var age := 9.0
	var life := 1.0
	var size := 0.2
	var color := Color.WHITE
	var hidden := false


func build() -> void:
	add_child(_body)
	for part: MeshInstance3D in [_hull, _nose, _pane, _pilot]:
		_body.add_child(part)
	_nose.position.y = RocketFactory.NECK
	_pane.position = RocketFactory.WINDOW + Vector3(0, 0, 0.09)
	_pilot.position = RocketFactory.WINDOW + Vector3(0, -0.03, 0.16)
	for i in 2:
		var flame := _part(RocketFactory.flame(i == 1))
		flame.material_override = MaterialFactory.unshaded_vertex()
		flame.position = Vector3(0, -RocketFactory.TAIL + 0.05, 0.3 * i)
		_body.add_child(flame)
		_flames.append(flame)
	add_child(_jumper)
	add_child(_stone)
	for mesh: ArrayMesh in [RocketFactory.nose(2), RocketFactory.stone(), RocketFactory.flame(false), RocketFactory.pane(1), RocketFactory.stone()]:
		var piece := _part(mesh)
		if mesh == RocketFactory.flame(false):
			piece.material_override = MaterialFactory.unshaded_vertex()
		piece.visible = false
		add_child(piece)
		_debris.append(piece)
		_debris_speed.append(Vector3.ZERO)
	for heat in RocketFactory.NOSES.size():
		RocketFactory.nose(heat)
	for air in RocketFactory.PANES.size():
		RocketFactory.pane(air)
	RocketFactory.pilot(true)
	_puff_count = maxi(24, roundi(PUFFS * GraphicsQuality.active_particle_scale()))
	_smoke.multimesh = MultiMesh.new()
	_smoke.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_smoke.multimesh.use_colors = true
	_smoke.multimesh.mesh = MeshFactory.cube(1.0)
	_smoke.multimesh.instance_count = _puff_count
	_smoke.material_override = MaterialFactory.unshaded_vertex()
	add_child(_smoke)
	for i in _puff_count:
		_puffs.append(Puff.new())
	reset()


func reset() -> void:
	has_crashed = false
	_since_crash = 0.0
	_burn = 0.0
	_wobble = 0.0
	_body.visible = true
	_body.position = Vector3.ZERO
	_jumper.visible = false
	_stone.visible = false
	for piece in _debris:
		piece.visible = false
	var zero_xform := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO)
	for i in _puff_count:
		var puff := _puffs[i]
		puff.age = puff.life
		puff.hidden = true
		_smoke.multimesh.set_instance_transform(i, zero_xform)


# fall is how fast the air goes by, is_lit whether the engine runs
func step(cockpit: Cockpit, delta: float, fall: float, is_lit: bool) -> void:
	_time += delta
	if has_crashed:
		_come_down(delta)
	else:
		_fly(cockpit, delta, is_lit)
	_blow(delta, fall)


func hit(way: float) -> void:
	_wobble = 1.0
	for i in 5:
		puff_at(Vector3(way * 0.6, 0.2, 0.4), Vector3(way * randf_range(1.0, 3.0), randf_range(-1.0, 2.0), 0.5), SOOT, 0.2, 0.5)


func steam_off(is_much: bool) -> void:
	for i in 10 if is_much else 4:
		var side := 1.0 if i % 2 else -1.0
		puff_at(Vector3(side * 0.9, 0.3, 0.1), Vector3(side * randf_range(1.6, 3.4), randf_range(0.6, 1.8), 0.0), STEAM, randf_range(0.2, 0.36), 0.8)


func crash() -> void:
	has_crashed = true
	_since_crash = 0.0
	_body.visible = false
	_stone.visible = false
	_jumper.visible = true
	_jumper.position = Vector3(0, 0.6, 0)
	for i in _debris.size():
		_debris[i].visible = true
		_debris[i].position = Vector3(randf_range(-0.4, 0.4), randf_range(-1.0, 1.0), 0)
		var angle := TAU * (i + 0.3) / _debris.size()
		_debris_speed[i] = Vector3(cos(angle) * 4.0, sin(angle) * 3.0 + 3.0, randf_range(-1.0, 2.0))
	for i in 24:
		var angle := randf() * TAU
		puff_at(Vector3.ZERO, Vector3(cos(angle), sin(angle), 0.2) * randf_range(1.0, 4.0), [EMBER, SOOT, SMOKE][i % 3], randf_range(0.3, 0.6), randf_range(0.7, 1.3))


func puff_at(at: Vector3, speed: Vector3, color: Color, size: float, life: float) -> void:
	var puff := _puffs[_next]
	_next = (_next + 1) % _puff_count
	puff.at = _body.transform * at
	puff.speed = speed
	puff.age = 0.0
	puff.life = life
	puff.size = size
	puff.color = color
	puff.hidden = false


func _fly(cockpit: Cockpit, delta: float, is_lit: bool) -> void:
	var thrust := cockpit.gauges[Cockpit.System.THRUST].value
	var heat := cockpit.gauges[Cockpit.System.HEAT].value
	var tilt := cockpit.gauges[Cockpit.System.TILT].value - 0.5
	var air := cockpit.gauges[Cockpit.System.AIR].value
	var steam := cockpit.gauges[Cockpit.System.STEAM].value
	_wobble = maxf(_wobble - delta * 1.8, 0.0)
	var swell := 1.0 + maxf(steam - 0.68, 0.0) * 0.5 * (0.6 + 0.4 * sin(_time * 24.0))
	_body.scale = Vector3(swell, 2.0 - swell, swell)
	_body.rotation = Vector3(0, ASKEW * sin(_time * 0.7), -tilt * 1.15 + sin(_time * 30.0) * 0.12 * _wobble)
	_body.position = Vector3(tilt * 1.3, sin(_time * 1.6) * 0.07 if is_lit else 0.0, 0)
	_nose.mesh = RocketFactory.nose(clampi(int(heat * 5.0), 0, 4))
	_pane.mesh = RocketFactory.pane(clampi(int(air * 4.0), 0, 3))
	_pilot.mesh = RocketFactory.pilot(air < 0.5 - Cockpit.GREEN)
	_pilot.rotation.z = sin(_time * 2.3) * 0.12

	_burn = move_toward(_burn, 0.35 + thrust * 1.9 if is_lit else 0.0, delta * 3.0)
	for i in 2:
		_flames[i].visible = _burn > 0.03
		var flicker := 1.0 + 0.16 * sin(_time * (41.0 + i * 13.0))
		_flames[i].scale = Vector3(0.75 + thrust * 0.4, maxf(_burn * flicker * (0.62 if i == 1 else 1.0), 0.01), 0.75 + thrust * 0.4)
	if is_lit:
		_exhaust -= delta * (8.0 + thrust * 14.0)
		while _exhaust <= 0.0:
			_exhaust += 1.0
			var tone := SOOT if thrust > 0.5 + Cockpit.GREEN else SMOKE
			puff_at(Vector3(randf_range(-0.15, 0.15), -RocketFactory.TAIL - _burn * 0.8, -0.2), Vector3(randf_range(-0.5, 0.5), -3.0, 0), tone, randf_range(0.18, 0.34), 0.7)
	# what is wrong with it shows
	_leak -= delta * (4.0 * float(cockpit.hull < 0.6) + 5.0 * float(cockpit.hull < 0.3) + 6.0 * maxf(steam - 0.6, 0.0))
	if _leak <= 0.0:
		_leak += 1.0
		if cockpit.hull < 0.6:
			puff_at(Vector3(0.4, -0.7, 0.5), Vector3(0.5, -1.0, 0), SOOT, 0.26, 0.9)
		else:
			puff_at(Vector3(0.9 if randf() < 0.5 else -0.9, 0.35, 0), Vector3(0, 1.0, 0), STEAM, 0.16, 0.5)
	_bring_stone(cockpit)


# a stone is on its way for as long as its gauge warns
func _bring_stone(cockpit: Cockpit) -> void:
	_stone.visible = false
	for i in Cockpit.COUNT:
		var left := cockpit.gauges[i].knock
		if left >= 0.0:
			var way := knock_side(i)
			_stone.visible = true
			_stone.position = Vector3(way * (0.7 + left * 2.7), 0.2 + left * 2.1, 0.5)
			_stone.rotation = Vector3(_time * 3.0, 0, _time * 4.0)


static func knock_side(system: int) -> float:
	return -1.0 if system % 2 else 1.0


func _come_down(delta: float) -> void:
	_since_crash += delta
	_jumper.position = Vector3(sin(_since_crash * 1.5) * 0.7, 0.6 + 1.2 * minf(_since_crash, 0.6) - _since_crash * 0.5, 0.4)
	_jumper.rotation = Vector3(0, _since_crash * 0.5, cos(_since_crash * 1.5) * 0.16)
	_jumper.scale = Vector3.ONE * smoothstep(0.0, 0.3, _since_crash)
	for i in _debris.size():
		_debris_speed[i].y -= 9.0 * delta
		_debris[i].position += _debris_speed[i] * delta
		_debris[i].rotation += Vector3(3.0, 1.0, 4.0 - i) * delta


func _blow(delta: float, fall: float) -> void:
	var drag := 1.0 - minf(delta * 1.4, 1.0)
	var fall_dy := -fall * 0.4 * delta
	for i in _puff_count:
		var puff := _puffs[i]
		if puff.hidden:
			continue
		puff.age += delta
		if puff.age >= puff.life:
			puff.hidden = true
			_smoke.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))
			continue
		puff.at += puff.speed * delta
		puff.at.y += fall_dy
		puff.speed *= drag
		var share := puff.age / puff.life
		var size := puff.size * (0.6 + share * 1.4) * (1.0 - share * share)
		_smoke.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, puff.age * 2.0 + i).scaled(Vector3.ONE * maxf(size, 0.001)), puff.at))
		_smoke.multimesh.set_instance_color(i, puff.color)


func _part(mesh: ArrayMesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = MaterialFactory.lit()
	return part
