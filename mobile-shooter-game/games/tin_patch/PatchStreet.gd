extends Street

# roadside backdrop behind the tire shop. drives smoothly to the next district every 6 fixes

const GARLAND_Z := -8.4

var _garlands: Dictionary[Chunk, MeshInstance3D] = {}


func _init() -> void:
	places = PatchPlaces.ALL


func _furnish(chunk: Chunk, _number: int) -> void:
	var garland := MeshInstance3D.new()
	garland.mesh = PatchFactory.garland(CHUNK_WIDTH)
	garland.material_override = MaterialFactory.lit()
	garland.position = Vector3(0, GROUND_Y, GARLAND_Z)
	chunk.add_child(garland)
	var lamps := MeshInstance3D.new()
	lamps.mesh = PatchFactory.garland_lamps(CHUNK_WIDTH)
	lamps.material_override = MaterialFactory.unshaded_vertex()
	garland.add_child(lamps)
	_garlands[chunk] = garland


func _dress(chunk: Chunk, place: Dictionary) -> void:
	_garlands[chunk].visible = place.has("is_night")


func _mesh(kind: int) -> ArrayMesh:
	return PatchFactory.tent() if kind == PatchPlaces.TENT else super(kind)
