class_name KiteStreet
extends Street

# the way of the becak, with clouds above it that the wind carries along

const CLOUDS := 7
const FAR := 17.0

var _clouds: Array[MeshInstance3D] = []
var _tone := StandardMaterial3D.new()


func _init() -> void:
	places = KitePlaces.ALL


func build(place: int) -> void:
	_tone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tone.vertex_color_use_as_albedo = true
	_tone.disable_fog = true
	for i in CLOUDS:
		var cloud := MeshInstance3D.new()
		cloud.mesh = KiteFactory.cloud(i % 3)
		cloud.material_override = _tone
		cloud.position = Vector3(lerpf(-FAR, FAR, (i + 0.5) / CLOUDS), 6.0 + fposmod(i * 7.3, 15.0), -42.0 - (i % 3) * 4.0)
		cloud.scale = Vector3.ONE * (1.3 + fposmod(i * 0.37, 0.8))
		add_child(cloud)
		_clouds.append(cloud)
	super(place)


func step(delta: float) -> void:
	super(delta)
	for i in CLOUDS:
		var cloud := _clouds[i]
		cloud.position.x -= (0.25 + (i % 3) * 0.12 + speed * 0.12) * delta
		if cloud.position.x < -FAR - 3.0:
			cloud.position.x += FAR * 2.0 + 6.0
	_tone.albedo_color = _mood(mix_at(distance), "cloud")
