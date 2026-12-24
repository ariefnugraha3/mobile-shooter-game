class_name StoreLink
extends Node

# the way to a store. this one is closed, for platforms without one

signal priced(text: String)
# paid for, just now or some time ago
signal bought
signal refused(text: String)


func open() -> void:
	pass


func buy() -> void:
	refused.emit("THE SHOP IS CLOSED")


# on a new phone, or after installing it again
func restore() -> void:
	refused.emit("THE SHOP IS CLOSED")
