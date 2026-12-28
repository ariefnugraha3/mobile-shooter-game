class_name Vfx
extends Node3D

const SPARKS := 20
const BURSTS := 14

var _sparks: ObjectPool
var _bursts: ObjectPool
var _timers: Dictionary = {}
var _frozen := false


func build() -> void:
	set_process(false)
	var scale := GraphicsQuality.active_particle_scale()
	var spark_cap := maxi(8, roundi(SPARKS * clampf(scale + 0.35, 0.5, 1.0)))
	var burst_cap := maxi(6, roundi(BURSTS * clampf(scale + 0.35, 0.5, 1.0)))
	_sparks = ObjectPool.new(_make_emitter.bind(7, 0.09, 0.22, 5.0), self, spark_cap, true)
	_bursts = ObjectPool.new(_make_emitter.bind(18, 0.17, 0.5, 6.5), self, burst_cap, true)


func _process(delta: float) -> void:
	if _frozen:
		return
	var any_alive := false
	for pool: ObjectPool in [_sparks, _bursts]:
		for i in range(pool.active.size() - 1, -1, -1):
			var emitter := pool.active[i] as CPUParticles3D
			var left := float(_timers.get(emitter, 0.0)) - delta
			if left <= 0.0:
				emitter.visible = false
				emitter.emitting = false
				_timers.erase(emitter)
				pool.release(emitter)
			else:
				_timers[emitter] = left
				any_alive = true
	if not any_alive:
		set_process(false)


func spark(at: Vector3, color: Color, size := 1.0) -> void:
	_emit(_sparks, at, color, size)


func burst(at: Vector3, color: Color, size := 1.0) -> void:
	_emit(_bursts, at, color, size)


func reset() -> void:
	_timers.clear()
	set_process(false)
	for pool: ObjectPool in [_sparks, _bursts]:
		for emitter: CPUParticles3D in pool.active:
			emitter.visible = false
			emitter.emitting = false
		pool.release_all()


func set_frozen(frozen: bool) -> void:
	_frozen = frozen
	for pool: ObjectPool in [_sparks, _bursts]:
		for emitter: CPUParticles3D in pool.active:
			emitter.speed_scale = 0.0 if frozen else 1.0


func _emit(pool: ObjectPool, at: Vector3, color: Color, size: float) -> void:
	var emitter := pool.acquire() as CPUParticles3D
	emitter.position = at
	emitter.color = color
	emitter.scale_amount_min = 0.6 * size
	emitter.scale_amount_max = 1.3 * size
	emitter.speed_scale = 0.0 if _frozen else 1.0
	emitter.visible = true
	emitter.restart()
	_timers[emitter] = emitter.lifetime + 0.06
	if not is_processing():
		set_process(true)


func _make_emitter(amount: int, size: float, lifetime: float, speed: float) -> CPUParticles3D:
	var emitter := CPUParticles3D.new()
	emitter.emitting = false
	emitter.one_shot = true
	emitter.explosiveness = 1.0
	emitter.amount = maxi(2, roundi(amount * GraphicsQuality.active_particle_scale()))
	emitter.lifetime = lifetime
	emitter.mesh = MeshFactory.cube(size)
	emitter.material_override = MaterialFactory.unshaded_vertex()
	emitter.direction = Vector3.UP
	emitter.spread = 85.0
	emitter.initial_velocity_min = speed * 0.4
	emitter.initial_velocity_max = speed
	emitter.gravity = Vector3(0, -14, 0)
	emitter.visible = false
	return emitter
