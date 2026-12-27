class_name EnemySpawner
extends Node

const COMMANDER_EVERY := 3
const SPAWN_INTERVAL_START := 0.95
const SPAWN_INTERVAL_FLOOR := 0.3
const SPAWN_INTERVAL_DECAY := 190.0
const HP_GROWTH := 0.019
const HP_GROWTH_POWER := 2.0
const RELOAD_GROWTH := 0.035
const RELOAD_FLOOR := 0.22
const BURST_FROM_WAVE := 8
const BURST_EVERY := 20
const BURST_EXTRA_MAX := 2
const BULLET_SPEED_MIN := 8.5
const BULLET_SPEED_MAX := 12.0

var _timer := 0.0
var _commander_due := false

@onready var _game: TinPlatoon = owner


func reset() -> void:
	_timer = 0.8
	_commander_due = false


func begin_wave(wave: int) -> void:
	_timer = maxf(_timer, 0.8)
	_commander_due = wave % COMMANDER_EVERY == 0


func spawn_interval() -> float:
	var base := SPAWN_INTERVAL_FLOOR + (SPAWN_INTERVAL_START - SPAWN_INTERVAL_FLOOR) * exp(-_game.elapsed / SPAWN_INTERVAL_DECAY)
	return base * float(_game.diff(1.25, 1.0, 0.8))


func enemy_bullet_speed() -> float:
	return minf(BULLET_SPEED_MIN + _game.elapsed * 0.009, BULLET_SPEED_MAX) * float(_game.diff(0.85, 1.0, 1.15))


# the fraction is a chance of one extra point, so waves harden gradually
func hp_for(kind: MeshFactory.Kind, threat: float) -> int:
	var growth := 1.0 + HP_GROWTH * pow(maxf(threat - 2.0, 0.0), HP_GROWTH_POWER)
	var hp: float = EnemyAI.SPECS[kind].hp * growth * float(_game.diff(0.85, 1.0, 1.2))
	return maxi(int(hp) + int(randf() < fmod(hp, 1.0)), 1)


func reload_scale() -> float:
	var base := maxf(1.0 / (1.0 + (_game.threat() - 1.0) * RELOAD_GROWTH), RELOAD_FLOOR)
	return maxf(base * float(_game.diff(1.25, 1.0, 0.82)), RELOAD_FLOOR * 0.8)


# later waves add shots to every volley
func burst_extra() -> int:
	return clampi(int(_game.threat() - BURST_FROM_WAVE) / BURST_EVERY, 0, BURST_EXTRA_MAX)


func lead_factor() -> float:
	return minf((0.2 + _game.threat() * 0.1) * float(_game.diff(0.55, 1.0, 1.25)), 1.0)


func squad_extra() -> int:
	var expected := minf((_game.threat() - 1.0) * 0.08, 2.0)
	return int(expected) + int(randf() < fmod(expected, 1.0))


func weights_for(wave: int) -> Dictionary:
	if wave <= 1:
		return {MeshFactory.Kind.GRUNT: 1.0}
	if wave == 2:
		return {MeshFactory.Kind.GRUNT: 5.0, MeshFactory.Kind.STRAFER: 3.0, MeshFactory.Kind.RUSHER: 2.0}
	return {
		MeshFactory.Kind.GRUNT: 4.0,
		MeshFactory.Kind.STRAFER: 3.0,
		MeshFactory.Kind.RUSHER: 2.0,
		MeshFactory.Kind.BURST: 1.5,
		MeshFactory.Kind.ARMORED: 1.0 + minf((wave - 3) * 0.2, 2.0),
	}


func step(delta: float) -> void:
	if _commander_due:
		_commander_due = not _spawn(MeshFactory.Kind.COMMANDER)
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = spawn_interval() * randf_range(0.8, 1.2)
	_spawn(_pick_kind())
	for i in squad_extra():
		_spawn(_pick_kind())


func _spawn(kind: MeshFactory.Kind) -> bool:
	var half_width := _game.half_width(_game.view.position.y - 1.0) - 0.4
	var x := 0.0 if kind == MeshFactory.Kind.COMMANDER else _open_x(half_width)
	var at := Vector3(x, 0, _game.view.position.y - 1.0)
	return _game.spawn_enemy(kind, at, hp_for(kind, _game.threat())) != null


# best of a few tries, so arrivals do not stack on each other
func _open_x(half_width: float) -> float:
	var best := 0.0
	var best_gap := -1.0
	for i in 4:
		var x := randf_range(-half_width, half_width)
		var gap := INF
		for enemy: EnemyAI in _game.enemies():
			gap = minf(gap, Vector2(enemy.position.x - x, enemy.position.z - _game.view.position.y).length())
		if gap > best_gap:
			best_gap = gap
			best = x
	return best


func _pick_kind() -> MeshFactory.Kind:
	var weights := weights_for(_game.wave)
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var roll := randf() * total
	for kind: MeshFactory.Kind in weights:
		roll -= weights[kind]
		if roll <= 0.0:
			return kind
	return MeshFactory.Kind.GRUNT
