class_name AnglerRig
extends Node3D

# boat, angler, rod, line and float. how hard the fish pulls is read from the bend of the rod

const HANDS := Vector3(0.16, 1.46, -0.62)
const HIPS := Vector3(0, 1.12, 0)
const ROD_LENGTH := 4.6
const PIECES := 9
const LINE_PIECES := 10
const HOLD := deg_to_rad(66.0)
const WIND_UP := deg_to_rad(128.0)
const WHIP := deg_to_rad(26.0)
const STRIKE := deg_to_rad(92.0)
# in a fight the rod is held to the side, so that it does not hide the fish
const ASIDE := 0.3
const LINE_COLORS := [Color("efe6ce"), Color("efb53a"), Color("ff5a32")]

# world position of the end of the rod
var tip := Vector3(0, 5, -3)

var _bend := 0.0
var _lift := HOLD
var _yaw := 0.0
var _bob := 0.0
var _reel_turn := 0.0
var _boat := Node3D.new()
var _body := Node3D.new()
var _reel: MeshInstance3D
var _rod := MultiMeshInstance3D.new()
var _line := MultiMeshInstance3D.new()
var _float: MeshInstance3D
var _ring: MeshInstance3D


func build() -> void:
	add_child(_boat)
	_add(_boat, FishFactory.boat())
	for side: float in [-1.0, 1.0]:
		_add(_boat, FishFactory.leg()).position = HIPS + Vector3(side * 0.18, 0, 0)
	_body.position = HIPS
	_boat.add_child(_body)
	_add(_body, FishFactory.angler())
	_reel = _add(_body, FishFactory.reel())
	_reel.position = HANDS - HIPS + Vector3(0.12, 0.1, -0.1)
	_float = _add(self, FishFactory.bobber())
	_ring = _add(self, FishFactory.ring())
	_ring.material_override = MaterialFactory.unshaded(Color("efe6ce"))
	_make_many(_rod, FishFactory.rod_piece(), PIECES, MaterialFactory.lit())
	_make_many(_line, MeshFactory.cube(1.0), LINE_PIECES, MaterialFactory.unshaded(LINE_COLORS[0]))


func step(delta: float, game: TinAngler) -> void:
	_bob = fposmod(_bob + delta * 1.3, TAU)
	_boat.position.y = sin(_bob) * 0.06
	_boat.rotation = Vector3(cos(_bob * 2.0) * 0.012 - game.waters.speed * 0.003, 0, sin(_bob) * 0.02)
	var fight := game.tussle
	var way := game.facing()
	if game.phase == TinAngler.Phase.FIGHTING:
		way += ASIDE if way < 0.0 else -ASIDE
	_yaw = lerp_angle(_yaw, -way, 1.0 - exp(-delta * 9.0))
	_body.rotation.y = _yaw
	_reel_turn = fposmod(_reel_turn - game.crank * delta * TAU, TAU)
	_reel.rotation.x = _reel_turn
	var lift := HOLD
	var bend := 0.04
	match game.phase:
		TinAngler.Phase.AIMING:
			lift = lerpf(HOLD, WIND_UP, minf(game.power * 1.6, 1.0)) if game.is_charging() else HOLD
		TinAngler.Phase.CASTING:
			lift = WHIP
		TinAngler.Phase.WAITING:
			bend = 0.05 + game.nibble * 0.22
		TinAngler.Phase.BITING:
			bend = 0.42
			lift = deg_to_rad(52.0)
		TinAngler.Phase.FIGHTING:
			bend = clampf(fight.tension, 0.0, 1.15) * 0.95
			lift = STRIKE if game.yank_left > 0.0 else deg_to_rad(74.0)
	_lift = lerpf(_lift, lift, 1.0 - exp(-delta * 13.0))
	_bend = lerpf(_bend, bend, 1.0 - exp(-delta * 16.0))
	var end := game.line_end()
	_draw_rod(end)
	var is_out := game.phase != TinAngler.Phase.AIMING and game.phase != TinAngler.Phase.SAILING
	if not is_out:
		end = tip + Vector3(0, -0.75, 0)
	_draw_line(end, game)
	_float.visible = game.phase < TinAngler.Phase.FIGHTING or game.phase == TinAngler.Phase.SAILING
	_float.position = end if game.phase != TinAngler.Phase.BITING else end + Vector3.DOWN * 0.45
	if game.phase == TinAngler.Phase.WAITING:
		_float.position.y += 0.08 - game.nibble * 0.34 + sin(_bob * 2.0) * 0.03
	_ring.visible = game.phase == TinAngler.Phase.AIMING
	if _ring.visible:
		var at := game.aim_spot()
		_ring.position = Vector3(at.x, 0.06, at.y)
		_ring.rotation.y = _bob * 0.6


# each piece leans a little further towards the fish than the one before
func _draw_rod(end: Vector3) -> void:
	var hands := _body.global_transform * (HANDS - HIPS)
	var turned := Basis(Vector3.UP, _yaw)
	var start := turned * Vector3(0.12, sin(_lift), -cos(_lift)).normalized()
	var at := hands - start * 0.5
	var piece := ROD_LENGTH / PIECES
	for i in PIECES:
		var share := float(i) / (PIECES - 1)
		var way := start.slerp((end - at).normalized(), clampf(_bend * pow(share, 1.2) * 1.15, 0.0, 0.96))
		var thick := lerpf(0.15, 0.05, share)
		var look := Basis.looking_at(way, turned * Vector3.BACK if absf(way.y) > 0.9 else Vector3.UP)
		_rod.multimesh.set_instance_transform(i, Transform3D(look * Basis.from_scale(Vector3(thick, thick, piece)), at))
		at += way * piece
	tip = at


func _draw_line(end: Vector3, game: TinAngler) -> void:
	var pull := 0.75
	if game.phase == TinAngler.Phase.FIGHTING:
		pull = game.tussle.tension
	elif game.phase == TinAngler.Phase.WAITING:
		pull = 0.1 + game.nibble * 0.5
	var sag := clampf(0.55 - pull, 0.0, 0.5) * tip.distance_to(end) * 0.42
	var color: Color = LINE_COLORS[0 if pull < 0.8 or game.phase != TinAngler.Phase.FIGHTING else (1 if pull < 0.95 else 2)]
	_line.material_override = MaterialFactory.unshaded(color)
	var from := tip
	for i in LINE_PIECES:
		var share := (i + 1.0) / LINE_PIECES
		var to := tip.lerp(end, share) + Vector3.DOWN * sag * 4.0 * share * (1.0 - share)
		to.y = maxf(to.y, minf(end.y, 0.05))
		var way := to - from
		var long := maxf(way.length(), 0.001)
		# straight up and down has no sideways to look along
		var look := Basis.looking_at(way / long, Vector3.BACK if absf(way.y) > long * 0.98 else Vector3.UP)
		_line.multimesh.set_instance_transform(i, Transform3D(look * Basis.from_scale(Vector3(0.045, 0.045, long)), (from + to) * 0.5))
		from = to


func _add(parent: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	parent.add_child(node)
	return node


func _make_many(node: MultiMeshInstance3D, mesh: ArrayMesh, count: int, material: Material) -> void:
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = count
	node.material_override = material
	add_child(node)
