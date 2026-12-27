class_name TinPlatoon
extends Cartridge

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal wave_started(wave: int)
signal player_hurt

enum State { LOADING, MAIN_MENU, PLAYING, UPGRADE_SELECT, GAME_OVER }

const LAYER_PLAYER := 1
const LAYER_ENEMY := 2
const LAYER_PLAYER_BULLET := 4
const LAYER_ENEMY_BULLET := 8
const LAYER_PICKUP := 16

const MAX_DELTA := 0.05
const COMBAT_HEIGHT := 0.9
const CAMERA_PITCH := deg_to_rad(65.0)
const CAMERA_DISTANCE := 24.0
const VIEW_SIZE := 12.0
const WAVE_DURATION := 30.0
const HITSTOP := 0.02
const WAVES_PER_PLACE := 3
const STREAK_MAX := 8
const STREAK_SHARE := 0.35
const STREAK_SCORE := 20
const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

const MAX_ENEMIES := 28
const MAX_PLAYER_BULLETS := 72
const MAX_ENEMY_BULLETS := 96

const EnemyScene := preload("res://games/tin_platoon/entities/EnemyInfantry.tscn")
const ProjectileScene := preload("res://games/tin_platoon/entities/Projectile.tscn")

var state := State.LOADING
var paused := false
var wave := 1
var kills := 0
var kill_score := 0
var elapsed := 0.0
var distance := 0.0
var is_new_best := false
# waves in a row without taking a hit
var streak := 0
var streak_bonus := 0
var upgrade_options: Array[StringName] = []
var commander: EnemyAI

# visible part of the combat plane, y maps to world z
var view := Rect2(-6, -6.5, 12, 13)

var _enemies: ObjectPool
var _player_bullets: ObjectPool
var _enemy_bullets: ObjectPool
var _wave_time := 0.0
var _wave_kills := 0
var _wave_hits := 0
var _hitstop_left := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0

@onready var player: PlayerController = %Player
@onready var spawner: EnemySpawner = %EnemySpawner
@onready var scroller: WorldScroller = %WorldScroller
@onready var vfx: Vfx = %Vfx
@onready var audio: AudioSynth = console.audio
@onready var sticks: DualStickInput = %DualStickInput
@onready var _entities: Node3D = %Entities
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	scroller.build()
	vfx.build()
	_enemies = ObjectPool.new(_make_enemy, _entities, MAX_ENEMIES, false)
	_player_bullets = ObjectPool.new(_make_projectile.bind(true), _entities, MAX_PLAYER_BULLETS, true)
	_enemy_bullets = ObjectPool.new(_make_projectile.bind(false), _entities, MAX_ENEMY_BULLETS, true)
	player.setup(self)
	console.picture.size_changed.connect(_fit_camera)
	_fit_camera()
	_set_state(State.MAIN_MENU)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 2.4, 0.0)
	var shake := _trauma * _trauma * 0.45
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MAIN_MENU:
		scroller.step(scroll_speed() * delta)
		player.march(delta)
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	if _hitstop_left > 0.0:
		_hitstop_left -= delta
		return
	elapsed += delta
	_wave_time += delta
	distance += scroll_speed() * delta
	scroller.step(scroll_speed() * delta)
	player.step(delta)
	spawner.step(delta)
	for pool: ObjectPool in [_enemies, _player_bullets, _enemy_bullets]:
		for i in range(pool.active.size() - 1, -1, -1):
			var node := pool.active[i]
			if not node.step(delta):
				if node == commander:
					_clear_commander(node as EnemyAI)
				pool.release(node)
	if player.hp <= 0:
		_end_run()
	elif _wave_time >= WAVE_DURATION or _wave_kills >= wave_kill_target():
		_clear_wave()


func enemies() -> Array[Node]:
	return _enemies.active


# how far from the middle units may stand at this depth
func half_width(z: float) -> float:
	return minf(view.size.x * 0.5 - 0.6, scroller.walk_limit(z))


func wave_progress() -> float:
	return maxf(_wave_time / WAVE_DURATION, float(_wave_kills) / wave_kill_target())


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return kill_score + int(distance)


func scroll_speed() -> float:
	return 2.6 + minf(elapsed * 0.004, 1.2)


# how hard enemies are. a clean streak runs ahead of the wave number, by a share
# of it so that early waves stay gentle
func threat() -> float:
	return wave + minf(streak, wave * STREAK_SHARE)


func wave_kill_target() -> int:
	return 12 + wave * 4


func press_start() -> void:
	match state:
		State.MAIN_MENU, State.GAME_OVER:
			start_run()
		State.PLAYING:
			set_paused(not paused)


func suspend() -> void:
	set_paused(true)


func go_back() -> bool:
	if state == State.PLAYING and not paused:
		set_paused(true)
		return true
	return state == State.UPGRADE_SELECT


func start_run() -> void:
	if state != State.MAIN_MENU and state != State.GAME_OVER:
		return
	for pool: ObjectPool in [_enemies, _player_bullets, _enemy_bullets]:
		pool.release_all()
	vfx.reset()
	elapsed = 0.0
	distance = 0.0
	kills = 0
	kill_score = 0
	is_new_best = false
	streak = 0
	_hitstop_left = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	commander = null
	player.reset()
	sticks.reset()
	spawner.reset()
	audio.play(&"upgrade")
	_set_state(State.PLAYING)
	_begin_wave(1)


func choose_upgrade(index: int) -> void:
	if state != State.UPGRADE_SELECT or index < 0 or index >= upgrade_options.size():
		return
	UpgradeSystem.apply(upgrade_options[index], player)
	audio.play(&"upgrade")
	_ease_in_left = EASE_IN_TIME
	_set_state(State.PLAYING)
	_begin_wave(wave + 1)


func set_paused(value: bool) -> void:
	if paused == value or (value and state != State.PLAYING):
		return
	paused = value
	sticks.reset()
	player.idle()
	vfx.set_frozen(value)
	scroller.set_frozen(value)
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


func spawn_enemy(kind: MeshFactory.Kind, at: Vector3, hp: int) -> EnemyAI:
	var enemy := _enemies.acquire() as EnemyAI
	if enemy != null:
		if enemy == commander:
			_clear_commander(enemy)
		enemy.activate(kind, at, hp)
		if kind == MeshFactory.Kind.COMMANDER:
			commander = enemy
	return enemy


func fire_player_bullet(from: Vector3, direction: Vector3, speed: float, damage: int) -> void:
	(_player_bullets.acquire() as Projectile).launch(from, direction, speed, damage)


func fire_enemy_bullet(from: Vector3, direction: Vector3, speed: float) -> void:
	(_enemy_bullets.acquire() as Projectile).launch(from, direction, speed, 1)


func on_enemy_killed(enemy: EnemyAI) -> void:
	if enemy == commander:
		_clear_commander(enemy)
	kills += 1
	_wave_kills += 1
	kill_score += enemy.score
	var at := enemy.position + Vector3.UP * COMBAT_HEIGHT
	if enemy.kind == MeshFactory.Kind.COMMANDER:
		vfx.burst(at, Color("ffb030"), 1.9)
		vfx.burst(at, MeshFactory.debris(enemy.kind), 1.3)
		audio.play(&"explosion")
		_trauma = 1.0
		_hitstop_left = HITSTOP
	else:
		vfx.burst(at, MeshFactory.debris(enemy.kind))
		audio.play(&"kill")


func on_player_hurt() -> void:
	_wave_hits += 1
	streak = 0
	_trauma = minf(_trauma + 0.65, 1.0)
	audio.play(&"hurt")
	player_hurt.emit()


func _clear_commander(enemy: EnemyAI) -> void:
	if enemy != commander:
		return
	commander = null
	for other: EnemyAI in _enemies.active:
		if other != enemy and other.alive and other.kind == MeshFactory.Kind.COMMANDER:
			commander = other
			break


func _begin_wave(number: int) -> void:
	wave = number
	_wave_time = 0.0
	_wave_kills = 0
	_wave_hits = 0
	spawner.begin_wave(number)
	if number > 1 and is_new_place(number):
		scroller.travel()
	wave_started.emit(number)


# right after a commander falls
static func is_new_place(number: int) -> bool:
	return number % WAVES_PER_PLACE == 1


func _clear_wave() -> void:
	streak_bonus = 0
	if _wave_hits == 0:
		streak = mini(streak + 1, STREAK_MAX)
		streak_bonus = STREAK_SCORE * wave * streak
		kill_score += streak_bonus
	_enemy_bullets.release_all()
	upgrade_options = UpgradeSystem.draft(player, wave)
	player.idle()
	for enemy: EnemyAI in _enemies.active:
		enemy.settle()
	_set_state(State.UPGRADE_SELECT)


func _end_run() -> void:
	console.save.meta_currency += score() / 100
	is_new_best = console.save.record(id, score())
	player.idle()
	player.visible = false
	vfx.burst(player.position + Vector3.UP * COMBAT_HEIGHT, MeshFactory.accent(MeshFactory.Kind.PLAYER), 1.6)
	_trauma = 1.0
	audio.play(&"explosion")
	audio.play(&"game_over")
	_set_state(State.GAME_OVER)


func _set_state(next: State) -> void:
	state = next
	state_changed.emit(next)


func _fit_camera() -> void:
	var size := Vector2(console.picture.size)
	if size.x < 1.0 or size.y < 1.0:
		return
	var aspect := size.x / size.y
	# never show less than VIEW_SIZE units on either screen axis
	var height := VIEW_SIZE * maxf(1.0, 1.0 / aspect)
	_camera.size = height
	_camera.rotation.x = -CAMERA_PITCH
	_camera.position = Vector3(0, COMBAT_HEIGHT, 0) \
			+ Vector3(0, sin(CAMERA_PITCH), cos(CAMERA_PITCH)) * CAMERA_DISTANCE
	var extent := Vector2(height * aspect, height / sin(CAMERA_PITCH))
	# the status strip covers the top of the picture
	var covered := GameHud.STRIP_HEIGHT / size.y * extent.y
	view = Rect2(-extent * 0.5 + Vector2(0, covered), extent - Vector2(0, covered))
	if state == State.PLAYING or state == State.UPGRADE_SELECT:
		player.clamp_to_view()
	else:
		player.recenter()


func _make_enemy() -> Node:
	var enemy: EnemyAI = EnemyScene.instantiate()
	enemy.setup(self)
	return enemy


func _make_projectile(from_player: bool) -> Node:
	var projectile: Projectile = ProjectileScene.instantiate()
	projectile.setup(self, from_player)
	return projectile
