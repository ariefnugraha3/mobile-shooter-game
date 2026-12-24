class_name GuestView
extends Node3D

# draws the guest at one place of the counter

const STAND := Vector3(0, -1.6, -6.0)
const SIZE := 1.28
const CALM := Color("8dff9a")
const UNEASY := Color("ffc93a")
const CROSS := Color("ff4a30")

var _body := MeshInstance3D.new()
var _head := MeshInstance3D.new()
var _eyes := MeshInstance3D.new()
var _key := MeshInstance3D.new()
var _turn := 0.0
var _time := 0.0


func _init() -> void:
	for node: MeshInstance3D in [_body, _head, _key]:
		node.material_override = MaterialFactory.lit()
		add_child(node)
	scale = Vector3.ONE * SIZE
	_eyes.mesh = DinerFactory.eyes()
	_eyes.material_override = MaterialFactory.unshaded(CALM)
	_head.add_child(_eyes)
	_key.mesh = DinerFactory.key()
	visible = false


# x is where this place is
func show_guest(guest: Kitchen.Guest, x: float, delta: float) -> void:
	visible = guest != null
	if guest == null:
		return
	_time += delta
	_body.mesh = DinerFactory.body(guest.look, guest.is_vip)
	_head.mesh = DinerFactory.head(guest.look, guest.is_vip)
	var left := guest.patience
	var place := STAND + Vector3(x, 0, 0)
	var hop := 0.0
	var tilt := 0.0
	var side := 1.0 if x > 0.0 or (x == 0.0 and guest.look % 2 == 0) else -1.0
	match guest.mood:
		Kitchen.Mood.COMING:
			var t := clampf(guest.clock / Kitchen.COME_TIME, 0.0, 1.0)
			place.x += side * (1.0 - t) * 7.0
			hop = absf(sin(t * PI * 3.0)) * 0.35
			tilt = sin(t * PI * 3.0) * 0.12
		Kitchen.Mood.WAITING:
			# it rattles once it is about to leave
			if left < 0.28:
				tilt = sin(_time * 38.0) * 0.05
				hop = absf(sin(_time * 19.0)) * 0.07
		Kitchen.Mood.EATING:
			hop = absf(sin(guest.clock * 16.0)) * 0.1
		_:
			var t := clampf(guest.clock / Kitchen.LEAVE_TIME, 0.0, 1.0)
			place.x += side * t * 7.0
			hop = absf(sin(t * PI * 3.0)) * (0.9 if guest.mood == Kitchen.Mood.HAPPY else 0.3)
			tilt = -side * 0.2 * minf(t * 4.0, 1.0)
	position = place + Vector3.UP * hop
	rotation = Vector3(0, 0, tilt)
	_head.position = Vector3(0, 1.85, 0)
	_head.rotation = Vector3(0.12 * sin(_time * 2.0 + x), 0.25 * sin(_time * 1.1 + x * 2.0), 0)
	if guest.mood == Kitchen.Mood.EATING:
		_head.rotation = Vector3(0.3 * sin(guest.clock * 16.0), 0, 0)
	var tone := CALM if left > 0.55 or guest.mood in [Kitchen.Mood.EATING, Kitchen.Mood.HAPPY] else (UNEASY if left > 0.28 else CROSS)
	_eyes.material_override = MaterialFactory.unshaded(tone)
	# the spring runs down with its patience
	_turn += delta * (1.0 + 7.0 * left)
	_key.position = Vector3(0.5, 1.45, -0.2)
	_key.rotation.x = _turn
