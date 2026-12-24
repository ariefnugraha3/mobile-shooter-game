class_name ConsoleSkins
extends RefCounted

# grip is the width share of each coloured side: 0 is a one-piece shell, 0.5 two halves
const ALL: Array[Dictionary] = [
	{
		"name": "NEON", "left": Color("16a8da"), "mid": Color("2a2c32"), "right": Color("ff5145"),
		"grip": 0.5, "gloss": 0.0, "print_side": Color("ffffff"), "print_mid": Color("ffffff"),
		"move": Color("34363d"), "fire": Color("34363d"), "pill": Color("34363d"),
	},
	{
		"name": "CLASSIC", "left": Color("cdc8b9"), "mid": Color("cdc8b9"), "right": Color("cdc8b9"),
		"grip": 0.0, "gloss": 0.0, "print_side": Color("343f86"), "print_mid": Color("343f86"),
		"move": Color("3c3e47"), "fire": Color("a3265c"), "pill": Color("85838a"),
	},
	{
		"name": "CANDY", "left": Color("18ab9d"), "mid": Color("18ab9d"), "right": Color("18ab9d"),
		"grip": 0.0, "gloss": 0.25, "print_side": Color("ffffff"), "print_mid": Color("ffffff"),
		"move": Color("ffc933"), "fire": Color("ff5d4d"), "pill": Color("0f7268"),
	},
	{
		"name": "MIDNIGHT", "left": Color("17181d"), "mid": Color("17181d"), "right": Color("17181d"),
		"grip": 0.0, "gloss": 1.0, "print_side": Color("c4cad4"), "print_mid": Color("c4cad4"),
		"move": Color("a9b0bb"), "fire": Color("a9b0bb"), "pill": Color("4a4d57"),
	},
]


static func at(index: int) -> Dictionary:
	return ALL[posmod(index, ALL.size())]
