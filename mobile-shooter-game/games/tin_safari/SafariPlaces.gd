class_name SafariPlaces
extends RefCounted

# where the jeep stops, in travelling order. an entry has what Street needs, the colour of the
# clouds and who lives there

const P := MeshFactory.Prop
const K := Safari.Kind

const ALL: Array[Dictionary] = [
	{
		"name": "GRASSLAND", "sky": Color("a3b8b4"), "ridge": Color("8b8a66"), "sun": Color(1, 0.93, 0.76), "ambient": Color(0.78, 0.79, 0.8),
		"road": Color("94794f"), "ground": Color("938445"), "rise": 1.4, "cloud": Color("a8b3ac"), "kinds": [K.ELEPHANT, K.GIRAFFE, K.LION],
		"near": {P.BUSH: 4, P.ROCK: 2, P.STUMP: 1}, "near_fill": 0.6, "far": {P.OAK: 5, P.DEAD_TREE: 2, P.BUSH: 1}, "far_fill": 0.6,
	},
	{
		"name": "OASIS", "sky": Color("b0ae92"), "ridge": Color("a3825c"), "sun": Color(1, 0.94, 0.78), "ambient": Color(0.8, 0.77, 0.74),
		"road": Color("a48a5c"), "ground": Color("ad8d5a"), "rise": 2.6, "cloud": Color("bdb69c"), "kinds": [K.CAMEL, K.CROCODILE, K.LION],
		"near": {P.SANDSTONE: 2, P.REEDS: 4, P.CACTUS: 1}, "near_fill": 0.55, "far": {P.PALM: 6, P.MESA: 2, P.CACTUS: 3}, "far_fill": 0.75,
	},
	{
		"name": "ICE SHELF", "sky": Color("99b0c0"), "ridge": Color("8299ac"), "sun": Color(0.97, 0.95, 0.93), "ambient": Color(0.77, 0.82, 0.89),
		"road": Color("97a1aa"), "ground": Color("a3adb5"), "rise": 2.0, "cloud": Color("a8b6c1"), "air": "snow", "kinds": [K.PENGUIN, K.BEAR, K.OWL],
		"near": {P.SNOW_ROCK: 5}, "near_fill": 0.5, "far": {P.ICEBERG: 6, P.SNOW_PINE: 3}, "far_fill": 0.7,
	},
	{
		"name": "JUNGLE", "sky": Color("88a88e"), "ridge": Color("4f7a58"), "sun": Color(1, 0.96, 0.78), "ambient": Color(0.73, 0.81, 0.75),
		"road": Color("75653f"), "ground": Color("52703a"), "rise": 1.8, "cloud": Color("9db29f"), "kinds": [K.TOUCAN, K.CROCODILE, K.ELEPHANT],
		"near": {P.BUSH: 4, P.REEDS: 3, P.STUMP: 1}, "near_fill": 0.7, "far": {P.PALM: 7, P.OAK: 4}, "far_fill": 1.0,
	},
	{
		"name": "NIGHT WOOD", "sky": Color("3b4666"), "ridge": Color("2b3550"), "sun": Color(0.86, 0.9, 1.0), "ambient": Color(0.73, 0.77, 0.9),
		"road": Color("51504e"), "ground": Color("43583f"), "rise": 2.2, "cloud": Color("505c80"), "kinds": [K.OWL, K.FOX, K.BEAR],
		"near": {P.STUMP: 3, P.BUSH: 3, P.ROCK: 2}, "near_fill": 0.6, "far": {P.PINE: 8, P.OAK: 2}, "far_fill": 1.0,
	},
]
