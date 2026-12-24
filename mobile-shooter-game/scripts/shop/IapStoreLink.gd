class_name IapStoreLink
extends StoreLink

# google play and the app store through the godot-iap plugin. nothing here names its classes, so
# the project also runs without it

const PLUGIN := "res://addons/godot-iap/godot_iap.gd"
const AUTOLOAD := ^"/root/GodotIapPlugin"

var _iap: Node
var _types: GDScript
var _is_open := false


static func exists() -> bool:
	return OS.get_name() in ["Android", "iOS"] and ResourceLoader.exists(PLUGIN)


func open() -> void:
	if _iap == null:
		_iap = get_node_or_null(AUTOLOAD)
		if _iap == null:
			_iap = (load(PLUGIN) as GDScript).new()
			add_child(_iap)
		_types = _iap.Types
		_iap.connect(&"connected", _on_connected)
		_iap.connect(&"disconnected", func() -> void: _is_open = false)
		_iap.connect(&"purchase_updated", _on_purchase)
		_iap.connect(&"purchase_error", _on_error)
	if _iap.init_connection():
		_on_connected()


func buy() -> void:
	if not _is_open:
		open()
	if not _is_open:
		refused.emit("NO CONNECTION")
		return
	var skus: Array[String] = [ShopConfig.PRODUCT]
	var props: Variant = _types.RequestPurchaseProps.new()
	props.type = _types.ProductQueryType.IN_APP
	props.request = _types.RequestPurchasePropsByPlatforms.new()
	props.request.google = _types.RequestPurchaseAndroidProps.new()
	props.request.google.skus = skus
	props.request.apple = _types.RequestPurchaseIOSProps.new()
	props.request.apple.sku = ShopConfig.PRODUCT
	# the answer comes as a signal
	_iap.request_purchase(props)


func restore() -> void:
	if not _is_open:
		open()
	if not _is_open:
		refused.emit("NO CONNECTION")
		return
	_iap.restore_purchases()
	if not _look_for_purchase():
		refused.emit("NOTHING TO RESTORE")


func _on_connected() -> void:
	if _is_open:
		return
	_is_open = true
	_look_for_purchase()
	var skus: Array[String] = [ShopConfig.PRODUCT]
	var request: Variant = _types.ProductRequest.new()
	request.skus = skus
	request.type = _types.ProductQueryType.IN_APP
	for product: Variant in await _iap.fetch_products(request):
		if product.id == ShopConfig.PRODUCT:
			priced.emit(product.display_price)


# an empty list may also mean that the store could not be asked, so it never takes anything away
func _look_for_purchase() -> bool:
	for purchase: Variant in _iap.get_available_purchases():
		if purchase.product_id == ShopConfig.PRODUCT and purchase.purchase_state == _types.PurchaseState.PURCHASED:
			_finish(purchase.to_dict())
			return true
	return false


func _on_purchase(purchase: Dictionary) -> void:
	if purchase.get("productId", "") != ShopConfig.PRODUCT:
		return
	match String(purchase.get("purchaseState", "")).to_lower():
		"purchased":
			_finish(purchase)
		"pending":
			refused.emit("WAITING FOR PAYMENT")


# google gives the money back after three days if nobody says that it arrived
func _finish(purchase: Dictionary) -> void:
	if not purchase.get("isAcknowledgedAndroid", purchase.get("isAcknowledged", false)):
		_iap.finish_transaction_dict(purchase, false)
	bought.emit()


func _on_error(error: Dictionary) -> void:
	match String(error.get("code", "")).to_upper().replace("-", "_"):
		"USER_CANCELED", "USER_CANCELLED":
			refused.emit("")
		"ITEM_ALREADY_OWNED", "ALREADY_OWNED":
			restore()
		"NETWORK_ERROR", "SERVICE_DISCONNECTED", "SERVICE_TIMEOUT":
			refused.emit("NO CONNECTION")
		_:
			push_warning("shop: %s" % [error])
			refused.emit("THAT DID NOT WORK")
