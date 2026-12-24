class_name CentralPlaces
extends RefCounted

# the towns whose calls go through the cart, in travelling order. an entry has what Street needs,
# the colour of the clouds, the kind of house and the colour of the terraces they stand on

const P := MeshFactory.Prop

enum House { GABLE, DOME, CHALET, TOADSTOOL, TENEMENT }

const ALL: Array[Dictionary] = [
	{
		"name": "OLD HILL", "sky": Color("9ab8c2"), "ridge": Color("6f9080"), "sun": Color(1, 0.95, 0.82), "ambient": Color(0.76, 0.8, 0.84),
		"road": Color("96805c"), "ground": Color("6d7f44"), "rise": 3.0, "cloud": Color("a4b5b8"), "house": House.GABLE, "wall": Color("8a7a66"),
		"near": {P.FENCE: 3, P.BUSH: 3}, "near_fill": 0.6, "far": {P.OAK: 5, P.COTTAGE: 3, P.WINDMILL: 1}, "far_fill": 0.85,
	},
	{
		"name": "WHITE BAY", "sky": Color("8db4c4"), "ridge": Color("6897a6"), "sun": Color(1, 0.96, 0.86), "ambient": Color(0.75, 0.81, 0.88),
		"road": Color("a4926c"), "ground": Color("a89a70"), "rise": 0.0, "sea": true, "cloud": Color("a6bbc2"), "house": House.DOME, "wall": Color("998a70"),
		"near": {P.PALM: 3, P.BOAT: 2}, "near_fill": 0.5, "far": {P.BOAT: 3, P.TRAWLER: 2, P.LIGHTHOUSE: 1}, "far_fill": 0.5,
	},
	{
		"name": "TOADSTOOLS", "sky": Color("8fae96"), "ridge": Color("557a60"), "sun": Color(1, 0.95, 0.76), "ambient": Color(0.74, 0.81, 0.76),
		"road": Color("75674a"), "ground": Color("4f6b38"), "rise": 4.4, "cloud": Color("a3b6a4"), "house": House.TOADSTOOL, "wall": Color("5f6b45"),
		"near": {P.BUSH: 4, P.STUMP: 2}, "near_fill": 0.8, "far": {P.OAK: 5, P.PINE: 5}, "far_fill": 1.0,
	},
	{
		"name": "SNOW PASS", "sky": Color("a2b2c0"), "ridge": Color("7c90a4"), "sun": Color(0.98, 0.95, 0.92), "ambient": Color(0.78, 0.82, 0.88),
		"road": Color("8f9499"), "ground": Color("a2a8ae"), "rise": 6.0, "cloud": Color("aeb8c1"), "air": "snow", "house": House.CHALET, "wall": Color("77808a"),
		"near": {P.SNOW_ROCK: 2, P.LAMP: 1}, "near_fill": 0.5, "far": {P.SNOW_PINE: 7, P.CABIN: 1}, "far_fill": 0.95,
	},
	{
		"name": "NIGHT ROOFS", "sky": Color("333657"), "ridge": Color("252843"), "sun": Color(0.92, 0.88, 0.96), "ambient": Color(0.74, 0.73, 0.86),
		"road": Color("4a4752"), "ground": Color("43424e"), "rise": 0.0, "cloud": Color("464a70"), "house": House.TENEMENT, "wall": Color("57525e"),
		"near": {P.LAMP: 4}, "near_fill": 0.5, "far": {P.TOWER: 6, P.SHOP: 3}, "far_fill": 1.0,
	},
]
