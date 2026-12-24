class_name TrapezeStreet
extends KiteStreet

# goes wherever the acrobat goes, a little back as well

var goal := 0.0


func _init() -> void:
	places = TrapezePlaces.ALL


func _pace(delta: float) -> float:
	return (goal - distance) * 6.5 if delta > 0.0 else 0.0


func _mesh(kind: int) -> ArrayMesh:
	match kind:
		TrapezePlaces.TENT:
			return DinerFactory.tent()
		TrapezePlaces.BIG_WHEEL:
			return DinerFactory.big_wheel()
	return super(kind)
