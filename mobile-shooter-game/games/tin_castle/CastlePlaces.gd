class_name CastlePlaces
extends RefCounted

# fields the castle rolls through, in travelling order. near: small props beside the field,
# far: big ones further out. sea: water along the right side

const P := MeshFactory.Prop

const ALL: Array[Dictionary] = [
	{
		"name": "MEADOW", "sky": Color("9fb4b0"), "sun": Color(1, 0.95, 0.82), "ambient": Color(0.75, 0.8, 0.82),
		"road": Color("83795a"), "ground": Color("61733f"), "rise": 0.8,
		"near": {P.BUSH: 4, P.HAY: 2, P.FENCE: 2, P.STUMP: 1}, "near_fill": 0.6, "far": {P.OAK: 6, P.COTTAGE: 2, P.WINDMILL: 1}, "far_fill": 0.8,
	},
	{
		"name": "DUNES", "sky": Color("c2ab88"), "sun": Color(1, 0.93, 0.76), "ambient": Color(0.8, 0.77, 0.76),
		"road": Color("a08a62"), "ground": Color("b3925c"), "rise": 1.5,
		"near": {P.CACTUS: 5, P.ROCK: 1}, "near_fill": 0.5, "far": {P.SANDSTONE: 4, P.MESA: 2, P.PALM: 2}, "far_fill": 0.6,
	},
	{
		"name": "SEASIDE", "sky": Color("94b4bd"), "sun": Color(1, 0.96, 0.86), "ambient": Color(0.75, 0.81, 0.87),
		"road": Color("96875f"), "ground": Color("8f8c5e"), "rise": 0.5, "sea": true,
		"near": {P.BUSH: 2, P.ROCK: 2, P.FENCE: 1}, "near_fill": 0.6, "far": {P.PALM: 6, P.COTTAGE: 2}, "far_fill": 0.7,
		"wet": {P.BUOY: 2, P.BOAT: 2, P.TRAWLER: 2},
	},
	{
		"name": "SNOW PASS", "sky": Color("a9b4bd"), "sun": Color(0.96, 0.97, 1.0), "ambient": Color(0.78, 0.82, 0.9),
		"road": Color("7f8387"), "ground": Color("9ba1a6"), "rise": 1.7,
		"near": {P.SNOW_ROCK: 4, P.STUMP: 1}, "near_fill": 0.6, "far": {P.SNOW_PINE: 8, P.CABIN: 1}, "far_fill": 0.9,
	},
	{
		"name": "OLD RUINS", "sky": Color("77718a"), "sun": Color(1, 0.86, 0.72), "ambient": Color(0.74, 0.72, 0.84),
		"road": Color("6c6458"), "ground": Color("59603f"), "rise": 0.7,
		"near": {P.RUBBLE: 4, P.COLUMN: 3, P.BUSH: 1}, "near_fill": 0.7, "far": {P.RUIN: 4, P.DEAD_TREE: 3, P.PINE: 3}, "far_fill": 0.8,
	},
]
const WATER := Color("35626f")
