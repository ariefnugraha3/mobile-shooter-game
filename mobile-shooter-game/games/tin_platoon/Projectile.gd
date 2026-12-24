class_name Projectile
extends Area3D

const LIFETIME := 4.0

var alive := false
var velocity := Vector3.ZERO
var damage := 1

var _from_player := false
var _game: TinPlatoon
var _life := 0.0

@onready var _mesh: MeshInstance3D = $Mesh


func setup(game: TinPlatoon, from_player: bool) -> void:
	_game = game
	_from_player = from_player
	collision_layer = TinPlatoon.LAYER_PLAYER_BULLET if from_player else TinPlatoon.LAYER_ENEMY_BULLET
	collision_mask = TinPlatoon.LAYER_ENEMY if from_player else TinPlatoon.LAYER_PLAYER


func _ready() -> void:
	_mesh.mesh = MeshFactory.bullet(_from_player)
	_mesh.material_override = MaterialFactory.unshaded_vertex()
	area_entered.connect(_on_area_entered)


func launch(from: Vector3, direction: Vector3, speed: float, bullet_damage: int) -> void:
	position = from
	rotation.y = atan2(-direction.x, -direction.z)
	velocity = direction * speed
	damage = bullet_damage
	_life = LIFETIME
	alive = true
	visible = true
	monitoring = true


func deactivate() -> void:
	alive = false
	visible = false
	monitoring = false
	position = Vector3(0, -50, 0)


# returns false once the bullet should go back to its pool
func step(delta: float) -> bool:
	if not alive:
		return false
	position += velocity * delta
	_life -= delta
	return _life > 0.0 and _game.view.grow(1.0).has_point(Vector2(position.x, position.z))


func _on_area_entered(area: Area3D) -> void:
	if not alive or not _game.is_simulating():
		return
	var hit := false
	if _from_player:
		hit = (area as EnemyAI).take_hit(damage)
	else:
		hit = (area.get_parent() as PlayerController).take_hit(damage)
	if not hit:
		return
	# pooled on the next step, physics state is locked in this callback
	alive = false
	visible = false
	_game.vfx.spark(position, Color("ffe640") if _from_player else Color("ff6a3a"))
