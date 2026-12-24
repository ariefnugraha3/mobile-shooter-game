class_name RallyPlaces
extends RefCounted

# the country the rally runs through, in driving order

const P := MeshFactory.Prop

# near: props within reach of the headlights, far: behind them. numbers are weights,
# fill is the chance a slot is used, rise is how high the land climbs away from the road
const ALL: Array[Dictionary] = [
	{
		"name": "COAST", "sky": Color("8fb0ba"), "ridge": Color("6f93a0"), "road": Color("5f5d5a"),
		"sun": Color(1, 0.95, 0.84), "ambient": Color(0.74, 0.8, 0.86), "rise": 5.0, "sea": true,
		"ground": Color("8e7e58"), "verge": Color("83754f"),
		"near": {P.PALM: 5, P.ROCK: 2, P.BUSH: 2}, "near_fill": 0.5,
		"far": {P.PALM: 3, P.COTTAGE: 1, P.ROCK: 2}, "far_fill": 0.5,
	},
	{
		"name": "FOREST", "sky": Color("8a9c8c"), "ridge": Color("5d7463"), "road": Color("585855"),
		"sun": Color(0.95, 0.96, 0.8), "ambient": Color(0.66, 0.77, 0.75), "rise": 9.0,
		"ground": Color("3f5331"), "verge": Color("55592f"),
		"near": {P.PINE: 4, P.OAK: 4, P.BUSH: 2}, "near_fill": 0.8,
		"far": {P.PINE: 5, P.OAK: 3}, "far_fill": 1.0,
	},
	{
		"name": "CANYON", "sky": Color("c0a582"), "ridge": Color("9a7354"), "road": Color("6a6058"),
		"sun": Color(1, 0.9, 0.72), "ambient": Color(0.8, 0.76, 0.76), "rise": 15.0,
		"ground": Color("927050"), "verge": Color("83734c"),
		"near": {P.CACTUS: 4, P.SANDSTONE: 3}, "near_fill": 0.45,
		"far": {P.MESA: 4, P.COLUMN: 1, P.CACTUS: 1}, "far_fill": 0.7,
	},
	{
		"name": "SNOWLAND", "sky": Color("aab4bd"), "ridge": Color("8593a0"), "road": Color("64686d"),
		"sun": Color(0.97, 0.97, 1.0), "ambient": Color(0.77, 0.81, 0.89), "rise": 11.0,
		"ground": Color("9aa0a5"), "verge": Color("868c92"),
		"near": {P.SNOW_PINE: 6, P.SNOW_ROCK: 2}, "near_fill": 0.65,
		"far": {P.SNOW_PINE: 6, P.CABIN: 1}, "far_fill": 0.9,
		"air": Color("dfe6ee"),
	},
	{
		"name": "CITY", "sky": Color("8d8898"), "ridge": Color("666376"), "road": Color("4b4d52"),
		"sun": Color(0.97, 0.9, 0.84), "ambient": Color(0.72, 0.75, 0.84), "rise": 0.0,
		"ground": Color("66625b"), "verge": Color("716e67"),
		"near": {P.LAMP: 4, P.RUBBLE: 1}, "near_fill": 0.5,
		"far": {P.TOWER: 5, P.SHOP: 3}, "far_fill": 1.0,
	},
	{
		"name": "FARMLAND", "sky": Color("a9ab8f"), "ridge": Color("7c8764"), "road": Color("626059"),
		"sun": Color(1, 0.94, 0.78), "ambient": Color(0.75, 0.78, 0.82), "rise": 4.0,
		"ground": Color("7f7743"), "verge": Color("576b38"),
		"near": {P.HAY: 3, P.FENCE: 4, P.OAK: 2}, "near_fill": 0.6,
		"far": {P.COTTAGE: 2, P.HAY: 3, P.OAK: 3}, "far_fill": 0.6,
	},
]
