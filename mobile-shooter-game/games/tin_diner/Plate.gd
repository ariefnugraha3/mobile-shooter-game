class_name Plate
extends Node3D

# a plate with its pile, on the counter, on its way to a guest or into the bin

enum Way { IDLE, COUNTER, SERVED, BINNED }

const HOME := Vector3(0, 0, -1.1)
const BIN := Vector3(-2.75, 0.9, -1.7)
const FALL := 2.6
const FALL_SPEED := 17.0
const SLIDE_TIME := 0.28
const THROW_TIME := 0.42

var way := Way.IDLE
var pile: Array[Parts.Kind] = []

var _parts: Array[MeshInstance3D] = []
var _falls: Array[float] = []
var _clock := 0.0
var _goal := Vector3.ZERO
var _squash := 0.0


func _init() -> void:
	var dish := MeshInstance3D.new()
	dish.mesh = DinerFactory.plate()
	dish.material_override = MaterialFactory.lit()
	add_child(dish)
	for i in Kitchen.PILE_MAX:
		var part := MeshInstance3D.new()
		part.material_override = MaterialFactory.lit()
		part.visible = false
		add_child(part)
		_parts.append(part)
		_falls.append(0.0)
	visible = false


func lay() -> void:
	way = Way.COUNTER
	pile.clear()
	_clock = 0.0
	for part in _parts:
		part.visible = false
	step(0.0)


func put(kind: Parts.Kind) -> void:
	var i := pile.size()
	pile.append(kind)
	_parts[i].mesh = DinerFactory.part(kind)
	_parts[i].visible = true
	_parts[i].rotation.y = randf_range(-0.2, 0.2)
	_falls[i] = FALL


func serve(to: Vector3) -> void:
	way = Way.SERVED
	_goal = to
	_clock = 0.0


func throw_away() -> void:
	way = Way.BINNED
	_clock = 0.0


# true when something has just landed on it
func step(delta: float) -> bool:
	_clock += delta
	visible = way != Way.IDLE
	var has_landed := false
	_squash = move_toward(_squash, 0.0, delta * 1.6)
	for i in pile.size():
		if _falls[i] > 0.0:
			_falls[i] = maxf(_falls[i] - delta * FALL_SPEED, 0.0)
			if _falls[i] == 0.0:
				_squash = 0.2
				has_landed = true
		_parts[i].position = Vector3(0, (DinerFactory.PLATE_Y + i * DinerFactory.LAYER) * (1.0 - _squash) + _falls[i], 0)
	match way:
		Way.COUNTER:
			# a clean one slides in from the front
			position = HOME + Vector3(0, 0, maxf(1.0 - _clock * 6.0, 0.0) * 2.0)
			rotation = Vector3.ZERO
			scale = Vector3.ONE
		Way.SERVED:
			var t := clampf(_clock / SLIDE_TIME, 0.0, 1.0)
			position = HOME.lerp(_goal, smoothstep(0.0, 1.0, t))
			# eaten from the top
			var left := ceili(pile.size() * (1.0 - clampf((_clock - SLIDE_TIME) / (Kitchen.EAT_TIME - SLIDE_TIME - 0.1), 0.0, 1.0)))
			for i in pile.size():
				_parts[i].visible = i < left
			if _clock > Kitchen.EAT_TIME:
				way = Way.IDLE
		Way.BINNED:
			var t := clampf(_clock / THROW_TIME, 0.0, 1.0)
			position = HOME.lerp(BIN, t) + Vector3.UP * sin(t * PI) * 1.6
			rotation = Vector3(0, 0, t * 2.4)
			scale = Vector3.ONE * lerpf(1.0, 0.35, t)
			if t >= 1.0:
				way = Way.IDLE
	return has_landed
