class_name AdMobLink
extends AdLink

# full screen interstitial ads through the Poing Studios Godot AdMob plugin (v5.x / GMA Next-Gen).
# keeps one preloaded ad per placement (&"eject" = close-mini-game, &"game_over" = game-over-three-times)
# and automatically swaps in Google's official test ad unit IDs during debug builds so self-testing is safe.

signal closed

const API := "res://addons/admob/gdscript/src/api/"
const SINGLETON := "PoingGodotAdMobInterstitialAd"
const PLACEMENTS: Array[StringName] = [&"eject", &"game_over"]
const RETRY := 60.0
# seconds after coming back to the app in which the plugin should have said so itself
const PATIENCE := 2.0

var _ads: Dictionary = {}
var _loading: Dictionary = {}
var _is_showing := false
var _initialized := false


static func exists() -> bool:
	return Engine.has_singleton(SINGLETON) and ResourceLoader.exists(API + "InterstitialAdLoader.gd")


static func unit_for(placement: StringName = &"eject", is_debug := OS.is_debug_build(), platform := OS.get_name()) -> String:
	if is_debug:
		return ShopConfig.TEST_AD_UNITS.get(platform, ShopConfig.TEST_AD_UNITS.Android)
	var by_placement: Dictionary = ShopConfig.PLACEMENT_UNITS.get(placement, ShopConfig.AD_UNITS)
	return by_placement.get(platform, by_placement.Android)


func open() -> void:
	var config: RefCounted = _new("core/RequestConfiguration.gd")
	if ShopConfig.IS_FOR_CHILDREN:
		config.set(&"tag_for_child_directed_treatment", 1)
		config.set(&"tag_for_under_age_of_consent", 1)
	config.set(&"max_ad_content_rating", "G")
	var ads: GDScript = load(API + "MobileAds.gd")
	ads.call(&"set_request_configuration", config)
	if not OS.is_debug_build():
		for placement: StringName in PLACEMENTS:
			if unit_for(placement, false).begins_with(ShopConfig.TEST_PUBLISHER):
				push_warning("shop: release placement '%s' still uses a test ad unit, see ShopConfig" % placement)
	var on_init: RefCounted = _new("listeners/OnInitializationCompleteListener.gd")
	on_init.set(&"on_initialization_complete", func(_status: Variant) -> void:
		_initialized = true
		print("AdMob: initialized (debug=%s)" % OS.is_debug_build())
		for placement: StringName in PLACEMENTS:
			_fetch(placement))
	ads.call(&"initialize", on_init)


func is_ready() -> bool:
	return is_ready_for(&"eject")


func is_ready_for(placement: StringName) -> bool:
	var key := placement if placement in PLACEMENTS else &"eject"
	return _ads.get(key) != null


func show_ad() -> void:
	await show_ad_for(&"eject")


func show_ad_for(placement: StringName) -> void:
	var key := placement if placement in PLACEMENTS else &"eject"
	var ad: RefCounted = _ads.get(key)
	if ad == null:
		return
	_ads.erase(key)
	_is_showing = true
	var events: Object = ad.get(&"full_screen_content_callback")
	events.set(&"on_ad_showed_full_screen_content", func() -> void:
		print("AdMob: showed '%s'" % key))
	events.set(&"on_ad_dismissed_full_screen_content", _close)
	events.set(&"on_ad_failed_to_show_full_screen_content", func(error: Variant) -> void:
		push_warning("AdMob: failed to show '%s': %s" % [key, str(error.get(&"message") if error != null else error)])
		_close())
	ad.call(&"show")
	await closed
	ad.call(&"destroy")
	if _initialized:
		_fetch(key)


# in case the plugin forgets to say that the ad is gone
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _is_showing:
		await get_tree().create_timer(PATIENCE).timeout
		_close()


func _close() -> void:
	if _is_showing:
		_is_showing = false
		closed.emit()


func _fetch(placement: StringName) -> void:
	if _loading.get(placement, false) or _ads.get(placement) != null:
		return
	_loading[placement] = true
	var unit_id := unit_for(placement)
	var answer: RefCounted = _new("listeners/InterstitialAdLoadCallback.gd")
	answer.set(&"on_ad_loaded", func(ad: Variant) -> void:
		_loading[placement] = false
		_ads[placement] = ad
		print("AdMob: loaded '%s' (%s)" % [placement, unit_id]))
	answer.set(&"on_ad_failed_to_load", func(error: Variant) -> void:
		_loading[placement] = false
		print("AdMob: failed to load '%s': %s" % [placement, str(error.get(&"message") if error != null else error)])
		await get_tree().create_timer(RETRY).timeout
		_fetch(placement))
	var loader: RefCounted = _new("InterstitialAdLoader.gd")
	loader.call(&"load", unit_id, _new("core/AdRequest.gd"), answer)


func _new(path: String) -> RefCounted:
	return (load(API + path) as GDScript).new()
