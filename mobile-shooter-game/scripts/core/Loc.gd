class_name Loc
extends RefCounted

# simple key-based localization. add a new language code to LANGUAGES and NAMES, then add its
# entries to STRINGS (missing keys fall back to English). every value must use PixelFont glyphs

const LANGUAGES: Array[StringName] = [&"en", &"id"]
const NAMES := {
	&"en": "ENGLISH",
	&"id": "INDONESIA",
}

const STRINGS := {
	# shell & pad captions
	&"pill_start": {&"en": "START", &"id": "START"},
	&"pill_settings": {&"en": "SETTINGS", &"id": "SETELAN"},
	&"pad_start": {&"en": "START", &"id": "START"},
	&"pad_ok": {&"en": "OK", &"id": "OK"},
	&"pad_back": {&"en": "BACK", &"id": "BALIK"},

	# home shelf
	&"play": {&"en": "PLAY", &"id": "MAIN"},
	&"watch": {&"en": "WATCH", &"id": "TONTON"},
	&"no_ads": {&"en": "NO ADS", &"id": "NO IKLAN"},
	&"special_game": {&"en": "SPECIAL GAME", &"id": "GAME SPESIAL"},
	&"best_fmt": {&"en": "BEST %06d", &"id": "REKOR %06d"},

	# settings menu
	&"settings_title": {&"en": "SETTINGS", &"id": "PENGATURAN"},
	&"setting_sound": {&"en": "SOUND", &"id": "SUARA"},
	&"setting_skin": {&"en": "SKIN", &"id": "SKIN"},
	&"setting_language": {&"en": "LANGUAGE", &"id": "BAHASA"},
	&"setting_remove_ads": {&"en": "REMOVE ADS", &"id": "HAPUS IKLAN"},
	&"setting_credits": {&"en": "CREDITS", &"id": "KREDIT"},
	&"on": {&"en": "ON", &"id": "NYALA"},
	&"off": {&"en": "OFF", &"id": "MATI"},
	&"owned": {&"en": "OWNED", &"id": "AKTIF"},
	&"buy_short": {&"en": "BUY", &"id": "BELI"},
	&"open_short": {&"en": "OPEN", &"id": "BUKA"},
	&"settings_nav": {&"en": "OK: SELECT   BACK: EXIT", &"id": "OK: PILIH  BALIK: KELUAR"},
	&"remove_ads_desc": {
		&"en": "UNLOCK %d SPECIAL\nGAMES AND REMOVE\nALL ADS. PAY ONCE,\nYOURS FOR GOOD.",
		&"id": "BUKA %d GAME SPESIAL\nDAN HAPUS SEMUA\nIKLAN. BAYAR SEKALI\nUNTUK SELAMANYA.",
	},
	&"remove_ads_confirm": {
		&"en": "PRESS OK TO BUY",
		&"id": "TEKAN OK UNTUK BELI",
	},
	&"credits_body": {
		&"en": "TINBOX CONSOLE\n\n20 POCKET GAMES\n100% CODE-BUILT ART,\nSOUND AND MUSIC.\n\nMADE WITH GODOT 4",
		&"id": "KONSOL TINBOX\n\n20 GAME SAKU\n100% VISUAL, SUARA,\nDAN MUSIK KODE.\n\nDIBUAT DI GODOT 4",
	},
	&"back": {&"en": "BACK", &"id": "KEMBALI"},
	&"restore": {&"en": "RESTORE PURCHASE", &"id": "PULIHKAN BELI"},
	&"one_moment": {&"en": "ONE MOMENT", &"id": "SEBENTAR"},
	&"not_now": {&"en": "NOT NOW", &"id": "NANTI SAJA"},
	&"whole_box": {&"en": "THE WHOLE BOX", &"id": "PAKET LENGKAP"},
	&"special_count": {&"en": "%d SPECIAL GAMES", &"id": "%d GAME SPESIAL"},
	&"offer_footer": {&"en": "AND NO MORE ADS.\nPAID ONCE, YOURS FOR GOOD", &"id": "DAN BEBAS IKLAN.\nBAYAR SEKALI, SELAMANYA"},

	# common game hud buttons & labels
	&"start": {&"en": "START", &"id": "MULAI"},
	&"unlock": {&"en": "UNLOCK", &"id": "BUKA"},
	&"resume": {&"en": "RESUME", &"id": "LANJUT"},
	&"restart": {&"en": "RESTART", &"id": "ULANG"},
	&"done": {&"en": "DONE", &"id": "SELESAI"},
	&"how_to_play": {&"en": "HOW TO PLAY", &"id": "CARA MAIN"},
	&"sound_on": {&"en": "SOUND ON", &"id": "SUARA ON"},
	&"sound_off": {&"en": "SOUND OFF", &"id": "SUARA OFF"},
	&"eject": {&"en": "EJECT", &"id": "KELUAR"},

	# tutorial viewer
	&"guide_controls": {&"en": "CONTROLS", &"id": "KONTROL"},
	&"guide_goal": {&"en": "GOAL", &"id": "TUJUAN"},
	&"guide_rules": {&"en": "RULES", &"id": "ATURAN"},
	&"guide_watch": {&"en": "WATCH OUT", &"id": "WASPADA"},
	&"guide_close": {&"en": "CLOSE", &"id": "TUTUP"},
	&"guide_prev": {&"en": "< PREV", &"id": "< BALIK"},
	&"guide_next": {&"en": "NEXT >", &"id": "LANJUT >"},
	&"guide_done": {&"en": "DONE", &"id": "SELESAI"},

	# shelf control captions
	&"ctrl_tin_platoon": {&"en": "TWO STICKS", &"id": "DUA STICK"},
	&"ctrl_tin_rally": {&"en": "WHEEL + PEDALS", &"id": "SETIR + PEDAL"},
	&"ctrl_tin_cargo": {&"en": "LEVER + DROP", &"id": "TUAS + LEPAS"},
	&"ctrl_tin_angler": {&"en": "CRANK + ROD", &"id": "ENGKOL + JORAN"},
	&"ctrl_tin_express": {&"en": "THROTTLE + BRAKE", &"id": "GAS + REM"},
	&"ctrl_tin_signal": {&"en": "FOUR SWITCHES", &"id": "EMPAT SAKELAR"},
	&"ctrl_tin_diner": {&"en": "PART KEYS + BELL", &"id": "BAHAN + BEL"},
	&"ctrl_tin_vault": {&"en": "DIAL + HIDE", &"id": "KENOP + SEMBUNYI"},
	&"ctrl_tin_copter": {&"en": "POWER + STICK", &"id": "TENAGA + STICK"},
	&"ctrl_tin_pinball": {&"en": "FLIPPERS + PLUNGER", &"id": "SIRIP + PELATUK"},
	&"ctrl_tin_marble": {&"en": "ONE BIG BALL", &"id": "BOLA GULIR"},
	&"ctrl_tin_boxer": {&"en": "GUARD + TWO FISTS", &"id": "TANGKIS + TINJU"},
	&"ctrl_tin_fire": {&"en": "TWO PEDALS + LEVER", &"id": "POMPA + TUAS"},
	&"ctrl_tin_castle": {&"en": "SLING + THREE LOADS", &"id": "KETAPEL + MUATAN"},
	&"ctrl_tin_beat": {&"en": "FOUR DRUMS", &"id": "EMPAT DRUM"},
	&"ctrl_tin_kite": {&"en": "ONE STRING", &"id": "SATU TALI"},
	&"ctrl_tin_trapeze": {&"en": "A BAR TO HOLD", &"id": "BATANG AYUN"},
	&"ctrl_tin_central": {&"en": "EIGHT JACKS + CORDS", &"id": "LUBANG + KABEL"},
	&"ctrl_tin_safari": {&"en": "A CAMERA TO HOLD", &"id": "KAMERA SAKU"},
	&"ctrl_tin_rocket": {&"en": "FIVE INSTRUMENTS", &"id": "LIMA ALAT UKUR"},
}

# printed labels on all 21 physical controller pads (START stays START in every language)
const PAD_LABELS := {
	"START": {&"en": "START", &"id": "START"},
	"OK": {&"en": "OK", &"id": "OK"},
	"BACK": {&"en": "BACK", &"id": "BALIK"},
	"MOVE": {&"en": "MOVE", &"id": "GERAK"},
	"AIM / FIRE": {&"en": "AIM / FIRE", &"id": "BIDIK / TEMBAK"},
	"BRAKE": {&"en": "BRAKE", &"id": "REM"},
	"GAS": {&"en": "GAS", &"id": "GAS"},
	"CRANE": {&"en": "CRANE", &"id": "DEREK"},
	"DROP": {&"en": "DROP", &"id": "LEPAS"},
	"REEL": {&"en": "REEL", &"id": "GULUNG"},
	"CAST+PULL": {&"en": "CAST+PULL", &"id": "LEMPAR+TARIK"},
	"THROTTLE": {&"en": "THROTTLE", &"id": "GAS"},
	"WHISTLE": {&"en": "WHISTLE", &"id": "PELUIT"},
	"RING": {&"en": "RING", &"id": "BEL"},
	"HOLD TO HIDE": {&"en": "HOLD TO HIDE", &"id": "TAHAN SEMBUNYI"},
	"POWER": {&"en": "POWER", &"id": "TENAGA"},
	"LEAN": {&"en": "LEAN", &"id": "ARAH"},
	"PULL": {&"en": "PULL", &"id": "TARIK"},
	"LEFT": {&"en": "LEFT", &"id": "KIRI"},
	"RIGHT": {&"en": "RIGHT", &"id": "KANAN"},
	"SWIPE\nTO ROLL": {&"en": "SWIPE\nTO ROLL", &"id": "USAP\nGULIR"},
	"HOLD\nTO BRAKE": {&"en": "HOLD\nTO BRAKE", &"id": "TAHAN\nREM"},
	"GUARD": {&"en": "GUARD", &"id": "TANGKIS"},
	"PUNCH": {&"en": "PUNCH", &"id": "PUKUL"},
	"AIM": {&"en": "AIM", &"id": "ARAH"},
	"PUMP": {&"en": "PUMP", &"id": "POMPA"},
	"BOULDER": {&"en": "BOULDER", &"id": "BATU"},
	"PEBBLES": {&"en": "PEBBLES", &"id": "KERIKIL"},
	"FIRE POT": {&"en": "FIRE POT", &"id": "API"},
	"PULL\nLET GO": {&"en": "PULL\nLET GO", &"id": "TARIK\nLEPAS"},
	"PULL\nTO FLY": {&"en": "PULL\nTO FLY", &"id": "TARIK\nTERBANG"},
	"LET GO\nTO TURN": {&"en": "LET GO\nTO TURN", &"id": "LEPAS\nBELOK"},
	"SLIDE TO SWING": {&"en": "SLIDE TO SWING", &"id": "GESER AYUN"},
	"LET GO TO FLY": {&"en": "LET GO TO FLY", &"id": "LEPAS TERBANG"},
	"ZOOM": {&"en": "ZOOM", &"id": "ZOOM"},
	"SHUTTER": {&"en": "SHUTTER", &"id": "POTRET"},
	"THRUST": {&"en": "THRUST", &"id": "GAS"},
	"HEAT": {&"en": "HEAT", &"id": "SUHU"},
	"TILT": {&"en": "TILT", &"id": "MIRING"},
	"AIR": {&"en": "AIR", &"id": "UDARA"},
	"STEAM": {&"en": "STEAM", &"id": "UAP"},
}

static var current: StringName = &"en"


static func set_language(code: StringName) -> void:
	current = code if code in LANGUAGES else &"en"


static func next_language() -> StringName:
	var idx := LANGUAGES.find(current)
	return LANGUAGES[(idx + 1) % LANGUAGES.size()]


static func language_name(code := current) -> String:
	return String(NAMES.get(code, "ENGLISH"))


static func t(key: StringName) -> String:
	var entry: Dictionary = STRINGS.get(key, {})
	if entry.has(current):
		return entry[current]
	return entry.get(&"en", String(key))


# maps printed controller labels to the active language (START always stays START)
static func pad_label(english: String) -> String:
	if not PAD_LABELS.has(english):
		return english
	var entry: Dictionary = PAD_LABELS[english]
	return entry.get(current, entry.get(&"en", english))


# maps common hardcoded English action labels to localized labels
static func action_label(english: String) -> String:
	match english:
		"START":
			return t(&"start")
		"RESUME":
			return t(&"resume")
		"RESTART":
			return t(&"restart")
		"DONE":
			return t(&"done")
		"PLAY":
			return t(&"play")
		_:
			return english
