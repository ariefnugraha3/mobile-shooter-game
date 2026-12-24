class_name EnemyAI
extends Area3D

enum Phase { COOLDOWN, TELEGRAPH, BURST }

const TELEGRAPH_MIN := 0.22
const TELEGRAPH_MAX := 0.30
const MUZZLE_DISTANCE := 0.8
const RUSH_SPEED := 6.0

const SPECS := {
	MeshFactory.Kind.GRUNT: {
		"hp": 1, "speed": Vector2(2.8, 3.6), "score": 10, "reload": 2.4, "burst": 1, "scale": 1.0},
	MeshFactory.Kind.STRAFER: {
		"hp": 1, "speed": Vector2(2.8, 3.4), "score": 15, "reload": 2.0, "burst": 1, "scale": 1.0},
	MeshFactory.Kind.RUSHER: {
		"hp": 1, "speed": Vector2(3.8, 4.2), "score": 15, "reload": 0.0, "burst": 0, "scale": 0.95},
	MeshFactory.Kind.BURST: {
		"hp": 2, "speed": Vector2(3.0, 3.6), "score": 30, "reload": 2.6, "burst": 3, "scale": 1.05},
	MeshFactory.Kind.ARMORED: {
		"hp": 4, "speed": Vector2(2.0, 2.4), "score": 40, "reload": 2.2, "burst": 1, "scale": 1.2},
	MeshFactory.Kind.COMMANDER: {
		"hp": 18, "speed": Vector2(2.4, 2.4), "score": 250, "reload": 1.5, "burst": 4, "scale": 1.6},
}

var alive := false
var kind := MeshFactory.Kind.GRUNT
var hp := 1
var max_hp := 1
var score := 0

var _game: TinPlatoon
var _speed := 3.0
var _phase := Phase.COOLDOWN
var _timer := 0.0
var _shots_left := 0
var _volley := 0
var _aim := Vector3.BACK
var _age := 0.0
var _anchor_x := 0.0
var _hold_z := 0.0
var _hold_left := 0.0
var _rushing := false
var _telegraph_time := 0.25
var _lead_skill := 0.0

@onready var _rig: InfantryRig = $Rig
@onready var _shape: CollisionShape3D = $Hurtbox
@onready var _telegraph: Node3D = $TelegraphIndicator
@onready var _laser: MeshInstance3D = $TelegraphIndicator/Laser
@onready var _glow: MeshInstance3D = $TelegraphIndicator/Glow


func setup(game: TinPlatoon) -> void:
	_game = game
	monitoring = false
	collision_layer = TinPlatoon.LAYER_ENEMY
	collision_mask = 0


func _ready() -> void:
	_laser.mesh = MeshFactory.laser()
	_laser.material_override = MaterialFactory.unshaded(Color(1.0, 0.25, 0.12, 0.6))
	_glow.mesh = MeshFactory.cube(0.34)
	_glow.material_override = MaterialFactory.unshaded(Color("ffb080"))


func activate(new_kind: MeshFactory.Kind, at: Vector3, new_hp: int) -> void:
	kind = new_kind
	var spec: Dictionary = SPECS[kind]
	hp = new_hp
	max_hp = new_hp
	_lead_skill = randf()
	score = spec.score
	_speed = randf_range(spec.speed.x, spec.speed.y)
	_phase = Phase.COOLDOWN
	_timer = randf_range(0.5, 1.2) * _game.spawner.reload_scale()
	_shots_left = 0
	_volley = 0
	_aim = Vector3.BACK
	_age = randf() * TAU
	_rushing = false
	var half_width := _game.half_width(at.z) - 1.4
	_anchor_x = clampf(at.x, -half_width, half_width)
	_hold_z = _game.view.position.y + randf_range(2.0, 4.5)
	_hold_left = 22.0 if kind == MeshFactory.Kind.COMMANDER else 9.0
	position = at
	var size: float = spec.scale
	_rig.scale = Vector3.ONE * size
	_shape.position.y = TinPlatoon.COMBAT_HEIGHT
	(_shape.shape as SphereShape3D).radius = 0.42 * size
	_rig.setup(kind)
	_rig.aim_at(_aim)
	_telegraph.visible = false
	alive = true
	visible = true
	monitorable = true


func deactivate() -> void:
	alive = false
	visible = false
	monitorable = false
	position = Vector3(0, -50, 0)


# returns false once the enemy should go back to its pool
func step(delta: float) -> bool:
	if not alive:
		return false
	_age += delta
	var before := position
	_move(delta)
	_keep_on_path(before.x, delta)
	var velocity := (position - before) / delta
	if kind != MeshFactory.Kind.RUSHER:
		_combat(delta)
	_rig.aim_at(_aim)
	_rig.stride(velocity + Vector3.FORWARD * _game.scroll_speed(), delta)
	_rig.tick(delta)
	return position.z < _game.view.end.y + 1.2


func take_hit(amount: int) -> bool:
	if not alive or not _game.is_simulating():
		return false
	hp -= amount
	if hp <= 0:
		_die()
	else:
		_rig.flash()
		_game.audio.play(&"hit")
	return true


func settle() -> void:
	_rig.settle()


func on_rammed() -> void:
	if kind != MeshFactory.Kind.COMMANDER:
		_die()


func _die() -> void:
	alive = false
	visible = false
	_game.on_enemy_killed(self)


func _move(delta: float) -> void:
	match kind:
		MeshFactory.Kind.STRAFER:
			position.z += _speed * delta
			_sway(1.8, 1.7, delta)
		MeshFactory.Kind.RUSHER:
			_rush(delta)
		MeshFactory.Kind.BURST, MeshFactory.Kind.COMMANDER:
			if position.z < _hold_z or _hold_left <= 0.0:
				position.z += _speed * delta
			else:
				_hold_left -= delta
				_sway(1.6 if kind == MeshFactory.Kind.BURST else 2.6, 0.9, delta)
		_:
			position.z += _speed * delta


# the path can narrow ahead of a unit that is already on it
func _keep_on_path(from_x: float, delta: float) -> void:
	var limit := _game.half_width(position.z)
	if absf(position.x) > limit:
		position.x = signf(position.x) * maxf(limit, absf(from_x) - 4.0 * delta)


func _sway(width: float, rate: float, delta: float) -> void:
	var limit := _game.half_width(position.z)
	var target := clampf(_anchor_x + sin(_age * rate) * width, -limit, limit)
	position.x = move_toward(position.x, target, 4.0 * delta)


func _rush(delta: float) -> void:
	var to_player := _game.player.position - position
	to_player.y = 0.0
	if _rushing:
		if to_player.z > 0.5:
			_aim = _aim.slerp(to_player.normalized(), minf(delta * 1.6, 1.0)).normalized()
		position += _aim * RUSH_SPEED * delta
		return
	if _phase == Phase.TELEGRAPH:
		_timer -= delta
		_show_telegraph()
		if _timer <= 0.0:
			_telegraph.visible = false
			_rushing = true
		return
	position.z += _speed * delta
	if position.z > _game.view.position.y + 2.5:
		if to_player.z > 0.5:
			_aim = to_player.normalized()
		_begin_telegraph()


func _combat(delta: float) -> void:
	_timer -= delta
	match _phase:
		Phase.COOLDOWN:
			var to_player := _aim_point() - position
			to_player.y = 0.0
			if to_player.length_squared() > 0.01:
				_aim = to_player.normalized()
			if _timer <= 0.0 and _can_fire():
				_begin_telegraph()
		Phase.TELEGRAPH:
			_show_telegraph()
			if _timer <= 0.0:
				_telegraph.visible = false
				_phase = Phase.BURST
				_shots_left = SPECS[kind].burst + _game.spawner.burst_extra()
				_volley += 1
		Phase.BURST:
			if _timer <= 0.0:
				_fire()
				_shots_left -= 1
				_timer = 0.13
				if _shots_left <= 0:
					_phase = Phase.COOLDOWN
					_timer = SPECS[kind].reload * _game.spawner.reload_scale() * randf_range(0.85, 1.25)


# some enemies aim where the player is, others where the player is heading
func _aim_point() -> Vector3:
	var player := _game.player
	var travel := position.distance_to(player.position) / _game.spawner.enemy_bullet_speed()
	var lead := _lead_skill * _game.spawner.lead_factor()
	return player.position + player.velocity * travel * lead


func _can_fire() -> bool:
	return position.z > _game.view.position.y + 0.3 and position.z < _game.player.position.z - 1.0


func _begin_telegraph() -> void:
	_phase = Phase.TELEGRAPH
	_telegraph_time = randf_range(TELEGRAPH_MIN, TELEGRAPH_MAX)
	_timer = _telegraph_time
	_show_telegraph()


func _show_telegraph() -> void:
	var progress := clampf(1.0 - _timer / _telegraph_time, 0.0, 1.0)
	_telegraph.visible = true
	_telegraph.position = Vector3.UP * TinPlatoon.COMBAT_HEIGHT + _aim * MUZZLE_DISTANCE
	_telegraph.rotation.y = atan2(-_aim.x, -_aim.z)
	_laser.scale = Vector3(1.0, 1.0, lerpf(1.0, 5.0, progress))
	_glow.scale = Vector3.ONE * lerpf(0.4, 1.3, progress)


func _fire() -> void:
	var origin := position + Vector3.UP * TinPlatoon.COMBAT_HEIGHT + _aim * MUZZLE_DISTANCE
	var speed := _game.spawner.enemy_bullet_speed()
	if kind == MeshFactory.Kind.COMMANDER and _volley % 2 == 0:
		for i in 5:
			_game.fire_enemy_bullet(origin, _aim.rotated(Vector3.UP, deg_to_rad((i - 2) * 14.0)), speed)
		_shots_left = 1
	else:
		_game.fire_enemy_bullet(origin, _aim, speed)
	_rig.muzzle_flash()
	_game.audio.play(&"enemy_shot")
