class_name PinRun
extends RefCounted

# ball and flippers, without nodes. everything moves in steps so short that the ball can't get
# through a flipper or a wall

signal bounced(part: PinTable.Part, speed: float)
signal star_lit(number: int)
signal toy_down(number: int)
signal fell_in
signal drained

const BALL := 0.28
const STEP := 1.0 / 420.0
const FASTEST := 25.0
const PULL := Vector2(9.6, 0.6)
const LENGTH := 2.05
const THICK := 0.17
const REST := -0.5
const RAISED := 0.52
const SWING := 11.0
const FALL := 9.0
const BOUNCE := 0.42
const FLIP_BOUNCE := 0.3
const BUMP_KICK := 9.5
const SLING_KICK := 8.0
const LAUNCH_X := (PinTable.LANE + PinTable.HALF) * 0.5
const LAUNCH_Y := 1.1
# how long it may lie around somewhere before the table gives it a push
const STUCK_TIME := 2.2

var table := PinTable.new()
var ball := Vector2.ZERO
var velocity := Vector2.ZERO
# lies in front of the plunger
var is_waiting := true
var in_lane := true
var is_gone := false
var pull := PULL.x
var pull_scale := 1.0
# left and right, angles seen from the hinge towards the middle
var angles := [REST, REST]
var turns := [0.0, 0.0]

var _near: Array[PinTable.Part] = []
var _anchor := Vector2.ZERO
var _still := 0.0
var _is_held := false


func apply_difficulty(level: Difficulty.Level) -> void:
	pull_scale = float(Difficulty.pick(level, 0.85, 1.0, 1.18))
	table.apply_difficulty(level)


func setup(number: int, first_theme: int) -> void:
	table.setup(number, first_theme)
	pull = (PULL.x + PULL.y * number) * pull_scale
	reload()


# a ball in front of the plunger
func reload() -> void:
	ball = Vector2(LAUNCH_X, LAUNCH_Y)
	velocity = Vector2.ZERO
	is_waiting = true
	in_lane = true
	is_gone = false
	_still = 0.0


# strength from 0 to 1. less than about two thirds comes back down
func launch(strength: float) -> void:
	if not is_waiting:
		return
	is_waiting = false
	velocity = Vector2(0, sqrt(2.0 * pull * (2.0 + 17.0 * strength)))


func step(delta: float, left: bool, right: bool) -> void:
	table.fade(delta)
	_gather(delta)
	var count := ceili(delta / STEP)
	var dt := delta / count
	for i in count:
		_flip(0, left, dt)
		_flip(1, right, dt)
		if is_waiting or is_gone:
			continue
		velocity.y -= pull * dt
		velocity = velocity.limit_length(FASTEST)
		ball += velocity * dt
		_is_held = false
		for part in _near:
			_hit(part)
		_hit_flipper(0)
		_hit_flipper(1)
		_look_round()
	_push_stuck(delta)


# from the hinge to the tip
func flipper_way(side: int) -> Vector2:
	var angle: float = angles[side]
	return Vector2(cos(angle) * (1.0 if side == 0 else -1.0), sin(angle))


func hinge(side: int) -> Vector2:
	return table.pivot(-1.0 if side == 0 else 1.0)


func _gather(delta: float) -> void:
	_near.clear()
	var reach := velocity.length() * delta + BALL + 0.6
	for part in table.parts:
		if part.kind == PinTable.Kind.TOY and not table.toys_up[part.number]:
			continue
		var closest := part.a if part.radius > 0.0 else Geometry2D.get_closest_point_to_segment(ball, part.a, part.b)
		if closest.distance_to(ball) < reach + part.radius:
			_near.append(part)


func _flip(side: int, is_held: bool, dt: float) -> void:
	var goal := RAISED if is_held else REST
	# steeper tables need stronger springs
	var speed := SWING * sqrt(pull / PULL.x) if is_held else FALL
	var before: float = angles[side]
	angles[side] = move_toward(before, goal, speed * dt)
	turns[side] = (angles[side] - before) / dt


func _hit(part: PinTable.Part) -> void:
	if part.kind == PinTable.Kind.GATE and in_lane:
		return
	if part.kind == PinTable.Kind.TOY and not table.toys_up[part.number]:
		return
	var closest := part.a if part.radius > 0.0 else Geometry2D.get_closest_point_to_segment(ball, part.a, part.b)
	var away := ball - closest
	var room := BALL + part.radius
	var gap := away.length()
	if gap >= room or gap < 0.0001:
		return
	var out := away / gap
	ball = closest + out * room
	var into := -velocity.dot(out)
	if into <= 0.0:
		return
	match part.kind:
		PinTable.Kind.BUMPER:
			velocity += out * into
			# never quite the same way twice
			velocity = velocity * 0.6 + out.rotated(randf_range(-0.12, 0.12)) * BUMP_KICK
			part.flash = 1.0
		PinTable.Kind.SLING:
			velocity += out * into * (1.0 + BOUNCE)
			if into > 1.6:
				velocity += out.rotated(randf_range(-0.1, 0.1)) * SLING_KICK
				part.flash = 1.0
		PinTable.Kind.TOY:
			velocity += out * into * 1.5
			part.flash = 1.0
			table.toys_up[part.number] = false
			toy_down.emit(part.number)
		_:
			velocity += out * into * (1.0 + (BOUNCE if into > 0.8 else 0.0))
	if into > 0.8:
		bounced.emit(part, into)


func _hit_flipper(side: int) -> void:
	var from := hinge(side)
	var way := flipper_way(side)
	var along := clampf((ball - from).dot(way), 0.0, LENGTH)
	var closest := from + way * along
	var away := ball - closest
	var gap := away.length()
	if gap >= BALL + THICK or gap < 0.0001:
		return
	_is_held = true
	var out := away / gap
	ball = closest + out * (BALL + THICK)
	var turn: float = turns[side] * (1.0 if side == 0 else -1.0)
	var moving := Vector2(-way.y, way.x) * along * turn
	var into := -(velocity - moving).dot(out)
	if into > 0.0:
		velocity += out * into * (1.0 + (FLIP_BOUNCE if into > 1.5 else 0.0))


func _look_round() -> void:
	if in_lane:
		if ball.x < PinTable.LANE - 0.1:
			in_lane = false
		elif ball.y < LAUNCH_Y and velocity.y <= 0.0:
			# not hard enough, back to the plunger
			reload()
		return
	for i in table.stars.size():
		if not table.stars_lit[i] and ball.distance_to(table.stars[i]) < PinTable.STAR_RADIUS + BALL * 0.5:
			table.stars_lit[i] = true
			table.star_flash[i] = 1.0
			star_lit.emit(i)
	if table.is_open() and ball.distance_to(table.hatch) < PinTable.HATCH_RADIUS:
		is_gone = true
		fell_in.emit()
	elif ball.y < -0.5:
		is_gone = true
		drained.emit()


func _push_stuck(delta: float) -> void:
	if is_waiting or is_gone or _is_held or ball.distance_to(_anchor) > 0.5:
		_anchor = ball
		_still = 0.0
		return
	_still += delta
	if _still > STUCK_TIME:
		_still = 0.0
		velocity += Vector2(randf_range(-4.0, 4.0), randf_range(3.0, 7.0))
