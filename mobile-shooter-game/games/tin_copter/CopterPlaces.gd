class_name CopterPlaces
extends RefCounted

# what lies under water, in travelling order

const P := MeshFactory.Prop
const F := CopterFactory.Form
const T := CopterFactory.Tower

# far: props on the hills, wet: what still looks out of the water along the edge. numbers are weights
const ALL: Array[Dictionary] = [
	{
		"name": "VILLAGE", "sky": Color("98a9a6"), "water": Color("3a6c80"), "shore": Color("6d6a48"), "ground": Color("5c6f3c"),
		"sun": Color(1, 0.95, 0.84), "ambient": Color(0.73, 0.79, 0.84), "rise": 4.0,
		"far": {P.OAK: 5, P.HAY: 2, P.COTTAGE: 1, P.WINDMILL: 1}, "wet": {P.OAK: 5, P.FENCE: 1},
		"form": F.HIP, "walls": [Color("a3967c"), Color("8d7a62")], "roofs": [Color("8a4a38"), Color("7a5540")],
		"glass": Color("33424a"), "tower": T.WINDMILL,
	},
	{
		"name": "HARBOUR", "sky": Color("93a4ae"), "water": Color("3a6276"), "shore": Color("6e6c64"), "ground": Color("787468"),
		"sun": Color(0.97, 0.96, 0.92), "ambient": Color(0.72, 0.79, 0.87), "rise": 1.5,
		"far": {P.CONTAINERS: 5, P.HARBOR_CRANE: 3, P.SHOP: 1}, "wet": {P.BUOY: 3, P.TRAWLER: 2, P.BOAT: 1},
		"form": F.SHED, "walls": [Color("5f7a80"), Color("8c5a44")], "roofs": [Color("7f8a8a"), Color("a08c62")],
		"glass": Color("2c363c"), "tower": T.CRANE, "rain": true,
	},
	{
		"name": "PINE VALLEY", "sky": Color("8fa3a3"), "water": Color("38707a"), "shore": Color("6a655a"), "ground": Color("4a6138"),
		"sun": Color(1, 0.96, 0.86), "ambient": Color(0.7, 0.78, 0.82), "rise": 15.0,
		"far": {P.PINE: 7, P.ROCK: 2, P.CABIN: 1}, "wet": {P.PINE: 5, P.ROCK: 3},
		"form": F.HIP, "walls": [Color("7a5a3e"), Color("6a5140")], "roofs": [Color("52684c"), Color("5c5a56")],
		"glass": Color("c2a45a"), "tower": T.PINE,
	},
	{
		"name": "OLD TOWN", "sky": Color("b0a398"), "water": Color("4c6a78"), "shore": Color("7d7060"), "ground": Color("7a7056"),
		"sun": Color(1, 0.9, 0.74), "ambient": Color(0.75, 0.74, 0.8), "rise": 5.0,
		"far": {P.TOWER: 3, P.SHOP: 3, P.OAK: 2, P.RUIN: 1}, "wet": {P.LAMP: 3, P.OAK: 2, P.RUIN: 1},
		"form": F.HIP, "walls": [Color("b08a5c"), Color("9c6f5c")], "roofs": [Color("6d5048"), Color("905a3c")],
		"glass": Color("3c3a40"), "tower": T.CHURCH, "rain": true,
	},
	{
		"name": "NIGHT CITY", "sky": Color("343b50"), "water": Color("28394c"), "shore": Color("3c3f4a"), "ground": Color("3a3f4c"),
		"sun": Color(0.78, 0.82, 1.0), "ambient": Color(0.68, 0.7, 0.88), "rise": 1.0,
		"far": {P.TOWER: 6, P.SHOP: 2, P.LAMP: 1}, "wet": {P.LAMP: 4, P.RUBBLE: 1},
		"form": F.FLAT, "walls": [Color("5a5f70"), Color("66566a")], "roofs": [Color("787c88"), Color("6c7482")],
		"glass": Color("d0b35e"), "tower": T.MAST,
	},
]
