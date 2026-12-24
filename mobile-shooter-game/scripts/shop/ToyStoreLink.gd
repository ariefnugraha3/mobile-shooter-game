class_name ToyStoreLink
extends StoreLink

# pretends to be a store, only ever used in debug builds. nothing is paid, and the console forgets
# it when it is switched off

const THINKING := 0.8


func open() -> void:
	priced.emit("$ TEST")


func buy() -> void:
	await get_tree().create_timer(THINKING).timeout
	bought.emit()


func restore() -> void:
	await get_tree().create_timer(THINKING).timeout
	refused.emit("NOTHING TO RESTORE")
