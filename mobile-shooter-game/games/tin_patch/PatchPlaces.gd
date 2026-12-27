class_name PatchPlaces
extends RefCounted

# five Indonesian roadside workshop stops along the street, muted for PS1 contrast

const P := MeshFactory.Prop
const TENT := 1100

const ALL: Array[Dictionary] = [
	{
		"name": "KAMPUNG", "sky": Color("a9baa8"), "ridge": Color("6a8068"), "sun": Color(1.0, 0.94, 0.78), "ambient": Color(0.75, 0.78, 0.76),
		"road": Color("6c6860"), "ground": Color("5e7448"), "rise": 1.2,
		"near": {TENT: 3, P.FENCE: 3, P.SIGNPOST: 2}, "near_fill": 0.55,
		"far": {P.SHOP: 4, P.OAK: 4, P.PALM: 3}, "far_fill": 0.75,
	},
	{
		"name": "MAIN ROAD", "sky": Color("9ba8b4"), "ridge": Color("6c7a86"), "sun": Color(1.0, 0.95, 0.84), "ambient": Color(0.74, 0.78, 0.84),
		"road": Color("5a5c62"), "ground": Color("74726a"), "rise": 0.6,
		"near": {P.LAMP: 5, P.SIGNPOST: 2, TENT: 1}, "near_fill": 0.6,
		"far": {P.SHOP: 5, P.CONTAINERS: 2, P.TOWER: 2, P.OAK: 1}, "far_fill": 0.8,
	},
	{
		"name": "NIGHT STALL", "sky": Color("2a2d44"), "ridge": Color("1e2136"), "sun": Color(0.86, 0.84, 0.94), "ambient": Color(0.68, 0.70, 0.82),
		"road": Color("3d3e48"), "ground": Color("32333d"), "rise": 0.0,
		"near": {P.LAMP: 4, TENT: 4}, "near_fill": 0.65,
		"far": {TENT: 5, P.SHOP: 3}, "far_fill": 0.75, "is_night": true,
	},
	{
		"name": "COAST ROAD", "sky": Color("96b2bc"), "ridge": Color("6e909e"), "sun": Color(1.0, 0.94, 0.82), "ambient": Color(0.74, 0.80, 0.86),
		"road": Color("78746a"), "ground": Color("8a7c5a"), "rise": 0.0, "sea": true,
		"near": {P.PALM: 4, P.SIGNPOST: 2, TENT: 2}, "near_fill": 0.5,
		"far": {P.TRAWLER: 3, P.BOAT: 3, P.LIGHTHOUSE: 1}, "far_fill": 0.5,
	},
	{
		"name": "HIGHLAND", "sky": Color("9fb0b8"), "ridge": Color("6e808a"), "sun": Color(0.95, 0.96, 1.0), "ambient": Color(0.76, 0.80, 0.88),
		"road": Color("6a6d72"), "ground": Color("586e56"), "rise": 4.2,
		"near": {P.PINE: 4, P.FENCE: 2, P.SIGNPOST: 2}, "near_fill": 0.55,
		"far": {P.PINE: 6, P.CABIN: 3, P.OAK: 1}, "far_fill": 0.8,
	},
]
