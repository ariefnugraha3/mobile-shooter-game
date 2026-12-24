class_name KitePlaces
extends RefCounted

# where the becak stops to fly a kite, in travelling order. an entry has what Street needs

const P := MeshFactory.Prop

const ALL: Array[Dictionary] = [
	{
		"name": "KAMPUNG", "sky": Color("9dbac0"), "ridge": Color("6f8f86"), "sun": Color(1, 0.95, 0.82), "ambient": Color(0.76, 0.8, 0.82),
		"road": Color("8c7357"), "ground": Color("6c7a42"), "rise": 1.6, "cloud": Color("aebaba"),
		"near": {P.FENCE: 3, P.BUSH: 2, P.PALM: 2}, "near_fill": 0.6, "far": {P.COTTAGE: 5, P.PALM: 5}, "far_fill": 0.9,
	},
	{
		"name": "RICE FIELDS", "sky": Color("a6bba4"), "ridge": Color("6e8a66"), "sun": Color(1, 0.96, 0.8), "ambient": Color(0.77, 0.81, 0.78),
		"road": Color("7f7350"), "ground": Color("73853c"), "rise": 4.2, "cloud": Color("b2baa8"),
		"near": {P.REEDS: 5, P.HAY: 2}, "near_fill": 0.7, "far": {P.PALM: 3, P.HAY: 3, P.CABIN: 2, P.BUSH: 3}, "far_fill": 0.8,
	},
	{
		"name": "SEASIDE", "sky": Color("8fb6c2"), "ridge": Color("6795a4"), "sun": Color(1, 0.96, 0.86), "ambient": Color(0.75, 0.81, 0.87),
		"road": Color("a18c62"), "ground": Color("ad986a"), "rise": 0.0, "sea": true, "cloud": Color("a7bbc1"),
		"near": {P.PALM: 4, P.BOAT: 2}, "near_fill": 0.6, "far": {P.BOAT: 3, P.TRAWLER: 2, P.BUOY: 2, P.LIGHTHOUSE: 1}, "far_fill": 0.55,
	},
	{
		"name": "OLD TOWN", "sky": Color("b79c8a"), "ridge": Color("7f6a68"), "sun": Color(1, 0.88, 0.7), "ambient": Color(0.78, 0.74, 0.76),
		"road": Color("756a62"), "ground": Color("7a6e60"), "rise": 0.0, "cloud": Color("c4ab98"),
		"near": {P.LAMP: 3, P.SIGNPOST: 1}, "near_fill": 0.5, "far": {P.SHOP: 6, P.TOWER: 3, P.OAK: 1}, "far_fill": 1.0,
	},
	{
		"name": "DUSK HILLS", "sky": Color("585a80"), "ridge": Color("3d3f60"), "sun": Color(1, 0.82, 0.72), "ambient": Color(0.72, 0.7, 0.84),
		"road": Color("5c5258"), "ground": Color("4c5a48"), "rise": 6.0, "cloud": Color("777098"),
		"near": {P.LAMP: 2, P.BUSH: 3, P.ROCK: 1}, "near_fill": 0.55, "far": {P.PINE: 5, P.CABIN: 3, P.WINDMILL: 1}, "far_fill": 0.85,
	},
]
