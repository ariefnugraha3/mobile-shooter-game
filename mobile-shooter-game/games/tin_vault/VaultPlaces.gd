class_name VaultPlaces
extends RefCounted

# whose safes they are, in travelling order

const D := VaultFactory.Decor

# hung: on the wall, stood: in front of it. numbers are weights. planks: the floor runs in boards
# instead of tiles
const ALL: Array[Dictionary] = [
	{
		"name": "TOY SHOP", "wall": Color("6a5a63"), "panel": Color("5c4636"), "trim": Color("a5834f"),
		"floor": Color("7d6448"), "floor_alt": Color("6f573e"), "planks": true, "safe": Color("4f6b5c"),
		"sun": Color(1, 0.92, 0.78), "ambient": Color(0.72, 0.7, 0.8),
		"hung": {D.SHELF: 4, D.PAINTING: 1}, "stood": {D.CLOCK: 2, D.BARREL: 3},
	},
	{
		"name": "MUSEUM", "wall": Color("5c6b66"), "panel": Color("74706a"), "trim": Color("b39a5c"),
		"floor": Color("8a8378"), "floor_alt": Color("5a564f"), "safe": Color("7a4a42"),
		"sun": Color(1, 0.95, 0.86), "ambient": Color(0.72, 0.76, 0.82),
		"hung": {D.PAINTING: 5}, "stood": {D.PLINTH: 4, D.PILLAR: 2},
	},
	{
		"name": "NIGHT TRAIN", "wall": Color("6b4636"), "panel": Color("4d3329"), "trim": Color("b08d50"),
		"floor": Color("7a3b3b"), "floor_alt": Color("6b3333"), "safe": Color("3f5a78"),
		"sun": Color(1, 0.9, 0.74), "ambient": Color(0.74, 0.7, 0.78),
		"hung": {D.WINDOW: 6}, "stood": {D.SEAT: 5, D.LUGGAGE: 3},
	},
	{
		"name": "OCEAN LINER", "wall": Color("8a949a"), "panel": Color("48606e"), "trim": Color("a99a72"),
		"floor": Color("8f7a58"), "floor_alt": Color("83704f"), "planks": true, "safe": Color("86603c"),
		"sun": Color(0.94, 0.96, 1.0), "ambient": Color(0.7, 0.77, 0.86),
		"hung": {D.PORTHOLE: 5, D.LIFEBUOY: 2}, "stood": {D.BARREL: 2, D.LUGGAGE: 3},
	},
	{
		"name": "CITY BANK", "wall": Color("67705a"), "panel": Color("4a4f43"), "trim": Color("bfa35a"),
		"floor": Color("9a9488"), "floor_alt": Color("7f3f3c"), "safe": Color("5b5f68"),
		"sun": Color(1, 0.95, 0.84), "ambient": Color(0.74, 0.77, 0.8),
		"hung": {D.GRILLE: 4, D.PAINTING: 2}, "stood": {D.PLANT: 3, D.SACKS: 3, D.PILLAR: 1},
	},
]
