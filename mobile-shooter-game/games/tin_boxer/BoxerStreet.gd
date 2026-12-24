extends Street

# the way the wagon with the ring takes


func _init() -> void:
	places = BoxerPlaces.ALL


func _mesh(kind: int) -> ArrayMesh:
	match kind:
		BoxerPlaces.TENT:
			return DinerFactory.tent()
		BoxerPlaces.FLOODLIGHT:
			return BoxerFactory.floodlight()
		BoxerPlaces.STAND:
			return BoxerFactory.stand()
		BoxerPlaces.TANK:
			return BoxerFactory.tank()
	return super(kind)
