class_name TableView
extends Node3D

# draws one table. two of them take turns, so that the one left behind stays in the picture while
# the ball climbs on

const MAX_BUMPERS := 4
const MAX_TOYS := 6
const MAX_STARS := 4

var theme := 0

var _floor := MeshInstance3D.new()
var _cabinet := MeshInstance3D.new()
var _inner := MeshInstance3D.new()
var _bumpers: Array[MeshInstance3D] = []
var _toys: Array[MeshInstance3D] = []
var _stars: Array[MeshInstance3D] = []
var _flippers: Array[MeshInstance3D] = []
var _rubbers: Array[MeshInstance3D] = []
var _hatch := MeshInstance3D.new()
var _arrow := MeshInstance3D.new()
var _plunger := MeshInstance3D.new()
var _net := MeshInstance3D.new()
var _falls: Array[float] = []
var _time := 0.0


func _init() -> void:
	for node: MeshInstance3D in [_floor, _cabinet, _inner, _hatch, _arrow, _plunger, _net]:
		_add(node)
	for i in MAX_BUMPERS:
		_bumpers.append(_add(MeshInstance3D.new()))
	for i in MAX_TOYS:
		_toys.append(_add(MeshInstance3D.new()))
		_falls.append(0.0)
	for i in MAX_STARS:
		_stars.append(_add(MeshInstance3D.new()))
	for i in 2:
		_flippers.append(_add(MeshInstance3D.new()))
		_rubbers.append(_add(MeshInstance3D.new()))
	_arrow.mesh = PinFactory.arrow()
	_plunger.mesh = PinFactory.plunger()
	_net.mesh = PinFactory.net()
	_net.position = PinFactory.at(Vector2(PinTable.MIDDLE, 0.15))
	_net.visible = false


func _add(node: MeshInstance3D) -> MeshInstance3D:
	node.material_override = MaterialFactory.lit()
	add_child(node)
	return node


func set_up(table: PinTable) -> void:
	theme = table.theme
	_floor.mesh = PinFactory.floor_of(theme)
	_cabinet.mesh = PinFactory.cabinet(theme)
	_inner.mesh = PinFactory.inner(table)
	for i in MAX_BUMPERS:
		_bumpers[i].visible = i < table.bumpers.size()
		if _bumpers[i].visible:
			_bumpers[i].position = PinFactory.at(table.bumpers[i].a)
	for i in MAX_TOYS:
		_toys[i].visible = i < table.toys.size()
		_falls[i] = 0.0
		if _toys[i].visible:
			_toys[i].position = PinFactory.at(table.toys[i].a)
	for i in MAX_STARS:
		_stars[i].visible = i < table.stars.size()
		if _stars[i].visible:
			_stars[i].position = PinFactory.at(table.stars[i])
	for i in 2:
		_flippers[i].mesh = PinFactory.flipper(theme)
		_flippers[i].position = PinFactory.at(table.pivot(-1.0 if i == 0 else 1.0))
		var sling := table.slings[i]
		var span := sling.b - sling.a
		_rubbers[i].position = PinFactory.at((sling.a + sling.b) * 0.5)
		_rubbers[i].basis = Basis(Vector3.UP, span.angle()) * Basis.from_scale(Vector3(span.length(), 1, 1))
	_hatch.position = PinFactory.at(table.hatch)
	show_table(table, 0.0)
	show_flippers([PinRun.REST, PinRun.REST])
	show_plunger(0.0)
	show_net(0.0)


func show_table(table: PinTable, delta: float) -> void:
	_time += delta
	for i in table.bumpers.size():
		var flash := table.bumpers[i].flash
		_bumpers[i].mesh = PinFactory.bumper(theme, flash > 0.45)
		_bumpers[i].scale = Vector3(1.0 + flash * 0.16, 1.0 - flash * 0.3, 1.0 + flash * 0.16)
	var kind: PinFactory.Toy = PinThemes.ALL[theme].toy
	for i in table.toys.size():
		var is_up := table.toys_up[i]
		_falls[i] = move_toward(_falls[i], 0.0 if is_up else 1.0, delta * 6.0)
		_toys[i].mesh = PinFactory.toy(kind, is_up)
		_toys[i].rotation = Vector3(-_falls[i] * 1.45, sin(_time * 1.6 + i) * 0.22 * (1.0 - _falls[i]), 0)
		_toys[i].scale = Vector3.ONE * (1.0 + absf(sin(_time * 3.0 + i * 1.3)) * 0.04)
	for i in table.stars.size():
		_stars[i].mesh = PinFactory.star(theme, table.stars_lit[i])
		_stars[i].scale = Vector3.ONE * (1.0 + table.star_flash[i] * 0.5)
	for i in 2:
		var hot := table.slings[i].flash
		_rubbers[i].mesh = PinFactory.rubber(hot > 0.4)
	var is_open := table.is_open()
	_hatch.mesh = PinFactory.hatch(is_open)
	_arrow.visible = is_open
	_arrow.position = PinFactory.at(table.hatch, 0.55 + absf(sin(_time * 5.0)) * 0.45)


func show_flippers(angles: Array) -> void:
	_flippers[0].rotation.y = angles[0]
	_flippers[1].rotation.y = PI - angles[1]


func show_plunger(pull: float) -> void:
	_plunger.position = Vector3(PinRun.LAUNCH_X, 0, -PinRun.LAUNCH_Y + PinRun.BALL + 0.12 + pull * 0.75)


# seconds for which a lost ball still comes back
func show_net(left: float) -> void:
	_net.visible = left > 2.0 or left > 0.0 and fmod(left, 0.3) > 0.12
