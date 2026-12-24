class_name KiteView
extends Node3D

# one kite, its tail, the string down to the hand and whoever holds it

const PIECES := 12
const BOWS := 5
const LINKS := 11
const THICK := 0.055

var shown: KiteDuel.Kite
var is_mine := false

var _kite := MeshInstance3D.new()
var _line := MultiMeshInstance3D.new()
var _tail: Array[MeshInstance3D] = []
var _dots: Array[MeshInstance3D] = []
var _flier := Node3D.new()
var _body := MeshInstance3D.new()
var _arms := MeshInstance3D.new()
var _sag := 0.0
var _time := 0.0


func build(mine: bool) -> void:
	is_mine = mine
	_kite.material_override = MaterialFactory.lit()
	add_child(_kite)
	_line.material_override = MaterialFactory.unshaded(Color.WHITE)
	_line.multimesh = MultiMesh.new()
	_line.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_line.multimesh.mesh = MeshFactory.cube(1.0)
	_line.multimesh.instance_count = PIECES
	_line.custom_aabb = AABB(Vector3(-20, -5, -5), Vector3(40, 30, 10))
	add_child(_line)
	for i in BOWS if mine else LINKS:
		var bit := MeshInstance3D.new()
		bit.material_override = MaterialFactory.lit()
		add_child(bit)
		_tail.append(bit)
	if mine:
		for i in 4:
			var dot := MeshInstance3D.new()
			dot.mesh = MeshFactory.cube(0.13 - i * 0.015)
			dot.material_override = MaterialFactory.unshaded(Color("fff3cf"))
			add_child(dot)
			_dots.append(dot)
	for part: MeshInstance3D in [_body, _arms]:
		part.material_override = MaterialFactory.lit()
		_flier.add_child(part)
	_arms.position = Vector3(0, 0.82, 0)
	add_child(_flier)
	visible = mine


func show_kite(kite: KiteDuel.Kite, delta: float) -> void:
	_time += delta
	if shown != kite:
		_take(kite)
	var at := Vector3(kite.at.x, kite.at.y, 0.12 if is_mine else 0.0)
	var turn := Basis(Vector3.BACK, -kite.nose)
	var is_hot := kite.mood == KiteDuel.Mood.WARN and not is_mine and fposmod(_time, 0.16) < 0.09
	_kite.position = at + (Vector3(randf_range(-0.05, 0.05), randf_range(-0.05, 0.05), 0) if kite.mood == KiteDuel.Mood.WARN and not is_mine else Vector3.ZERO)
	_kite.basis = turn * Basis(Vector3.UP, sin(_time * 3.1 + kite.number) * 0.22) * Basis.from_scale(Vector3.ONE * (0.92 if is_mine else 0.95) * (1.12 if is_hot else 1.0))
	_kite.material_override = MaterialFactory.unshaded_vertex() if is_hot else MaterialFactory.lit()
	_drag_tail(kite, delta)
	_hang_line(kite, is_hot, delta)
	for i in _dots.size():
		var ahead := KiteDuel.way(kite.nose) * (1.35 + i * 0.36)
		_dots[i].position = at + Vector3(ahead.x, ahead.y, 0.1)
		_dots[i].visible = kite.mood != KiteDuel.Mood.FALLING
	_flier.position = Vector3(kite.hand.x, Street.GROUND_Y + (Becak.BENCH if is_mine else 0.0), 0.25)
	var up := kite.at - kite.hand if kite.mood != KiteDuel.Mood.FALLING else Vector2(0.6, 1.0)
	_arms.rotation.z = clampf(-atan2(up.x, up.y), -1.1, 1.1) if kite.mood != KiteDuel.Mood.FALLING else 0.0
	_arms.position.y = 0.82 + kite.rate * 0.07 * sin(_time * 22.0)


func hide_flier() -> void:
	_flier.visible = false


func _take(kite: KiteDuel.Kite) -> void:
	shown = kite
	visible = true
	_kite.mesh = KiteFactory.mine() if is_mine else KiteFactory.rival(kite.kind)
	var is_dragon := kite.kind == KiteDuel.Kind.DRAGON
	for i in _tail.size():
		_tail[i].visible = is_dragon or i < BOWS
		_tail[i].mesh = KiteFactory.link(i % 2 == 1) if is_dragon else KiteFactory.bow(
				Color("f2c23c") if is_mine and i % 2 else (KiteFactory.MINE if is_mine else KiteFactory.FACES[kite.kind][i % 2]))
		_tail[i].position = Vector3(kite.at.x, kite.at.y - 0.8 - i * 0.3, -0.05)
	_body.mesh = KiteFactory.flier(-1 if is_mine else kite.number)
	_arms.mesh = KiteFactory.arms(-1 if is_mine else kite.number)


# every piece follows the one before it
func _drag_tail(kite: KiteDuel.Kite, delta: float) -> void:
	var is_dragon := kite.kind == KiteDuel.Kind.DRAGON
	var gap := 0.44 if is_dragon else 0.3
	var before := Vector3(kite.at.x, kite.at.y, -0.06) - _up(kite.nose) * (0.72 if is_dragon else 0.78)
	for i in _tail.size():
		if not _tail[i].visible:
			break
		var bit := _tail[i]
		var hangs := bit.position + Vector3(sin(_time * 3.0 + i * 0.8) * 0.5, -1.6, 0) * delta
		var way := hangs - before
		way.z = 0.0
		if way.length_squared() < 0.0001:
			way = Vector3.DOWN
		bit.position = before + way.normalized() * gap
		bit.rotation.z = atan2(way.y, way.x) + PI * 0.5
		before = bit.position


func _up(nose: float) -> Vector3:
	return Vector3(sin(nose), cos(nose), 0)


# straight while it is held, a belly while it is loose
func _hang_line(kite: KiteDuel.Kite, is_hot: bool, delta: float) -> void:
	_line.visible = kite.mood != KiteDuel.Mood.FALLING
	if not _line.visible:
		return
	_sag = lerpf(_sag, 0.55 if kite.is_loose else 0.0, 1.0 - exp(-delta * 9.0))
	var color := Color("fff6dc") if is_mine else Color("c9ced2")
	if is_hot:
		color = Color("ffd23c")
	elif not is_mine and kite.mood == KiteDuel.Mood.PULL:
		color = Color("ff5a34")
	elif is_mine and kite.rate > 0.55:
		color = Color("ffffff")
	_line.material_override = MaterialFactory.unshaded(color)
	var from := Vector3(kite.hand.x, kite.hand.y, 0.2)
	var to := Vector3(kite.at.x, kite.at.y, 0.06)
	var thick := THICK * (1.0 - kite.wear * 0.4) * (1.5 if kite.mood == KiteDuel.Mood.PULL and not is_mine else 1.0)
	var last := from
	for i in PIECES:
		var t := (i + 1.0) / PIECES
		var next := from.lerp(to, t) + Vector3(0, -sin(t * PI) * _sag, 0)
		if kite.rate > 0.4:
			next += Vector3(sin(_time * 60.0 + i * 1.7), 0, 0) * 0.03 * kite.rate * sin(t * PI)
		var span := next - last
		var look := Basis.looking_at(span.normalized(), Vector3.BACK)
		_line.multimesh.set_instance_transform(i, Transform3D(look * Basis.from_scale(Vector3(thick, thick, span.length() * 1.04)), (last + next) * 0.5))
		last = next
