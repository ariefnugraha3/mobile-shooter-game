class_name ParadeStreet
extends Street

# the way of the parade. it never stops, so new places come along at walking pace

var march := 0.0


func _init() -> void:
	places = BeatPlaces.ALL


func _pace(delta: float) -> float:
	return move_toward(speed, march, delta * 4.0)


func _mesh(kind: int) -> ArrayMesh:
	return BeatFactory.lanterns() if kind == BeatPlaces.LANTERNS else super(kind)
