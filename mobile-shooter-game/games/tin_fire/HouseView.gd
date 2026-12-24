class_name HouseView
extends Node3D

# draws one burning house

const FRONT_Z := -3.0
const FALL_TIME := 1.6

var stop := 0.0

var _ground := _part()
var _roof := _part()
var _storeys: Array[MeshInstance3D] = []
var _cells: Array[Cell] = []
var _size := Vector2i.ONE
var _time := 0.0
var _fall := 0.0


class Cell:
	var flame := MeshInstance3D.new()
	var soot := MeshInstance3D.new()
	var boards := MeshInstance3D.new()
	var drips := MeshInstance3D.new()
	var guest := MeshInstance3D.new()


func _init() -> void:
	add_child(_ground)
	add_child(_roof)
	for i in Blaze.LARGEST.y:
		var storey := _part()
		add_child(storey)
		_storeys.append(storey)
	for i in Blaze.LARGEST.x * Blaze.LARGEST.y:
		var cell := Cell.new()
		for node: MeshInstance3D in [cell.flame, cell.soot, cell.boards, cell.drips, cell.guest]:
			node.material_override = MaterialFactory.lit()
			node.visible = false
			add_child(node)
		cell.flame.material_override = MaterialFactory.unshaded_vertex()
		cell.drips.material_override = MaterialFactory.unshaded_vertex()
		cell.flame.mesh = FireFactory.flame()
		cell.soot.mesh = FireFactory.soot()
		cell.boards.mesh = FireFactory.boards()
		cell.drips.mesh = FireFactory.drips()
		_cells.append(cell)


func raise(style: FireFactory.Style, size: Vector2i, at: float) -> void:
	stop = at
	_size = size
	_fall = 0.0
	visible = true
	rotation = Vector3.ZERO
	_ground.mesh = FireFactory.ground_floor(style, size.x)
	for i in _storeys.size():
		_storeys[i].visible = i < size.y
		_storeys[i].mesh = FireFactory.storey(style, size.x)
	_roof.mesh = FireFactory.roof(style, size.x)


# the middle of a window in the world
func window(column: float, floor_number: float) -> Vector3:
	return position + FireFactory.window_at(column, floor_number, _size.x) + Vector3(0, 0, 0.1)


func fall() -> void:
	_fall = 0.001


func show_blaze(blaze: Blaze, distance: float, delta: float) -> void:
	_time += delta
	position = Vector3(stop - distance, Street.GROUND_Y, FRONT_Z)
	if _fall > 0.0:
		_fall = minf(_fall + delta / FALL_TIME, 1.0)
	for i in _size.y:
		# floors drop into each other
		_storeys[i].position.y = (FireFactory.GROUND + i * FireFactory.GAP) * (1.0 - _fall * _fall * 0.85)
		_storeys[i].rotation.z = sin(i * 2.3) * 0.16 * _fall
	_ground.scale.y = 1.0 - _fall * _fall * 0.7
	_roof.position.y = FireFactory.height(_size.y) * (1.0 - _fall * _fall * 0.85)
	_roof.rotation.z = -0.2 * _fall
	for i in _cells.size():
		var cell := _cells[i]
		if i >= blaze.windows.size() or _fall > 0.0:
			for node: MeshInstance3D in [cell.flame, cell.soot, cell.boards, cell.drips, cell.guest]:
				node.visible = false
			continue
		_show_cell(cell, blaze.windows[i], i)


func _show_cell(cell: Cell, one: Blaze.Pane, i: int) -> void:
	var at := FireFactory.window_at(one.column, one.floor, _size.x)
	cell.flame.visible = one.heat > 0.0
	if one.heat > 0.0:
		var flicker := sin(_time * 17.0 + i * 2.1) * 0.12 + sin(_time * 29.0 + i) * 0.07
		var big := 0.32 + one.heat * 0.98
		cell.flame.position = at + Vector3(0, -0.52, 0.1)
		cell.flame.scale = Vector3(big, big * (1.0 + flicker) * 1.15, big * 0.7)
		cell.flame.rotation = Vector3(0, 0, flicker * 0.5)
	cell.soot.visible = one.soot > 0.05
	cell.soot.position = at + Vector3(0, 0, 0.06)
	cell.soot.scale = Vector3.ONE * (0.5 + minf(one.soot, 1.0) * 0.62)
	cell.boards.visible = one.is_gone
	cell.boards.position = at + Vector3(0, 0, 0.08)
	cell.drips.visible = one.wet > 0.25 and not one.is_gone
	cell.drips.position = at
	cell.guest.visible = one.has_person or one.has_paint
	if one.has_person:
		cell.guest.mesh = FireFactory.person(i % 3)
		var hurry := 14.0 if one.heat > 0.0 else 4.0
		cell.guest.position = at + Vector3(0.0, -0.06 + absf(sin(_time * hurry + i)) * 0.1, 0.12 + one.heat * 0.4)
		cell.guest.rotation.z = sin(_time * hurry * 0.5 + i) * 0.16
	elif one.has_paint:
		cell.guest.mesh = FireFactory.paint_tins()
		cell.guest.position = at + Vector3(sin(_time * 40.0) * 0.05 * float(one.heat > 0.0), 0, 0.12 + one.heat * 0.4)
		cell.guest.rotation.z = 0.0


func _part() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.material_override = MaterialFactory.lit()
	return node
