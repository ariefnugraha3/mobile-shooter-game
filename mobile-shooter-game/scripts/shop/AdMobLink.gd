class_name AdMobLink
extends AdLink

# full screen ads through the admob plugin of poing studios. nothing here names its classes, so the
# project also runs without it. one ad is kept ready, and the next is fetched after it was shown

signal closed

const API := "res://addons/admob/gdscript/src/api/"
const SINGLETON := "PoingGodotAdMobInterstitialAd"
const RETRY := 60.0
# seconds after coming back to the app in which the plugin should have said so itself
const PATIENCE := 2.0

var _ad: RefCounted
var _loader: RefCounted
var _is_showing := false


static func exists() -> bool:
	return Engine.has_singleton(SINGLETON) and ResourceLoader.exists(API + "InterstitialAdLoader.gd")


func open() -> void:
	var config: RefCounted = _new("core/RequestConfiguration.gd")
	if ShopConfig.IS_FOR_CHILDREN:
		config.set(&"tag_for_child_directed_treatment", 1)
		config.set(&"tag_for_under_age_of_consent", 1)
	config.set(&"max_ad_content_rating", "G")
	var ads: GDScript = load(API + "MobileAds.gd")
	ads.call(&"set_request_configuration", config)
	ads.call(&"initialize")
	if not OS.is_debug_build() and _unit().begins_with(ShopConfig.TEST_PUBLISHER):
		push_warning("shop: a release with test ads earns nothing, see ShopConfig")
	_fetch()


func is_ready() -> bool:
	return _ad != null


func show_ad() -> void:
	var ad := _ad
	_ad = null
	_is_showing = true
	var events: Object = ad.get(&"full_screen_content_callback")
	events.set(&"on_ad_dismissed_full_screen_content", _close)
	events.set(&"on_ad_failed_to_show_full_screen_content", func(_error: Variant) -> void: _close())
	ad.call(&"show")
	await closed
	ad.call(&"destroy")
	_fetch()


# in case the plugin forgets to say that the ad is gone
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _is_showing:
		await get_tree().create_timer(PATIENCE).timeout
		_close()


func _close() -> void:
	if _is_showing:
		_is_showing = false
		closed.emit()


func _fetch() -> void:
	var answer: RefCounted = _new("listeners/InterstitialAdLoadCallback.gd")
	answer.set(&"on_ad_loaded", func(ad: Variant) -> void: _ad = ad)
	answer.set(&"on_ad_failed_to_load", func(_error: Variant) -> void:
		await get_tree().create_timer(RETRY).timeout
		_fetch())
	_loader = _new("InterstitialAdLoader.gd")
	_loader.call(&"load", _unit(), _new("core/AdRequest.gd"), answer)


func _unit() -> String:
	return ShopConfig.AD_UNITS.get(OS.get_name(), ShopConfig.AD_UNITS.Android)


func _new(path: String) -> RefCounted:
	return (load(API + path) as GDScript).new()
