class_name Crowd
extends Node3D

# everybody who travels. they hop on and off, and lose their hats when the ride gets rough

enum Mode { AWAY, WAITING, BOARDING, SEATED, LEAVING, STANDING }

const COUNT := Train.MAX_WAGONS * Train.SEATS * 2 + 4
const HOP_TIME := 0.5
const HOP_HEIGHT := 1.5
const HATS := 8

var riders: Array[Rider] = []

var _hats: Array[Dictionary] = []


class Rider extends MeshInstance3D:
	var mode := Mode.AWAY
	var look := TrainFactory.Look.BOWLER
	var has_hat := true
	var seat := 0
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	# below zero it still waits its turn
	var hop := 0.0
	var fidget := 0.0

	func dress(hat: bool) -> void:
		has_hat = hat
		mesh = TrainFactory.rider(look, hat)


func build() -> void:
	for look: TrainFactory.Look in TrainFactory.LOOKS:
		TrainFactory.rider(look, true)
		TrainFactory.rider(look, false)
		TrainFactory.hat(look)
	for i in COUNT:
		var rider := Rider.new()
		rider.material_override = MaterialFactory.lit()
		rider.look = (i * 5 % TrainFactory.LOOKS.size()) as TrainFactory.Look
		rider.fidget = i * 0.7
		rider.visible = false
		rider.dress(true)
		add_child(rider)
		riders.append(rider)
	for i in HATS:
		var node := MeshInstance3D.new()
		node.material_override = MaterialFactory.lit()
		node.visible = false
		add_child(node)
		_hats.append({"node": node, "speed": Vector3.ZERO, "left": 0.0})


func reset() -> void:
	for rider in riders:
		rider.mode = Mode.AWAY
		rider.visible = false
	for hat in _hats:
		hat.left = 0.0
		hat.node.visible = false


# tops up those waiting there already
func gather(station: Station, count: int) -> void:
	var n := 0
	for rider in riders:
		if rider.mode == Mode.WAITING:
			n += 1
	for rider in riders:
		if n >= count:
			return
		if rider.mode != Mode.AWAY and rider.mode != Mode.STANDING:
			continue
		rider.mode = Mode.WAITING
		rider.dress(true)
		rider.position = station.spot(n)
		rider.rotation = Vector3(0, PI * 0.5, 0)
		rider.visible = true
		n += 1


# nobody waits at a stop that was missed
func leave_behind() -> void:
	for rider in riders:
		if rider.mode == Mode.WAITING:
			rider.mode = Mode.STANDING


# those aboard get off, those waiting get on
func change_trains(station: Station, train: Train) -> void:
	var off := 0
	var on := 0
	for rider in riders:
		if rider.mode == Mode.SEATED:
			rider.mode = Mode.LEAVING
			rider.from = rider.position
			rider.to = station.spot(off) + station.basis.x * 0.9
			rider.hop = -0.09 * off
			off += 1
	for rider in riders:
		if rider.mode == Mode.WAITING:
			if on == train.seats():
				return
			rider.mode = Mode.BOARDING
			rider.from = rider.position
			rider.seat = on
			rider.hop = -0.75 - 0.1 * on
			on += 1


func aboard() -> Array[Rider]:
	var out: Array[Rider] = []
	for rider in riders:
		if rider.mode == Mode.SEATED:
			out.append(rider)
	return out


func hats_on() -> int:
	var total := 0
	for rider in riders:
		if rider.mode == Mode.SEATED and rider.has_hat:
			total += 1
	return total


func is_settled() -> bool:
	for rider in riders:
		if rider.mode == Mode.BOARDING or rider.mode == Mode.LEAVING:
			return false
	return true


# a jolt. returns how many hats went overboard
func knock(count: int, way: Vector3) -> int:
	var lost := 0
	for rider in aboard():
		rider.hop = 1.0
		if lost < count and rider.has_hat:
			lost += 1
			rider.dress(false)
			_throw(rider, way)
	return lost


# returns true when somebody has just sat down
func step(delta: float, train: Train) -> bool:
	var has_landed := false
	for rider in riders:
		rider.fidget += delta
		match rider.mode:
			Mode.WAITING, Mode.STANDING:
				rider.rotation.z = sin(rider.fidget * 3.0) * 0.06
			Mode.SEATED:
				# still bouncing from the last jolt
				rider.hop = maxf(rider.hop - delta * 1.6, 0.0)
				rider.transform = train.seat(rider.seat)
				rider.position.y += absf(sin(rider.hop * 9.0)) * rider.hop * 0.5
			Mode.BOARDING, Mode.LEAVING:
				rider.hop += delta / HOP_TIME
				if rider.hop < 0.0:
					if rider.mode == Mode.LEAVING:
						rider.from = rider.position
					continue
				var share := minf(rider.hop, 1.0)
				if rider.mode == Mode.BOARDING:
					rider.to = train.seat(rider.seat).origin
				rider.position = rider.from.lerp(rider.to, share) + Vector3.UP * sin(share * PI) * HOP_HEIGHT
				if share >= 1.0:
					has_landed = true
					rider.hop = 0.0
					rider.mode = Mode.SEATED if rider.mode == Mode.BOARDING else Mode.STANDING
	for hat in _hats:
		if hat.left <= 0.0:
			continue
		hat.left -= delta
		hat.speed.y -= 9.0 * delta
		hat.node.position += hat.speed * delta
		hat.node.rotate_y(delta * 9.0)
		hat.node.visible = hat.left > 0.0
	return has_landed


func _throw(rider: Rider, way: Vector3) -> void:
	var hat: Dictionary = _hats[0]
	for other in _hats:
		if other.left < hat.left:
			hat = other
	hat.left = 1.6
	hat.node.mesh = TrainFactory.hat(rider.look)
	hat.node.position = rider.position + Vector3.UP * 0.9
	hat.node.visible = true
	hat.speed = way * randf_range(0.5, 1.0) + Vector3(randf_range(-2.0, 2.0), randf_range(5.0, 7.5), randf_range(-1.0, 1.0))
