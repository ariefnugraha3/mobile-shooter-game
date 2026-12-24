class_name Shop
extends Node

# knows whether the console was paid for. the store is asked every time it is switched on, the save
# remembers the answer for when there is no connection

signal changed
signal refused(text: String)

# paid for, so there are no ads and the special games can be played
var is_owned := false
var price := ""
var is_waiting := false
var store: StoreLink
var ads: AdLink

var _save: SaveData


func open(save: SaveData, picture: SubViewport) -> void:
	_save = save
	is_owned = save.is_owned
	var is_test := OS.is_debug_build() and DisplayServer.get_name() != "headless"
	var from: StoreLink = IapStoreLink.new() if IapStoreLink.exists() else (ToyStoreLink.new() if is_test else StoreLink.new())
	var with: AdLink = AdMobLink.new() if AdMobLink.exists() else (ToyAdLink.new(picture) if is_test else AdLink.new())
	use(from, with)


func use(from: StoreLink, with: AdLink) -> void:
	for old: Node in [store, ads]:
		if old != null:
			old.queue_free()
	store = from
	ads = with
	add_child(store)
	add_child(ads)
	store.priced.connect(func(text: String) -> void:
		price = text
		changed.emit())
	store.bought.connect(_on_bought)
	store.refused.connect(func(text: String) -> void:
		is_waiting = false
		refused.emit(text))
	store.open()
	if not is_owned:
		ads.open()


func buy() -> void:
	if not is_owned and not is_waiting:
		is_waiting = true
		store.buy()


func restore() -> void:
	if not is_owned and not is_waiting:
		is_waiting = true
		store.restore()


func _on_bought() -> void:
	is_waiting = false
	if is_owned:
		return
	is_owned = true
	# what the toy store sells is gone when the console is switched off
	if not store is ToyStoreLink:
		_save.is_owned = true
		_save.write()
	changed.emit()
