class_name ExpressPlaces
extends RefCounted

# the country the train runs through, in travelling order

const P := MeshFactory.Prop
const B := TrainFactory.Beast

# near: props along the line, far: behind them. numbers are weights, fill is the chance a slot is
# used, rise is how high the land climbs, hills how steep the rails get, beast what stands on them.
# sea: water on the right, gulf: water on both sides with the rails on a viaduct, grip: of the brakes
const ALL: Array[Dictionary] = [
	{
		"name": "GREEN DALE", "sky": Color("9fb4ac"), "ridge": Color("71896f"),
		"sun": Color(1, 0.95, 0.82), "ambient": Color(0.74, 0.79, 0.82), "rise": 5.0, "hills": 0.35, "beast": B.COW,
		"ground": Color("5d7038"), "verge": Color("6d7440"), "bed": Color("7d7464"),
		"near": {P.FENCE: 4, P.OAK: 3, P.HAY: 2, P.BUSH: 2}, "near_fill": 0.6,
		"far": {P.OAK: 4, P.COTTAGE: 2, P.HAY: 2, P.WINDMILL: 1}, "far_fill": 0.7,
	},
	{
		"name": "HIGH PASS", "sky": Color("9ba8ad"), "ridge": Color("6c7a80"),
		"sun": Color(0.97, 0.96, 0.88), "ambient": Color(0.72, 0.78, 0.84), "rise": 21.0, "hills": 1.0, "beast": B.SHEEP,
		"ground": Color("66684c"), "verge": Color("74705a"), "bed": Color("77746e"),
		"near": {P.ROCK: 4, P.PINE: 3, P.STUMP: 1}, "near_fill": 0.6,
		"far": {P.PINE: 6, P.ROCK: 2, P.CABIN: 1}, "far_fill": 0.9,
	},
	{
		"name": "SEA COAST", "sky": Color("93b2ba"), "ridge": Color("7096a2"),
		"sun": Color(1, 0.95, 0.84), "ambient": Color(0.74, 0.8, 0.86), "rise": 7.0, "hills": 0.4, "beast": B.COW, "sea": true,
		"ground": Color("83794f"), "verge": Color("8e7e58"), "bed": Color("7f786a"),
		"near": {P.PALM: 5, P.ROCK: 1, P.BUSH: 2}, "near_fill": 0.5,
		"far": {P.PALM: 3, P.COTTAGE: 2, P.BUSH: 2}, "far_fill": 0.6,
	},
	{
		"name": "LONG BRIDGE", "sky": Color("a3aeb4"), "ridge": Color("7f919b"),
		"sun": Color(0.98, 0.96, 0.9), "ambient": Color(0.75, 0.79, 0.86), "rise": 0.0, "hills": 0.25, "beast": B.DUCKS, "gulf": true,
		"ground": Color("35626f"), "verge": Color("8a7c69"), "bed": Color("79726a"),
		"near": {P.BUOY: 1}, "near_fill": 0.1,
		"far": {P.TRAWLER: 3, P.ROCK: 3, P.BUOY: 2, P.LIGHTHOUSE: 1}, "far_fill": 0.35,
	},
	{
		"name": "OLD TOWN", "sky": Color("948f9b"), "ridge": Color("6b687a"),
		"sun": Color(1, 0.9, 0.8), "ambient": Color(0.73, 0.75, 0.83), "rise": 0.0, "hills": 0.2, "beast": B.DUCKS,
		"ground": Color("7d7a76"), "verge": Color("8a8478"), "bed": Color("6a6663"),
		"near": {P.LAMP: 5, P.FENCE: 1}, "near_fill": 0.5,
		"far": {P.TOWER: 4, P.SHOP: 4}, "far_fill": 1.0,
	},
	{
		"name": "SNOW LINE", "sky": Color("a9b3bc"), "ridge": Color("8593a0"),
		"sun": Color(0.96, 0.97, 1.0), "ambient": Color(0.77, 0.81, 0.89), "rise": 13.0, "hills": 0.7, "beast": B.SHEEP, "grip": 0.8,
		"ground": Color("9aa0a5"), "verge": Color("8b9196"), "bed": Color("73767a"),
		"near": {P.SNOW_PINE: 5, P.SNOW_ROCK: 3}, "near_fill": 0.6,
		"far": {P.SNOW_PINE: 6, P.CABIN: 1}, "far_fill": 0.9,
		"air": Color("dfe6ee"),
	},
]
const WATER := Color("35626f")
