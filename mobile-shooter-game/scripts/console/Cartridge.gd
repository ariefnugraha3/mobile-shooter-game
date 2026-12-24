class_name Cartridge
extends Node

# root of a game's scene. the console sets both before the game enters the tree.
# nodes inside reach the game through `owner`

var console: Console
var id: StringName


# START on the shell
func press_start() -> void:
	pass


# a phone call or an app switch
func suspend() -> void:
	pass


# android's back button. returns false when there is nothing left to back out of
func go_back() -> bool:
	return false
