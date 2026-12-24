class_name WaterPlaces
extends RefCounted

# the waters along the route, in the order the boat gets there

const P := MeshFactory.Prop
const F := FishBook.Kind

# half: from the middle to the bank. near: props on the bank, far: behind them, wet: in the water
# along the bank, or anywhere in open water. numbers are weights, fill is the chance a slot is used
const ALL: Array[Dictionary] = [
	{
		"name": "MILL POND", "sky": Color("9fb0a4"), "ridge": Color("70836f"), "water": Color("3f6a5e"),
		"sun": Color(1, 0.95, 0.82), "ambient": Color(0.74, 0.8, 0.82), "rise": 3.0, "half": 11.0,
		"shore": Color("75684a"), "ground": Color("5a6c38"),
		"near": {P.OAK: 4, P.BUSH: 3, P.FENCE: 2, P.WINDMILL: 1}, "near_fill": 0.75,
		"far": {P.COTTAGE: 2, P.OAK: 4, P.WINDMILL: 1, P.HAY: 2}, "far_fill": 0.8,
		"wet": {P.LILIES: 4, P.REEDS: 3}, "wet_fill": 0.8,
		"fish": {F.MINNOW: 4, F.PERCH: 4, F.CARP: 3},
	},
	{
		"name": "STONE RIVER", "sky": Color("9aa9a8"), "ridge": Color("6b7c80"), "water": Color("356874"),
		"sun": Color(0.97, 0.97, 0.88), "ambient": Color(0.72, 0.79, 0.84), "rise": 15.0, "half": 9.5,
		"shore": Color("6f6b60"), "ground": Color("4b5d36"),
		"near": {P.ROCK: 4, P.PINE: 4, P.STUMP: 1}, "near_fill": 0.8,
		"far": {P.PINE: 6, P.CABIN: 1}, "far_fill": 1.0,
		"wet": {P.ROCK: 1}, "wet_fill": 0.6,
		"fish": {F.MINNOW: 2, F.TROUT: 5, F.PERCH: 2, F.PIKE: 3},
	},
	{
		"name": "NIGHT MARSH", "sky": Color("4a5264"), "ridge": Color("394152"), "water": Color("2b4248"),
		"sun": Color(0.72, 0.8, 1.0), "ambient": Color(0.62, 0.68, 0.86), "rise": 1.0, "half": 10.0,
		"shore": Color("4d4a3a"), "ground": Color("414a30"),
		"near": {P.DEAD_TREE: 5, P.REEDS: 3, P.STUMP: 2}, "near_fill": 0.9,
		"far": {P.DEAD_TREE: 5, P.RUIN: 1}, "far_fill": 0.7,
		"wet": {P.REEDS: 4, P.LILIES: 2, P.STUMP: 1}, "wet_fill": 0.9,
		"fish": {F.EEL: 5, F.CATFISH: 3, F.PERCH: 2}, "air": Color("d9d070"),
	},
	{
		"name": "OPEN SEA", "sky": Color("93b0ba"), "ridge": Color("6d92a0"), "water": Color("306074"),
		"sun": Color(1, 0.95, 0.84), "ambient": Color(0.74, 0.8, 0.87), "rise": 0.5, "half": 44.0, "open": true,
		"shore": Color("8e7e58"), "ground": Color("7d7550"),
		"near": {P.PALM: 1}, "near_fill": 0.4,
		"far": {P.PALM: 1}, "far_fill": 0.4,
		"wet": {P.BUOY: 3, P.TRAWLER: 2, P.LIGHTHOUSE: 1, P.ROCK: 2}, "wet_fill": 0.5,
		"fish": {F.SWORDFISH: 3, F.PIKE: 1, F.TROUT: 3, F.PERCH: 2},
	},
	{
		"name": "ICE LAKE", "sky": Color("a7b2bb"), "ridge": Color("8593a0"), "water": Color("41687a"),
		"sun": Color(0.96, 0.97, 1.0), "ambient": Color(0.77, 0.81, 0.89), "rise": 9.0, "half": 12.0,
		"shore": Color("8c949a"), "ground": Color("9aa0a5"),
		"near": {P.SNOW_ROCK: 3, P.SNOW_PINE: 5}, "near_fill": 0.8,
		"far": {P.SNOW_PINE: 6, P.CABIN: 1}, "far_fill": 0.9,
		"wet": {P.ICEBERG: 1}, "wet_fill": 0.8,
		"fish": {F.TROUT: 3, F.PIKE: 3, F.CATFISH: 1, F.MINNOW: 2}, "air": Color("dfe6ee"),
	},
]
