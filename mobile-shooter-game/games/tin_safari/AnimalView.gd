class_name AnimalView
extends Node3D

# draws one wind-up animal and what it is up to. its key tells: it runs backwards right before
# something happens

const PUFFS := 3

var kind := -1

var _rig := Node3D.new()
var _body := MeshInstance3D.new()
var _head := MeshInstance3D.new()
var _key := MeshInstance3D.new()
var _legs: Array[MeshInstance3D] = []
var _puffs: Array[MeshInstance3D] = []
var _turn := 0.0


func _init() -> void:
	add_child(_rig)
	for node: MeshInstance3D in [_body, _head, _key]:
		node.material_override = MaterialFactory.lit()
		_rig.add_child(node)
	for i in 4:
		var leg := MeshInstance3D.new()
		leg.material_override = MaterialFactory.lit()
		_rig.add_child(leg)
		_legs.append(leg)
	for i in PUFFS:
		var puff := MeshInstance3D.new()
		puff.material_override = MaterialFactory.unshaded_vertex()
		puff.visible = false
		add_child(puff)
		_puffs.append(puff)
	_key.mesh = SafariFactory.key()


func take(what: Safari.Kind) -> void:
	if kind == what:
		return
	kind = what
	_body.mesh = SafariFactory.body(what)
	_head.mesh = SafariFactory.head(what)
	_head.position = SafariFactory.NECK[what]
	_key.position = SafariFactory.KEYS[what]
	_key.scale = Vector3.ONE * (0.7 if Safari.SIZES[what].y < 1.6 else 1.0)
	var hip: Vector3 = SafariFactory.HIPS[what]
	var is_upright: bool = what in SafariFactory.BIPEDS
	# upright ones carry the key on their back
	_key.rotation = Vector3(0, 0, PI * 0.5 if is_upright else 0.0)
	for i in 4:
		_legs[i].mesh = SafariFactory.leg(what)
		_legs[i].visible = i < 2 or not is_upright
		_legs[i].position = Vector3(hip.x * (1.0 if i < 2 else -1.0) - (0.0 if is_upright else 0.06), hip.y, hip.z * (1.0 if i % 2 == 0 else -1.0))


func show_animal(animal: Safari.Animal, delta: float) -> void:
	take(animal.kind)
	pose(animal.mood, animal.act, animal.clock, animal.side, Safari.lift(animal), delta)


# side is where it looks, 1 is to the right
func pose(mood: Safari.Mood, act: Safari.Act, clock: float, side: float, lift: float, delta: float) -> void:
	var is_upright: bool = kind in SafariFactory.BIPEDS
	var doing := act if mood == Safari.Mood.ACT else Safari.Act.ANY
	var swing := sin(clock * 9.0) * 0.45 if mood == Safari.Mood.STROLL else 0.0
	var facing := (-0.5 if is_upright else -0.35) if side > 0.0 else PI + (0.5 if is_upright else 0.35)
	var squash := 1.0
	var tilt := 0.0
	var nod := sin(clock * 2.0) * 0.06
	match doing:
		Safari.Act.HOP:
			squash = 1.0 - 0.18 * maxf(0.3 - lift, 0.0) / 0.3
			swing = 0.5
		Safari.Act.SPIN:
			facing += clock * 8.0
		Safari.Act.SING:
			nod = 0.35 + sin(clock * 11.0) * 0.16
		Safari.Act.NAP:
			nod = -0.4 + sin(clock * 3.0) * 0.05
			squash = 0.94 + sin(clock * 3.0) * 0.04
	if mood == Safari.Mood.WIND:
		tilt = sin(clock * 48.0) * 0.035
	if mood == Safari.Mood.STROLL:
		tilt = sin(clock * 9.0) * (0.09 if is_upright else 0.03)
	var hip: float = SafariFactory.HIPS[kind].y
	var is_down := doing == Safari.Act.NAP
	_rig.position.y = lift - (hip * 0.72 if is_down and not is_upright else 0.0)
	_rig.rotation = Vector3(tilt, facing, 0.0)
	_rig.scale = Vector3(2.0 - squash, squash, 2.0 - squash)
	_head.rotation = Vector3(0, 0, nod)
	for i in 4:
		_legs[i].rotation.z = (1.35 if i < 2 else -1.35) if is_down and not is_upright else swing * (1.0 if i in [0, 3] else -1.0)
	var pace := 2.0
	if mood == Safari.Mood.WIND:
		pace = -26.0
	elif mood == Safari.Mood.ACT:
		pace = 9.0
	_turn += pace * delta
	if is_upright:
		_key.basis = Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, _turn) * Basis.from_scale(Vector3.ONE * 0.7)
	else:
		_key.rotation.y = _turn
	_key.material_override = MaterialFactory.unshaded(Color("fff0b0")) if mood == Safari.Mood.WIND and fmod(clock, 0.2) < 0.1 else MaterialFactory.lit()
	_float(doing, clock)


# notes from whoever sings, letters from whoever sleeps
func _float(doing: Safari.Act, clock: float) -> void:
	var tall: float = Safari.SIZES[kind].y
	for i in PUFFS:
		var puff := _puffs[i]
		puff.visible = doing in [Safari.Act.SING, Safari.Act.NAP]
		if not puff.visible:
			continue
		var t := fposmod(clock * 0.8 + float(i) / PUFFS, 1.0)
		puff.mesh = SafariFactory.note() if doing == Safari.Act.SING else SafariFactory.zed()
		puff.position = Vector3(0.35 + sin(t * 7.0 + i) * 0.22, tall * (0.95 if doing == Safari.Act.SING else 0.6) + t * 1.0, 0.4)
		puff.scale = Vector3.ONE * (0.4 + t * 0.7) * clampf(tall * 0.5, 0.7, 1.2)
