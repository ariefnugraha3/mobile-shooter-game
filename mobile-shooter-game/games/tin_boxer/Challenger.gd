class_name Challenger
extends Node3D

# draws whoever we fight. a glove drawn back means a blow from that side, two mean one down the
# middle, and the lamps on the belt count what is still to come

const SIZE := 1.12
const HIP := 0.92
const MOST_LAMPS := 7
const PADS := [Vector3(-1.12, 1.28, 0.1), Vector3(1.12, 1.28, 0.1), Vector3(-0.5, -0.42, 0.5), Vector3(0.5, -0.42, 0.5)]
const CALM := Color("f4f0dc")
const ANGRY := Color("ff5a34")
const DIZZY := Color("9fd4ff")
const FLASH := Color("fff0a0")
const REST_AT := Vector3(0.78, 1.72, 1.35)
const LANDS_AT := Vector3(0.74, 1.75, 4.1)

var _legs := MeshInstance3D.new()
var _body := MeshInstance3D.new()
var _eyes := MeshInstance3D.new()
var _key := MeshInstance3D.new()
var _gloves: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _pads: Array[MeshInstance3D] = []
var _lamps: Array[MeshInstance3D] = []
var _stars: Array[MeshInstance3D] = []
var _hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _sizes: Array[float] = [1.0, 1.0]
var _time := 0.0
var _turn := 0.0
var _lean := Vector3.ZERO
var _reel := 0.0
var _reel_side := 0.0
var _vfx: Vfx


func build(vfx: Vfx) -> void:
	_vfx = vfx
	scale = Vector3.ONE * SIZE
	for node: MeshInstance3D in [_legs, _body]:
		node.material_override = MaterialFactory.lit()
		add_child(node)
	_eyes.material_override = MaterialFactory.unshaded(CALM)
	_body.add_child(_eyes)
	_key.mesh = DinerFactory.key()
	_key.material_override = MaterialFactory.lit()
	_body.add_child(_key)
	for i in 2:
		var arm := MeshInstance3D.new()
		arm.mesh = BoxerFactory.shears()
		arm.material_override = MaterialFactory.lit()
		add_child(arm)
		_arms.append(arm)
		var glove := MeshInstance3D.new()
		glove.mesh = BoxerFactory.glove(false)
		add_child(glove)
		_gloves.append(glove)
	for at: Vector3 in PADS:
		var pad := MeshInstance3D.new()
		pad.material_override = MaterialFactory.lit()
		pad.position = at
		_body.add_child(pad)
		_pads.append(pad)
	for i in MOST_LAMPS:
		var lamp := MeshInstance3D.new()
		lamp.mesh = MeshFactory.cube(0.17)
		_body.add_child(lamp)
		_lamps.append(lamp)
	for i in 4:
		var star := MeshInstance3D.new()
		star.mesh = MeshFactory.cube(0.16)
		star.material_override = MaterialFactory.unshaded(BoxerFactory.LAMP_ON)
		add_child(star)
		_stars.append(star)


func enter(bout: Bout) -> void:
	var look: Foes.Look = bout.foe.look
	_body.mesh = BoxerFactory.body(look)
	_legs.mesh = BoxerFactory.legs(look)
	_eyes.position = BoxerFactory.EYES[look]
	for pad in _pads:
		pad.mesh = BoxerFactory.pad(look)
		pad.visible = true
	_hands = [Vector3(-1, 1, 1) * REST_AT, REST_AT]
	_reel = 0.0


func hit(side: int) -> void:
	_reel = 1.0
	_reel_side = side


# where a punch at this side lands, in the world
func cheek(side: int) -> Vector3:
	return Vector3(side * 0.72, 2.45, 1.05)


func show_bout(bout: Bout, delta: float) -> void:
	_time += delta
	_reel = maxf(_reel - delta * 5.0, 0.0)
	var share := bout.share()
	var lean := Vector3.ZERO
	var at := Vector3.ZERO
	var hands: Array[Vector3] = [Vector3(-1, 1, 1) * REST_AT, REST_AT]
	var speed := 11.0
	var bob := sin(_time * 5.0) * 0.05
	match bout.mood:
		Bout.Mood.COMING:
			# hops over the ropes
			at = Vector3((1.0 - share) * 5.5, absf(sin(share * PI * 2.0)) * 0.9, -0.6 * (1.0 - share))
			lean.z = -0.2 * sin(share * PI * 2.0)
		Bout.Mood.RESTING:
			at = Vector3(sin(_time * 2.4) * 0.12, 0, 0)
		Bout.Mood.AIMING:
			var back := smoothstep(0.0, 0.35, share)
			if bout.side == 0:
				hands = [Vector3(-0.42, 3.75, 0.35), Vector3(0.42, 3.75, 0.35)]
				lean = Vector3(-0.2 * back, 0, 0)
			else:
				var i := 0 if bout.side < 0 else 1
				hands[i] = Vector3(bout.side * 2.05, 2.75, 0.1)
				hands[1 - i] = Vector3(-bout.side * 0.5, 1.7, 1.3)
				lean = Vector3(0, bout.side * -0.5 * back, bout.side * -0.12 * back)
			# trembles right before it lets go
			at.x = sin(_time * 70.0) * 0.035 * smoothstep(0.55, 1.0, share)
			speed = 16.0
		Bout.Mood.STRIKING:
			var target := LANDS_AT * Vector3(bout.side, 1, 1)
			speed = 34.0
			if bout.side == 0:
				hands = [target + Vector3(-0.3, 0, 0), target + Vector3(0.3, 0, 0)]
			else:
				hands[0 if bout.side < 0 else 1] = target
			lean = Vector3(0.24, bout.side * 0.4, 0)
		Bout.Mood.OPEN:
			var i := 0 if bout.cover < 0 else 1
			hands[i] = Vector3(bout.cover * 0.62, 2.5, 1.3)
			hands[1 - i] = Vector3(-bout.cover * 1.55, 0.7, 0.8)
			lean = Vector3(0.16, 0, sin(_time * 3.2) * 0.1 - bout.cover * 0.06)
			at.y = -0.1
			speed = 15.0
			bob = 0.0
		Bout.Mood.FLOORED:
			var fall := minf(share * 2.4, 1.0)
			lean = Vector3(-1.45 * fall * fall, 0, 0.12)
			at = Vector3(0, sin(fall * PI) * 0.5 - 0.5 * fall, -0.9 * fall)
			hands = [Vector3(-1.7, 0.4 + (1.0 - fall) * 2.0, -0.2), Vector3(1.7, 0.4 + (1.0 - fall) * 2.0, -0.2)]
	lean += Vector3(-0.3, _reel_side * -0.5, _reel_side * 0.22) * _reel
	at.z -= _reel * 0.2
	var easing := 1.0 - exp(-delta * 14.0)
	_lean = _lean.lerp(lean, easing) if bout.mood != Bout.Mood.FLOORED else lean
	position = at
	_body.position = Vector3(0, HIP + bob, 0)
	_body.rotation = _lean
	_legs.rotation.x = _lean.x if bout.mood == Bout.Mood.FLOORED else 0.0
	for i in 2:
		_hands[i] = _hands[i].lerp(hands[i], 1.0 - exp(-delta * speed))
		_reach(i, bout)
	_show_face(bout)
	_show_pads(bout)
	var turning := 14.0 if bout.mood == Bout.Mood.RESTING else (1.5 if bout.mood != Bout.Mood.OPEN else 0.0)
	_turn += delta * turning
	_key.position = Vector3(0, 1.0, -0.75)
	_key.rotation = Vector3(0, PI * 0.5, _turn)


func _reach(i: int, bout: Bout) -> void:
	var side := -1.0 if i == 0 else 1.0
	var shoulder := _body.transform * (BoxerFactory.SHOULDER * Vector3(side, 1, 1))
	var to := _hands[i]
	var span := to - shoulder
	_arms[i].transform = Transform3D(Basis.looking_at(-span.normalized(), Vector3.UP if absf(span.normalized().y) < 0.95 else Vector3.BACK) \
			* Basis.from_scale(Vector3(0.42, 0.7, span.length())), shoulder)
	var is_aiming := bout.mood in [Bout.Mood.AIMING, Bout.Mood.STRIKING] and (bout.side == 0 or signf(bout.side) == side)
	_gloves[i].material_override = MaterialFactory.unshaded(FLASH) if is_aiming and fmod(_time, 0.16) < 0.07 else MaterialFactory.lit()
	_sizes[i] = lerpf(_sizes[i], 1.45 if is_aiming else 1.0, 0.3)
	_gloves[i].transform = Transform3D(Basis.from_scale(Vector3(-side, 1, 1) * _sizes[i]), to)


func _show_face(bout: Bout) -> void:
	var is_out := bout.mood in [Bout.Mood.OPEN, Bout.Mood.FLOORED]
	_eyes.mesh = BoxerFactory.crossed_eyes() if is_out else BoxerFactory.eyes()
	_eyes.material_override = MaterialFactory.unshaded(DIZZY if is_out else (ANGRY if bout.mood in [Bout.Mood.AIMING, Bout.Mood.STRIKING] else CALM))
	# wound up one after the other while it rests
	var lit := bout.to_come()
	if bout.mood == Bout.Mood.RESTING:
		lit = ceili(lit * minf(bout.share() * 1.4, 1.0)) if bout.is_winding else bout.to_come()
	elif bout.mood == Bout.Mood.STRIKING:
		lit += 1
	var all := bout.count
	for i in MOST_LAMPS:
		_lamps[i].visible = i < all and bout.mood != Bout.Mood.COMING
		_lamps[i].position = Vector3((i - (all - 1) * 0.5) * 0.26, -0.05, 0.74)
		_lamps[i].material_override = MaterialFactory.unshaded(BoxerFactory.LAMP_ON if i < lit else BoxerFactory.LAMP_OFF)
	for i in _stars.size():
		var angle := _time * 3.4 + TAU * i / _stars.size()
		_stars[i].visible = is_out
		_stars[i].position = _body.position + Vector3(cos(angle) * 1.25, 2.75 - (2.0 if bout.mood == Bout.Mood.FLOORED else 0.0), sin(angle) * 0.6)


func _show_pads(bout: Bout) -> void:
	var left := ceili(bout.health / bout.most_health * (_pads.size() + 1)) - 1
	for i in _pads.size():
		if _pads[i].visible and i >= left:
			_pads[i].visible = false
			_vfx.burst(_pads[i].global_position, BoxerFactory.PAINTS[bout.foe.look], 0.9)
