class_name CopterView
extends Node3D

# the helicopter with its ladder, its shadow and the ring that shows where the ladder comes down

const RUNGS := 6
# stands a little askew, otherwise the tail would hide the ladder
const ASKEW := 0.62
const PLUMBS := 6
const GOOD := Color("7fd069")
const FAR := Color("e8c25a")

var _body := Node3D.new()
var _rotor := MeshInstance3D.new()
var _tail := MeshInstance3D.new()
var _ladder: Array[MeshInstance3D] = []
var _shadow := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _plumb: Array[MeshInstance3D] = []
var _good := MaterialFactory.unshaded(GOOD)
var _far := MaterialFactory.unshaded(FAR)
var _spin := 0.0
var _turn := 0.0
var _smoothed := Vector2.ZERO


func _init() -> void:
	var hull := MeshInstance3D.new()
	hull.mesh = CopterFactory.body()
	_rotor.mesh = CopterFactory.rotor()
	_rotor.position.y = 0.68
	_tail.mesh = CopterFactory.tail_rotor()
	_tail.position = Vector3(0.12, 0.46, 1.54)
	for node: MeshInstance3D in [hull, _rotor, _tail]:
		node.material_override = MaterialFactory.lit()
		_body.add_child(node)
	add_child(_body)
	for i in RUNGS:
		var rung := MeshInstance3D.new()
		rung.mesh = CopterFactory.rung()
		rung.material_override = MaterialFactory.lit()
		add_child(rung)
		_ladder.append(rung)
	_shadow.mesh = MeshFactory.disc(0.75)
	_shadow.material_override = MaterialFactory.unshaded(Color("23302f"))
	add_child(_shadow)
	_ring.mesh = CopterFactory.ring()
	_ring.material_override = _far
	add_child(_ring)
	for i in PLUMBS:
		var dot := MeshInstance3D.new()
		dot.mesh = MeshFactory.cube(0.09)
		dot.material_override = _far
		add_child(dot)
		_plumb.append(dot)


# everything is measured from the copter's place along the way, which is z = 0
func show_flight(lift: Airlift, delta: float, is_useful: bool) -> void:
	_smoothed = _smoothed.lerp(lift.velocity, 1.0 - exp(-delta * 6.0))
	_body.position = Vector3(lift.x, lift.y, 0)
	_turn = lerpf(_turn, -_smoothed.x * 0.07, 1.0 - exp(-delta * 4.0))
	var heading := ASKEW + _turn + (_spin * 0.12 if lift.is_falling else 0.0)
	_body.basis = Basis.from_euler(Vector3(-_smoothed.y * 0.05, 0, -_smoothed.x * 0.055)) * Basis(Vector3.UP, heading)
	_spin = fposmod(_spin + delta * (5.0 if lift.is_falling else 15.0 + lift.notch), TAU * 100.0)
	_rotor.rotation.y = _spin
	_tail.rotation.x = _spin * 1.7
	var under := lift.town.top_at(lift.x, lift.s)
	_shadow.position = Vector3(lift.x, under + 0.05, 0)
	var end := lift.hook()
	var ground := lift.town.top_at(end.x, end.z, 0.2)
	_hang(lift, end, ground)
	var is_low := lift.reaches(ground)
	_ring.visible = not lift.is_falling
	_ring.position = Vector3(end.x, ground + 0.06, lift.s - end.z)
	var paint := _good if is_low and is_useful else _far
	_ring.material_override = paint
	for i in PLUMBS:
		var y := end.y - 0.45 - i * 0.6
		_plumb[i].visible = y > ground + 0.2 and _ring.visible
		_plumb[i].position = Vector3(end.x, y, lift.s - end.z)
		_plumb[i].material_override = paint


# hangs in a slight bend, and lies down on whatever is below
func _hang(lift: Airlift, end: Vector3, ground: float) -> void:
	var from := Vector3(lift.x, lift.y - Airlift.BELLY + 0.15, 0)
	var to := Vector3(end.x, end.y, lift.s - end.z)
	var last := from
	for i in RUNGS:
		var share := (i + 1.0) / RUNGS
		var next := from.lerp(to, share)
		next.x = lerpf(from.x, to.x, share * share)
		next.z = lerpf(from.z, to.z, share * share)
		if next.y < ground + 0.08:
			next.y = ground + 0.08
			next.x += 0.12 * (i % 2)
			next.z += 0.16
		var span := next - last
		var rung := _ladder[i]
		rung.position = last
		var down := span.normalized()
		var side := Vector3.RIGHT
		var back := side.cross(-down).normalized()
		rung.basis = Basis(side, -down, back) * Basis.from_scale(Vector3(1, maxf(span.length() / CopterFactory.STEP, 0.05), 1))
		last = next
