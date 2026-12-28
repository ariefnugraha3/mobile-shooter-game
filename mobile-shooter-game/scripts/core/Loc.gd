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
	&"setting_privacy": {&"en": "PRIVACY", &"id": "PRIVASI"},
	&"setting_credits": {&"en": "CREDITS", &"id": "KREDIT"},
	&"setting_quality": {&"en": "QUALITY", &"id": "GRAFIS"},
	&"setting_reminder": {&"en": "REMINDER", &"id": "NOTIFIKASI"},
	&"setting_music": {&"en": "MUSIC", &"id": "MUSIK"},
	&"setting_eject": {&"en": "EJECT GAME", &"id": "KELUAR GAME"},
	&"quality_auto": {&"en": "AUTO", &"id": "OTOMATIS"},
	&"quality_low": {&"en": "LOW", &"id": "RENDAH"},
	&"quality_medium": {&"en": "MEDIUM", &"id": "SEDANG"},
	&"quality_high": {&"en": "HIGH", &"id": "TINGGI"},
	&"exit_title": {&"en": "EXIT GAME?", &"id": "KELUAR GAME?"},
	&"exit_body": {&"en": "YOUR SCORES ARE\nSAVED ON DEVICE.", &"id": "SKOR ANDA SUDAH\nDISIMPAN DI HP."},
	&"exit_confirm": {&"en": "EXIT", &"id": "KELUAR"},
	&"exit_cancel": {&"en": "STAY", &"id": "BATAL"},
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
	&"privacy_title": {&"en": "PRIVACY POLICY", &"id": "KEBIJAKAN PRIVASI"},
	&"privacy_body": {
		&"en": "ONEBOXX MANYGAMES RESPECTS YOUR\nPRIVACY.\n\n- SCORES AND SETTINGS ARE SAVED\n  ONLY ON THIS DEVICE.\n- NO ACCOUNT OR SIGN-IN NEEDED.\n- ADS (WHEN ACTIVE) ARE RATED G\n  AND NON-PERSONALIZED FOR ALL\n  AGES (CHILD-DIRECTED MODE).\n- PURCHASES ARE HANDLED SECURELY\n  BY GOOGLE PLAY OR APP STORE.\n- WE DO NOT COLLECT OR SELL YOUR\n  PERSONAL DATA.",
		&"id": "ONEBOXX MANYGAMES MENJAGA\nPRIVASI ANDA.\n\n- SKOR DAN PENGATURAN HANYA\n  DISIMPAN DI PERANGKAT INI.\n- TANPA AKUN DAN TANPA LOGIN.\n- IKLAN (BILA AKTIF) BERATING G\n  DAN NON-PERSONAL UNTUK SEMUA\n  USIA (MODE RAMAH ANAK).\n- PEMBELIAN DIPROSES AMAN OLEH\n  GOOGLE PLAY ATAU APP STORE.\n- KAMI TIDAK MENGUMPULKAN ATAU\n  MENJUAL DATA PRIBADI ANDA.",
	},
	&"privacy_open": {&"en": "OPEN POLICY", &"id": "BUKA WEB"},
	&"privacy_pending": {
		&"en": "ONLINE URL SET BEFORE RELEASE",
		&"id": "URL WEB DIISI SEBELUM RILIS",
	},
	&"credits_page_0_title": {&"en": "CREDITS", &"id": "KREDIT"},
	&"credits_page_1_title": {&"en": "GODOT LICENSE", &"id": "LISENSI GODOT"},
	&"credits_page_2_title": {&"en": "MIT NOTICE", &"id": "KETENTUAN MIT"},
	&"credits_page_3_title": {&"en": "OPEN SOURCE", &"id": "LISENSI LAIN"},
	&"credits_body": {
		&"en": "ONEBOXX MANYGAMES\n\n21 POCKET GAMES\n100% CODE-BUILT ART,\nSOUND AND MUSIC.\n\nBUILT WITH GODOT 4\nNEXT > LICENSES",
		&"id": "ONEBOXX MANYGAMES\n\n21 GAME SAKU\n100% VISUAL, SUARA,\nDAN MUSIK KODE.\n\nDIBUAT DI GODOT 4\nLANJUT > LISENSI",
	},
	&"license_godot_1": {
		&"en": "GODOT ENGINE (MIT LICENSE)\n\nCOPYRIGHT (C) 2014-PRESENT\nGODOT ENGINE CONTRIBUTORS.\nCOPYRIGHT (C) 2007-2014\nJUAN LINIETSKY, ARIEL MANZUR.\n\nPERMISSION IS HEREBY GRANTED, FREE\nOF CHARGE, TO ANY PERSON OBTAINING\nA COPY OF THIS SOFTWARE AND\nASSOCIATED DOCUMENTATION FILES, TO\nDEAL IN THE SOFTWARE WITHOUT\nRESTRICTION, INCLUDING WITHOUT\nLIMITATION THE RIGHTS TO USE, COPY,\nMODIFY, MERGE, PUBLISH, DISTRIBUTE,\nSUBLICENSE, AND/OR SELL COPIES.",
		&"id": "GODOT ENGINE (MIT LICENSE)\n\nCOPYRIGHT (C) 2014-PRESENT\nGODOT ENGINE CONTRIBUTORS.\nCOPYRIGHT (C) 2007-2014\nJUAN LINIETSKY, ARIEL MANZUR.\n\nPERMISSION IS HEREBY GRANTED, FREE\nOF CHARGE, TO ANY PERSON OBTAINING\nA COPY OF THIS SOFTWARE AND\nASSOCIATED DOCUMENTATION FILES, TO\nDEAL IN THE SOFTWARE WITHOUT\nRESTRICTION, INCLUDING WITHOUT\nLIMITATION THE RIGHTS TO USE, COPY,\nMODIFY, MERGE, PUBLISH, DISTRIBUTE,\nSUBLICENSE, AND/OR SELL COPIES.",
	},
	&"license_godot_2": {
		&"en": "THE ABOVE COPYRIGHT NOTICE AND THIS\nPERMISSION NOTICE SHALL BE INCLUDED\nIN ALL COPIES OR SUBSTANTIAL\nPORTIONS OF THE SOFTWARE.\n\nTHE SOFTWARE IS PROVIDED 'AS IS',\nWITHOUT WARRANTY OF ANY KIND,\nEXPRESS OR IMPLIED, INCLUDING BUT\nNOT LIMITED TO THE WARRANTIES OF\nMERCHANTABILITY, FITNESS FOR A\nPARTICULAR PURPOSE AND\nNONINFRINGEMENT. IN NO EVENT SHALL\nTHE AUTHORS OR COPYRIGHT HOLDERS BE\nLIABLE FOR ANY CLAIM, DAMAGES OR\nOTHER LIABILITY ARISING FROM THE\nSOFTWARE.",
		&"id": "THE ABOVE COPYRIGHT NOTICE AND THIS\nPERMISSION NOTICE SHALL BE INCLUDED\nIN ALL COPIES OR SUBSTANTIAL\nPORTIONS OF THE SOFTWARE.\n\nTHE SOFTWARE IS PROVIDED 'AS IS',\nWITHOUT WARRANTY OF ANY KIND,\nEXPRESS OR IMPLIED, INCLUDING BUT\nNOT LIMITED TO THE WARRANTIES OF\nMERCHANTABILITY, FITNESS FOR A\nPARTICULAR PURPOSE AND\nNONINFRINGEMENT. IN NO EVENT SHALL\nTHE AUTHORS OR COPYRIGHT HOLDERS BE\nLIABLE FOR ANY CLAIM, DAMAGES OR\nOTHER LIABILITY ARISING FROM THE\nSOFTWARE.",
	},
	&"license_third_party": {
		&"en": "BUNDLED ENGINE COMPONENTS:\n\n- OPEN SANS FONT (SIL OFL 1.1)\n- JOLT PHYSICS (MIT LICENSE)\n- FREETYPE (FTL / GPLV2)\n- THORVG (MIT LICENSE)\n- LIBPNG, ZLIB, ENET, MBEDTLS\n\nALL GAME ART, 3D MESHES, SHADERS,\nPIXEL FONT, SFX AND MUSIC IN\nONEBOXX MANYGAMES ARE ORIGINAL.\n\nFULL ENGINE LICENSE DETAILS:\nGODOTENGINE.ORG/LICENSE",
		&"id": "KOMPONEN BAWAAN ENGINE:\n\n- OPEN SANS FONT (SIL OFL 1.1)\n- JOLT PHYSICS (MIT LICENSE)\n- FREETYPE (FTL / GPLV2)\n- THORVG (MIT LICENSE)\n- LIBPNG, ZLIB, ENET, MBEDTLS\n\nSELURUH VISUAL, 3D, SHADER, FONT\nPIKSEL, SFX DAN MUSIK ONEBOXX\nMANYGAMES ADALAH 100% ORISINAL.\n\nDETAIL LISENSI ENGINE:\nGODOTENGINE.ORG/LICENSE",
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

	# difficulty selector
	&"select_difficulty": {&"en": "DIFFICULTY", &"id": "PILIH LEVEL"},
	&"diff_easy": {&"en": "EASY", &"id": "MUDAH"},
	&"diff_medium": {&"en": "MEDIUM", &"id": "SEDANG"},
	&"diff_hard": {&"en": "HARD", &"id": "SULIT"},
	&"diff_easy_desc": {&"en": "CALMER PACE + EXTRA ROOM", &"id": "LEBIH SANTAI + LONGGAR"},
	&"diff_medium_desc": {&"en": "CLASSIC ARCADE BALANCE", &"id": "SEIMBANG STANDAR"},
	&"diff_hard_desc": {&"en": "FASTER + TOUGHER RULES", &"id": "CEPAT + LEBIH KETAT"},
	&"diff_badge_fmt": {&"en": "MODE: %s", &"id": "MODE: %s"},

	# express boxx live throttle & brake status
	&"exp_gas_up": {&"en": "GAS +", &"id": "GAS +"},
	&"exp_gas_down": {&"en": "GAS -", &"id": "GAS -"},
	&"exp_gas_ok": {&"en": "GAS OK", &"id": "GAS OK"},
	&"exp_brake_more": {&"en": "BRAKE +", &"id": "REM +"},
	&"exp_brake_ok": {&"en": "ON MARK", &"id": "PAS!"},
	&"exp_brake_less": {&"en": "EASE OFF", &"id": "REM -"},
	&"exp_brake_hard": {&"en": "TOO HARD!", &"id": "REM KERAS!"},

	# patch boxx live button prompts & pad tags
	&"patch_tap_wrench": {&"en": "<< TAP WRENCH!", &"id": "<< TEKAN KUNCI!"},
	&"patch_tap_patch": {&"en": "TAP PATCH!", &"id": "TEKAN TAMBAL!"},
	&"patch_timing_wait": {&"en": "TAP PATCH IN GREEN", &"id": "TAMBAL SAAT HIJAU"},
	&"patch_timing_now": {&"en": "TAP PATCH NOW!", &"id": "TEKAN TAMBAL PAS!"},
	&"patch_hold_pump": {&"en": "HOLD PUMP! >>", &"id": "TAHAN POMPA! >>"},
	&"patch_release_pump": {&"en": "RELEASE PUMP! >>", &"id": "LEPAS POMPA! >>"},
	&"patch_tap_pump": {&"en": "TAP PUMP! >>", &"id": "TEKAN POMPA! >>"},
	&"patch_watch_lights": {&"en": "WATCH LIGHTS...", &"id": "LIHAT LAMPU..."},
	&"patch_repeat_code": {&"en": "REPEAT CODE %d/3", &"id": "ULANGI KODE %d/3"},
	&"patch_overpumped": {&"en": "OVERPUMPED! WAIT", &"id": "KELEBIHAN ANGIN!"},
	&"patch_overrevved": {&"en": "TOO MUCH GAS!", &"id": "KELEBIHAN GAS!"},
	&"patch_use_wrench": {&"en": "USE WRENCH!", &"id": "PAKAI KUNCI!"},
	&"patch_use_patch": {&"en": "USE PATCH!", &"id": "PAKAI TAMBAL!"},
	&"patch_use_pump": {&"en": "USE PUMP!", &"id": "PAKAI POMPA!"},
	&"patch_tag_tap": {&"en": "TAP!", &"id": "TEKAN!"},
	&"patch_tag_green": {&"en": "GREEN!", &"id": "HIJAU!"},
	&"patch_tag_now": {&"en": "NOW!", &"id": "PAS!"},
	&"patch_tag_hold": {&"en": "HOLD!", &"id": "TAHAN!"},
	&"patch_tag_release": {&"en": "RELEASE!", &"id": "LEPAS!"},
	&"patch_tag_wait": {&"en": "WAIT!", &"id": "TUNGGU!"},
	&"patch_tag_watch": {&"en": "WATCH!", &"id": "LIHAT!"},
	&"patch_tag_code": {&"en": "CODE!", &"id": "KODE!"},
	&"patch_menu_mobile": {&"en": "FOLLOW THE GLOWING\nBUTTON EACH STEP!", &"id": "IKUTI TOMBOL MENYALA\nDI SETIAP TAHAP!"},
	&"patch_menu_desktop": {&"en": "A:WRENCH  SPACE:PATCH\nD:PUMP  FOLLOW GLOW", &"id": "A:KUNCI  SPASI:TAMBAL\nD:POMPA  IKUTI LAMPU"},

	# beat boxx rhythm timing prompts & grades
	&"beat_hint_line": {&"en": "HIT ON THE GOLD LINE!", &"id": "PUKUL PAS GARIS EMAS!"},
	&"beat_hint_match": {&"en": "MATCH SHAPE TO DRUM", &"id": "COCOKKAN BENTUK DRUM"},
	&"beat_perfect": {&"en": "PERFECT!", &"id": "SEMPURNA!"},
	&"beat_early": {&"en": "<< EARLY", &"id": "<< KECEPATAN"},
	&"beat_late": {&"en": "LATE >>", &"id": "TELAT >>"},
	&"beat_missed": {&"en": "MISSED", &"id": "LEWAT"},
	&"beat_stray": {&"en": "TOO SOON", &"id": "BELUM PAS"},
	&"beat_menu_mobile": {&"en": "STRIKE THE DRUMS\nON THE GOLD LINE!", &"id": "PUKUL DRUM TEPAT\nDI GARIS EMAS!"},
	&"beat_menu_desktop": {&"en": "D F J K STRIKE DRUMS\nON THE GOLD LINE!", &"id": "D F J K PUKUL DRUM\nTEPAT DI GARIS EMAS!"},

	# shelf control captions
	&"ctrl_tin_platoon": {&"en": "TWO STICKS", &"id": "DUA STICK"},
	&"ctrl_tin_rally": {&"en": "WHEEL + PEDALS", &"id": "SETIR + PEDAL"},
	&"ctrl_tin_cargo": {&"en": "ARROWS + DROP", &"id": "PANAH + LEPAS"},
	&"ctrl_tin_angler": {&"en": "CRANK + ROD", &"id": "ENGKOL + JORAN"},
	&"ctrl_tin_express": {&"en": "THROTTLE + BRAKE", &"id": "GAS + REM"},
	&"ctrl_tin_signal": {&"en": "FOUR SWITCHES", &"id": "EMPAT SAKELAR"},
	&"ctrl_tin_diner": {&"en": "PART KEYS + BELL", &"id": "BAHAN + BEL"},
	&"ctrl_tin_vault": {&"en": "DIAL + HIDE", &"id": "KENOP + SEMBUNYI"},
	&"ctrl_tin_copter": {&"en": "POWER + STICK", &"id": "TENAGA + STICK"},
	&"ctrl_tin_pinball": {&"en": "FLIPPERS + PLUNGER", &"id": "SIRIP + PELATUK"},
	&"ctrl_tin_marble": {&"en": "ONE BIG BALL", &"id": "BOLA GULIR"},
	&"ctrl_tin_boxer": {&"en": "GUARD + TWO FISTS", &"id": "TANGKIS + TINJU"},
	&"ctrl_tin_fire": {&"en": "PEDALS + ARROWS", &"id": "POMPA + PANAH"},
	&"ctrl_tin_castle": {&"en": "SLING + THREE LOADS", &"id": "KETAPEL + MUATAN"},
	&"ctrl_tin_beat": {&"en": "FOUR DRUMS", &"id": "EMPAT DRUM"},
	&"ctrl_tin_kite": {&"en": "STEER + PULL", &"id": "BELOK + TARIK"},
	&"ctrl_tin_trapeze": {&"en": "ONE JUMP BUTTON", &"id": "TOMBOL LOMPAT"},
	&"ctrl_tin_central": {&"en": "EIGHT JACKS + CORDS", &"id": "LUBANG + KABEL"},
	&"ctrl_tin_safari": {&"en": "A CAMERA TO HOLD", &"id": "KAMERA SAKU"},
	&"ctrl_tin_rocket": {&"en": "FIVE INSTRUMENTS", &"id": "LIMA ALAT UKUR"},
	&"ctrl_tin_patch": {&"en": "WRENCH, PRESS + PUMP", &"id": "KUNCI, PRES + POMPA"},
}

# printed labels on all 21 physical controller pads (START stays START in every language)
const PAD_LABELS := {
	"START": {&"en": "START", &"id": "START"},
	"OK": {&"en": "OK", &"id": "OK"},
	"BACK": {&"en": "BACK", &"id": "BALIK"},
	"CANCEL": {&"en": "CANCEL", &"id": "BATAL"},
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
	"STEER": {&"en": "STEER", &"id": "BELOK"},
	"FLY": {&"en": "FLY", &"id": "TERBANG"},
	"JUMP": {&"en": "JUMP", &"id": "LOMPAT"},
	"GRAB": {&"en": "GRAB", &"id": "TANGKAP"},
	"TAP ON GREEN": {&"en": "TAP ON GREEN", &"id": "TEKAN SAAT HIJAU"},
	"TAP TO CATCH": {&"en": "TAP TO CATCH", &"id": "TEKAN TANGKAP"},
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
	"WRENCH": {&"en": "WRENCH", &"id": "KUNCI"},
	"PATCH": {&"en": "PATCH", &"id": "TAMBAL"},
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
