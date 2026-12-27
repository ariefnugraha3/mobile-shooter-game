class_name Vfx
extends Node3D

const SPARKS := 20
const BURSTS := 14

var _sparks: ObjectPool
var _bursts: ObjectPool


func build() -> void:
	_sparks = ObjectPool.new(_make_emitter.bind(7, 0.09, 0.22, 5.0), self, SPARKS, true)
	_bursts = ObjectPool.new(_make_emitter.bind(18, 0.17, 0.5, 6.5), self, BURSTS, true)


func spark(at: Vector3, color: Color, size := 1.0) -> void:
	_emit(_sparks, at, color, size)


func burst(at: Vector3, color: Color, size := 1.0) -> void:
	_emit(_bursts, at, color, size)


func reset() -> void:
	for pool: ObjectPool in [_sparks, _bursts]:
		for emitter: CPUParticles3D in pool.active:
			emitter.visible = false
		pool.release_all()


func set_frozen(frozen: bool) -> void:
	for pool: ObjectPool in [_sparks, _bursts]:
		for emitter: CPUParticles3D in pool.active:
			emitter.speed_scale = 0.0 if frozen else 1.0


# never released during a run, the pool recycles the oldest emitter
func _emit(pool: ObjectPool, at: Vector3, color: Color, size: float) -> void:
	var emitter := pool.acquire() as CPUParticles3D
	emitter.position = at
	emitter.color = color
	emitter.scale_amount_min = 0.6 * size
	emitter.scale_amount_max = 1.3 * size
	emitter.speed_scale = 1.0
	emitter.visible = true
	emitter.restart()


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
