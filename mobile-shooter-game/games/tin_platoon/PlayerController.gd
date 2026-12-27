class_name PlayerController
extends CharacterBody3D

const BASE_HP := 10
const BASE_DAMAGE := 1
const BASE_FIRE_INTERVAL := 0.14
const BASE_MOVE_SPEED := 6.5
const BASE_BULLET_SPEED := 24.0
const MUZZLE_DISTANCE := 0.8
const EDGE_MARGIN := 0.6
const TOP_MARGIN := 3.0

var hp := BASE_HP
var max_hp := BASE_HP
var damage := BASE_DAMAGE
var fire_interval := BASE_FIRE_INTERVAL
var move_speed := BASE_MOVE_SPEED
var bullet_speed := BASE_BULLET_SPEED
var barrels := 1

var _game: TinPlatoon
var _aim := Vector3.FORWARD
var _cooldown := 0.0

@onready var _rig: InfantryRig = $Rig
@onready var _hurtbox: Area3D = $Hurtbox
@onready var _casings: CPUParticles3D = $Casings


func setup(game: TinPlatoon) -> void:
	_game = game
	_rig.setup(MeshFactory.Kind.PLAYER)
	_hurtbox.collision_layer = TinPlatoon.LAYER_PLAYER
	_hurtbox.collision_mask = TinPlatoon.LAYER_ENEMY
	_hurtbox.area_entered.connect(_on_contact)
	_casings.mesh = MeshFactory.cube(0.07)
	_casings.material_override = MaterialFactory.unshaded(Color("d9a441"))
	reset()


func reset() -> void:
	max_hp = int(_game.diff(14, BASE_HP, 7)) if _game else BASE_HP
	hp = max_hp
	damage = BASE_DAMAGE
	fire_interval = BASE_FIRE_INTERVAL
	move_speed = BASE_MOVE_SPEED
	bullet_speed = BASE_BULLET_SPEED
	barrels = 1
	velocity = Vector3.ZERO
	_aim = Vector3.FORWARD
	_cooldown = 0.0
	_casings.emitting = false
	_rig.setup(MeshFactory.Kind.PLAYER)
	_rig.aim_at(_aim)
	recenter()
	visible = true


func recenter() -> void:
	position = Vector3(0, 0, _game.view.get_center().y + _game.view.size.y * 0.25)


func step(delta: float) -> void:
	var move := _game.sticks.move_vector()
	velocity = Vector3(move.x, 0, move.y) * move_speed
	position += velocity * delta
	clamp_to_view()

	var aim := _game.sticks.aim_vector(position)
	if aim != Vector2.ZERO:
		_aim = Vector3(aim.x, 0, aim.y).normalized()
	_rig.aim_at(_aim)

	var firing := _game.sticks.is_firing()
	_casings.emitting = firing
	_cooldown = maxf(_cooldown - delta, -delta)
	if firing and _cooldown <= 0.0:
		_cooldown += fire_interval
		_fire()
	march(delta)


func march(delta: float) -> void:
	if _rig.stride(velocity + Vector3.FORWARD * _game.scroll_speed(), delta):
		_game.audio.play(&"step")
		if _game.scroller.is_water(position):
			_game.vfx.spark(position, Color("8fb0b4"))
	_rig.tick(delta)


func clamp_to_view() -> void:
	var view := _game.view
	position.z = clampf(position.z, view.position.y + TOP_MARGIN, view.end.y - EDGE_MARGIN)
	var limit := _game.half_width(position.z)
	position.x = clampf(position.x, -limit, limit)


func take_hit(amount: int) -> bool:
	if hp <= 0 or not _game.is_simulating():
		return false
	hp = maxi(hp - amount, 0)
	_rig.flash(Color("ff4030"))
	_game.on_player_hurt()
	return true


func idle() -> void:
	velocity = Vector3.ZERO
	_casings.emitting = false
	_rig.settle()


func _fire() -> void:
	var origin := position + Vector3.UP * TinPlatoon.COMBAT_HEIGHT + _aim * MUZZLE_DISTANCE
	var side := _aim.cross(Vector3.UP)
	for i in barrels:
		var offset := i - (barrels - 1) * 0.5
		var direction := _aim
		if barrels > 2:
			direction = _aim.rotated(Vector3.UP, -offset * deg_to_rad(6.0))
		_game.fire_player_bullet(origin + side * offset * 0.26, direction, bullet_speed, damage)
	_rig.muzzle_flash()
	_game.audio.play(&"shot")


func _on_contact(area: Area3D) -> void:
	var enemy := area as EnemyAI
	if enemy == null or not enemy.alive:
		return
	if take_hit(1):
		enemy.on_rammed()
