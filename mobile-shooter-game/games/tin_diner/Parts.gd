class_name Parts
extends RefCounted

# what tin people eat. told apart by outline and by colour

enum Kind { NUT, GEAR, SPRING, BATTERY, MAGNET, BULB }

const NAMES := ["NUT", "GEAR", "SPRING", "BATTERY", "MAGNET", "BULB"]
const COLORS := [Color("aeb6bf"), Color("cf7f2e"), Color("3f83d6"), Color("4da04a"), Color("d8412f"), Color("f6e6a0")]
const DARK := Color("33373d")
const LIGHT := Color("efe6ce")
# seen from the side, the way they lie in a pile. # own colour, o dark, w light
const ICONS := [
	["..#########..", "##o#####o####", "##o#####o####", "..#########.."],
	["##.###.###.##", "#############", "#############", "##.###.###.##"],
	["###########..", "..###########", "###########..", "..###########"],
	["oo#########..", "oo#########ww", "oo#########ww", "oo#########.."],
	["ww#########ww", "ww#########ww", "ww..#####..ww", "ww.........ww"],
	["...#######...", ".###########.", ".###########.", "....ooooo...."],
]


static func tone(kind: Kind, letter: String) -> Color:
	return DARK if letter == "o" else (LIGHT if letter == "w" else COLORS[kind])
