class_name YardPlaces
extends RefCounted

# where the yards lie, in travelling order

const P := MeshFactory.Prop

# near: small props, far: big ones that keep their distance from the rails. numbers are weights,
# fill is the chance a slot is used. sea: water on the right with its own props.
# lamps: colour of the ground under a lamp. a night is dark because of its ground, not of its light,
# or the toys would lose their colours
const ALL: Array[Dictionary] = [
	{
		"name": "GREEN HALT", "sun": Color(1, 0.95, 0.82), "ambient": Color(0.74, 0.79, 0.82),
		"ground": Color("5f7040"), "verge": Color("6f7146"), "bed": Color("7d7464"),
		"near": {P.BUSH: 4, P.FENCE: 2, P.STUMP: 1, P.HAY: 2}, "far": {P.OAK: 6, P.COTTAGE: 2, P.WINDMILL: 1}, "fill": 0.8,
	},
	{
		"name": "TIN WORKS", "sun": Color(1, 0.91, 0.78), "ambient": Color(0.72, 0.74, 0.78),
		"ground": Color("716a60"), "verge": Color("7a6e5f"), "bed": Color("5f5a55"),
		"near": {P.RUBBLE: 2, P.LAMP: 3, P.SANDBAGS: 1}, "far": {P.CONTAINERS: 4, P.SHOP: 3, P.TOWER: 2}, "fill": 0.9,
	},
	{
		"name": "THE DOCKS", "sun": Color(1, 0.96, 0.86), "ambient": Color(0.74, 0.8, 0.86), "sea": true,
		"ground": Color("8a8478"), "verge": Color("857a68"), "bed": Color("6f6a63"),
		"near": {P.LAMP: 3, P.BOAT: 1, P.SANDBAGS: 1}, "far": {P.CONTAINERS: 5, P.HARBOR_CRANE: 3, P.SHOP: 1}, "fill": 0.8,
		"wet": {P.BUOY: 2, P.TRAWLER: 3, P.BOAT: 2},
	},
	{
		"name": "NIGHT CITY", "sun": Color(0.8, 0.82, 0.94), "ambient": Color(0.66, 0.67, 0.78), "lamps": Color("b8935a"),
		"ground": Color("35343f"), "verge": Color("3d3b45"), "bed": Color("423f45"),
		"near": {P.LAMP: 6, P.FENCE: 1}, "far": {P.TOWER: 5, P.SHOP: 4}, "fill": 1.0,
	},
	{
		"name": "SNOW DEPOT", "sun": Color(0.96, 0.97, 1.0), "ambient": Color(0.77, 0.81, 0.89), "air": Color("dfe6ee"),
		"ground": Color("9aa0a5"), "verge": Color("8b9196"), "bed": Color("6d6f73"),
		"near": {P.SNOW_ROCK: 4, P.STUMP: 1, P.FENCE: 1}, "far": {P.SNOW_PINE: 7, P.CABIN: 2}, "fill": 0.9,
	},
]
const WATER := Color("35626f")
