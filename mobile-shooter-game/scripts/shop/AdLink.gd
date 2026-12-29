class_name AdLink
extends Node

# where full screen ads come from. this one has none


func open() -> void:
	pass


func is_ready() -> bool:
	return false


func is_ready_for(_placement: StringName) -> bool:
	return is_ready()


# comes back when the ad is gone
func show_ad() -> void:
	pass


func show_ad_for(_placement: StringName) -> void:
	await show_ad()
