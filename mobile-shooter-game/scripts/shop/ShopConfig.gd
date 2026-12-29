class_name ShopConfig
extends RefCounted

# what has to match the store and the ad account. see section 11 of the style guide

# one product, bought once: no more ads
const PRODUCT := "oneboxx_full"
# AdMob App IDs (configured in AndroidManifest.xml / Info.plist)
const APP_IDS := {
	"Android": "ca-app-pub-4245861986187797~8291084099",
	"iOS": "",
}
# Production interstitial ad units (used in release builds only)
# Default Android unit: close-mini-game
const AD_UNITS := {
	"Android": "ca-app-pub-4245861986187797/1342532363",
	"iOS": "ca-app-pub-3940256099942544/4411468910",
}
# Per-placement production interstitial units
const PLACEMENT_UNITS := {
	&"eject": {
		"Android": "ca-app-pub-4245861986187797/1342532363", # close-mini-game
		"iOS": "ca-app-pub-3940256099942544/4411468910",
	},
	&"game_over": {
		"Android": "ca-app-pub-4245861986187797/7489655232", # game-over-three-times
		"iOS": "ca-app-pub-3940256099942544/4411468910",
	},
}
# Google's official test interstitial units (always used automatically in debug builds)
const TEST_AD_UNITS := {
	"Android": "ca-app-pub-3940256099942544/1033173712",
	"iOS": "ca-app-pub-3940256099942544/4411468910",
}
const TEST_PUBLISHER := "ca-app-pub-3940256099942544"
# the console looks like a toy, so the stores may count children among its players: only ads rated
# for everybody, and none that follow anybody around
const IS_FOR_CHILDREN := true
# set your hosted privacy policy URL (https://...) before publishing to Google Play / App Store
const PRIVACY_URL := ""
