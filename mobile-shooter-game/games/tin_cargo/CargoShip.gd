class_name CargoShip
extends Node3D

# draws the ship, what stands on her and what hangs over her. she leans around the middle of the deck

# what has to be on the picture while she lies level
const VIEW := Rect2(-7.3, -3.3, 14.6, 15.8)
const TILT := deg_to_rad(6.0)
const BEAM_Y := 10.7
const ROPE_Y := BEAM_Y - 0.35
# down to the lower edge of the crate
const ROPE := 2.1
const HOOK_DROP := ROPE - CargoDeck.HEIGHT
const RIGS := 64
const CLIPS := 64
const DASHES := 26
const DASH_GAP := 0.36
const FLASH_TIME := 0.12
const LIFT_TIME := 0.7

var _spare: Array[MeshInstance3D] = []
var _rigs: Dictionary = {}
var _flashing: Dictionary = {}
# crates on their way ashore: node and time left
var _lifted: Array[Dictionary] = []
var _hull := MeshInstance3D.new()
var _trolley := MeshInstance3D.new()
var _boom := Node3D.new()
var _rope := MeshInstance3D.new()
var _hook := MeshInstance3D.new()
var _load := MeshInstance3D.new()
var _clips := MultiMeshInstance3D.new()
var _dashes := MultiMeshInstance3D.new()
var _bob := 0.0


func build() -> void:
	for stamp in CargoPlaces.ALL.size():
		for width: float in CrateFactory.WIDTHS:
			CrateFactory.crate(stamp, width, false)
			CrateFactory.crate(stamp, width, true)
	for node: MeshInstance3D in [_hull, _trolley, _rope, _hook, _load]:
		node.material_override = MaterialFactory.lit()
	_hull.mesh = CrateFactory.freighter()
	_trolley.mesh = CrateFactory.trolley()
	_trolley.position.y = BEAM_Y
	_rope.mesh = MeshFactory.cube(1.0)
	_rope.material_override = MaterialFactory.unshaded(Color("20252e"))
	_rope.scale = Vector3(0.08, HOOK_DROP, 0.08)
	_rope.position.y = -HOOK_DROP * 0.5
	_hook.mesh = CrateFactory.hook()
	_hook.position.y = -HOOK_DROP
	_load.position.y = -ROPE
	_boom.position.y = ROPE_Y
	for node: Node3D in [_rope, _hook, _load]:
		_boom.add_child(node)
	for node: Node3D in [_hull, _trolley, _boom]:
		add_child(node)
	_make_many(_clips, CrateFactory.clip(), CLIPS, MaterialFactory.lit())
	_make_many(_dashes, MeshFactory.cube(1.0), DASHES, MaterialFactory.unshaded(Color("efe6ce")))
	for i in RIGS:
		_spare.append(_make_rig())


func reset() -> void:
	for crate: CargoDeck.Crate in _rigs.keys():
		_put_away(_rigs[crate])
	for lifted in _lifted:
		_put_away(lifted.node)
	_rigs.clear()
	_flashing.clear()
	_lifted.clear()


# from deck measures to the world
func place(at: Vector2) -> Vector3:
	return transform * Vector3(at.x, at.y, 0)


# null hangs the weight on the hook
func hang(crate: CargoDeck.Crate) -> void:
	_load.mesh = _mesh_of(crate) if crate else CrateFactory.weight()


func flash(crates: Array[CargoDeck.Crate]) -> void:
	for crate in crates:
		_flashing[crate] = FLASH_TIME


func lift(crates: Array[CargoDeck.Crate]) -> void:
	for crate in crates:
		if _rigs.has(crate):
			_lifted.append({"node": _rigs[crate], "left": LIFT_TIME + randf() * 0.12})
			_rigs.erase(crate)


func step(delta: float, game: TinCargo) -> void:
	_bob = fposmod(_bob + delta * 0.9, TAU)
	position.y = sin(_bob) * 0.09
	rotation.z = -game.tilt
	_trolley.position.x = game.trolley
	_boom.position.x = game.trolley
	_boom.rotation.z = game.tilt + game.swing
	_load.visible = game.crate != null or game.phase == TinCargo.Phase.SAILING or game.phase == TinCargo.Phase.UNLOADING
	_show_crates(delta, game.deck)
	_show_clips(game.deck)
	_show_plumb_line(game)
	_carry_off(delta)


func _show_crates(delta: float, deck: CargoDeck) -> void:
	for crate: CargoDeck.Crate in _rigs.keys():
		if not crate in deck.crates:
			_put_away(_rigs[crate])
			_rigs.erase(crate)
			_flashing.erase(crate)
	for crate in deck.crates:
		if not _rigs.has(crate):
			var fresh: MeshInstance3D = _spare.pop_back() if not _spare.is_empty() else _make_rig()
			fresh.mesh = _mesh_of(crate)
			fresh.visible = true
			_rigs[crate] = fresh
		var rig: MeshInstance3D = _rigs[crate]
		rig.position = Vector3(crate.x, crate.y, 0)
		rig.rotation.z = crate.lean
		var left: float = _flashing.get(crate, 0.0) - delta
		rig.material_override = MaterialFactory.unshaded(Color("fff6d8")) if left > 0.0 else MaterialFactory.lit()
		if left > 0.0:
			_flashing[crate] = left
		else:
			_flashing.erase(crate)


func _show_clips(deck: CargoDeck) -> void:
	var count := 0
	for i in deck.crates.size():
		var a := deck.crates[i]
		if a.motion != CargoDeck.Motion.RESTING:
			continue
		for k in range(i + 1, deck.crates.size()):
			var b := deck.crates[k]
			if a.stamp != b.stamp or b.motion != CargoDeck.Motion.RESTING or count == CLIPS or not CargoDeck.touches(a, b):
				continue
			var is_level := absf(a.y - b.y) < 0.1
			var at := Vector3((maxf(a.left(), b.left()) + minf(a.right(), b.right())) * 0.5, maxf(a.y, b.y) + (0.5 if is_level else 0.0), CrateFactory.FRONT + 0.08)
			var turned := Basis.IDENTITY if is_level else Basis(Vector3.BACK, PI * 0.5)
			_clips.multimesh.set_instance_transform(count, Transform3D(turned, at))
			count += 1
	_clips.multimesh.visible_instance_count = count


# a dashed line to where the crate would come down
func _show_plumb_line(game: TinCargo) -> void:
	_dashes.multimesh.visible_instance_count = 0
	if game.crate == null:
		return
	var from := game.hook_at()
	var to := game.landing()
	var way := (to - from).normalized()
	var count := mini(int(from.distance_to(to) / DASH_GAP), DASHES)
	for i in count:
		var at := from + way * (i + 0.6) * DASH_GAP
		var turned := Basis(Vector3.BACK, game.tilt) * Basis.from_scale(Vector3(0.06, DASH_GAP * 0.5, 0.06))
		_dashes.multimesh.set_instance_transform(i, Transform3D(turned, Vector3(at.x, at.y, 0.3)))
	_dashes.multimesh.visible_instance_count = count


# forward past the others, then up and away
func _carry_off(delta: float) -> void:
	for i in range(_lifted.size() - 1, -1, -1):
		var lifted := _lifted[i]
		lifted.left -= delta
		var node: MeshInstance3D = lifted.node
		if lifted.left <= 0.0:
			_put_away(node)
			_lifted.remove_at(i)
			continue
		node.material_override = MaterialFactory.lit()
		var gone: float = clampf(1.0 - lifted.left / LIFT_TIME, 0.0, 1.0)
		node.position.z = minf(gone * 6.0, 1.5)
		node.position.y += gone * gone * 110.0 * delta


func _mesh_of(crate: CargoDeck.Crate) -> ArrayMesh:
	return CrateFactory.crate(crate.stamp, crate.width, crate.is_heavy)


func _make_rig() -> MeshInstance3D:
	var rig := MeshInstance3D.new()
	rig.material_override = MaterialFactory.lit()
	rig.visible = false
	add_child(rig)
	return rig


func _put_away(rig: MeshInstance3D) -> void:
	rig.visible = false
	rig.position = Vector3.ZERO
	_spare.append(rig)


func _make_many(node: MultiMeshInstance3D, mesh: ArrayMesh, count: int, material: Material) -> void:
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = count
	node.multimesh.visible_instance_count = 0
	node.material_override = material
	add_child(node)
