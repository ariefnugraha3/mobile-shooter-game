class_name CargoPlaces
extends RefCounted

# the ports along the route, in sailing order, and what is stamped on the crates that go there

const P := MeshFactory.Prop
# one per port, colour alone would not do
const SYMBOLS := [
	["#######", "#######", "##...##", "##...##", "##...##", "#######", "#######"],
	["..###..", ".#####.", "#######", "#######", "#######", ".#####.", "..###.."],
	["..###..", "..###..", "#######", "#######", "#######", "..###..", "..###.."],
	["...#...", "...#...", "..###..", "..###..", ".#####.", ".#####.", "#######"],
	["...#...", "..###..", ".##.##.", "##...##", ".##.##.", "..###..", "...#..."],
	["##.....", "##.....", "##.##..", "##.##..", "##.##.#", "##.##.#", "##.##.#"],
]

# near: on the quay, far: behind it, afloat: between the ship and the shore. numbers are weights,
# fill is the chance a slot is used, rise is how high the land climbs
const ALL: Array[Dictionary] = [
	{
		"name": "DOCKLANDS", "stamp": Color("dfa032"), "sky": Color("93a3aa"), "ridge": Color("6f7d86"), "sea": Color("35606c"),
		"sun": Color(1, 0.94, 0.82), "ambient": Color(0.73, 0.79, 0.86), "rise": 1.5,
		"shore": Color("6f6d68"), "ground": Color("6a6658"),
		"near": {P.HARBOR_CRANE: 3, P.CONTAINERS: 4}, "near_fill": 0.8,
		"far": {P.SHOP: 3, P.TOWER: 1, P.CONTAINERS: 2}, "far_fill": 0.8,
		"afloat": {P.TRAWLER: 2, P.BUOY: 2}, "afloat_fill": 0.3,
	},
	{
		"name": "PALM ISLES", "stamp": Color("5da850"), "sky": Color("93b2b6"), "ridge": Color("6c9494"), "sea": Color("3b7680"),
		"sun": Color(1, 0.96, 0.84), "ambient": Color(0.75, 0.81, 0.85), "rise": 5.0,
		"shore": Color("93825b"), "ground": Color("5f6f3c"),
		"near": {P.PALM: 5, P.ROCK: 1}, "near_fill": 0.8,
		"far": {P.PALM: 4, P.BUSH: 2, P.COTTAGE: 1}, "far_fill": 0.7,
		"afloat": {P.BOAT: 2, P.ROCK: 1}, "afloat_fill": 0.3,
	},
	{
		"name": "OLD HARBOR", "stamp": Color("d8562f"), "sky": Color("b09c86"), "ridge": Color("8a7468"), "sea": Color("48626a"),
		"sun": Color(1, 0.88, 0.7), "ambient": Color(0.8, 0.75, 0.76), "rise": 5.0,
		"shore": Color("7d7566"), "ground": Color("6f7043"),
		"near": {P.COTTAGE: 5, P.LIGHTHOUSE: 2}, "near_fill": 0.75,
		"far": {P.COTTAGE: 4, P.OAK: 3}, "far_fill": 0.8,
		"afloat": {P.TRAWLER: 3, P.BUOY: 1}, "afloat_fill": 0.35,
	},
	{
		"name": "FJORD", "stamp": Color("8c5fc4"), "sky": Color("8b9c9a"), "ridge": Color("60757a"), "sea": Color("2f5560"),
		"sun": Color(0.95, 0.97, 0.9), "ambient": Color(0.69, 0.78, 0.82), "rise": 17.0,
		"shore": Color("62645f"), "ground": Color("47583a"),
		"near": {P.PINE: 5, P.ROCK: 2, P.CABIN: 1}, "near_fill": 0.8,
		"far": {P.PINE: 1}, "far_fill": 1.0,
		"afloat": {P.ROCK: 2, P.TRAWLER: 1}, "afloat_fill": 0.25,
	},
	{
		"name": "ICE BAY", "stamp": Color("3fa7bd"), "sky": Color("a3afb8"), "ridge": Color("8291a0"), "sea": Color("41636f"),
		"sun": Color(0.96, 0.97, 1.0), "ambient": Color(0.76, 0.81, 0.89), "rise": 8.0,
		"shore": Color("8f989e"), "ground": Color("9aa2a8"),
		"near": {P.SNOW_ROCK: 3, P.SNOW_PINE: 2, P.CABIN: 1}, "near_fill": 0.7,
		"far": {P.SNOW_PINE: 4, P.ICEBERG: 1}, "far_fill": 0.7,
		"afloat": {P.ICEBERG: 1}, "afloat_fill": 0.5, "air": Color("dfe6ee"),
	},
	{
		"name": "BIG CITY", "stamp": Color("d9789a"), "sky": Color("8f8798"), "ridge": Color("655f74"), "sea": Color("3c5262"),
		"sun": Color(0.98, 0.88, 0.8), "ambient": Color(0.73, 0.74, 0.84), "rise": 0.5,
		"shore": Color("67645f"), "ground": Color("5d5b58"),
		"near": {P.SHOP: 3, P.TOWER: 3, P.CONTAINERS: 1}, "near_fill": 0.9,
		"far": {P.TOWER: 1}, "far_fill": 1.0,
		"afloat": {P.TRAWLER: 1, P.BUOY: 1}, "afloat_fill": 0.25,
	},
]
