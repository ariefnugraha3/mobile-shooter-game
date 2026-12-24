class_name MarblePlaces
extends RefCounted

# what the way leads past, in travelling order

const S := MarbleFactory.Scene

# plank, plank_alt: the way. scene: what floats beside it, numbers are weights. low and high: how
# far below and above the way it may stand
const ALL: Array[Dictionary] = [
	{
		"name": "SKY GARDEN", "sky": Color("8fb0bd"), "cloud": Color("a9b8bf"), "plank": Color("9a7a52"), "plank_alt": Color("86683f"),
		"trim": Color("d8cba0"), "under": Color("6a5236"), "sun": Color(1, 0.95, 0.84), "ambient": Color(0.74, 0.8, 0.86),
		"scene": {S.GARDEN: 5, S.GROVE: 3}, "low": -5.5, "high": -1.5,
	},
	{
		"name": "CITY ROOFS", "sky": Color("c0a693"), "cloud": Color("b09c94"), "plank": Color("7c7f86"), "plank_alt": Color("6a6d75"),
		"trim": Color("d9b45a"), "under": Color("565057"), "sun": Color(1, 0.88, 0.72), "ambient": Color(0.76, 0.74, 0.8),
		"scene": {S.TOWER: 5, S.TANK: 3}, "low": -4.0, "high": 0.5,
	},
	{
		"name": "ICE CAVE", "sky": Color("48667c"), "cloud": Color("5f7f92"), "plank": Color("8ca6b2"), "plank_alt": Color("7893a2"),
		"trim": Color("cfdfe4"), "under": Color("56707f"), "sun": Color(0.88, 0.95, 1.0), "ambient": Color(0.68, 0.78, 0.9),
		"scene": {S.CRYSTAL: 5, S.ICICLE: 4}, "low": -5.0, "high": -1.0,
	},
	{
		"name": "TOY FACTORY", "sky": Color("7f8a7c"), "cloud": Color("8d9486"), "plank": Color("8a6650"), "plank_alt": Color("765542"),
		"trim": Color("dcc079"), "under": Color("4c4a46"), "sun": Color(1, 0.92, 0.78), "ambient": Color(0.75, 0.77, 0.76),
		"scene": {S.GEAR: 5, S.CHIMNEY: 4}, "low": -4.0, "high": 0.0,
	},
	{
		"name": "DREAM NIGHT", "sky": Color("2e3352"), "cloud": Color("464c70"), "plank": Color("6d6590"), "plank_alt": Color("5b547c"),
		"trim": Color("c9bfe0"), "under": Color("3d3a5a"), "sun": Color(0.84, 0.86, 1.0), "ambient": Color(0.72, 0.72, 0.9),
		"scene": {S.HOUSE: 5, S.MOON: 2, S.GROVE: 1}, "low": -5.0, "high": -1.0,
	},
]
