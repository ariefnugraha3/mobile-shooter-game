class_name TownView
extends Node3D

# draws one town: eight houses on two terraces, what they want and who talks to whom

const COLUMNS := [2.62, 2.34]
const LEVELS := [4.55, 0.35]
const DEPTHS := [-6.6, -4.0]
const WALL := Vector3(17.0, 6.6, 3.0)
const EDGE := -5.1
const SEGMENTS := 9
# grow between the houses
const PLANTS := 6
const VOICES := 2
const BUBBLE_Z := 0.95
const TALKING := Color("8dff7a")
const RINGING := Color("ffd25a")

var stop := 0.0

var _cells: Array[Cell] = []
var _cables: Array[Cable] = []
var _terraces: Array[MeshInstance3D] = []
var _plants: Array[MeshInstance3D] = []
var _time := 0.0


class Cell extends Node3D:
	var house := MeshInstance3D.new()
	var lamps := MeshInstance3D.new()
	var sign := MeshInstance3D.new()
	var bubble := MeshInstance3D.new()
	var wish := MeshInstance3D.new()
	var left := MeshInstance3D.new()
	var shown := 0.0
	var hop := 0.0


class Cable:
	var strands: Array[MeshInstance3D] = []
	var voices: Array[MeshInstance3D] = []


func _init() -> void:
	for i in 2:
		_terraces.append(_part(self))
		_terraces[i].position = Vector3(0, LEVELS[i], DEPTHS[i])
	for i in PLANTS:
		var plant := _part(self)
		var row := i * 2 / PLANTS
		plant.position = Vector3((i % (PLANTS / 2) - 1.0) * COLUMNS[row], LEVELS[row] - 0.02, DEPTHS[row] - 0.3)
		plant.scale = Vector3.ONE * 0.95
		_plants.append(plant)
	for i in Exchange.HOUSES:
		var cell := Cell.new()
		cell.position = spot(i)
		add_child(cell)
		for node: MeshInstance3D in [cell.house, cell.lamps, cell.sign, cell.bubble]:
			node.material_override = MaterialFactory.lit()
			cell.add_child(node)
		cell.lamps.mesh = CentralFactory.lamps()
		cell.sign.position = CentralFactory.SIGN_AT + Vector3(0, 0, 0.04)
		cell.sign.scale = Vector3.ONE * 0.94
		cell.sign.material_override = MaterialFactory.unshaded_vertex()
		cell.bubble.position = Vector3(0, CentralFactory.ROOF - 0.1, BUBBLE_Z)
		cell.bubble.material_override = MaterialFactory.unshaded_vertex()
		for node: MeshInstance3D in [cell.wish, cell.left]:
			node.material_override = MaterialFactory.unshaded_vertex()
			cell.bubble.add_child(node)
		cell.wish.position = Vector3(0, 0.88, 0.06)
		cell.wish.scale = Vector3.ONE * 1.06
		cell.left.mesh = MeshFactory.cube(1.0)
		_cells.append(cell)
	for i in Exchange.CORDS:
		var cable := Cable.new()
		for k in SEGMENTS:
			var strand := _part(self)
			strand.mesh = MeshFactory.laser()
			strand.material_override = MaterialFactory.unshaded(JackPad.COLORS[i])
			cable.strands.append(strand)
		for k in VOICES:
			var voice := _part(self)
			voice.mesh = MeshFactory.cube(0.2)
			voice.material_override = MaterialFactory.unshaded(CentralFactory.CREAM)
			cable.voices.append(voice)
		_cables.append(cable)


# where a house stands
static func spot(house: int) -> Vector3:
	var row := house / Exchange.COLUMNS
	return Vector3((house % Exchange.COLUMNS - (Exchange.COLUMNS - 1) * 0.5) * COLUMNS[row], LEVELS[row], DEPTHS[row])


# where its wire ends. the back row has it below, so that wires only cross the wall between the rows
static func socket(house: int) -> Vector3:
	var at := spot(house)
	if house < Exchange.COLUMNS:
		return Vector3(at.x, at.y - 0.12, EDGE + 0.1)
	return Vector3(at.x, at.y + CentralFactory.ROOF - 0.1, at.z)


static func prepare(place: Dictionary) -> void:
	for look in 2:
		CentralFactory.house(place.house, look)
		CentralFactory.terrace(_terrace_size(look), place.wall)
	for kind: MeshFactory.Prop in place.near:
		MeshFactory.prop(kind)


static func _terrace_size(row: int) -> Vector3:
	return WALL - Vector3(row * 0.5, 0, 0.6)


func raise(place: Dictionary, exchange: Exchange, at: float) -> void:
	stop = at
	visible = true
	for i in 2:
		_terraces[i].mesh = CentralFactory.terrace(_terrace_size(i), place.wall)
	for i in PLANTS:
		var kinds: Array = place.near.keys()
		_plants[i].mesh = MeshFactory.prop(kinds[i % kinds.size()])
	for i in _cells.size():
		var cell := _cells[i]
		cell.house.mesh = CentralFactory.house(place.house, (i + i / Exchange.COLUMNS) % 2)
		cell.sign.mesh = CentralFactory.sign(exchange.houses[i].sign)
		cell.shown = 0.0
		cell.hop = 0.0
	quiet()


# nobody rings, for the town that was left behind
func quiet() -> void:
	for cell in _cells:
		cell.bubble.visible = false
		cell.lamps.visible = false
		cell.house.rotation.z = 0.0
	for cable in _cables:
		_hide(cable)


func hop(house: int) -> void:
	_cells[house].hop = 1.0


func roll(distance: float) -> void:
	position = Vector3(stop - distance, 0, 0)


func show_calls(exchange: Exchange, delta: float) -> void:
	_time += delta
	for i in _cells.size():
		_show_house(_cells[i], exchange, i, delta)
	for i in _cables.size():
		_show_cable(_cables[i], exchange, i)


func _show_house(cell: Cell, exchange: Exchange, number: int, delta: float) -> void:
	var one := exchange.houses[number]
	var is_ringing := one.state == Exchange.State.RINGING
	var is_done := one.state == Exchange.State.DONE
	cell.hop = maxf(cell.hop - delta * 2.2, 0.0)
	var is_late := is_ringing and one.patience < 0.3
	cell.house.rotation.z = sin(_time * 46.0) * (0.05 if is_late else 0.022) if is_ringing and fmod(_time + number * 0.3, 1.0) < 0.45 else 0.0
	var squash := sin(_time * 11.0 + number) * 0.03 if one.state == Exchange.State.TALKING else 0.0
	cell.house.scale = Vector3(1.0 - squash, 1.0 + squash, 1.0)
	cell.position.y = spot(number).y + sin(cell.hop * PI) * 0.35
	cell.lamps.visible = one.state != Exchange.State.IDLE
	cell.lamps.material_override = MaterialFactory.unshaded(TALKING if one.state == Exchange.State.TALKING else (CentralFactory.ALARM if is_done or one.is_urgent else RINGING))
	cell.shown = move_toward(cell.shown, float(is_ringing or is_done), delta * 7.0)
	cell.bubble.visible = cell.shown > 0.0
	if not cell.bubble.visible:
		return
	var pulse := 1.0 + (0.07 * sin(_time * 16.0) if is_late or one.is_urgent else 0.0)
	cell.bubble.scale = Vector3.ONE * maxf(cell.shown, 0.05) * pulse * (0.86 if is_done else 1.0)
	if is_done:
		cell.bubble.mesh = CentralFactory.bubble(JackPad.COLORS[one.cord].lightened(0.45))
		cell.wish.mesh = CentralFactory.receiver()
		cell.left.visible = false
	elif is_ringing:
		cell.bubble.mesh = CentralFactory.bubble(Color("ffb09a") if one.is_urgent or is_late else Color("f4eeda"))
		cell.wish.mesh = CentralFactory.sign(exchange.houses[one.other].sign)
		cell.left.visible = true
		cell.left.scale = Vector3(maxf(one.patience, 0.02) * 1.0, 0.1, 0.02)
		cell.left.position = Vector3((maxf(one.patience, 0.02) - 1.0) * 0.5, 0.3, 0.07)
		cell.left.material_override = MaterialFactory.unshaded(CentralFactory.ALARM if is_late else Color("3f9a4a"))


func _show_cable(cable: Cable, exchange: Exchange, cord: int) -> void:
	var from := -1
	for i in exchange.houses.size():
		if exchange.houses[i].cord == cord:
			from = i
			break
	if from < 0:
		_hide(cable)
		return
	var to := exchange.houses[from].other
	var is_live := exchange.houses[from].state == Exchange.State.TALKING
	for i in SEGMENTS:
		var strand := cable.strands[i]
		var a := curve(from, to, float(i) / SEGMENTS)
		var b := curve(from, to, float(i + 1) / SEGMENTS)
		var span := b - a
		strand.visible = is_live or fmod(_time * 3.0, 1.0) < 0.6
		strand.transform = Transform3D(Basis.looking_at(span, Vector3.UP if absf(span.normalized().y) < 0.99 else Vector3.RIGHT) * Basis.from_scale(Vector3(2.2, 2.2, span.length() * 1.04)), a)
	for i in VOICES:
		var t := fposmod(_time * 0.9, 1.0)
		cable.voices[i].visible = is_live
		cable.voices[i].position = curve(from, to, t if i == 0 else 1.0 - t) + Vector3(0, 0, 0.12)


# arches over the roofs below, hangs from the edge above
static func curve(from: int, to: int, t: float) -> Vector3:
	var a := socket(from)
	var b := socket(to)
	var bow := 4.0 * t * (1.0 - t)
	var at := a.lerp(b, t)
	var far := absf(a.x - b.x)
	if from >= Exchange.COLUMNS and to >= Exchange.COLUMNS:
		at.y += bow * (0.35 + far * 0.09)
	elif from < Exchange.COLUMNS and to < Exchange.COLUMNS:
		at.y -= bow * (0.45 + far * 0.09)
	return at


func _hide(cable: Cable) -> void:
	for node in cable.strands + cable.voices:
		node.visible = false


func _part(on: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.material_override = MaterialFactory.lit()
	on.add_child(node)
	return node
