class_name CardView
extends SubViewport

# the animal somebody wants a picture of, shown doing it over and over

const SIZE := 58

const TAN_HALF_FOV := 0.23086819

var _animal := AnimalView.new()
var _camera := Camera3D.new()
var _clock := 0.0
var _last_kind := -1
var _last_act := -1


func _init() -> void:
	size = Vector2i(SIZE, SIZE)
	own_world_3d = true
	msaa_3d = Viewport.MSAA_DISABLED
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("6d8a92")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.78, 0.8, 0.84)
	world.environment.ambient_light_energy = 0.6
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.05
	add_child(sun)
	add_child(_animal)
	_camera.fov = 26.0
	add_child(_camera)


func show_wish(kind: Safari.Kind, act: Safari.Act, delta: float) -> void:
	_clock += delta
	if int(kind) != _last_kind or int(act) != _last_act:
		_last_kind = int(kind)
		_last_act = int(act)
		var size_now: Vector2 = Safari.SIZES[kind]
		var span := maxf(size_now.x, size_now.y) * (1.42 if act == Safari.Act.HOP else 1.16)
		_camera.position = Vector3(0, size_now.y * 0.55 + 0.1, span * 0.5 / TAN_HALF_FOV)
		_animal.take(kind)
	var is_busy := act != Safari.Act.ANY
	var lift := absf(sin(_clock * 6.5)) * 0.5 if act == Safari.Act.HOP else 0.0
	_animal.pose(Safari.Mood.ACT if is_busy else Safari.Mood.STAND, act, _clock, 1.0, lift, delta)
