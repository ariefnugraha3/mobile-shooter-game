class_name PinThemes
extends RefCounted

# the tables, in the order the ball climbs through them. places are measured from the middle of the
# field (x) and from its lower edge (y), every second time round a table is mirrored

const K := PinFactory.Toy
const M := PinFactory.Pattern

const ALL: Array[Dictionary] = [
	{
		"name": "CIRCUS", "felt": Color("8a4a40"), "felt_alt": Color("9c7a5c"), "rail": Color("7a5a34"), "room": Color("4a3640"),
		"paint": Color("d8a83c"), "glow": Color("d9584a"), "pattern": M.STRIPES, "toy": K.SEAL,
		"sun": Color(1, 0.93, 0.8), "ambient": Color(0.76, 0.74, 0.82),
		"bumpers": [Vector2(0, 10.7), Vector2(-1.55, 8.9), Vector2(1.55, 8.9)],
		"toys": [Vector2(-3.85, 8.3), Vector2(3.6, 8.3), Vector2(-3.3, 10.9), Vector2(2.9, 11.2)],
		"stars": [Vector2(0, 7.3), Vector2(0, 12.6)],
		"posts": [], "walls": [], "hatch": Vector2(-1.9, 12.5),
	},
	{
		"name": "GOLD MINE", "felt": Color("5a4c3e"), "felt_alt": Color("6c5a46"), "rail": Color("5a4630"), "room": Color("2e2a2a"),
		"paint": Color("5f9aa8"), "glow": Color("e0a83a"), "pattern": M.PLANKS, "toy": K.CART,
		"sun": Color(1, 0.88, 0.7), "ambient": Color(0.74, 0.74, 0.84),
		"bumpers": [Vector2(-2.3, 10.4), Vector2(1.7, 9.6)],
		"toys": [Vector2(-0.9, 11.9), Vector2(0.0, 11.9), Vector2(0.9, 11.9), Vector2(-3.95, 7.6), Vector2(3.7, 7.2)],
		"stars": [Vector2(-3.6, 9.2), Vector2(0, 9.4)],
		"posts": [Vector2(-0.9, 8.0), Vector2(0.9, 8.0)],
		"walls": [[Vector2(-1.5, 12.6), Vector2(0, 12.85), Vector2(1.5, 12.6)]], "hatch": Vector2(3.0, 11.6),
	},
	{
		"name": "PIRATE SHIP", "felt": Color("3f6670"), "felt_alt": Color("4d7880"), "rail": Color("6e4c30"), "room": Color("2c3c4c"),
		"paint": Color("c8b58a"), "glow": Color("d0683c"), "pattern": M.WAVES, "toy": K.BARREL,
		"sun": Color(1, 0.96, 0.86), "ambient": Color(0.72, 0.79, 0.88),
		"bumpers": [Vector2(-1.4, 9.8), Vector2(1.4, 11.2), Vector2(1.1, 8.1)],
		"toys": [Vector2(-3.9, 7.4), Vector2(-3.95, 8.6), Vector2(-3.8, 9.8), Vector2(3.65, 9.4), Vector2(3.7, 8.2)],
		"stars": [Vector2(-0.2, 12.7), Vector2(-1.6, 7.4), Vector2(2.9, 10.6)],
		"posts": [Vector2(0.0, 6.6)],
		"walls": [], "hatch": Vector2(-2.2, 12.2),
	},
	{
		"name": "OUTER SPACE", "felt": Color("343a5c"), "felt_alt": Color("404874"), "rail": Color("6a7080"), "room": Color("1e2034"),
		"paint": Color("b07ac0"), "glow": Color("58b8a8"), "pattern": M.STARS, "toy": K.ROCKET,
		"sun": Color(0.9, 0.92, 1.0), "ambient": Color(0.72, 0.74, 0.92),
		"bumpers": [Vector2(-2.6, 9.0), Vector2(2.4, 9.0), Vector2(0, 11.6), Vector2(0, 7.4)],
		"toys": [Vector2(-1.5, 12.6), Vector2(1.5, 12.6), Vector2(-3.9, 10.9), Vector2(3.4, 10.7)],
		"stars": [Vector2(-1.3, 9.9), Vector2(1.3, 9.9), Vector2(-3.8, 7.3), Vector2(3.6, 7.3)],
		"posts": [], "walls": [], "hatch": Vector2(0, 9.6),
	},
	{
		"name": "GHOST HOUSE", "felt": Color("4a4460"), "felt_alt": Color("5a5070"), "rail": Color("4c4038"), "room": Color("282434"),
		"paint": Color("8fae5a"), "glow": Color("d08a38"), "pattern": M.CHECKS, "toy": K.GHOST,
		"sun": Color(0.94, 0.9, 1.0), "ambient": Color(0.76, 0.74, 0.9),
		"bumpers": [Vector2(-1.7, 11.3), Vector2(1.7, 11.3)],
		"toys": [Vector2(-1.2, 8.6), Vector2(0.0, 9.2), Vector2(1.2, 8.6), Vector2(-3.95, 9.8), Vector2(3.65, 9.8), Vector2(0, 12.5)],
		"stars": [Vector2(-3.8, 7.6), Vector2(3.6, 7.6)],
		"posts": [Vector2(-2.6, 8.4), Vector2(2.6, 8.4)],
		"walls": [], "hatch": Vector2(-3.3, 11.4),
	},
]
