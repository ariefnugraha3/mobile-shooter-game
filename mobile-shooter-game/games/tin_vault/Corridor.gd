class_name Corridor
extends Node3D

# the rooms with the safes, side by side in one long corridor. it rolls by to the left while the
# mouse runs on, new rooms are laid beyond the right edge

signal arrived

const CHUNK_WIDTH := 3.0
const CHUNK_COUNT := 14
const REACH := CHUNK_WIDTH * CHUNK_COUNT * 0.5
# over which one place turns into the next
const BORDER := 12.0
# from one safe to the next, whole chunks
const EVERY := 12.0
const WALL_Z := -2.6
const FLOOR_FROM := 8.6
const TILE := 1.4
const LEDGE := 1.7
const WALL_ROWS := [0.0, LEDGE, LEDGE + 0.14, 4.6, 11.0]
const HUNG_Y := 3.0

var distance := 0.0

var _chunks: Array[Chunk] = []
var _next := 0
var _front := 0.0
var _legs: Array[Dictionary] = []
var _here := 0
var _noise := FastNoiseLite.new()

@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment


class Chunk extends Node3D:
	var from := 0.0
	var room := MeshInstance3D.new()
	var hung := MeshInstance3D.new()
	var stood := MeshInstance3D.new()


func build(place: int) -> void:
	_noise.seed = 1994
	_noise.frequency = 0.16
	for kind: VaultFactory.Decor in VaultFactory.Decor.values():
		VaultFactory.decor(kind)
	for i in CHUNK_COUNT:
		var chunk := Chunk.new()
		for node: MeshInstance3D in [chunk.room, chunk.hung, chunk.stood]:
			node.material_override = MaterialFactory.lit()
			chunk.add_child(node)
		add_child(chunk)
		_chunks.append(chunk)
	_here = place
	_legs = [{"place": place, "start": -INF}]
	# the first safe stands in the middle of a chunk
	_front = -REACH - CHUNK_WIDTH * 0.5
	for i in CHUNK_COUNT:
		_lay()
	move_to(0.0)


func move_to(s: float) -> void:
	distance = s
	if _front < distance + REACH - CHUNK_WIDTH * 1.5:
		_lay()
	for chunk in _chunks:
		chunk.position.x = chunk.from - distance
	var mix := mix_at(distance)
	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()
	_sun.light_color = _mood(mix, "sun")
	_environment.ambient_light_color = _mood(mix, "ambient")
	_environment.background_color = _mood(mix, "wall").darkened(0.5)


func travel() -> void:
	var last: Dictionary = _legs.back()
	_legs.append({"place": (last.place + 1) % VaultPlaces.ALL.size(), "start": maxf(_front, last.start + BORDER)})
	if _legs.size() > 4:
		_legs.pop_front()


func place() -> int:
	return _here


func place_name() -> String:
	return VaultPlaces.ALL[_here].name


# [place behind, place ahead, how far the change has come]
func mix_at(s: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if s >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((s - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


# of the place that has the upper hand there
func entry_at(s: float) -> Dictionary:
	var mix := mix_at(s)
	return VaultPlaces.ALL[mix[1] if mix[2] > 0.5 else mix[0]]


func _mood(mix: Array, key: String) -> Color:
	return VaultPlaces.ALL[mix[0]][key].lerp(VaultPlaces.ALL[mix[1]][key], smoothstep(0.0, 1.0, mix[2]))


func _lay() -> void:
	var chunk := _chunks[_next]
	_next = (_next + 1) % CHUNK_COUNT
	chunk.from = _front
	_front += CHUNK_WIDTH
	chunk.room.mesh = _shape(chunk.from)
	var middle := chunk.from + CHUNK_WIDTH * 0.5
	var slot := posmod(roundi(middle / CHUNK_WIDTH), roundi(EVERY / CHUNK_WIDTH))
	# the safe takes the first of four chunks. the one opposite holds what stands, the others what hangs
	chunk.stood.visible = slot == 2
	chunk.hung.visible = slot % 2 == 1
	var entry := entry_at(middle)
	if chunk.stood.visible:
		chunk.stood.mesh = VaultFactory.decor(_roll(entry.stood))
		chunk.stood.position = Vector3(CHUNK_WIDTH * 0.5, 0, WALL_Z + 0.9)
	if chunk.hung.visible:
		chunk.hung.mesh = VaultFactory.decor(_roll(entry.hung))
		chunk.hung.position = Vector3(CHUNK_WIDTH * 0.5, HUNG_Y, WALL_Z)


func _shape(from: float) -> ArrayMesh:
	var st := MeshFactory.begin()
	var columns := 2
	var width := CHUNK_WIDTH / columns
	var rows := ceili((FLOOR_FROM - WALL_Z) / TILE)
	for i in columns:
		var s := from + (i + 0.5) * width
		var number := roundi(s / width - 0.5)
		for r in rows:
			var z := WALL_Z + r * TILE
			_quad(st, Vector3(i * width, 0, z), Vector3(width, 0, 0), Vector3(0, 0, TILE), _floor(s, z, number, r), Vector3.DOWN)
		for r in WALL_ROWS.size() - 1:
			var key: String = ["panel", "trim", "wall", "wall"][r]
			var tone := _tone(s, key, WALL_ROWS[r]).darkened(0.05 * (number % 2) if r == 0 else (0.16 if r == 3 else 0.0))
			_quad(st, Vector3(i * width, WALL_ROWS[r], WALL_Z), Vector3(width, 0, 0), Vector3(0, WALL_ROWS[r + 1] - WALL_ROWS[r], 0), tone, Vector3.FORWARD)
	return st.commit()


func _floor(s: float, z: float, column: int, row: int) -> Color:
	var entry := entry_at(s + _noise.get_noise_2d(s * 3.0, z * 3.0) * 4.0)
	var is_alt := posmod(row, 2) == 1 if entry.has("planks") else posmod(column + row, 2) == 1
	return entry["floor_alt" if is_alt else "floor"].darkened(0.05 + _noise.get_noise_2d(s * 2.0, z * 2.0) * 0.1)


# walls change slat by slat
func _tone(s: float, key: String, y: float) -> Color:
	return entry_at(s + _noise.get_noise_2d(s * 3.0, y * 9.0) * 4.0)[key].darkened(0.04 + _noise.get_noise_2d(s * 2.0, y * 4.0) * 0.08)


static func _quad(st: SurfaceTool, from: Vector3, across: Vector3, along: Vector3, color: Color, behind: Vector3) -> void:
	var inside := from + behind * 4.0
	MeshFactory.tri(st, from, from + across, from + across + along, color, inside)
	MeshFactory.tri(st, from, from + across + along, from + along, color, inside)


func _roll(weights: Dictionary) -> VaultFactory.Decor:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var roll := randf() * total
	for kind: VaultFactory.Decor in weights:
		roll -= weights[kind]
		if roll <= 0.0:
			return kind
	return weights.keys()[0]
