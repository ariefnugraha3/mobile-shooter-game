class_name Station
extends Node3D

# platform and stopping place. its own z runs back along the train, x to the right

const BOX_HALF := 1.5
const DRY := Color("efe6ce")
const HIT := Color("8fd05a")

# where the nose of the engine belongs
var stop_at := 0.0

var _box := MeshInstance3D.new()


func build() -> void:
	for mesh: ArrayMesh in [TrainFactory.platform(), TrainFactory.stop_board()]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = MaterialFactory.lit()
		add_child(node)
	_box.mesh = TrainFactory.stop_box(BOX_HALF)
	_box.position.y = 0.24
	add_child(_box)
	light(false)


func open(line: RailLine, s: float) -> void:
	stop_at = s
	position = line.at(s)
	basis = line.basis(s)
	light(false)


func light(is_hit: bool) -> void:
	_box.material_override = MaterialFactory.unshaded(HIT if is_hit else DRY)


# a place to stand on the platform, for the nth of those waiting
func spot(n: int) -> Vector3:
	return to_global(Vector3(TrainFactory.PLATFORM_X + 0.85 + (n % 2) * 0.75, TrainFactory.PLATFORM_Y, 4.6 + n * 1.1))
