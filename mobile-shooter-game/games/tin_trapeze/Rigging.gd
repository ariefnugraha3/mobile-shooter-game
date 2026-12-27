class_name Rigging
extends Node3D

# masts, bars, hoops, the net and whoever watches. slides past with the street

const PLANE := -4.5
const SETS := 6
const NET_WIDE := 4.0
const NETS := 6
const DOTS := 13
const FANS := 11
const FAN_GAP := 1.15
const GREEN := Color("7dff7a")
const AMBER := Color("ffd27a")

var _sets: Array[Set] = []
var _nets: Array[MeshInstance3D] = []
var _fans: Array[MeshInstance3D] = []
var _dots: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _time := 0.0


class Set extends Node3D:
	var rig: TrapezeAct.Rig
	var mast := MeshInstance3D.new()
	var swing := MeshInstance3D.new()
	var rail := MeshInstance3D.new()
	var bunting := MeshInstance3D.new()
	var hoop := MeshInstance3D.new()
	var rope := MeshInstance3D.new()


func build() -> void:
	position.z = PLANE
	for i in SETS:
		var one := Set.new()
		for part: MeshInstance3D in [one.mast, one.swing, one.rail, one.bunting, one.hoop, one.rope]:
			part.material_override = MaterialFactory.lit()
			one.add_child(part)
		one.rail.mesh = TrapezeFactory.rail()
		one.hoop.mesh = TrapezeFactory.hoop()
		one.hoop.rotation.y = 0.95
		one.rope.mesh = TrapezeFactory.hoop_rope()
		one.bunting.mesh = TrapezeFactory.bunting(6.0)
		one.visible = false
		add_child(one)
		_sets.append(one)
	for i in NETS:
		_nets.append(_add(TrapezeFactory.net(NET_WIDE), MaterialFactory.lit()))
	for i in FANS:
		var fan := _add(BoxerFactory.fan(i % 4), MaterialFactory.lit())
		fan.rotation.y = PI
		fan.scale = Vector3.ONE * 1.1
		_fans.append(fan)
	for i in DOTS:
		_dots.append(_add(MeshFactory.cube(0.13), MaterialFactory.unshaded(AMBER)))
	_ring = _add(TrapezeFactory.ring(), MaterialFactory.unshaded(AMBER))


func show_act(act: TrapezeAct, from: float, delta: float) -> void:
	_time += delta
	for one in _sets:
		if one.rig != null and (not one.rig in act.rigs or one.rig.number < act.rig().number - 1):
			one.rig = null
			one.visible = false
	for i in range(maxi(act.on - 1, 0), mini(act.on + 4, act.rigs.size())):
		_show_rig(act.rigs[i], act.rigs[i - 1] if i > 0 else null, act.time, from)
	for i in NETS:
		_nets[i].position = Vector3((floorf(from / NET_WIDE) + i - 3.0) * NET_WIDE - from, TrapezeAct.NET, 0)
	for i in FANS:
		var spot := (floorf(from / FAN_GAP) + i - FANS / 2) as int
		var fan := _fans[i]
		var hop := maxf(sin(_time * (5.0 + act.cheer * 6.0) + spot * 2.4), 0.0) * 0.34 * act.cheer * act.cheer
		fan.position = Vector3(spot * FAN_GAP - from, Street.GROUND_Y - 0.25 + hop, 2.3 + (spot % 2) * 0.35)
	_show_way(act, from)


func _show_rig(rig: TrapezeAct.Rig, last: TrapezeAct.Rig, time: float, from: float) -> void:
	var one: Set = null
	for other in _sets:
		if other.rig == rig:
			one = other
			break
		if other.rig == null and one == null:
			one = other
	if one == null:
		return
	if one.rig != rig:
		one.rig = rig
		one.visible = true
		one.mast.mesh = TrapezeFactory.mast(TrapezeAct.PIVOT_Y - Street.GROUND_Y, rig.number % 3)
		one.swing.mesh = TrapezeFactory.partner(rig.length) if rig.kind == TrapezeAct.Kind.PARTNER else TrapezeFactory.swing(rig.length)
		one.rail.visible = rig.kind == TrapezeAct.Kind.TROLLEY
		one.hoop.visible = not is_nan(rig.hoop)
		one.rope.visible = one.hoop.visible
		one.bunting.visible = last != null
	var pivot := rig.pivot(time)
	one.mast.position = Vector3(rig.x - from, Street.GROUND_Y, 0)
	one.rail.position = Vector3(rig.x - from, TrapezeAct.PIVOT_Y, 0)
	one.swing.position = Vector3(pivot.x - from, pivot.y, 0)
	one.swing.rotation.z = rig.angle
	if last != null:
		one.bunting.position = Vector3(last.x - from, TrapezeAct.PIVOT_Y + 0.35, -1.4)
		one.bunting.scale.x = (rig.x - last.x) / 6.0
	if one.hoop.visible:
		one.hoop.position = Vector3(rig.hoop_x - from, rig.hoop, 0)
		one.hoop.scale = Vector3.ONE * (1.0 if not rig.is_hoop_done else 1.0 + 0.12 * absf(sin(_time * 9.0)))
		one.rope.position = Vector3(rig.hoop_x - from, rig.hoop + 1.0, 0)
		one.rope.scale.y = TrapezeAct.PIVOT_Y + 3.0 - rig.hoop


# where letting go now would lead to, and the bar to reach for
func _show_way(act: TrapezeAct, from: float) -> void:
	var target := act.next_rig()
	var is_ready := act.mode == TrapezeAct.Mode.HANG and act.rig().speed > 0.15 and act.rig().angle > -0.35
	var is_good := false
	var until := 1.4
	if is_ready:
		var meeting := act.meeting()
		is_good = meeting.y < act.reach * 0.65
		until = meeting.x if is_good else 1.4
	for i in DOTS:
		var after := 0.08 + i * 0.1
		_dots[i].visible = is_ready and after < until
		if _dots[i].visible:
			var spot := act.path(after)
			_dots[i].position = Vector3(spot.x - from, spot.y, 0.2)
			_dots[i].material_override = MaterialFactory.unshaded(GREEN if is_good else AMBER)
	var bar := target.bar(act.time)
	var off := act.at.distance_to(bar)
	_ring.visible = act.mode == TrapezeAct.Mode.FLY and off < 2.4 and act.at.x < bar.x + 1.0
	_ring.position = Vector3(bar.x - from, bar.y, 0.7)
	_ring.scale = Vector3.ONE * clampf(off * 0.8, 0.5, 1.5)
	_ring.material_override = MaterialFactory.unshaded(GREEN if off < act.reach + 0.25 else AMBER)


func _add(mesh: ArrayMesh, surface: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = surface
	add_child(node)
	return node
