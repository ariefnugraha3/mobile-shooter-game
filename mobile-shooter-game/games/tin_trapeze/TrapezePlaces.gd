class_name TrapezePlaces
extends RefCounted

# what the circus hangs its bars over, in travelling order. an entry has what Street needs, and
# the colour of the clouds

const P := MeshFactory.Prop
# not one of the shared props
const TENT := 1000
const BIG_WHEEL := 1001

const ALL: Array[Dictionary] = [
	{
		"name": "FAIRGROUND", "sky": Color("9ab4c0"), "ridge": Color("728c96"), "sun": Color(1, 0.95, 0.82), "ambient": Color(0.76, 0.79, 0.83),
		"road": Color("a08a62"), "ground": Color("707a45"), "rise": 0.8, "cloud": Color("a9bac0"),
		"near": {P.LAMP: 2, P.FENCE: 3}, "near_fill": 0.5, "far": {TENT: 6, BIG_WHEEL: 1, P.OAK: 2}, "far_fill": 0.85,
	},
	{
		"name": "ROOFTOPS", "sky": Color("b99886"), "ridge": Color("77636a"), "sun": Color(1, 0.86, 0.7), "ambient": Color(0.77, 0.72, 0.76),
		"road": Color("6d6562"), "ground": Color("645a58"), "rise": 0.0, "cloud": Color("c4a694"),
		"near": {P.LAMP: 3, P.SIGNPOST: 1}, "near_fill": 0.5, "far": {P.TOWER: 5, P.SHOP: 4}, "far_fill": 1.0,
	},
	{
		"name": "HARBOUR", "sky": Color("90b2bc"), "ridge": Color("6a93a1"), "sun": Color(1, 0.95, 0.85), "ambient": Color(0.74, 0.8, 0.86),
		"road": Color("857f77"), "ground": Color("8b8375"), "rise": 0.0, "sea": true, "cloud": Color("a6bac0"),
		"near": {P.CONTAINERS: 3, P.LAMP: 1}, "near_fill": 0.5, "far": {P.TRAWLER: 4, P.BUOY: 1, P.LIGHTHOUSE: 1}, "far_fill": 0.6,
	},
	{
		"name": "PALM BAY", "sky": Color("9fbba9"), "ridge": Color("5f8a72"), "sun": Color(1, 0.95, 0.78), "ambient": Color(0.75, 0.81, 0.79),
		"road": Color("a48f60"), "ground": Color("5f7c40"), "rise": 5.0, "cloud": Color("adbbae"),
		"near": {P.PALM: 4, P.BUSH: 3}, "near_fill": 0.75, "far": {P.PALM: 7, P.CABIN: 1, P.ROCK: 1}, "far_fill": 0.95,
	},
	{
		"name": "NIGHT FAIR", "sky": Color("2d2f52"), "ridge": Color("20223f"), "sun": Color(0.92, 0.86, 0.94), "ambient": Color(0.74, 0.72, 0.84),
		"road": Color("45414c"), "ground": Color("3a3946"), "rise": 0.0, "cloud": Color("3f4166"),
		"near": {P.LAMP: 4}, "near_fill": 0.5, "far": {TENT: 5, P.SHOP: 1, BIG_WHEEL: 1}, "far_fill": 0.9,
	},
]
