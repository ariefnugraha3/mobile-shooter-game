class_name RocketPlaces
extends RefCounted

# what the rocket climbs through, in travelling order. near passes close by, far a long way behind,
# numbers are weights. puffs is how much cloud there is, stars how many of them can be seen

const S := RocketFactory.Scene

const ALL: Array[Dictionary] = [
	{
		"name": "HOME SKY", "sky": Color("86aec0"), "puff": Color("a4b8bf"), "sun": Color(1, 0.95, 0.82), "ambient": Color(0.74, 0.8, 0.86),
		"near": {S.BALLOON: 4, S.PLANE: 3}, "far": {S.ISLE: 4, S.BALLOON: 3}, "puffs": 0.8, "stars": 0.0,
	},
	{
		"name": "CLOUD SEA", "sky": Color("a8948f"), "puff": Color("b8a8a4"), "sun": Color(1, 0.86, 0.72), "ambient": Color(0.78, 0.74, 0.78),
		"near": {S.WHALE: 4, S.PLANE: 1}, "far": {S.LIGHTHOUSE: 3, S.WHALE: 3, S.ISLE: 2}, "puffs": 1.3, "stars": 0.0,
	},
	{
		"name": "HIGH ORBIT", "sky": Color("2f4a70"), "puff": Color("476488"), "sun": Color(1, 0.96, 0.9), "ambient": Color(0.7, 0.76, 0.88),
		"near": {S.SATELLITE: 5, S.TEAPOT: 2}, "far": {S.STATION: 4, S.SATELLITE: 3}, "puffs": 0.2, "stars": 0.7,
	},
	{
		"name": "MOON FIELD", "sky": Color("3c3f52"), "puff": Color("54586c"), "sun": Color(1, 0.94, 0.82), "ambient": Color(0.74, 0.74, 0.82),
		"near": {S.ROCK: 4, S.LANDER: 2}, "far": {S.MOON: 6, S.ROCK: 2}, "puffs": 0.1, "stars": 0.9,
	},
	{
		"name": "BEAD RINGS", "sky": Color("4d3d4a"), "puff": Color("6a5560"), "sun": Color(1, 0.88, 0.74), "ambient": Color(0.78, 0.72, 0.8),
		"near": {S.BEADS: 6, S.TEAPOT: 1}, "far": {S.RINGED: 5, S.BEADS: 3}, "puffs": 0.1, "stars": 0.8,
	},
	{
		"name": "STAR CLOUD", "sky": Color("3b3568"), "puff": Color("5c5590"), "sun": Color(0.94, 0.88, 1.0), "ambient": Color(0.78, 0.74, 0.92),
		"near": {S.STAR: 6, S.COMET: 2}, "far": {S.STAR: 4, S.CRYSTAL: 4}, "puffs": 0.9, "stars": 1.0,
	},
]
