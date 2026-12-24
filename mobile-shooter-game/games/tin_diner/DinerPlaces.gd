class_name DinerPlaces
extends RefCounted

# where the truck stops, in travelling order

const P := MeshFactory.Prop
# not one of the shared props
const TENT := 1000

# near: props along the kerb, far: behind them. numbers are weights, fill is the chance a slot is used.
# sea: water behind the road, with its own props afloat. rise is how high the land climbs
const ALL: Array[Dictionary] = [
	{
		"name": "ROUTE ONE", "sky": Color("c3a98a"), "ridge": Color("9a7358"), "sun": Color(1, 0.92, 0.76), "ambient": Color(0.76, 0.74, 0.76),
		"road": Color("6e655a"), "ground": Color("93794f"), "rise": 2.5,
		"near": {P.CACTUS: 4, P.SIGNPOST: 2, P.SANDSTONE: 2}, "near_fill": 0.5, "far": {P.MESA: 4, P.CACTUS: 3, P.SANDSTONE: 2}, "far_fill": 0.6,
	},
	{
		"name": "STATION", "sky": Color("9aa7ad"), "ridge": Color("6f7f84"), "sun": Color(1, 0.94, 0.82), "ambient": Color(0.74, 0.78, 0.83),
		"road": Color("7a756d"), "ground": Color("6b6f52"), "rise": 1.0,
		"near": {P.LAMP: 5, P.FENCE: 2}, "near_fill": 0.6, "far": {P.SHOP: 4, P.CONTAINERS: 3, P.OAK: 2, P.TOWER: 1}, "far_fill": 0.8,
	},
	{
		"name": "HARBOUR", "sky": Color("93b2ba"), "ridge": Color("7096a2"), "sun": Color(1, 0.95, 0.84), "ambient": Color(0.74, 0.8, 0.86),
		"road": Color("85807a"), "ground": Color("8a8478"), "rise": 0.0, "sea": true,
		"near": {P.LAMP: 3, P.CONTAINERS: 2, P.BOAT: 1}, "near_fill": 0.5, "far": {P.TRAWLER: 4, P.BUOY: 2, P.LIGHTHOUSE: 1}, "far_fill": 0.5,
	},
	{
		"name": "NIGHT FAIR", "sky": Color("2c2c4a"), "ridge": Color("1f2038"), "sun": Color(0.86, 0.84, 0.94), "ambient": Color(0.68, 0.68, 0.8),
		"road": Color("3f3d48"), "ground": Color("34333f"), "rise": 0.0,
		"near": {P.LAMP: 1}, "near_fill": 0.0, "far": {TENT: 5, P.SHOP: 1}, "far_fill": 0.75, "is_fair": true,
	},
	{
		"name": "SNOW PASS", "sky": Color("a9b3bc"), "ridge": Color("8593a0"), "sun": Color(0.96, 0.97, 1.0), "ambient": Color(0.77, 0.81, 0.89),
		"road": Color("83888d"), "ground": Color("9aa0a5"), "rise": 5.0, "air": Color("dfe6ee"),
		"near": {P.SNOW_ROCK: 3, P.SIGNPOST: 1, P.SNOW_PINE: 2}, "near_fill": 0.5, "far": {P.SNOW_PINE: 7, P.CABIN: 2}, "far_fill": 0.8,
	},
]
