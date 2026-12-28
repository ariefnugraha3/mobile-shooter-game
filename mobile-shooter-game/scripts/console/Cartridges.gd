class_name Cartridges
extends RefCounted

# every game the console runs, in shelf order. each brings its own controls

const HOME := &"home"
const SHELF := {
	"id": HOME, "title": "ONEBOXX MANYGAMES", "scene": "res://games/home/Home.tscn",
	"pad": preload("res://scripts/console/pads/ButtonPad.gd"),
}
# controls: printed on the shelf, emblem: Node3D shown with the cartridge, is_special: comes with
# the purchase. until then it only plays its demo
const GAMES: Array[Dictionary] = [
	{
		"id": &"tin_platoon", "title": "PLATOON BOXX", "controls": "TWO STICKS", "color": Color("5a6b34"),
		"scene": "res://games/tin_platoon/TinPlatoon.tscn",
		"pad": preload("res://scripts/console/pads/TwinStickPad.gd"),
		"emblem": preload("res://games/tin_platoon/Emblem.gd"),
	},
	{
		"id": &"tin_rally", "title": "RALLY BOXX", "controls": "WHEEL + PEDALS", "color": Color("2f6f8f"),
		"scene": "res://games/tin_rally/TinRally.tscn",
		"pad": preload("res://scripts/console/pads/WheelPad.gd"),
		"emblem": preload("res://games/tin_rally/Emblem.gd"),
	},
	{
		"id": &"tin_cargo", "title": "CARGO BOXX", "controls": "ARROWS + DROP", "color": Color("9a4f38"),
		"scene": "res://games/tin_cargo/TinCargo.tscn",
		"pad": preload("res://scripts/console/pads/CranePad.gd"),
		"emblem": preload("res://games/tin_cargo/Emblem.gd"),
	},
	{
		"id": &"tin_angler", "title": "ANGLER BOXX", "controls": "CRANK + ROD", "color": Color("4d7d6a"),
		"scene": "res://games/tin_angler/TinAngler.tscn",
		"pad": preload("res://scripts/console/pads/ReelPad.gd"),
		"emblem": preload("res://games/tin_angler/Emblem.gd"),
	},
	{
		"id": &"tin_express", "title": "EXPRESS BOXX", "controls": "THROTTLE + BRAKE", "color": Color("a8842f"),
		"scene": "res://games/tin_express/TinExpress.tscn",
		"pad": preload("res://scripts/console/pads/ThrottlePad.gd"),
		"emblem": preload("res://games/tin_express/Emblem.gd"),
	},
	{
		"id": &"tin_signal", "title": "SIGNAL BOXX", "controls": "FOUR SWITCHES", "color": Color("77507f"),
		"scene": "res://games/tin_signal/TinSignal.tscn",
		"pad": preload("res://scripts/console/pads/SwitchPad.gd"),
		"emblem": preload("res://games/tin_signal/Emblem.gd"),
	},
	{
		"id": &"tin_diner", "title": "DINER BOXX", "controls": "PART KEYS + BELL", "color": Color("b5484a"),
		"scene": "res://games/tin_diner/TinDiner.tscn",
		"pad": preload("res://scripts/console/pads/KitchenPad.gd"),
		"emblem": preload("res://games/tin_diner/Emblem.gd"),
	},
	{
		"id": &"tin_vault", "title": "VAULT BOXX", "controls": "DIAL + HIDE", "color": Color("4a5a8a"),
		"scene": "res://games/tin_vault/TinVault.tscn",
		"pad": preload("res://scripts/console/pads/DialPad.gd"),
		"emblem": preload("res://games/tin_vault/Emblem.gd"),
	},
	{
		"id": &"tin_copter", "title": "COPTER BOXX", "controls": "POWER + STICK", "color": Color("3f8f8c"),
		"scene": "res://games/tin_copter/TinCopter.tscn",
		"pad": preload("res://scripts/console/pads/CopterPad.gd"),
		"emblem": preload("res://games/tin_copter/Emblem.gd"),
	},
	{
		"id": &"tin_pinball", "title": "PINBALL BOXX", "controls": "FLIPPERS + PLUNGER", "color": Color("8a4f86"),
		"scene": "res://games/tin_pinball/TinPinball.tscn",
		"pad": preload("res://scripts/console/pads/FlipperPad.gd"),
		"emblem": preload("res://games/tin_pinball/Emblem.gd"),
	},
	{
		"id": &"tin_marble", "title": "MARBLE BOXX", "controls": "ONE BIG BALL", "color": Color("4a78b0"),
		"scene": "res://games/tin_marble/TinMarble.tscn",
		"pad": preload("res://scripts/console/pads/BallPad.gd"),
		"emblem": preload("res://games/tin_marble/Emblem.gd"),
	},
	{
		"id": &"tin_boxer", "title": "BOXER BOXX", "controls": "GUARD + TWO FISTS", "color": Color("a3603a"),
		"scene": "res://games/tin_boxer/TinBoxer.tscn",
		"pad": preload("res://scripts/console/pads/GuardPad.gd"),
		"emblem": preload("res://games/tin_boxer/Emblem.gd"),
	},
	{
		"id": &"tin_fire", "title": "FIRE BOXX", "controls": "PEDALS + ARROWS", "color": Color("b8402f"),
		"scene": "res://games/tin_fire/TinFire.tscn",
		"pad": preload("res://scripts/console/pads/PumpPad.gd"),
		"emblem": preload("res://games/tin_fire/Emblem.gd"),
	},
	{
		"id": &"tin_castle", "title": "CASTLE BOXX", "controls": "SLING + THREE LOADS", "color": Color("5f7d4a"),
		"scene": "res://games/tin_castle/TinCastle.tscn",
		"pad": preload("res://scripts/console/pads/SlingPad.gd"),
		"emblem": preload("res://games/tin_castle/Emblem.gd"),
	},
	{
		"id": &"tin_beat", "title": "BEAT BOXX", "controls": "FOUR DRUMS", "color": Color("b8862f"),
		"scene": "res://games/tin_beat/TinBeat.tscn",
		"pad": preload("res://scripts/console/pads/DrumPad.gd"),
		"emblem": preload("res://games/tin_beat/Emblem.gd"),
	},
	{
		"id": &"tin_kite", "title": "KITE BOXX", "controls": "STEER + PULL", "color": Color("3a7f9a"), "is_special": true,
		"scene": "res://games/tin_kite/TinKite.tscn",
		"pad": preload("res://scripts/console/pads/KitePad.gd"),
		"emblem": preload("res://games/tin_kite/Emblem.gd"),
	},
	{
		"id": &"tin_trapeze", "title": "TRAPEZE BOXX", "controls": "ONE JUMP BUTTON", "color": Color("a8443f"), "is_special": true,
		"scene": "res://games/tin_trapeze/TinTrapeze.tscn",
		"pad": preload("res://scripts/console/pads/TrapezePad.gd"),
		"emblem": preload("res://games/tin_trapeze/Emblem.gd"),
	},
	{
		"id": &"tin_central", "title": "CENTRAL BOXX", "controls": "EIGHT JACKS + CORDS", "color": Color("3f6f8f"), "is_special": true,
		"scene": "res://games/tin_central/TinCentral.tscn",
		"pad": preload("res://scripts/console/pads/JackPad.gd"),
		"emblem": preload("res://games/tin_central/Emblem.gd"),
	},
	{
		"id": &"tin_safari", "title": "SAFARI BOXX", "controls": "A CAMERA TO HOLD", "color": Color("8a7a3a"), "is_special": true,
		"scene": "res://games/tin_safari/TinSafari.tscn",
		"pad": preload("res://scripts/console/pads/CameraPad.gd"),
		"emblem": preload("res://games/tin_safari/Emblem.gd"),
	},
	{
		"id": &"tin_rocket", "title": "ROCKET BOXX", "controls": "FIVE INSTRUMENTS", "color": Color("4a4f8c"), "is_special": true,
		"scene": "res://games/tin_rocket/TinRocket.tscn",
		"pad": preload("res://scripts/console/pads/RocketPad.gd"),
		"emblem": preload("res://games/tin_rocket/Emblem.gd"),
	},
	{
		"id": &"tin_patch", "title": "PATCH BOXX", "controls": "WRENCH, PRESS + PUMP", "color": Color("c45b2c"), "is_special": true,
		"scene": "res://games/tin_patch/TinPatch.tscn",
		"pad": preload("res://scripts/console/pads/TirePad.gd"),
		"emblem": preload("res://games/tin_patch/Emblem.gd"),
	},
]


static func special() -> Array[Dictionary]:
	return GAMES.filter(func(game: Dictionary) -> bool: return game.has("is_special"))


static func find(id: StringName) -> Dictionary:
	for game in GAMES:
		if game.id == id:
			return game
	return SHELF
