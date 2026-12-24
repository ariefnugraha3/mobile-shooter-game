class_name Biomes
extends RefCounted

# the places the march passes through, in travelling order

enum Place { FRONT, VILLAGE, FOREST, SNOW, RIVER, BRIDGE, CITY, BEACH, DESERT, SWAMP }

const P := MeshFactory.Prop

# limit: how far from the middle units can walk, props that block the way stand beyond it
# edge: props lined up along both sides, scatter: smaller ones around the limit,
# decal: flat detail on the path. numbers are weights, fill is the chance a slot is used
const ALL: Dictionary = {
	Place.FRONT: {
		"name": "FRONT LINE", "limit": 5.1, "wobble": 0.34,
		"sun": Color(1, 0.93, 0.8), "ambient": Color(0.72, 0.78, 0.86),
		"edge": {P.PINE: 2, P.SIGNPOST: 1, P.DEAD_TREE: 2}, "edge_fill": 0.55,
		"scatter": {P.ROCK: 2, P.BUSH: 1, P.SANDBAGS: 3, P.HEDGEHOG: 3}, "scatter_fill": 0.7,
		"decal": P.CRATER, "decal_fill": 0.22, "decal_spread": 4.0,
	},
	Place.VILLAGE: {
		"name": "VILLAGE", "limit": 4.6, "wobble": 0.3,
		"sun": Color(1, 0.94, 0.78), "ambient": Color(0.74, 0.78, 0.84),
		"edge": {P.COTTAGE: 5, P.FENCE: 3, P.OAK: 2, P.HAY: 2}, "edge_fill": 0.8,
		"scatter": {P.BUSH: 2, P.HAY: 1, P.ROCK: 1}, "scatter_fill": 0.35,
	},
	Place.FOREST: {
		"name": "FOREST", "limit": 4.7, "wobble": 0.34,
		"sun": Color(0.93, 0.95, 0.76), "ambient": Color(0.62, 0.76, 0.74),
		"edge": {P.PINE: 4, P.OAK: 4}, "edge_fill": 0.95,
		"scatter": {P.BUSH: 4, P.STUMP: 2, P.ROCK: 1, P.OAK: 1}, "scatter_fill": 0.8,
		"air": Color("7d7a3c"), "drift": Vector3(0.7, -1.0, 2.6),
	},
	Place.SNOW: {
		"name": "SNOWFIELD", "limit": 4.9, "wobble": 0.34,
		"sun": Color(0.97, 0.97, 1.0), "ambient": Color(0.76, 0.81, 0.9),
		"edge": {P.SNOW_PINE: 6, P.CABIN: 1, P.SNOW_ROCK: 2}, "edge_fill": 0.85,
		"scatter": {P.SNOW_ROCK: 3, P.HEDGEHOG: 1, P.STUMP: 1}, "scatter_fill": 0.5,
		"decal": P.TRACKS, "decal_fill": 1.0, "decal_spread": 0.0,
		"air": Color("dfe6ee"), "drift": Vector3(-0.6, -1.4, 2.6),
	},
	Place.RIVER: {
		"name": "RIVER", "limit": 5.0, "wobble": 0.34,
		"sun": Color(0.98, 0.95, 0.84), "ambient": Color(0.7, 0.8, 0.86),
		"edge": {P.OAK: 3, P.REEDS: 4, P.ROCK: 2}, "edge_fill": 0.8,
		"scatter": {P.REEDS: 5, P.ROCK: 3, P.BUSH: 1}, "scatter_fill": 0.8,
	},
	Place.BRIDGE: {
		"name": "BRIDGE", "limit": 4.6, "wobble": 0.0,
		"sun": Color(0.98, 0.94, 0.86), "ambient": Color(0.7, 0.79, 0.88),
		"edge": {P.RAIL: 1}, "edge_fill": 1.0,
		"scatter": {}, "scatter_fill": 0.0,
		"decal": P.DECK_JOINT, "decal_fill": 1.0, "decal_spread": 0.0,
	},
	Place.CITY: {
		"name": "CITY", "limit": 4.5, "wobble": 0.0,
		"sun": Color(0.96, 0.91, 0.84), "ambient": Color(0.7, 0.75, 0.84),
		"edge": {P.TOWER: 4, P.SHOP: 3, P.RUIN: 3}, "edge_fill": 0.95,
		"scatter": {P.LAMP: 3, P.RUBBLE: 4, P.SANDBAGS: 1}, "scatter_fill": 0.5,
		"decal": P.ROAD_LINE, "decal_fill": 1.0, "decal_spread": 0.0,
		"air": Color("8f8d88"), "drift": Vector3(0.9, -0.5, 2.6),
	},
	Place.BEACH: {
		"name": "BEACH", "limit": 5.1, "wobble": 0.34, "sea_side": true,
		"sun": Color(1, 0.94, 0.8), "ambient": Color(0.72, 0.8, 0.86),
		"edge": {P.PALM: 4, P.ROCK: 1, P.BUSH: 1}, "edge_fill": 0.8,
		"scatter": {P.HEDGEHOG: 4, P.ROCK: 2, P.BOAT: 1}, "scatter_fill": 0.45,
	},
	Place.DESERT: {
		"name": "DESERT", "limit": 5.0, "wobble": 0.34,
		"sun": Color(1, 0.9, 0.72), "ambient": Color(0.78, 0.76, 0.78),
		"edge": {P.CACTUS: 4, P.MESA: 2, P.COLUMN: 2}, "edge_fill": 0.75,
		"scatter": {P.SANDSTONE: 4, P.CACTUS: 1, P.COLUMN: 1}, "scatter_fill": 0.7,
		"air": Color("b39a68"), "drift": Vector3(3.0, -0.4, 2.6),
	},
	Place.SWAMP: {
		"name": "SWAMP", "limit": 4.9, "wobble": 0.34,
		"sun": Color(0.86, 0.92, 0.76), "ambient": Color(0.64, 0.74, 0.74),
		"edge": {P.DEAD_TREE: 5, P.REEDS: 4, P.OAK: 1}, "edge_fill": 0.8,
		"scatter": {P.REEDS: 4, P.STUMP: 3, P.BUSH: 1}, "scatter_fill": 0.8,
		"decal": P.LILIES, "decal_fill": 0.5, "decal_spread": 4.5,
	},
}


# x is centred on the path, n is smooth noise from -1 to 1. alpha 0 means water
static func ground(place: Place, x: float, n: float) -> Color:
	var side := absf(x)
	match place:
		Place.FRONT:
			if side < 3.0 + n:
				return Color("5d5548") if absf(side - 1.5) < 0.4 else Color("6b6253")
			return Color("6a5b3f") if side < 4.0 + n * 2.0 else Color("5a6238")
		Place.VILLAGE:
			if side < 2.4 + n * 0.7:
				return Color("67583c") if absf(side - 1.0) < 0.4 else Color("75654a")
			return Color("6b6a40") if side < 3.4 + n else Color("576b38")
		Place.FOREST:
			if side < 1.8 + n * 1.2:
				return Color("594c36")
			return Color("4c5432") if side < 3.0 + n * 2.0 else Color("3d5130")
		Place.SNOW:
			if side < 2.2 + n:
				return Color("747a80")
			return Color("878d93") if side < 3.4 + n * 2.0 else Color("9aa0a5")
		Place.RIVER:
			if side < 1.6 + n * 1.4:
				return Color("34606b", 0.0)
			if side < 3.0 + n * 1.4:
				return Color("437079", 0.0)
			return Color("77725f") if side < 3.9 + n * 1.4 else Color("52683a")
		Place.BRIDGE:
			if side < 5.0:
				return Color("605e5a") if side > 4.0 else Color("6c6a66")
			return Color("2c4d5e", 0.0)
		Place.CITY:
			if side < 3.0:
				return Color("4b4d52")
			return Color("716e67") if side < 5.0 else Color("595650")
		Place.BEACH:
			if x > 4.3 + n * 0.8:
				return Color("38707d", 0.0)
			if x > 3.7 + n * 0.8:
				return Color("8f9a92", 0.0)
			if x > 2.2 + n:
				return Color("77694e")
			return Color("8e7e58") if x > -4.4 + n * 2.0 else Color("6f7447")
		Place.DESERT:
			if side < 2.4 + n:
				return Color("83734c")
			return Color("927d53") if n < 0.15 else Color("a08a5c")
		_:
			if n > 0.16:
				return Color("2f3f38", 0.0)
			return Color("4d4935") if side < 2.6 + n * 2.0 else Color("50552f")


# water in reach of the path sits a little above the boots, so units wade
static func height(place: Place, x: float, n: float) -> float:
	var side := absf(x)
	match place:
		Place.RIVER:
			if side < 3.0 + n * 1.4:
				return 0.07
		Place.BEACH:
			if x > 3.9 + n * 0.8:
				return 0.06
		Place.SWAMP:
			if n > 0.16:
				return 0.06
		Place.BRIDGE:
			return -0.02 if side < 5.4 else -1.4
		Place.CITY:
			return -0.02
	return -0.04 + minf(n * lerpf(0.05, 0.9, smoothstep(3.0, 7.0, side)), 0.03)
