class_name TrafficCar
extends Node3D

const LANE_WIDTH := 4.0
# the blinker runs this long before the car moves over
const SIGNAL_TIME := 0.9
const MOVE_SPEED := 2.8

var kind: CarFactory.Kind
var s := 0.0
var x := 0.0
# -1, 0 or 1
var lane := 0
var speed := 0.0
var is_knocked := false
# set once the player is past
var is_passed := false

var _game: TinRally
var _cruise := 0.0
var _signal_left := 0.0
var _next_lane := 0
var _wait := 0.0
var _slide := 0.0
var _yaw := 0.0
var _gone_in := 0.0
var _body := MeshInstance3D.new()
var _blinker := MeshInstance3D.new()
var _shadow := MeshInstance3D.new()


func setup(game: TinRally) -> void:
	_game = game
	_body.material_override = MaterialFactory.lit()
	add_child(_body)
	_blinker.material_override = MaterialFactory.unshaded(Color("ffb430"))
	add_child(_blinker)
	_shadow.mesh = MeshFactory.disc(1.0)
	_shadow.material_override = MaterialFactory.unshaded(Color(0, 0, 0, 0.32))
	_shadow.position.y = 0.05
	add_child(_shadow)
	deactivate()


func half() -> Vector2:
	return CarFactory.SPECS[kind].half


func activate(new_kind: CarFactory.Kind, at: float, new_lane: int, may_change_lane: bool) -> void:
	kind = new_kind
	s = at
	lane = new_lane
	_next_lane = lane
	x = lane * LANE_WIDTH
	_cruise = CarFactory.SPECS[kind].speed * randf_range(0.9, 1.1)
	speed = _cruise
	is_knocked = false
	is_passed = false
	_signal_left = 0.0
	_wait = randf_range(1.0, 5.0) if may_change_lane else INF
	_slide = 0.0
	_yaw = 0.0
	_body.mesh = CarFactory.traffic(kind)
	_blinker.mesh = CarFactory.blinker(kind)
	_blinker.visible = false
	_shadow.scale = Vector3(half().x * 1.25, 1.0, half().y * 1.15)
	visible = true
	_place()


func deactivate() -> void:
	visible = false
	position = Vector3(0, -100, 0)


# returns false once it should go back to the pool
func step(delta: float) -> bool:
	if is_knocked:
		_gone_in -= delta
		_yaw += signf(_slide) * 6.0 * delta
		speed = move_toward(speed, 0.0, 16.0 * delta)
		x += _slide * delta
	else:
		speed = move_toward(speed, _open_speed(), 12.0 * delta)
		_change_lane(delta)
	s += speed * delta
	_place()
	return s > _game.distance - 14.0 and s < _game.distance + RallyRoad.AHEAD + 60.0 and not (is_knocked and _gone_in <= 0.0)


# sent spinning off the road by the player
func knock(push: float, new_speed: float) -> void:
	is_knocked = true
	_blinker.visible = false
	_slide = push
	speed = new_speed
	_gone_in = 1.5


func _place() -> void:
	basis = _game.track.basis(s, _yaw)
	position = _game.track.at(s, x)


# keeps its distance, and never closes the last gap when the other two lanes are taken
func _open_speed() -> float:
	var target := _cruise
	var beside := {}
	var slowest := INF
	for other: TrafficCar in _game.traffic():
		if other == self or other.is_knocked:
			continue
		var gap := other.s - s
		if other.lane == lane or other.lane == _next_lane:
			if gap > 0.0 and gap < half().y + other.half().y + 9.0:
				target = minf(target, other.speed - 1.0)
		elif gap > -6.0 and gap < 26.0:
			beside[other.lane] = true
			slowest = minf(slowest, other.speed)
	return minf(target, slowest - 3.0) if beside.size() >= 2 else target


func _change_lane(delta: float) -> void:
	x = move_toward(x, lane * LANE_WIDTH, MOVE_SPEED * delta)
	if _signal_left > 0.0:
		_signal_left -= delta
		_blinker.visible = fmod(_signal_left, 0.3) > 0.12
		if _signal_left <= 0.0:
			_blinker.visible = false
			lane = _next_lane
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = randf_range(3.0, 8.0)
	# only in view, so the driver gets to see the signal
	var ahead := s - _game.distance
	var to := lane + (1 if randf() < 0.5 else -1)
	if absi(to) > 1 or ahead < 30.0 or ahead > 130.0 or not _is_free(to):
		return
	_next_lane = to
	_signal_left = SIGNAL_TIME
	_blinker.scale.x = signf(to - lane)


func _is_free(to: int) -> bool:
	for other: TrafficCar in _game.traffic():
		if other != self and other.lane == to and absf(other.s - s) < 26.0:
			return false
	return true
