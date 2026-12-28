class_name Shelf
extends Node3D

# the cabinet. three cartridges to a board, each with its toy in front, and room for more

const COLUMNS := 3
const PITCH := Vector2(2.7, 3.3)
# with the sides of the cabinet
const WIDTH := 8.9
const BOARD := 0.24
const BACK := -1.35
const FRONT := 1.45
# how far the camera is, near things drift outwards in the outer columns
const EYE := 25.0
# how the toys stand while nobody looks at them
const REST := 2.4
const SPEED := 13.0
const SPIN := 0.9

const WOOD := Color("7d5c40")
const INSIDE := [Color("2a3048"), Color("2f3651")]

var chosen := 0

var _items: Array[Item] = []
var _cursor := Node3D.new()
var _brackets := Node3D.new()
var _glow: MeshInstance3D
var _is_out := false
var _time := 0.0


class Item:
	var cartridge: MeshInstance3D
	var stand: MeshInstance3D
	var toy: Node3D
	var lock: MeshInstance3D
	# 1 when chosen
	var lift := 0.0


func build(games: Array[Dictionary]) -> void:
	for game in games:
		var at := spot(_items.size())
		var item := Item.new()
		item.cartridge = _add_mesh(self, _cartridge(game.color, game.has("is_special")), at)
		if game.has("is_special"):
			item.lock = _add_mesh(item.cartridge, _padlock(), Vector3(0.62, 0.62, 0.34))
		item.stand = _add_mesh(self, _stand(), at)
		item.toy = game.emblem.new()
		item.toy.rotation.y = REST
		add_child(item.toy)
		_items.append(item)
	_add_mesh(self, _cabinet(_items.size()), Vector3.ZERO)
	_add_mesh(self, _blocks(), Vector3(0, PITCH.y, 0))
	_build_cursor()


func set_locked(i: int, is_locked: bool) -> void:
	if _items[i].lock != null:
		_items[i].lock.visible = is_locked


# puts the choice in place at once
func settle() -> void:
	for i in _items.size():
		_items[i].lift = float(i == chosen)
	_cursor.position = spot(chosen)
	step(0.0)


func step(delta: float) -> void:
	_time += delta
	var weight := 1.0 - exp(-delta * SPEED)
	_cursor.position = _cursor.position.lerp(spot(chosen), weight)
	_brackets.scale = Vector3.ONE * (1.0 + 0.012 * sin(_time * 5.0))
	for part: Node3D in [_brackets, _glow]:
		part.position.x = -_cursor.position.x * part.position.z / EYE
	for i in _items.size():
		var item := _items[i]
		var is_chosen := i == chosen
		if not is_chosen and item.lift < 0.001 and absf(item.toy.rotation.y - REST) < 0.002 and not item.stand.visible:
			continue
		item.lift = lerpf(item.lift, float(is_chosen), weight)
		if not is_chosen and item.lift < 0.001:
			item.lift = 0.0
		var at := spot(i)
		if not _is_out or not is_chosen:
			item.cartridge.position = at + Vector3(0, 1.22 + item.lift * 0.08, -0.75 + item.lift * 0.3)
			item.cartridge.scale = Vector3.ONE * (0.9 + item.lift * 0.05)
		item.stand.visible = item.lift > 0.02
		if item.stand.visible:
			item.stand.position = at + Vector3(0, 0, 0.62)
			item.stand.scale = Vector3.ONE * maxf(item.lift, 0.02)
		item.toy.position = at + Vector3(0, item.lift * 0.3, 0.62)
		item.toy.scale = Vector3.ONE * (0.92 + item.lift * 0.14)
		if is_chosen:
			item.toy.rotation.y += delta * SPIN
		else:
			item.toy.rotation.y = lerp_angle(item.toy.rotation.y, REST, weight)
			if absf(item.toy.rotation.y - REST) < 0.002:
				item.toy.rotation.y = REST


# pulls the chosen cartridge out and drops it towards the console
func take_out(time: float) -> Tween:
	_is_out = true
	var cartridge := _items[chosen].cartridge
	var tween := create_tween().set_parallel()
	tween.tween_property(cartridge, "position:z", FRONT + 1.2, time * 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(cartridge, "position:y", cartridge.position.y - 9.0, time * 0.75).set_delay(time * 0.25) \
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	return tween


# the cartridge drawn at this point of the picture, -1 for none
func pick(camera: Camera3D, at: Vector2) -> int:
	for i in _items.size():
		var foot := spot(i)
		var low := camera.unproject_position(foot + Vector3(-PITCH.x * 0.5, 0, 0))
		var high := camera.unproject_position(foot + Vector3(PITCH.x * 0.5, PITCH.y - BOARD, 0))
		if Rect2(low, high - low).abs().has_point(at):
			return i
	return -1


static func spot(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) * 0.5) * PITCH.x, -(i / COLUMNS) * PITCH.y, 0)


static func rows(count: int) -> int:
	return ceili(count / float(COLUMNS))


# sideways through all of them in reading order, up and down within the column.
# `column` is the one to go back to after a short row
static func next(from: int, column: int, by: Vector2i, count: int) -> int:
	if by.x != 0:
		return posmod(from + by.x, count)
	var row := posmod(from / COLUMNS + by.y, rows(count))
	return mini(row * COLUMNS + column, count - 1)


func _add_mesh(parent: Node3D, mesh: ArrayMesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	parent.add_child(node)
	return node


# four corners in front and a lit wall behind
func _build_cursor() -> void:
	var st := MeshFactory.begin()
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			MeshFactory.box(st, Vector3(x * 1.0, y * 1.4, 0), Vector3(0.5, 0.1, 0.1), Color.WHITE)
			MeshFactory.box(st, Vector3(x * 1.2, y * 1.2, 0), Vector3(0.1, 0.5, 0.1), Color.WHITE)
	var corners := _add_mesh(_brackets, st.commit(), Vector3.ZERO)
	corners.material_override = MaterialFactory.unshaded(UiStyle.AMBER)
	_brackets.position = Vector3(0, 1.5, FRONT + 0.1)
	_cursor.add_child(_brackets)
	st = MeshFactory.begin()
	MeshFactory.box(st, Vector3.ZERO, Vector3(PITCH.x, PITCH.y - BOARD, 0.04), Color("5b6a94"))
	_glow = _add_mesh(_cursor, st.commit(), Vector3(0, (PITCH.y - BOARD) * 0.5, BACK + 0.1))
	add_child(_cursor)


# special ones come in brass instead of grey plastic
static func _cartridge(color: Color, is_special: bool) -> ArrayMesh:
	var key := "cartridge_%s" % color.to_html()
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var plastic := Color("b98f3a") if is_special else Color("8b8a86")
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, -0.05, 0), Vector3(2.3, 2.5, 0.42), plastic)
	MeshFactory.box(st, Vector3(0, 1.28, 0), Vector3(1.9, 0.2, 0.42), plastic)
	for i in 3:
		MeshFactory.box(st, Vector3(0, 1.24 - i * 0.13, 0.2), Vector3(1.3, 0.06, 0.08), plastic.darkened(0.35))
	MeshFactory.box(st, Vector3(0, -0.12, 0.2), Vector3(1.96, 1.78, 0.06), Color("d8d0ba"))
	MeshFactory.box(st, Vector3(0, -0.12, 0.22), Vector3(1.8, 1.62, 0.06), color)
	MeshFactory.box(st, Vector3(0, 0.36, 0.24), Vector3(1.8, 0.16, 0.06), color.lightened(0.35))
	MeshFactory.box(st, Vector3(0, 0.12, 0.24), Vector3(1.8, 0.08, 0.06), color.lightened(0.2))
	return MeshFactory.store(key, st)


static func _padlock() -> ArrayMesh:
	var mesh := MeshFactory.cached("padlock")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var steel := Color("b4bac2")
	MeshFactory.box(st, Vector3.ZERO, Vector3(0.62, 0.5, 0.2), Color("4a5568"))
	MeshFactory.box(st, Vector3(0, 0.0, 0.11), Vector3(0.1, 0.22, 0.04), UiStyle.AMBER)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.2, 0.36, 0), Vector3(0.1, 0.3, 0.1), steel)
	MeshFactory.box(st, Vector3(0, 0.52, 0), Vector3(0.5, 0.1, 0.1), steel)
	return MeshFactory.store("padlock", st)


static func _stand() -> ArrayMesh:
	var mesh := MeshFactory.cached("toy_stand")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3.ZERO, 1.02, 0.92, 0.3, 8, Color("3a3f55"))
	return MeshFactory.store("toy_stand", st)


# boards, sides and back, with marks where a cartridge is still missing
static func _cabinet(count: int) -> ArrayMesh:
	var key := "cabinet_%d" % count
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var depth := FRONT - BACK
	var middle := (FRONT + BACK) * 0.5
	var inner := PITCH.x * COLUMNS
	for row in range(-1, rows(count)):
		var y := -row * PITCH.y
		MeshFactory.box(st, Vector3(0, y - BOARD * 0.5, middle), Vector3(inner, BOARD, depth), WOOD)
		MeshFactory.box(st, Vector3(0, y - BOARD * 0.5, FRONT + 0.04), Vector3(inner, BOARD + 0.06, 0.08), WOOD.lightened(0.16))
		if row < 0:
			continue
		for i in COLUMNS * 3:
			var x := (i + 0.5) * PITCH.x / 3.0 - inner * 0.5
			MeshFactory.box(st, Vector3(x, y + (PITCH.y - BOARD) * 0.5, BACK), Vector3(PITCH.x / 3.0, PITCH.y - BOARD, 0.1), INSIDE[i % 2])
	for i in range(count, rows(count) * COLUMNS):
		var at := spot(i)
		MeshFactory.box(st, at + Vector3(0, 1.2, BACK + 0.05), Vector3(2.0, 2.3, 0.04), Color("353d5c"))
		MeshFactory.box(st, at + Vector3(0, 0.0, 0.1), Vector3(2.0, 0.03, 1.5), WOOD.darkened(0.22))
	var bottom := -(rows(count) - 1) * PITCH.y - BOARD
	var high := PITCH.y + 0.06 - bottom
	var side := (WIDTH - inner) * 0.5
	for x: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(x * (inner + side) * 0.5, bottom + high * 0.5, middle + 0.06), Vector3(side, high, depth + 0.2), WOOD.lightened(0.06))
	# chest it stands on
	MeshFactory.box(st, Vector3(0, bottom - 3.0, middle + 0.1), Vector3(WIDTH + 0.3, 6.0, depth + 0.4), WOOD.darkened(0.3))
	for x: float in [-1.0, 1.0]:
		for y in 3:
			var front := Vector3(x * WIDTH * 0.25, bottom - 0.85 - y * 1.5, FRONT + 0.32)
			MeshFactory.box(st, front, Vector3(WIDTH * 0.5 - 0.3, 1.3, 0.1), WOOD.darkened(0.12))
			MeshFactory.box(st, front + Vector3(0, 0, 0.12), Vector3(0.7, 0.18, 0.16), Color("d9a63c"))
	for y in range(-9, 12):
		for x in 20:
			var tone := Color("39485a") if (x + y) % 2 else Color("41526a")
			MeshFactory.box(st, Vector3((x - 9.5) * 1.6, PITCH.y + y * 1.6, BACK - 0.9), Vector3(1.6, 1.6, 0.1), tone)
	return MeshFactory.store(key, st)


# toy bricks on top, seen on tall screens
static func _blocks() -> ArrayMesh:
	var mesh := MeshFactory.cached("letter_blocks")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var rows_data := [
		{"word": "MANYGAMES", "y": 0.34, "z": 0.30, "paint": UiStyle.INK.darkened(0.08),
			"turns": [0.09, -0.07, 0.11, -0.09, 0.06, -0.10, 0.08, -0.11, 0.07]},
		{"word": "ONEBOXX", "y": 1.00, "z": 0.26, "paint": UiStyle.AMBER.darkened(0.06),
			"turns": [-0.08, 0.10, -0.06, 0.11, -0.09, 0.08, -0.10]},
	]
	for entry: Dictionary in rows_data:
		var word: String = entry.word
		var turns: Array = entry.turns
		var paint: Color = entry.paint
		var by: float = entry.y
		var bz: float = entry.z
		for i in word.length():
			var turned := Basis(Vector3.UP, float(turns[i]))
			var at := Vector3((i - (word.length() - 1) * 0.5) * 0.74, by, bz)
			MeshFactory.box(st, at, Vector3.ONE * 0.64, paint, Vector2.ONE, turned)
			var lines: PackedStringArray = PixelFont.GLYPHS[word[i]].split("/")
			var dot := 0.072
			for y in lines.size():
				for x in lines[y].length():
					if lines[y][x] != "#":
						continue
					var low := Vector3((x - lines[y].length() * 0.5) * dot, (3.5 - y - 1.0) * dot, 0.33)
					var corners: Array[Vector3] = []
					for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
						corners.append(at + turned * (low + Vector3(corner.x, corner.y, 0) * dot))
					MeshFactory.tri(st, corners[0], corners[1], corners[2], Color("2a3048"), at)
					MeshFactory.tri(st, corners[0], corners[2], corners[3], Color("2a3048"), at)
	return MeshFactory.store("letter_blocks", st)
