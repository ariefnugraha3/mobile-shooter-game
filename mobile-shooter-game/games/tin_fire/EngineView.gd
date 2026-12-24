class_name EngineView
extends Node3D

# the hand pump with its crew, and the water it throws

const AT := Vector3(0, Street.GROUND_Y, 2.4)
const TIP := Vector3(0, 1.75, -0.9)
const TILT := 0.2
const DROPS := 20
const SPLASH := 8

var _rocker := MeshInstance3D.new()
var _nozzle := MeshInstance3D.new()
var _wheels: Array[MeshInstance3D] = []
var _crew: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _water := MultiMeshInstance3D.new()
var _tilt := 0.0
var _lean := 1.0
var _time := 0.0


func build() -> void:
	position = AT
	var body := MeshInstance3D.new()
	body.mesh = FireFactory.engine()
	_rocker.mesh = FireFactory.rocker()
	_rocker.position = Vector3(0, 1.82, 0)
	_nozzle.mesh = FireFactory.nozzle()
	_nozzle.position = Vector3(0, 1.62, -0.6)
	for node: MeshInstance3D in [body, _rocker, _nozzle]:
		node.material_override = MaterialFactory.lit()
		add_child(node)
	for i in 4:
		var wheel := MeshInstance3D.new()
		wheel.mesh = FireFactory.wheel()
		wheel.material_override = MaterialFactory.lit()
		wheel.position = Vector3(0.86 if i % 2 else -0.86, 0.42, 0.72 if i / 2 else -0.72)
		add_child(wheel)
		_wheels.append(wheel)
	for i in 2:
		var man := MeshInstance3D.new()
		man.mesh = FireFactory.fireman()
		man.material_override = MaterialFactory.lit()
		add_child(man)
		_crew.append(man)
		for k in 2:
			var arm := MeshInstance3D.new()
			arm.mesh = _arm()
			arm.material_override = MaterialFactory.lit()
			add_child(arm)
			_arms.append(arm)
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.mesh = MeshFactory.cube(0.2)
	drops.instance_count = DROPS + SPLASH
	_water.multimesh = drops
	_water.material_override = MaterialFactory.unshaded(FireFactory.WATER)
	add_child(_water)


func stroke(side: int) -> void:
	_lean = side


# hit: where the water lands in the world
func show_pump(hose: Hose, hit: Vector3, is_there: bool, speed: float, delta: float) -> void:
	_time += delta
	if speed > 0.5:
		_lean = signf(sin(_time * 7.0))
	_tilt = lerpf(_tilt, -_lean * TILT, 1.0 - exp(-delta * 18.0))
	_rocker.rotation.z = _tilt
	for wheel in _wheels:
		wheel.rotation.z -= speed * delta / 0.42
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hand := _rocker.position + Basis(Vector3.BACK, _tilt) * Vector3(side * 1.65, 0, 0)
		# goes down with the end of the beam
		var squat := clampf(-side * _tilt / TILT, -1.0, 1.0) * 0.12
		var stand := Vector3(side * 2.02, 0.0, 0.1)
		_crew[i].position = stand
		_crew[i].scale = Vector3(1.0 + squat * 0.3, 1.0 - squat, 1.0 + squat * 0.3) * 1.05
		_crew[i].rotation = Vector3(0, -side * 0.7, side * squat * 0.8)
		for k in 2:
			var from := stand + Vector3(-side * 0.16, 0.98 - squat, (k - 0.5) * 0.5)
			_stretch(_arms[i * 2 + k], from, hand + Vector3(0, 0, (k - 0.5) * 0.6))
	var target := hit - position
	var tip := TIP
	var rise := maxf(target.y - tip.y, 0.0) * 0.16 + 1.2
	var bend := (tip + target) * 0.5 + Vector3(0, rise, 0)
	_nozzle.look_at_from_position(position + _nozzle.position, position + bend, Vector3.UP)
	_water.visible = is_there
	if not is_there:
		return
	var drops := _water.multimesh
	for i in DROPS:
		var t := fposmod((i + _time * 26.0) / DROPS, 1.0)
		var at := tip.lerp(bend, t).lerp(bend.lerp(target, t), t)
		var big := (0.75 + t * 0.9) * (1.0 + 0.25 * sin(i * 2.7))
		drops.set_instance_transform(i, Transform3D(Basis(Vector3(0.3, 0.9, 0.3).normalized(), i * 1.3 + _time * 4.0).scaled(Vector3.ONE * big), at))
	for i in SPLASH:
		var t := fposmod(_time * 3.4 + i * 0.37, 1.0)
		var out := Vector3(cos(i * 2.4), sin(i * 2.4) + 0.5 - t * 1.4, 0.7) * t * 0.85
		drops.set_instance_transform(DROPS + i, Transform3D(Basis.from_scale(Vector3.ONE * (1.1 - t)), target + out))


func _stretch(arm: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var span := to - from
	arm.transform = Transform3D(Basis.looking_at(-span.normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, span.length())), from)


# one unit along z
static func _arm() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_arm")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0, 0.5), Vector3(0.12, 0.12, 1.0), Color("3b4a63"))
	return MeshFactory.store("fire_arm", st)
