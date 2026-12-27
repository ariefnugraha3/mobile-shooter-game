class_name Yard
extends Node3D

# draws one yard: signs, engines, switches and whatever rolls through it

const WAGONS := 36
const LOOSE := 8
const ENGINE_Z := Traffic.FIRST_SPOT + Traffic.WAGON * 0.5 + YardFactory.ENGINE_LENGTH * 0.5 - 0.02
const SIGN_Z := YardPlan.GATE + 0.75
const FLIP_TIME := 0.36
const POP_TIME := 0.22
const FLY_TIME := 1.3

var traffic: Traffic
var plan: YardPlan

var _wagons: Array[MeshInstance3D] = []
var _keys: Array[MeshInstance3D] = []
var _gantries: Array[MeshInstance3D] = []
var _engines: Array[MeshInstance3D] = []
var _boards: Array[MeshInstance3D] = []
var _bays: Array[MeshInstance3D] = []
var _posts: Array[MeshInstance3D] = []
# two for each switch
var _leads: Array[MeshInstance3D] = []
var _tower: MeshInstance3D
var _shown: Array[Goods.Kind] = []
var _flips: Array[float] = []
var _pops: Array[float] = []
var _loose: Array[Loose] = []
var _time := 0.0


# a wagon that has come off the rails
class Loose:
	var node: MeshInstance3D
	var push := Vector3.ZERO
	var spin := Vector3.ZERO
	var left := 0.0


func build() -> void:
	for kind: Goods.Kind in Goods.Kind.values():
		YardFactory.wagon(kind)
		YardFactory.bay(kind)
		YardFactory.board(kind)
	for i in WAGONS:
		_wagons.append(_add(null))
		_keys.append(_add(YardFactory.key()))
	for i in YardPlan.SIDINGS:
		var gantry := _add(YardFactory.gantry())
		gantry.position = Vector3(YardPlan.siding_x(i), 0, SIGN_Z)
		_gantries.append(gantry)
		_engines.append(_add(YardFactory.engine()))
		_bays.append(_add(null))
		_bays[i].position.x = YardPlan.siding_x(i)
		_boards.append(_add(null, MaterialFactory.unshaded_vertex()))
		_shown.append(Goods.Kind.BALL)
		_flips.append(1.0)
	for i in YardPlan.SWITCHES:
		_posts.append(_add(YardFactory.post(i + 1), MaterialFactory.unshaded_vertex()))
		_pops.append(1.0)
		for side in 2:
			_leads.append(_add(null, MaterialFactory.unshaded(YardFactory.LEAD)))
	_tower = _add(YardFactory.tower())
	for i in LOOSE:
		var one := Loose.new()
		one.node = _add(null)
		_loose.append(one)


func open(new_traffic: Traffic, number: int) -> void:
	traffic = new_traffic
	plan = traffic.plan
	position.z = -number * YardPlan.DISTANCE
	for i in YardPlan.SIDINGS:
		var active := i < plan.siding_count
		_gantries[i].visible = active
		_engines[i].visible = active
		_bays[i].visible = active
		_boards[i].visible = active
		if active:
			var x := plan.siding_pos_x(i)
			_gantries[i].position = Vector3(x, 0, SIGN_Z)
			_bays[i].position.x = x
			_shown[i] = traffic.sidings[i].kind
			_flips[i] = 1.0
			_dress(i)
	for i in YardPlan.SWITCHES:
		var active := i < plan.switch_count
		_posts[i].visible = active
		if active:
			var at := plan.switch_at(i)
			_posts[i].position = Vector3(plan.posts[i].x, 0, plan.posts[i].y)
			for side in 2:
				_leads[i * 2 + side].mesh = YardFactory.lead(plan, i * 2 + side)
				_leads[i * 2 + side].position = Vector3(at.x, YardFactory.RAIL_TOP + 0.03, at.y)
		else:
			for side in 2:
				_leads[i * 2 + side].visible = false
	_tower.position = Vector3(plan.tower.x, 0, plan.tower.y)
	for one in _loose:
		one.left = 0.0
		one.node.visible = false
	step(0.0)


# pointed is the number plate that asks for attention, -1 for none
func step(delta: float, pointed := -1) -> void:
	_time += delta
	_show_wagons()
	for i in plan.siding_count:
		var x := plan.siding_pos_x(i)
		_engines[i].position = Vector3(x, 0, ENGINE_Z + traffic.sidings[i].away)
		_flips[i] = minf(_flips[i] + delta / FLIP_TIME, 1.0)
		if _shown[i] != traffic.sidings[i].kind and _flips[i] >= 1.0:
			_flips[i] = 0.0
			_shown[i] = traffic.sidings[i].kind
		if _flips[i] >= 0.5 and _boards[i].mesh != YardFactory.board(_shown[i]):
			_dress(i)
		var lean := Basis(Vector3.RIGHT, YardFactory.SIGHT - PI * 0.5)
		_boards[i].transform = Transform3D(lean * Basis.from_scale(Vector3(1, maxf(absf(cos(_flips[i] * PI)), 0.02), 1)),
				Vector3(x, 1.5, SIGN_Z + 0.06))
	for i in plan.switch_count:
		_pops[i] = minf(_pops[i] + delta / POP_TIME, 1.0)
		for side in 2:
			var lead := _leads[i * 2 + side]
			lead.visible = traffic.points[i] == side
			lead.scale = Vector3.ONE * lerpf(0.55, 1.0, _pops[i])
		_posts[i].scale = Vector3.ONE * (1.25 + 0.2 * sin(_time * 14.0) if i == pointed else 1.0)
	for one in _loose:
		_fly(one, delta)


# the switch has just been thrown
func pop(i: int) -> void:
	_pops[i] = 0.0


func toss(cut: Traffic.Cut) -> void:
	for i in cut.count:
		for one in _loose:
			if one.left > 0.0:
				continue
			var at := cut.wagon(i)
			one.left = FLY_TIME
			one.node.mesh = YardFactory.wagon(cut.kind)
			one.node.transform = _on_rails(at)
			one.node.visible = true
			one.push = Vector3((1.0 if randf() < 0.5 else -1.0) * randf_range(1.5, 4.0), randf_range(7.0, 9.0), randf_range(-1.0, 3.0))
			one.spin = Vector3(randf_range(-6.0, 6.0), randf_range(-3.0, 3.0), randf_range(-6.0, 6.0))
			break


# middle of a wagon in the world
func spot(cut: Traffic.Cut, i := 0) -> Vector3:
	return to_global(_on_rails(cut.wagon(i)).origin + Vector3.UP * 0.7)


func _show_wagons() -> void:
	var used := 0
	for cut in traffic.cuts:
		for i in cut.count:
			if used >= WAGONS:
				break
			var node := _wagons[used]
			var turned := _keys[used]
			used += 1
			node.visible = true
			node.mesh = YardFactory.wagon(cut.kind)
			node.transform = _on_rails(cut.wagon(i))
			turned.visible = cut.is_wound and i == cut.count - 1 and cut.mode == Traffic.Mode.ROLLING
			if turned.visible:
				turned.transform = node.transform * Transform3D(Basis(Vector3.BACK, _time * 9.0), Vector3(0, 0.98, -0.62))
	for i in range(used, WAGONS):
		_wagons[i].visible = false
		_keys[i].visible = false


func _on_rails(at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, at.z), Vector3(at.x, 0.0, at.y))


func _dress(i: int) -> void:
	_boards[i].mesh = YardFactory.board(_shown[i])
	_bays[i].mesh = YardFactory.bay(_shown[i])


func _fly(one: Loose, delta: float) -> void:
	if one.left <= 0.0:
		return
	one.left -= delta
	one.push.y -= 17.0 * delta
	one.node.position += one.push * delta
	one.node.basis = Basis.from_euler(one.spin * delta) * one.node.basis
	# once it bounces, then it is out of the way
	if one.node.position.y < 0.0 and one.push.y < 0.0:
		one.node.position.y = 0.0
		one.push.y *= -0.45
	if one.left < 0.3:
		one.node.basis = one.node.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * maxf(one.left / 0.3, 0.02))
	one.node.visible = one.left > 0.0


func _add(mesh: ArrayMesh, material: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material if material else MaterialFactory.lit()
	add_child(node)
	return node
