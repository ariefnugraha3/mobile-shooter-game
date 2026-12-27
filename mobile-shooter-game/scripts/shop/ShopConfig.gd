class_name ShopConfig
extends RefCounted

# what has to match the store and the ad account. see section 11 of the style guide

# one product, bought once: no more ads, and the special games
const PRODUCT := "awikwokboxx_full"
# google's own ids for trying things out. replace them before the release, never click on real ads
const AD_UNITS := {
	"Android": "ca-app-pub-3940256099942544/1033173712",
	"iOS": "ca-app-pub-3940256099942544/4411468910",
}
const TEST_PUBLISHER := "ca-app-pub-3940256099942544"
# the console looks like a toy, so the stores may count children among its players: only ads rated
# for everybody, and none that follow anybody around
const IS_FOR_CHILDREN := true
# set your hosted privacy policy URL (https://...) before publishing to Google Play / App Store
const PRIVACY_URL := ""
