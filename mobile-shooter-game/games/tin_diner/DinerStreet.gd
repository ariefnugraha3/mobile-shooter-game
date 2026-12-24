extends Street

# the road behind the food truck. at the fair it has tents, strings of lamps and a big wheel

const GARLAND_Z := -8.6
# one chunk in so many has a big wheel
const WHEEL_EVERY := 5
const WHEEL_Z := -23.0

# node of the chunk they stand on: what shows at the fair only
var _garlands: Dictionary[Chunk, MeshInstance3D] = {}
var _wheels: Dictionary[Chunk, MeshInstance3D] = {}


func _init() -> void:
	places = DinerPlaces.ALL


func step(delta: float) -> void:
	super(delta)
	for wheel: MeshInstance3D in _wheels.values():
		if wheel.visible:
			wheel.rotation.z -= delta * 0.25


func _furnish(chunk: Chunk, number: int) -> void:
	var garland := MeshInstance3D.new()
	garland.mesh = DinerFactory.garland(CHUNK_WIDTH)
	garland.material_override = MaterialFactory.lit()
	garland.position = Vector3(0, GROUND_Y, GARLAND_Z)
	chunk.add_child(garland)
	var lamps := MeshInstance3D.new()
	lamps.mesh = DinerFactory.garland_lamps(CHUNK_WIDTH)
	lamps.material_override = MaterialFactory.unshaded_vertex()
	garland.add_child(lamps)
	_garlands[chunk] = garland
	if number % WHEEL_EVERY == 0:
		var wheel := MeshInstance3D.new()
		wheel.mesh = DinerFactory.big_wheel()
		wheel.material_override = MaterialFactory.lit()
		wheel.position = Vector3(0, GROUND_Y + 5.6, WHEEL_Z)
		chunk.add_child(wheel)
		_wheels[chunk] = wheel


func _dress(chunk: Chunk, place: Dictionary) -> void:
	_garlands[chunk].visible = place.has("is_fair")
	if chunk in _wheels:
		_wheels[chunk].visible = place.has("is_fair")


func _mesh(kind: int) -> ArrayMesh:
	return DinerFactory.tent() if kind == DinerPlaces.TENT else super(kind)
