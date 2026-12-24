class_name BeatPlaces
extends RefCounted

# streets the parade walks through, in the order of Tunes.ALL. an entry has what Street needs

const P := MeshFactory.Prop
# not one of the shared props
const LANTERNS := 1000

const ALL: Array[Dictionary] = [
	{
		"name": "OLD SQUARE", "sky": Color("a9b0a6"), "ridge": Color("84897c"), "sun": Color(1, 0.94, 0.8), "ambient": Color(0.76, 0.78, 0.8),
		"road": Color("8b7f6b"), "ground": Color("7d7461"), "rise": 0.0,
		"near": {P.LAMP: 3, P.OAK: 2}, "near_fill": 0.5, "far": {P.SHOP: 5, P.COTTAGE: 3, P.OAK: 2}, "far_fill": 0.9,
	},
	{
		"name": "SEAFRONT", "sky": Color("97b8bf"), "ridge": Color("7299a5"), "sun": Color(1, 0.96, 0.85), "ambient": Color(0.75, 0.81, 0.87),
		"road": Color("99886a"), "ground": Color("a8946a"), "rise": 0.0, "sea": true,
		"near": {P.PALM: 4, P.LAMP: 1}, "near_fill": 0.6, "far": {P.TRAWLER: 3, P.BUOY: 2, P.BOAT: 2, P.LIGHTHOUSE: 1}, "far_fill": 0.6,
	},
	{
		"name": "MAIN STREET", "sky": Color("b79f8d"), "ridge": Color("7d6c6b"), "sun": Color(1, 0.88, 0.72), "ambient": Color(0.78, 0.74, 0.77),
		"road": Color("6b6665"), "ground": Color("777069"), "rise": 0.0,
		"near": {P.LAMP: 3, P.SIGNPOST: 1}, "near_fill": 0.5, "far": {P.SHOP: 5, P.TOWER: 4}, "far_fill": 1.0,
	},
	{
		"name": "LANTERN WAY", "sky": Color("2b2d4c"), "ridge": Color("1f2039"), "sun": Color(0.9, 0.86, 0.94), "ambient": Color(0.72, 0.7, 0.82),
		"road": Color("454250"), "ground": Color("383745"), "rise": 0.0,
		"near": {LANTERNS: 5}, "near_fill": 0.7, "far": {P.SHOP: 3, P.TOWER: 5}, "far_fill": 0.95,
	},
	{
		"name": "SNOW LANE", "sky": Color("a8b3bd"), "ridge": Color("8795a2"), "sun": Color(0.96, 0.97, 1.0), "ambient": Color(0.78, 0.82, 0.9), "air": true,
		"road": Color("878c91"), "ground": Color("9ca2a7"), "rise": 2.6,
		"near": {P.LAMP: 2, P.SNOW_PINE: 2}, "near_fill": 0.5, "far": {P.SNOW_PINE: 6, P.CABIN: 4}, "far_fill": 0.85,
	},
]
