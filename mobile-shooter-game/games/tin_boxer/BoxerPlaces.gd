class_name BoxerPlaces
extends RefCounted

# where the wagon with the ring stops, in travelling order. an entry has what Street needs:
# near: props close behind the ring, far: further away. numbers are weights, fill is the chance a
# slot is used. sea: water in the distance, with its own props afloat. rise is how high the land climbs

const P := MeshFactory.Prop
# not one of the shared props
const TENT := 1000
const FLOODLIGHT := 1001
const STAND := 1002
const TANK := 1003

const ALL: Array[Dictionary] = [
	{
		"name": "VILLAGE", "sky": Color("9fb0a4"), "ridge": Color("76897a"), "sun": Color(1, 0.94, 0.8), "ambient": Color(0.75, 0.79, 0.8),
		"road": Color("80705a"), "ground": Color("66703f"), "rise": 3.0,
		"near": {P.FENCE: 3, P.OAK: 2, P.SIGNPOST: 1}, "near_fill": 0.5, "far": {P.COTTAGE: 5, P.OAK: 4, P.WINDMILL: 1}, "far_fill": 0.8,
	},
	{
		"name": "NIGHT FAIR", "sky": Color("2c2c4a"), "ridge": Color("1f2038"), "sun": Color(0.88, 0.86, 0.96), "ambient": Color(0.7, 0.7, 0.82),
		"road": Color("3f3d48"), "ground": Color("34333f"), "rise": 0.0,
		"near": {P.LAMP: 3}, "near_fill": 0.35, "far": {TENT: 6, P.SHOP: 1}, "far_fill": 0.85,
	},
	{
		"name": "HARBOUR", "sky": Color("93b2ba"), "ridge": Color("7096a2"), "sun": Color(1, 0.95, 0.84), "ambient": Color(0.74, 0.8, 0.86),
		"road": Color("85807a"), "ground": Color("8a8478"), "rise": 0.0, "sea": true,
		"near": {P.LAMP: 2, P.CONTAINERS: 3}, "near_fill": 0.5, "far": {P.TRAWLER: 4, P.BUOY: 2, P.LIGHTHOUSE: 1}, "far_fill": 0.55,
	},
	{
		"name": "ROOFTOPS", "sky": Color("b58f86"), "ridge": Color("6d5a68"), "sun": Color(1, 0.86, 0.7), "ambient": Color(0.76, 0.7, 0.76),
		"road": Color("6b6462"), "ground": Color("5d5558"), "rise": 0.0,
		"near": {TANK: 3, P.LAMP: 1}, "near_fill": 0.45, "far": {P.TOWER: 6, P.SHOP: 3}, "far_fill": 0.9,
	},
	{
		"name": "STADIUM", "sky": Color("34465a"), "ridge": Color("26323f"), "sun": Color(0.96, 0.97, 1.0), "ambient": Color(0.74, 0.78, 0.86),
		"road": Color("5b6a4e"), "ground": Color("4b5a45"), "rise": 0.0,
		"near": {FLOODLIGHT: 3}, "near_fill": 0.4, "far": {STAND: 1}, "far_fill": 1.0,
	},
]
