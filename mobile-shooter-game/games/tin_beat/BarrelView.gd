class_name BarrelView
extends Node3D

# draws the barrel with its pins and the comb they roll down to

const PINS := 48
# the comb is a bit below the middle of the barrel
const COMB := -0.12
const TURN := TAU / BeatFactory.BEATS_AROUND
# a pin comes over the top this far ahead
const AHEAD := 6.4
const AFTER := 1.6
const POP := 0.13

var _barrel := MeshInstance3D.new()
var _pins: Array[MeshInstance3D] = []
var _teeth: Array[MeshInstance3D] = []
var _flicks: Array[float] = [0.0, 0.0, 0.0, 0.0]


func build() -> void:
	_barrel.mesh = BeatFactory.barrel()
	_barrel.material_override = MaterialFactory.lit()
	add_child(_barrel)
	for i in PINS:
		var node := MeshInstance3D.new()
		node.material_override = MaterialFactory.lit()
		node.visible = false
		add_child(node)
		_pins.append(node)
	for column in Drumline.COLUMNS:
		var tooth := MeshInstance3D.new()
		tooth.mesh = BeatFactory.tooth(column)
		tooth.material_override = MaterialFactory.lit()
		tooth.position = tip(column)
		add_child(tooth)
		_teeth.append(tooth)
	var board := MeshInstance3D.new()
	board.mesh = BeatFactory.board()
	board.material_override = MaterialFactory.lit()
	board.position = tip(0) * Vector3(0, 1, 1) + Vector3(0, -0.05, 0.75)
	add_child(board)


static func column_x(column: int) -> float:
	return (column - (Drumline.COLUMNS - 1) * 0.5) * BeatFactory.LANE


# where a pin meets the comb
static func tip(column: int) -> Vector3:
	return Vector3(column_x(column), sin(COMB) * (BeatFactory.RADIUS + 0.26), cos(COMB) * (BeatFactory.RADIUS + 0.26))


func flick(column: int) -> void:
	_flicks[column] = 1.0


func show_line(line: Drumline, delta: float) -> void:
	var beat := line.beat_at(line.time)
	_barrel.rotation.x = fposmod(beat * TURN - COMB, TAU)
	var used := 0
	var primes: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for pin in line.pins:
		var ahead := pin.beat - beat
		if ahead > AHEAD or used == PINS:
			break
		if ahead < -AFTER or (pin.is_hit and line.time - pin.time > POP):
			continue
		var node := _pins[used]
		used += 1
		node.visible = true
		node.mesh = BeatFactory.pin(pin.column)
		var angle := COMB + ahead * TURN
		var out := Vector3(0, sin(angle), cos(angle))
		var size := 1.0
		if pin.is_done:
			# struck ones sink into the barrel, missed ones hang on by a thread
			size = maxf(1.0 - (line.time - pin.time) / POP, 0.05) if pin.is_hit else 0.6
		else:
			var dt := pin.time - line.time
			var adt := absf(dt)
			if adt <= line.perfect_at:
				# swell crisply right on the PERFECT bullseye
				size = 1.26
			elif adt <= line.good_at:
				size = lerpf(1.22, 1.04, (adt - line.perfect_at) / maxf(line.good_at - line.perfect_at, 0.001))
			if dt >= -line.perfect_at and dt <= 0.16:
				primes[pin.column] = maxf(primes[pin.column], clampf(1.0 - maxf(dt, 0.0) / 0.16, 0.0, 1.0))
		node.basis = Basis(Vector3.RIGHT, PI * 0.5 - angle) * Basis.from_scale(Vector3(size, size, size))
		node.position = Vector3(column_x(pin.column), 0, 0) + out * BeatFactory.RADIUS
	for i in range(used, PINS):
		_pins[i].visible = false
	for column in Drumline.COLUMNS:
		_flicks[column] = maxf(_flicks[column] - delta * 7.0, 0.0)
		_teeth[column].rotation.x = _flicks[column] * 0.32 - primes[column] * 0.06
