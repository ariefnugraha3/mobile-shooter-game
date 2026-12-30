class_name Loc
extends RefCounted

# key-based localization for 9 languages (en, id, es, pt, fr, de, ru, zh, ja).
# Latin + Cyrillic use PixelFont 5x7 glyphs; CJK falls back to OS SystemFont (0 MB asset cost).
# fresh installs follow the device system language via system_language().

const LANGUAGES: Array[StringName] = [&"en", &"id", &"es", &"pt", &"fr", &"de", &"ru", &"zh", &"ja"]
const NAMES := {
	&"en": "ENGLISH",
	&"id": "INDONESIA",
	&"es": "ESPAÑOL",
	&"pt": "PORTUGUÊS",
	&"fr": "FRANÇAIS",
	&"de": "DEUTSCH",
	&"ru": "РУССКИЙ",
	&"zh": "中文",
	&"ja": "日本語",
}

const STRINGS := {
	# shell & pad captions
	&"pill_start": {&"en": "START", &"id": "START", &"es": "START", &"pt": "START", &"fr": "START", &"de": "START", &"ru": "START", &"zh": "START", &"ja": "START"},
	&"pill_settings": {&"en": "SETTINGS", &"id": "SETELAN", &"es": "AJUSTES", &"pt": "AJUSTES", &"fr": "OPTIONS", &"de": "OPTIONEN", &"ru": "НАСТРОЙКИ", &"zh": "设置", &"ja": "設定"},
	&"pad_start": {&"en": "START", &"id": "START", &"es": "START", &"pt": "START", &"fr": "START", &"de": "START", &"ru": "START", &"zh": "START", &"ja": "START"},
	&"pad_ok": {&"en": "OK", &"id": "OK", &"es": "OK", &"pt": "OK", &"fr": "OK", &"de": "OK", &"ru": "OK", &"zh": "确定", &"ja": "決定"},
	&"pad_back": {&"en": "BACK", &"id": "BALIK", &"es": "ATRÁS", &"pt": "VOLTAR", &"fr": "RETOUR", &"de": "ZURÜCK", &"ru": "НАЗАД", &"zh": "返回", &"ja": "戻る"},

	# home shelf
	&"play": {&"en": "PLAY", &"id": "MAIN", &"es": "JUGAR", &"pt": "JOGAR", &"fr": "JOUER", &"de": "SPIELEN", &"ru": "ИГРАТЬ", &"zh": "开始", &"ja": "遊ぶ"},
	&"watch": {&"en": "WATCH", &"id": "TONTON", &"es": "VER", &"pt": "VER", &"fr": "VOIR", &"de": "SEHEN", &"ru": "СМОТРЕТЬ", &"zh": "观看", &"ja": "見る"},
	&"no_ads": {&"en": "REMOVE ADS", &"id": "HILANGKAN IKLAN", &"es": "QUITAR ANUNCIOS", &"pt": "REMOVER ANÚNCIOS", &"fr": "RETIRER PUBS", &"de": "WERBUNG WEG", &"ru": "УБРАТЬ РЕКЛАМУ", &"zh": "去除广告", &"ja": "広告を削除"},
	&"special_game": {&"en": "SPECIAL GAME", &"id": "GAME SPESIAL", &"es": "JUEGO ESPECIAL", &"pt": "JOGO ESPECIAL", &"fr": "JEU SPÉCIAL", &"de": "SPEZIALSPIEL", &"ru": "ОСОБАЯ ИГРА", &"zh": "特别游戏", &"ja": "特別ゲーム"},
	&"best_fmt": {&"en": "BEST %06d", &"id": "REKOR %06d", &"es": "RÉCORD %06d", &"pt": "RECORDE %06d", &"fr": "RECORD %06d", &"de": "REKORD %06d", &"ru": "РЕКОРД %06d", &"zh": "最高 %06d", &"ja": "記録 %06d"},

	# settings menu
	&"settings_title": {&"en": "SETTINGS", &"id": "PENGATURAN", &"es": "AJUSTES", &"pt": "AJUSTES", &"fr": "OPTIONS", &"de": "OPTIONEN", &"ru": "НАСТРОЙКИ", &"zh": "设置", &"ja": "設定"},
	&"setting_sound": {&"en": "SOUND", &"id": "SUARA", &"es": "SONIDO", &"pt": "SOM", &"fr": "SON", &"de": "TON", &"ru": "ЗВУК", &"zh": "音效", &"ja": "音"},
	&"setting_skin": {&"en": "SKIN", &"id": "SKIN", &"es": "TEMA", &"pt": "VISUAL", &"fr": "THÈME", &"de": "DESIGN", &"ru": "СКИН", &"zh": "外观", &"ja": "外装"},
	&"setting_language": {&"en": "LANGUAGE", &"id": "BAHASA", &"es": "IDIOMA", &"pt": "IDIOMA", &"fr": "LANGUE", &"de": "SPRACHE", &"ru": "ЯЗЫК", &"zh": "语言", &"ja": "言語"},
	&"setting_remove_ads": {&"en": "REMOVE ADS", &"id": "HAPUS IKLAN", &"es": "SIN ANUNCIOS", &"pt": "SEM ANÚNCIOS", &"fr": "SANS PUB", &"de": "KEINE WERB.", &"ru": "БЕЗ РЕКЛАМЫ", &"zh": "去广告", &"ja": "広告解除"},
	&"setting_privacy": {&"en": "PRIVACY", &"id": "PRIVASI", &"es": "PRIVACIDAD", &"pt": "PRIVACIDADE", &"fr": "CONFIDENT.", &"de": "DATENSCHUTZ", &"ru": "ПРИВАТНОСТЬ", &"zh": "隐私", &"ja": "規約"},
	&"setting_credits": {&"en": "CREDITS", &"id": "KREDIT", &"es": "CRÉDITOS", &"pt": "CRÉDITOS", &"fr": "CRÉDITS", &"de": "CREDITS", &"ru": "АВТОРЫ", &"zh": "致谢", &"ja": "制作"},
	&"setting_quality": {&"en": "QUALITY", &"id": "GRAFIS", &"es": "GRÁFICOS", &"pt": "GRÁFICOS", &"fr": "QUALITÉ", &"de": "GRAFIK", &"ru": "ГРАФИКА", &"zh": "画质", &"ja": "画質"},
	&"setting_reminder": {&"en": "REMINDER", &"id": "NOTIFIKASI", &"es": "AVISOS", &"pt": "AVISOS", &"fr": "RAPPEL", &"de": "ERINNERUNG", &"ru": "НАПОМИН.", &"zh": "提醒", &"ja": "通知"},
	&"setting_music": {&"en": "MUSIC", &"id": "MUSIK", &"es": "MÚSICA", &"pt": "MÚSICA", &"fr": "MUSIQUE", &"de": "MUSIK", &"ru": "МУЗЫКА", &"zh": "音乐", &"ja": "音楽"},
	&"setting_eject": {&"en": "EJECT GAME", &"id": "KELUAR GAME", &"es": "SALIR JUEGO", &"pt": "SAIR JOGO", &"fr": "QUITTER JEU", &"de": "SPIEL RAUS", &"ru": "ВЫЙТИ", &"zh": "退出游戏", &"ja": "終了"},
	&"quality_auto": {&"en": "AUTO", &"id": "OTOMATIS", &"es": "AUTO", &"pt": "AUTO", &"fr": "AUTO", &"de": "AUTO", &"ru": "АВТО", &"zh": "自动", &"ja": "自動"},
	&"quality_low": {&"en": "LOW", &"id": "RENDAH", &"es": "BAJA", &"pt": "BAIXA", &"fr": "BASSE", &"de": "NIEDR.", &"ru": "НИЗ.", &"zh": "低", &"ja": "低"},
	&"quality_medium": {&"en": "MEDIUM", &"id": "SEDANG", &"es": "MEDIA", &"pt": "MÉDIA", &"fr": "MOYEN.", &"de": "MITTEL", &"ru": "СР.", &"zh": "中", &"ja": "中"},
	&"quality_high": {&"en": "HIGH", &"id": "TINGGI", &"es": "ALTA", &"pt": "ALTA", &"fr": "HAUTE", &"de": "HOCH", &"ru": "ВЫС.", &"zh": "高", &"ja": "高"},
	&"exit_title": {&"en": "EXIT GAME?", &"id": "KELUAR GAME?", &"es": "¿SALIR?", &"pt": "SAIR?", &"fr": "QUITTER?", &"de": "BEENDEN?", &"ru": "ВЫЙТИ?", &"zh": "退出游戏？", &"ja": "終了しますか？"},
	&"exit_body": {
		&"en": "YOUR SCORES ARE\nSAVED ON DEVICE.",
		&"id": "SKOR ANDA SUDAH\nDISIMPAN DI HP.",
		&"es": "TUS RÉCORDS SE\nGUARDAN AQUÍ.",
		&"pt": "SEUS RECORDES\nFICAM SALVOS.",
		&"fr": "VOS SCORES SONT\nSAUVEGARDÉS.",
		&"de": "DEINE REKORDE\nSIND GESPEICHERT.",
		&"ru": "РЕКОРДЫ СОХРАНЕНЫ\nНА УСТРОЙСТВЕ.",
		&"zh": "成绩已保存在\n本机设备中。",
		&"ja": "スコアは本体に\n保存されます。",
	},
	&"exit_confirm": {&"en": "EXIT", &"id": "KELUAR", &"es": "SALIR", &"pt": "SAIR", &"fr": "QUITTER", &"de": "BEENDEN", &"ru": "ВЫЙТИ", &"zh": "退出", &"ja": "終了"},
	&"exit_cancel": {&"en": "STAY", &"id": "BATAL", &"es": "QUEDAR", &"pt": "FICAR", &"fr": "RESTER", &"de": "BLEIBEN", &"ru": "ОСТАТЬСЯ", &"zh": "留下", &"ja": "続ける"},
	&"on": {&"en": "ON", &"id": "NYALA", &"es": "SÍ", &"pt": "SIM", &"fr": "OUI", &"de": "AN", &"ru": "ВКЛ", &"zh": "开", &"ja": "入"},
	&"off": {&"en": "OFF", &"id": "MATI", &"es": "NO", &"pt": "NÃO", &"fr": "NON", &"de": "AUS", &"ru": "ВЫКЛ", &"zh": "关", &"ja": "切"},
	&"owned": {&"en": "OWNED", &"id": "AKTIF", &"es": "ACTIVO", &"pt": "ATIVO", &"fr": "ACTIF", &"de": "AKTIV", &"ru": "КУПЛ.", &"zh": "已购", &"ja": "購入済"},
	&"buy_short": {&"en": "BUY", &"id": "BELI", &"es": "COMPRAR", &"pt": "COMPRAR", &"fr": "ACHETER", &"de": "KAUFEN", &"ru": "КУПИТЬ", &"zh": "购买", &"ja": "購入"},
	&"open_short": {&"en": "OPEN", &"id": "BUKA", &"es": "ABRIR", &"pt": "ABRIR", &"fr": "OUVRIR", &"de": "ÖFFNEN", &"ru": "ОТКР.", &"zh": "打开", &"ja": "開く"},
	&"settings_nav": {
		&"en": "OK: SELECT   BACK: EXIT",
		&"id": "OK: PILIH  BALIK: KELUAR",
		&"es": "OK: ELEGIR  ATRÁS: SALIR",
		&"pt": "OK: OPÇÃO  VOLTAR: SAIR",
		&"fr": "OK: CHOIX  RETOUR: SORTIR",
		&"de": "OK: WAHL  ZURÜCK: RAUS",
		&"ru": "OK: ВЫБОР  НАЗАД: ВЫХОД",
		&"zh": "确定:选择  返回:退出",
		&"ja": "決定:選択  戻る:終了",
	},
	&"remove_ads_desc": {
		&"en": "REMOVE ALL ADS.\nPAY ONCE,\nYOURS FOR GOOD.",
		&"id": "HAPUS SEMUA IKLAN.\nBAYAR SEKALI\nUNTUK SELAMANYA.",
		&"es": "SIN ANUNCIOS.\nPAGA UNA VEZ,\nPARA SIEMPRE.",
		&"pt": "SEM ANÚNCIOS.\nPAGUE UMA VEZ,\nPARA SEMPRE.",
		&"fr": "SANS PUBLICITÉ.\nUN SEUL ACHAT,\nÀ VIE.",
		&"de": "OHNE WERBUNG.\nEINMAL ZAHLEN,\nFÜR IMMER.",
		&"ru": "УБЕРИТЕ РЕКЛАМУ.\nОДИН ПЛАТЁЖ\nНАВСЕГДА.",
		&"zh": "永久去除所有广告。\n一次买断，\n终身有效。",
		&"ja": "広告をすべて削除。\n買い切りで\nずっと快適。",
	},
	&"remove_ads_confirm": {
		&"en": "PRESS OK TO BUY",
		&"id": "TEKAN OK UNTUK BELI",
		&"es": "PULSA OK: COMPRAR",
		&"pt": "APERTE OK: COMPRAR",
		&"fr": "OK POUR ACHETER",
		&"de": "OK ZUM KAUFEN",
		&"ru": "ЖМИ OK: КУПИТЬ",
		&"zh": "按确定购买",
		&"ja": "決定で購入",
	},
	&"privacy_title": {&"en": "PRIVACY POLICY", &"id": "KEBIJAKAN PRIVASI", &"es": "PRIVACIDAD", &"pt": "PRIVACIDADE", &"fr": "CONFIDENTIALITÉ", &"de": "DATENSCHUTZ", &"ru": "ПРИВАТНОСТЬ", &"zh": "隐私政策", &"ja": "プライバシー"},
	&"privacy_body": {
		&"en": "ONEBOXX MANYGAMES RESPECTS YOUR\nPRIVACY.\n\n- SCORES AND SETTINGS ARE SAVED\n  ONLY ON THIS DEVICE.\n- NO ACCOUNT OR SIGN-IN NEEDED.\n- ADS (WHEN ACTIVE) ARE RATED G\n  AND NON-PERSONALIZED FOR ALL\n  AGES (CHILD-DIRECTED MODE).\n- PURCHASES ARE HANDLED SECURELY\n  BY GOOGLE PLAY OR APP STORE.\n- WE DO NOT COLLECT OR SELL YOUR\n  PERSONAL DATA.",
		&"id": "ONEBOXX MANYGAMES MENJAGA\nPRIVASI ANDA.\n\n- SKOR DAN PENGATURAN HANYA\n  DISIMPAN DI PERANGKAT INI.\n- TANPA AKUN DAN TANPA LOGIN.\n- IKLAN (BILA AKTIF) BERATING G\n  DAN NON-PERSONAL UNTUK SEMUA\n  USIA (MODE RAMAH ANAK).\n- PEMBELIAN DIPROSES AMAN OLEH\n  GOOGLE PLAY ATAU APP STORE.\n- KAMI TIDAK MENGUMPULKAN ATAU\n  MENJUAL DATA PRIBADI ANDA.",
		&"es": "ONEBOXX MANYGAMES RESPETA TU\nPRIVACIDAD.\n\n- RÉCORDS Y AJUSTES SE GUARDAN\n  SOLO EN ESTE DISPOSITIVO.\n- NO NECESITAS CUENTA.\n- LOS ANUNCIOS SON APTOS (G) Y\n  NO PERSONALIZADOS.\n- COMPRAS SEGURAS EN GOOGLE\n  PLAY O APP STORE.\n- NO VENDEMOS DATOS PERSONALES.",
		&"pt": "ONEBOXX MANYGAMES RESPEITA SUA\nPRIVACIDADE.\n\n- RECORDES E AJUSTES FICAM\n  APENAS NESTE DISPOSITIVO.\n- SEM CONTA OU LOGIN.\n- ANÚNCIOS CLASSIFICAÇÃO G E\n  NÃO PERSONALIZADOS.\n- COMPRAS SEGURAS PELA GOOGLE\n  PLAY OU APP STORE.\n- NÃO VENDEMOS DADOS PESSOAIS.",
		&"fr": "ONEBOXX MANYGAMES RESPECTE VOTRE\nVIE PRIVÉE.\n\n- SCORES ET OPTIONS RESTENT SUR\n  CET APPAREIL.\n- AUCUN COMPTE REQUIS.\n- PUBS CLASSÉES G ET NON\n  PERSONNALISÉES.\n- ACHATS SÉCURISÉS VIA GOOGLE\n  PLAY OU APP STORE.\n- AUCUNE DONNÉE VENDUE.",
		&"de": "ONEBOXX MANYGAMES SCHÜTZT DEINE\nPRIVATSPHÄRE.\n\n- REKORDE UND OPTIONEN BLEIBEN\n  AUF DIESEM GERÄT.\n- KEIN KONTO NÖTIG.\n- WERBUNG (G) OHNE PROFILING.\n- KÄUFE SICHER ÜBER GOOGLE\n  PLAY ODER APP STORE.\n- WIR VERKAUFEN KEINE DATEN.",
		&"ru": "ONEBOXX MANYGAMES БЕРЕЖЁТ ВАШУ\nПРИВАТНОСТЬ.\n\n- РЕКОРДЫ И НАСТРОЙКИ ХРАНЯТСЯ\n  ТОЛЬКО НА ЭТОМ УСТРОЙСТВЕ.\n- АККАУНТ НЕ НУЖЕН.\n- РЕКЛАМА (ЕСЛИ АКТИВНА) 0+ И\n  БЕЗ ПЕРСОНАЛИЗАЦИИ.\n- ПОКУПКИ ЧЕРЕЗ GOOGLE PLAY\n  ИЛИ APP STORE.\n- МЫ НЕ СОБИРАЕМ ЛИЧНЫЕ ДАННЫЕ.",
		&"zh": "ONEBOXX MANYGAMES 尊重您的隐私。\n\n- 成绩与设置仅保存在本机。\n- 无需注册或登录账号。\n- 广告均为全年龄 G 级\n  且非个性化展示。\n- 购买由 GOOGLE PLAY 或\n  APP STORE 安全处理。\n- 我们不收集或出售个人数据。",
		&"ja": "ONEBOXX MANYGAMES はプライバシーを\n尊重します。\n\n- 記録と設定は本体のみに保存。\n- アカウント登録は不要。\n- 広告は全年齢向け(G)かつ\n  非パーソナライズ配信。\n- 課金は GOOGLE PLAY / APP\n  STORE で安全に処理。\n- 個人データは収集・販売しません。",
	},
	&"privacy_open": {&"en": "OPEN POLICY", &"id": "BUKA WEB", &"es": "ABRIR WEB", &"pt": "ABRIR SITE", &"fr": "OUVRIR WEB", &"de": "WEB ÖFFNEN", &"ru": "ОТКРЫТЬ", &"zh": "打开网页", &"ja": "開く"},
	&"privacy_pending": {
		&"en": "ONLINE URL SET BEFORE RELEASE",
		&"id": "URL WEB DIISI SEBELUM RILIS",
		&"es": "URL LISTA ANTES DEL LANZ.",
		&"pt": "URL DEFINIDA NO LANÇAMENTO",
		&"fr": "URL PRÊTE AVANT SORTIE",
		&"de": "URL VOR RELEASE GESETZT",
		&"ru": "URL БУДЕТ ПЕРЕД РЕЛИЗОМ",
		&"zh": "上线前填写隐私网址",
		&"ja": "公開前にURLを設定",
	},
	&"credits_page_0_title": {&"en": "CREDITS", &"id": "KREDIT", &"es": "CRÉDITOS", &"pt": "CRÉDITOS", &"fr": "CRÉDITS", &"de": "CREDITS", &"ru": "АВТОРЫ", &"zh": "致谢", &"ja": "制作"},
	&"credits_page_1_title": {&"en": "GODOT LICENSE", &"id": "LISENSI GODOT", &"es": "LICENCIA GODOT", &"pt": "LICENÇA GODOT", &"fr": "LICENCE GODOT", &"de": "GODOT LIZENZ", &"ru": "ЛИЦЕНЗИЯ GODOT", &"zh": "GODOT 许可", &"ja": "GODOT ライセンス"},
	&"credits_page_2_title": {&"en": "MIT NOTICE", &"id": "KETENTUAN MIT", &"es": "AVISO MIT", &"pt": "AVISO MIT", &"fr": "MENTION MIT", &"de": "MIT HINWEIS", &"ru": "УВЕДОМЛ. MIT", &"zh": "MIT 声明", &"ja": "MIT 条項"},
	&"credits_page_3_title": {&"en": "OPEN SOURCE", &"id": "LISENSI LAIN", &"es": "CÓDIGO ABIERTO", &"pt": "CÓDIGO ABERTO", &"fr": "OPEN SOURCE", &"de": "OPEN SOURCE", &"ru": "ОТКР. КОД", &"zh": "开源组件", &"ja": "オープンソース"},
	&"credits_body": {
		&"en": "ONEBOXX MANYGAMES\n\n21 POCKET GAMES\n100% CODE-BUILT ART,\nSOUND AND MUSIC.\n\nBUILT WITH GODOT 4\nNEXT > LICENSES",
		&"id": "ONEBOXX MANYGAMES\n\n21 GAME SAKU\n100% VISUAL, SUARA,\nDAN MUSIK KODE.\n\nDIBUAT DI GODOT 4\nLANJUT > LISENSI",
		&"es": "ONEBOXX MANYGAMES\n\n21 MINIJUEGOS\n100% ARTE, SONIDO\nY MÚSICA EN CÓDIGO.\n\nHECHO EN GODOT 4\nSIG. > LICENCIAS",
		&"pt": "ONEBOXX MANYGAMES\n\n21 MINIJOGOS\n100% ARTE, SOM\nE MÚSICA EM CÓDIGO.\n\nFEITO NO GODOT 4\nPRÓX. > LICENÇAS",
		&"fr": "ONEBOXX MANYGAMES\n\n21 MINI-JEUX\n100% ART, SON ET\nMUSIQUE EN CODE.\n\nCRÉÉ AVEC GODOT 4\nSUIV. > LICENCES",
		&"de": "ONEBOXX MANYGAMES\n\n21 MINISPIELE\n100% GRAFIK, TON\nUND MUSIK IN CODE.\n\nGEBAUT IN GODOT 4\nWEITER > LIZENZEN",
		&"ru": "ONEBOXX MANYGAMES\n\n21 МИНИ-ИГРА\n100% ГРАФИКА, ЗВУК\nИ МУЗЫКА КОДОМ.\n\nСОЗДАНО НА GODOT 4\nДАЛЕЕ > ЛИЦЕНЗИИ",
		&"zh": "ONEBOXX MANYGAMES\n\n21 款掌机小游戏\n100% 代码生成画面、\n音效与背景音乐。\n\n基于 GODOT 4 构建\n下一页 > 许可",
		&"ja": "ONEBOXX MANYGAMES\n\n21 個のミニゲーム\n100% コード生成の\n映像・効果音・BGM。\n\nGODOT 4 制作\n次へ > ライセンス",
	},
	&"license_godot_1": {
		&"en": "GODOT ENGINE (MIT LICENSE)\n\nCOPYRIGHT (C) 2014-PRESENT\nGODOT ENGINE CONTRIBUTORS.\nCOPYRIGHT (C) 2007-2014\nJUAN LINIETSKY, ARIEL MANZUR.\n\nPERMISSION IS HEREBY GRANTED, FREE\nOF CHARGE, TO ANY PERSON OBTAINING\nA COPY OF THIS SOFTWARE AND\nASSOCIATED DOCUMENTATION FILES, TO\nDEAL IN THE SOFTWARE WITHOUT\nRESTRICTION, INCLUDING WITHOUT\nLIMITATION THE RIGHTS TO USE, COPY,\nMODIFY, MERGE, PUBLISH, DISTRIBUTE,\nSUBLICENSE, AND/OR SELL COPIES.",
	},
	&"license_godot_2": {
		&"en": "THE ABOVE COPYRIGHT NOTICE AND THIS\nPERMISSION NOTICE SHALL BE INCLUDED\nIN ALL COPIES OR SUBSTANTIAL\nPORTIONS OF THE SOFTWARE.\n\nTHE SOFTWARE IS PROVIDED 'AS IS',\nWITHOUT WARRANTY OF ANY KIND,\nEXPRESS OR IMPLIED, INCLUDING BUT\nNOT LIMITED TO THE WARRANTIES OF\nMERCHANTABILITY, FITNESS FOR A\nPARTICULAR PURPOSE AND\nNONINFRINGEMENT. IN NO EVENT SHALL\nTHE AUTHORS OR COPYRIGHT HOLDERS BE\nLIABLE FOR ANY CLAIM, DAMAGES OR\nOTHER LIABILITY ARISING FROM THE\nSOFTWARE.",
	},
	&"license_third_party": {
		&"en": "BUNDLED ENGINE COMPONENTS:\n\n- OPEN SANS FONT (SIL OFL 1.1)\n- JOLT PHYSICS (MIT LICENSE)\n- FREETYPE (FTL / GPLV2)\n- THORVG (MIT LICENSE)\n- LIBPNG, ZLIB, ENET, MBEDTLS\n\nALL GAME ART, 3D MESHES, SHADERS,\nPIXEL FONT, SFX AND MUSIC IN\nONEBOXX MANYGAMES ARE ORIGINAL.\n\nFULL ENGINE LICENSE DETAILS:\nGODOTENGINE.ORG/LICENSE",
	},
	&"back": {&"en": "BACK", &"id": "KEMBALI", &"es": "ATRÁS", &"pt": "VOLTAR", &"fr": "RETOUR", &"de": "ZURÜCK", &"ru": "НАЗАД", &"zh": "返回", &"ja": "戻る"},
	&"restore": {&"en": "RESTORE PURCHASE", &"id": "PULIHKAN BELI", &"es": "RESTAURAR", &"pt": "RESTAURAR", &"fr": "RESTAURER", &"de": "WIEDERHERST.", &"ru": "ВОССТАНОВИТЬ", &"zh": "恢复购买", &"ja": "購入を復元"},
	&"one_moment": {&"en": "ONE MOMENT", &"id": "SEBENTAR", &"es": "UN MOMENTO", &"pt": "UM MOMENTO", &"fr": "UN INSTANT", &"de": "EIN MOMENT", &"ru": "ПОДОЖДИТЕ", &"zh": "请稍候", &"ja": "少々お待ちを"},
	&"not_now": {&"en": "NOT NOW", &"id": "NANTI SAJA", &"es": "AHORA NO", &"pt": "AGORA NÃO", &"fr": "PAS MAINTENANT", &"de": "NICHT JETZT", &"ru": "НЕ СЕЙЧАС", &"zh": "暂不", &"ja": "あとで"},
	&"whole_box": {&"en": "REMOVE ADS", &"id": "HAPUS IKLAN", &"es": "SIN ANUNCIOS", &"pt": "SEM ANÚNCIOS", &"fr": "SANS PUBLICITÉ", &"de": "WERBEFREI", &"ru": "БЕЗ РЕКЛАМЫ", &"zh": "去除广告", &"ja": "広告を削除"},
	&"special_count": {&"en": "ALL GAMES FREE", &"id": "SEMUA GAME GRATIS", &"es": "21 JUEGOS GRATIS", &"pt": "21 JOGOS GRÁTIS", &"fr": "21 JEUX GRATUITS", &"de": "21 SPIELE GRATIS", &"ru": "ВСЕ 21 БЕСПЛАТНО", &"zh": "21 款全部免费", &"ja": "全21ゲーム無料"},
	&"offer_footer": {
		&"en": "ALL 21 GAMES FREE.\nNO ADS AFTER EJECT",
		&"id": "21 GAME GRATIS.\nTANPA IKLAN KELUAR",
		&"es": "21 JUEGOS GRATIS.\nSIN ANUNCIOS.",
		&"pt": "21 JOGOS GRÁTIS.\nSEM ANÚNCIOS.",
		&"fr": "21 JEUX GRATUITS.\nSANS PUBLICITÉ.",
		&"de": "21 SPIELE GRATIS.\nOHNE WERBUNG.",
		&"ru": "21 ИГРА БЕСПЛАТНО.\nБЕЗ РЕКЛАМЫ.",
		&"zh": "21 款游戏全免费。\n无广告畅玩。",
		&"ja": "全21ゲーム無料。\n広告なしで快適。",
	},

	# common game hud buttons & labels
	&"start": {&"en": "START", &"id": "MULAI", &"es": "INICIAR", &"pt": "INICIAR", &"fr": "JOUER", &"de": "START", &"ru": "СТАРТ", &"zh": "开始", &"ja": "開始"},
	&"unlock": {&"en": "UNLOCK", &"id": "BUKA", &"es": "ABRIR", &"pt": "ABRIR", &"fr": "OUVRIR", &"de": "ÖFFNEN", &"ru": "ОТКР.", &"zh": "解锁", &"ja": "解除"},
	&"resume": {&"en": "RESUME", &"id": "LANJUT", &"es": "SEGUIR", &"pt": "SEGUIR", &"fr": "REPRENDRE", &"de": "WEITER", &"ru": "ДАЛЕЕ", &"zh": "继续", &"ja": "再開"},
	&"restart": {&"en": "RESTART", &"id": "ULANG", &"es": "REINIC.", &"pt": "REINIC.", &"fr": "REJOUER", &"de": "NEUSTART", &"ru": "ЗАНОВО", &"zh": "重来", &"ja": "やり直す"},
	&"done": {&"en": "DONE", &"id": "SELESAI", &"es": "LISTO", &"pt": "PRONTO", &"fr": "FINI", &"de": "FERTIG", &"ru": "ГОТОВО", &"zh": "完成", &"ja": "完了"},
	&"how_to_play": {&"en": "HOW TO PLAY", &"id": "CARA MAIN", &"es": "CÓMO JUGAR", &"pt": "COMO JOGAR", &"fr": "AIDE", &"de": "ANLEITUNG", &"ru": "ПРАВИЛА", &"zh": "玩法说明", &"ja": "遊び方"},
	&"sound_on": {&"en": "SOUND ON", &"id": "SUARA ON", &"es": "SONIDO SÍ", &"pt": "SOM SIM", &"fr": "SON OUI", &"de": "TON AN", &"ru": "ЗВУК ВКЛ", &"zh": "音效 开", &"ja": "音 入"},
	&"sound_off": {&"en": "SOUND OFF", &"id": "SUARA OFF", &"es": "SONIDO NO", &"pt": "SOM NÃO", &"fr": "SON NON", &"de": "TON AUS", &"ru": "ЗВУК ВЫКЛ", &"zh": "音效 关", &"ja": "音 切"},
	&"eject": {&"en": "EJECT", &"id": "KELUAR", &"es": "SALIR", &"pt": "SAIR", &"fr": "QUITTER", &"de": "RAUS", &"ru": "ВЫХОД", &"zh": "退出", &"ja": "終了"},

	# tutorial viewer
	&"guide_controls": {&"en": "CONTROLS", &"id": "KONTROL", &"es": "CONTROLES", &"pt": "CONTROLES", &"fr": "COMMANDES", &"de": "STEUERUNG", &"ru": "УПРАВЛЕН.", &"zh": "操作", &"ja": "操作"},
	&"guide_goal": {&"en": "GOAL", &"id": "TUJUAN", &"es": "META", &"pt": "META", &"fr": "BUT", &"de": "ZIEL", &"ru": "ЦЕЛЬ", &"zh": "目标", &"ja": "目的"},
	&"guide_rules": {&"en": "RULES", &"id": "ATURAN", &"es": "REGLAS", &"pt": "REGRAS", &"fr": "RÈGLES", &"de": "REGELN", &"ru": "ПРАВИЛА", &"zh": "规则", &"ja": "ルール"},
	&"guide_watch": {&"en": "WATCH OUT", &"id": "WASPADA", &"es": "CUIDADO", &"pt": "CUIDADO", &"fr": "ATTENTION", &"de": "ACHTUNG", &"ru": "ОПАСНО", &"zh": "注意", &"ja": "注意"},
	&"guide_close": {&"en": "CLOSE", &"id": "TUTUP", &"es": "CERRAR", &"pt": "FECHAR", &"fr": "FERMER", &"de": "SCHLIESS.", &"ru": "ЗАКРЫТЬ", &"zh": "关闭", &"ja": "閉じる"},
	&"guide_prev": {&"en": "< PREV", &"id": "< BALIK", &"es": "< ANT", &"pt": "< ANT", &"fr": "< PRÉC", &"de": "< ZUR", &"ru": "< НАЗАД", &"zh": "< 上页", &"ja": "< 前"},
	&"guide_next": {&"en": "NEXT >", &"id": "LANJUT >", &"es": "SIG >", &"pt": "PRÓX >", &"fr": "SUIV >", &"de": "WEITER >", &"ru": "ДАЛЕЕ >", &"zh": "下页 >", &"ja": "次 >"},
	&"guide_done": {&"en": "DONE", &"id": "SELESAI", &"es": "LISTO", &"pt": "PRONTO", &"fr": "FINI", &"de": "FERTIG", &"ru": "ГОТОВО", &"zh": "完成", &"ja": "完了"},

	# difficulty selector
	&"select_difficulty": {&"en": "DIFFICULTY", &"id": "PILIH LEVEL", &"es": "DIFICULTAD", &"pt": "DIFICULDADE", &"fr": "DIFFICULTÉ", &"de": "LEVEL", &"ru": "СЛОЖНОСТЬ", &"zh": "选择难度", &"ja": "難易度"},
	&"diff_easy": {&"en": "EASY", &"id": "MUDAH", &"es": "FÁCIL", &"pt": "FÁCIL", &"fr": "FACILE", &"de": "LEICHT", &"ru": "ЛЕГКО", &"zh": "简单", &"ja": "かんたん"},
	&"diff_medium": {&"en": "MEDIUM", &"id": "SEDANG", &"es": "NORMAL", &"pt": "MÉDIO", &"fr": "MOYEN", &"de": "MITTEL", &"ru": "НОРМА", &"zh": "普通", &"ja": "ふつう"},
	&"diff_hard": {&"en": "HARD", &"id": "SULIT", &"es": "DIFÍCIL", &"pt": "DIFÍCIL", &"fr": "DIFFICILE", &"de": "SCHWER", &"ru": "СЛОЖНО", &"zh": "困难", &"ja": "むずかしい"},
	&"diff_easy_desc": {&"en": "CALMER PACE + EXTRA ROOM", &"id": "LEBIH SANTAI + LONGGAR", &"es": "RITMO SUAVE + MARGEN", &"pt": "RITMO CALMO + FOLGA", &"fr": "RYTHME DOUX + MARGE", &"de": "RUHIG + MEHR SPIELRAUM", &"ru": "СПОКОЙНЫЙ ТЕМП", &"zh": "节奏轻松 容错更高", &"ja": "ゆったり遊べる"},
	&"diff_medium_desc": {&"en": "CLASSIC ARCADE BALANCE", &"id": "SEIMBANG STANDAR", &"es": "EQUILIBRIO CLÁSICO", &"pt": "EQUILÍBRIO CLÁSSICO", &"fr": "ÉQUILIBRE CLASSIQUE", &"de": "KLASSISCHE BALANCE", &"ru": "КЛАССИЧЕСКИЙ БАЛАНС", &"zh": "经典街机平衡", &"ja": "標準バランス"},
	&"diff_hard_desc": {&"en": "FASTER + TOUGHER RULES", &"id": "CEPAT + LEBIH KETAT", &"es": "RÁPIDO Y EXIGENTE", &"pt": "RÁPIDO E RIGOROSO", &"fr": "RAPIDE ET EXIGEANT", &"de": "SCHNELLER + STRENGER", &"ru": "БЫСТРО И ЖЁСТКО", &"zh": "更快更严苛规则", &"ja": "高速・高難度"},
	&"diff_badge_fmt": {&"en": "MODE: %s", &"id": "MODE: %s", &"es": "MODO: %s", &"pt": "MODO: %s", &"fr": "MODE: %s", &"de": "MODUS: %s", &"ru": "РЕЖИМ: %s", &"zh": "模式: %s", &"ja": "モード: %s"},

	# express boxx live throttle & brake status
	&"exp_gas_up": {&"en": "GAS +", &"id": "GAS +", &"es": "GAS +", &"pt": "GAS +", &"fr": "GAZ +", &"de": "GAS +", &"ru": "ГАЗ +", &"zh": "油门 +", &"ja": "加速 +"},
	&"exp_gas_down": {&"en": "GAS -", &"id": "GAS -", &"es": "GAS -", &"pt": "GAS -", &"fr": "GAZ -", &"de": "GAS -", &"ru": "ГАЗ -", &"zh": "油门 -", &"ja": "加速 -"},
	&"exp_gas_ok": {&"en": "GAS OK", &"id": "GAS OK", &"es": "GAS OK", &"pt": "GAS OK", &"fr": "GAZ OK", &"de": "GAS OK", &"ru": "ГАЗ OK", &"zh": "油门好", &"ja": "速度OK"},
	&"exp_brake_more": {&"en": "BRAKE +", &"id": "REM +", &"es": "FRENO +", &"pt": "FREIO +", &"fr": "FREIN +", &"de": "BREMSE +", &"ru": "ТОРМОЗ +", &"zh": "刹车 +", &"ja": "制動 +"},
	&"exp_brake_ok": {&"en": "ON MARK", &"id": "PAS!", &"es": "¡EXACTO!", &"pt": "EXATO!", &"fr": "PILE !", &"de": "EXAKT!", &"ru": "ТОЧНО!", &"zh": "正好!", &"ja": "バッチリ!"},
	&"exp_brake_less": {&"en": "EASE OFF", &"id": "REM -", &"es": "SUELTA", &"pt": "SOLTA", &"fr": "LÂCHE", &"de": "LOCKER", &"ru": "ОТПУСТИ", &"zh": "松刹车", &"ja": "緩めて"},
	&"exp_brake_hard": {&"en": "TOO HARD!", &"id": "REM KERAS!", &"es": "¡FUERTE!", &"pt": "FORTE!", &"fr": "TROP FORT", &"de": "ZU HART!", &"ru": "РЕЗКО!", &"zh": "太急!", &"ja": "急すぎ!"},

	# patch boxx live button prompts & pad tags
	&"patch_tap_wrench": {&"en": "<< TAP WRENCH!", &"id": "<< TEKAN KUNCI!", &"es": "<< ¡LLAVE!", &"pt": "<< CHAVE!", &"fr": "<< CLÉ !", &"de": "<< SCHLÜSSEL!", &"ru": "<< КЛЮЧ!", &"zh": "<< 点扳手!", &"ja": "<< レンチ!"},
	&"patch_tap_patch": {&"en": "TAP PATCH!", &"id": "TEKAN TAMBAL!", &"es": "¡PARCHE!", &"pt": "REMENDO!", &"fr": "RUSTINE !", &"de": "FLICKEN!", &"ru": "ЛАТКА!", &"zh": "点补丁!", &"ja": "パッチ!"},
	&"patch_timing_wait": {&"en": "TAP PATCH IN GREEN", &"id": "TAMBAL SAAT HIJAU", &"es": "PARCHE EN VERDE", &"pt": "REMENDO NO VERDE", &"fr": "RUSTINE AU VERT", &"de": "FLICKEN IN GRÜN", &"ru": "ЛАТКА В ЗЕЛЁН.", &"zh": "绿区点补丁", &"ja": "緑でパッチ"},
	&"patch_timing_now": {&"en": "TAP PATCH NOW!", &"id": "TEKAN TAMBAL PAS!", &"es": "¡PARCHE AHORA!", &"pt": "REMENDO AGORA!", &"fr": "MAINTENANT !", &"de": "JETZT FLICKEN!", &"ru": "ЛАТКА СЕЙЧАС!", &"zh": "现在点补丁!", &"ja": "今すぐ!"},
	&"patch_hold_pump": {&"en": "HOLD PUMP! >>", &"id": "TAHAN POMPA! >>", &"es": "¡BOMBA! >>", &"pt": "BOMBA! >>", &"fr": "POMPE ! >>", &"de": "PUMPEN! >>", &"ru": "ДЕРЖИ НАСОС >>", &"zh": "按住打气 >>", &"ja": "長押し >>"},
	&"patch_release_pump": {&"en": "RELEASE PUMP! >>", &"id": "LEPAS POMPA! >>", &"es": "¡SUELTA! >>", &"pt": "SOLTA! >>", &"fr": "LÂCHE ! >>", &"de": "LOSLASSEN! >>", &"ru": "ОТПУСТИ! >>", &"zh": "松开打气 >>", &"ja": "離す! >>"},
	&"patch_tap_pump": {&"en": "TAP PUMP! >>", &"id": "TEKAN POMPA! >>", &"es": "¡BOMBEA! >>", &"pt": "BOMBEIA! >>", &"fr": "APPUIE ! >>", &"de": "TIPP PUMPE! >>", &"ru": "НАСОС! >>", &"zh": "点打气 >>", &"ja": "ポンプ >>"},
	&"patch_watch_lights": {&"en": "WATCH LIGHTS...", &"id": "LIHAT LAMPU...", &"es": "MIRA LUCES...", &"pt": "OLHE LUZES...", &"fr": "REGARDE...", &"de": "LICHTER...", &"ru": "СМОТРИ ОГНИ...", &"zh": "看灯光...", &"ja": "光を見て..."},
	&"patch_repeat_code": {&"en": "REPEAT CODE %d/3", &"id": "ULANGI KODE %d/3", &"es": "REPITE %d/3", &"pt": "REPITA %d/3", &"fr": "CODE %d/3", &"de": "CODE %d/3", &"ru": "ПОВТОР %d/3", &"zh": "输入密码 %d/3", &"ja": "コード %d/3"},
	&"patch_overpumped": {&"en": "OVERPUMPED! WAIT", &"id": "KELEBIHAN ANGIN!", &"es": "¡EXCESO! ESPERA", &"pt": "CHEIO! ESPERE", &"fr": "TROP D'AIR !", &"de": "ZU VOLL! WARTE", &"ru": "ПЕРЕКАЧ! ЖДИ", &"zh": "打爆了! 等一下", &"ja": "入れすぎ!"},
	&"patch_overrevved": {&"en": "TOO MUCH GAS!", &"id": "KELEBIHAN GAS!", &"es": "¡MUCHO GAS!", &"pt": "MUITO GÁS!", &"fr": "TROP DE GAZ !", &"de": "ZU VIEL GAS!", &"ru": "МНОГО ГАЗА!", &"zh": "油门过头!", &"ja": "回しすぎ!"},
	&"patch_use_wrench": {&"en": "USE WRENCH!", &"id": "PAKAI KUNCI!", &"es": "¡USA LLAVE!", &"pt": "USE CHAVE!", &"fr": "PRENDS CLÉ !", &"de": "NIMM SCHLÜS.!", &"ru": "НУЖЕН КЛЮЧ!", &"zh": "用扳手!", &"ja": "レンチ!"},
	&"patch_use_patch": {&"en": "USE PATCH!", &"id": "PAKAI TAMBAL!", &"es": "¡USA PARCHE!", &"pt": "USE REMENDO!", &"fr": "RUSTINE !", &"de": "NIMM FLICKEN!", &"ru": "НУЖНА ЛАТКА!", &"zh": "用补丁!", &"ja": "パッチ!"},
	&"patch_use_pump": {&"en": "USE PUMP!", &"id": "PAKAI POMPA!", &"es": "¡USA BOMBA!", &"pt": "USE BOMBA!", &"fr": "PRENDS POMPE", &"de": "NIMM PUMPE!", &"ru": "НУЖЕН НАСОС!", &"zh": "用气泵!", &"ja": "ポンプ!"},
	&"patch_tag_tap": {&"en": "TAP!", &"id": "TEKAN!", &"es": "¡TOCA!", &"pt": "TOCA!", &"fr": "TAPE!", &"de": "TIPP!", &"ru": "ЖМИ!", &"zh": "点!", &"ja": "押!"},
	&"patch_tag_green": {&"en": "GREEN!", &"id": "HIJAU!", &"es": "¡VERDE!", &"pt": "VERDE!", &"fr": "VERT!", &"de": "GRÜN!", &"ru": "ЗЕЛ.!", &"zh": "绿!", &"ja": "緑!"},
	&"patch_tag_now": {&"en": "NOW!", &"id": "PAS!", &"es": "¡YA!", &"pt": "JÁ!", &"fr": "GO!", &"de": "JETZT!", &"ru": "СЕЙЧ!", &"zh": "按!", &"ja": "今!"},
	&"patch_tag_hold": {&"en": "HOLD!", &"id": "TAHAN!", &"es": "¡MANT.!", &"pt": "SEG.!", &"fr": "TIENS!", &"de": "HALT!", &"ru": "ДЕРЖ!", &"zh": "按住!", &"ja": "長押!"},
	&"patch_tag_release": {&"en": "RELEASE!", &"id": "LEPAS!", &"es": "¡SUELTA!", &"pt": "SOLTA!", &"fr": "LÂCHE!", &"de": "LOS!", &"ru": "ОТПУС!", &"zh": "松开!", &"ja": "離す!"},
	&"patch_tag_wait": {&"en": "WAIT!", &"id": "TUNGGU!", &"es": "¡ESPERA!", &"pt": "ESPERE!", &"fr": "ATTEND!", &"de": "WARTE!", &"ru": "ЖДИ!", &"zh": "等!", &"ja": "待!"},
	&"patch_tag_watch": {&"en": "WATCH!", &"id": "LIHAT!", &"es": "¡MIRA!", &"pt": "OLHE!", &"fr": "REGARDE", &"de": "SCHAU!", &"ru": "СМОТ!", &"zh": "看!", &"ja": "見!"},
	&"patch_tag_code": {&"en": "CODE!", &"id": "KODE!", &"es": "¡CLAVE!", &"pt": "SENHA!", &"fr": "CODE!", &"de": "CODE!", &"ru": "КОД!", &"zh": "码!", &"ja": "順!"},
	&"patch_menu_mobile": {
		&"en": "FOLLOW THE GLOWING\nBUTTON EACH STEP!",
		&"id": "IKUTI TOMBOL MENYALA\nDI SETIAP TAHAP!",
		&"es": "¡SIGUE EL BOTÓN\nILUMINADO!",
		&"pt": "SIGA O BOTÃO\nACESO!",
		&"fr": "SUIS LE BOUTON\nALLUMÉ !",
		&"de": "FOLGE DEM\nLEUCHTENDEN KNOPF!",
		&"ru": "ЖМИ НА СВЕТЯЩУЮСЯ\nКНОПКУ!",
		&"zh": "按发光按钮提示\n一步步操作!",
		&"ja": "光るボタンを\n順番に押そう!",
	},
	&"patch_menu_desktop": {
		&"en": "A:WRENCH  SPACE:PATCH\nD:PUMP  FOLLOW GLOW",
		&"id": "A:KUNCI  SPASI:TAMBAL\nD:POMPA  IKUTI LAMPU",
		&"es": "A:LLAVE  ESP:PARCHE\nD:BOMBA  SIGUE LUZ",
		&"pt": "A:CHAVE  ESP:REMENDO\nD:BOMBA  SIGA LUZ",
		&"fr": "A:CLÉ  ESP:RUSTINE\nD:POMPE  SUIS LUZ",
		&"de": "A:SCHLÜS.  SP:FLICKEN\nD:PUMPE  FOLGE LICHT",
		&"ru": "A:КЛЮЧ  SPACE:ЛАТКА\nD:НАСОС  ПО СВЕТУ",
		&"zh": "A:扳手  空格:补丁\nD:打气  跟灯光",
		&"ja": "A:レンチ  SPACE:パッチ\nD:ポンプ  光に従う",
	},

	# beat boxx rhythm timing prompts & grades
	&"beat_hint_line": {&"en": "HIT ON THE GOLD LINE!", &"id": "PUKUL PAS GARIS EMAS!", &"es": "¡TOCA EN LÍNEA ORO!", &"pt": "TOQUE NA LINHA OURO!", &"fr": "FRAPPE SUR L'OR !", &"de": "AUF GOLDLINIE TIPPEN!", &"ru": "БЕЙ НА ЗОЛОТОЙ ЛИНИИ!", &"zh": "踩准金线击打!", &"ja": "金線に合わせて!"},
	&"beat_hint_match": {&"en": "MATCH SHAPE TO DRUM", &"id": "COCOKKAN BENTUK DRUM", &"es": "FORMA = TAMBOR", &"pt": "FORMA = TAMBOR", &"fr": "FORME = TAMBOUR", &"de": "FORM = TROMMEL", &"ru": "ФОРМА = БАРАБАН", &"zh": "对应鼓面形状", &"ja": "形を揃えよう"},
	&"beat_perfect": {&"en": "PERFECT!", &"id": "SEMPURNA!", &"es": "¡PERFECTO!", &"pt": "PERFEITO!", &"fr": "PARFAIT !", &"de": "PERFEKT!", &"ru": "ИДЕАЛЬНО!", &"zh": "完美!", &"ja": "完璧!"},
	&"beat_early": {&"en": "<< EARLY", &"id": "<< KECEPATAN", &"es": "<< PRONTO", &"pt": "<< CEDO", &"fr": "<< TÔT", &"de": "<< FRÜH", &"ru": "<< РАНО", &"zh": "<< 早了", &"ja": "<< 早い"},
	&"beat_late": {&"en": "LATE >>", &"id": "TELAT >>", &"es": "TARDE >>", &"pt": "TARDE >>", &"fr": "TARD >>", &"de": "SPÄT >>", &"ru": "ПОЗДНО >>", &"zh": "晚了 >>", &"ja": "遅い >>"},
	&"beat_missed": {&"en": "MISSED", &"id": "LEWAT", &"es": "FALLO", &"pt": "PERDEU", &"fr": "RATÉ", &"de": "VERPASST", &"ru": "ПРОМАХ", &"zh": "错过", &"ja": "ミス"},
	&"beat_stray": {&"en": "TOO SOON", &"id": "BELUM PAS", &"es": "MUY PRONTO", &"pt": "MUITO CEDO", &"fr": "TROP TÔT", &"de": "ZU FRÜH", &"ru": "МИМО", &"zh": "太早了", &"ja": "早すぎ"},
	&"beat_menu_mobile": {
		&"en": "STRIKE THE DRUMS\nON THE GOLD LINE!",
		&"id": "PUKUL DRUM TEPAT\nDI GARIS EMAS!",
		&"es": "¡TOCA LOS TAMBORES\nEN LA LÍNEA ORO!",
		&"pt": "TOQUE OS TAMBORES\nNA LINHA OURO!",
		&"fr": "FRAPPE LES TAMBOURS\nSUR LA LIGNE OR !",
		&"de": "TRIFF DIE TROMMELN\nAUF DER GOLDLINIE!",
		&"ru": "БЕЙ В БАРАБАНЫ\nНА ЗОЛОТОЙ ЛИНИИ!",
		&"zh": "在金线位置\n敲击鼓面!",
		&"ja": "金の線の上で\nドラムを叩こう!",
	},
	&"beat_menu_desktop": {
		&"en": "D F J K STRIKE DRUMS\nON THE GOLD LINE!",
		&"id": "D F J K PUKUL DRUM\nTEPAT DI GARIS EMAS!",
		&"es": "D F J K TOCA TAMBORES\nEN LA LÍNEA ORO!",
		&"pt": "D F J K TOQUE TAMBORES\nNA LINHA OURO!",
		&"fr": "D F J K FRAPPE TAMB.\nSUR LA LIGNE OR !",
		&"de": "D F J K: TROMMELN\nAUF DER GOLDLINIE!",
		&"ru": "D F J K: БАРАБАНЫ\nНА ЗОЛОТОЙ ЛИНИИ!",
		&"zh": "D F J K 在金线\n敲击四个鼓面!",
		&"ja": "D F J K 金の線で\nドラムを叩こう!",
	},

	# shelf control captions
	&"ctrl_tin_platoon": {&"en": "TWO STICKS", &"id": "DUA STICK", &"es": "DOS PALANCAS", &"pt": "DOIS STICKS", &"fr": "DEUX STICKS", &"de": "ZWEI STICKS", &"ru": "ДВА СТИКА", &"zh": "双摇杆", &"ja": "2スティック"},
	&"ctrl_tin_rally": {&"en": "WHEEL + PEDALS", &"id": "SETIR + PEDAL", &"es": "VOLANTE + PEDAL", &"pt": "VOLANTE + PEDAL", &"fr": "VOLANT + PÉDALE", &"de": "LENKRAD + PEDAL", &"ru": "РУЛЬ + ПЕДАЛИ", &"zh": "方向盘 + 踏板", &"ja": "ハンドル+ペダル"},
	&"ctrl_tin_cargo": {&"en": "ARROWS + DROP", &"id": "PANAH + LEPAS", &"es": "FLECHAS + SOLTAR", &"pt": "SETAS + SOLTAR", &"fr": "FLÈCHES + LÂCHER", &"de": "PFEILE + ABWURF", &"ru": "СТРЕЛКИ + СБРОС", &"zh": "方向 + 放下", &"ja": "矢印+投下"},
	&"ctrl_tin_angler": {&"en": "CRANK + ROD", &"id": "ENGKOL + JORAN", &"es": "CARRETE + CAÑA", &"pt": "MOLINETE + VARA", &"fr": "MOULINET + CANNE", &"de": "KURBEL + ANGEL", &"ru": "КАТУШКА + УДОЧКА", &"zh": "摇柄 + 钓竿", &"ja": "リール+竿"},
	&"ctrl_tin_express": {&"en": "THROTTLE + BRAKE", &"id": "GAS + REM", &"es": "ACELER. + FRENO", &"pt": "ACELER. + FREIO", &"fr": "GAZ + FREIN", &"de": "GAS + BREMSE", &"ru": "ГАЗ + ТОРМОЗ", &"zh": "油门 + 刹车", &"ja": "加速+ブレーキ"},
	&"ctrl_tin_signal": {&"en": "FOUR SWITCHES", &"id": "EMPAT SAKELAR", &"es": "4 PALANCAS", &"pt": "4 ALAVANCAS", &"fr": "4 LEVIERS", &"de": "4 WEICHEN", &"ru": "4 СТРЕЛКИ", &"zh": "四个道岔", &"ja": "4つの分岐"},
	&"ctrl_tin_diner": {&"en": "PART KEYS + BELL", &"id": "BAHAN + BEL", &"es": "PIEZAS + TIMBRE", &"pt": "PEÇAS + SINO", &"fr": "PIÈCES + CLOCHE", &"de": "TEILE + KLINGEL", &"ru": "ДЕТАЛИ + ЗВОНОК", &"zh": "配料 + 铃", &"ja": "具材+ベル"},
	&"ctrl_tin_vault": {&"en": "DIAL + HIDE", &"id": "KENOP + SEMBUNYI", &"es": "DIAL + OCULTAR", &"pt": "DIAL + ESCONDER", &"fr": "CADRAN + CACHER", &"de": "RAD + VERSTECK", &"ru": "ДИСК + ПРЯТАТЬ", &"zh": "转盘 + 躲藏", &"ja": "ダイヤル+隠れ"},
	&"ctrl_tin_copter": {&"en": "POWER + STICK", &"id": "TENAGA + STICK", &"es": "POTENCIA + STICK", &"pt": "FORÇA + STICK", &"fr": "PUISS. + STICK", &"de": "SCHUB + STICK", &"ru": "ТЯГА + СТИК", &"zh": "动力 + 摇杆", &"ja": "出力+操作"},
	&"ctrl_tin_pinball": {&"en": "FLIPPERS + PLUNGER", &"id": "SIRIP + PELATUK", &"es": "PALETAS + ÉMBOLO", &"pt": "PALHETAS + MOLA", &"fr": "FLIPPERS + LANCE", &"de": "FLIPPER + FEDER", &"ru": "ФЛИППЕРЫ + ПУСК", &"zh": "挡板 + 弹射", &"ja": "フリッパー+発射"},
	&"ctrl_tin_marble": {&"en": "ONE BIG BALL", &"id": "BOLA GULIR", &"es": "BOLA RODANTE", &"pt": "BOLA ROLANTE", &"fr": "GROSSE BILLE", &"de": "GROSSE KUGEL", &"ru": "БОЛЬШОЙ ШАР", &"zh": "滚动大球", &"ja": "転がすボール"},
	&"ctrl_tin_boxer": {&"en": "GUARD + TWO FISTS", &"id": "TANGKIS + TINJU", &"es": "GUARDIA + PUÑOS", &"pt": "GUARDA + SOCOS", &"fr": "GARDE + POINGS", &"de": "DECKUNG + FÄUSTE", &"ru": "БЛОК + КУЛАКИ", &"zh": "格挡 + 出拳", &"ja": "防御+パンチ"},
	&"ctrl_tin_fire": {&"en": "PEDALS + ARROWS", &"id": "POMPA + PANAH", &"es": "BOMBA + FLECHAS", &"pt": "BOMBA + SETAS", &"fr": "POMPE + FLÈCHES", &"de": "PUMPE + PFEILE", &"ru": "НАСОС + СТРЕЛКИ", &"zh": "打水 + 方向", &"ja": "ポンプ+矢印"},
	&"ctrl_tin_castle": {&"en": "SLING + THREE LOADS", &"id": "KETAPEL + MUATAN", &"es": "HONDA + 3 CARGAS", &"pt": "FUNDA + 3 CARGAS", &"fr": "FRONDE + 3 MUN.", &"de": "SCHLEUDER + 3", &"ru": "ПРАЩА + 3 ЗАРЯДА", &"zh": "投石 + 三种弹", &"ja": "投石+3種弾"},
	&"ctrl_tin_beat": {&"en": "FOUR DRUMS", &"id": "EMPAT DRUM", &"es": "CUATRO TAMBORES", &"pt": "QUATRO TAMBORES", &"fr": "4 TAMBOURS", &"de": "4 TROMMELN", &"ru": "4 БАРАБАНА", &"zh": "四个鼓面", &"ja": "4つのドラム"},
	&"ctrl_tin_kite": {&"en": "STEER + PULL", &"id": "BELOK + TARIK", &"es": "GIRAR + TIRAR", &"pt": "VIRAR + PUXAR", &"fr": "VIRER + TIRER", &"de": "LENKEN + ZIEHEN", &"ru": "РУЛЬ + РЫВОК", &"zh": "转向 + 拉线", &"ja": "操作+引く"},
	&"ctrl_tin_trapeze": {&"en": "ONE JUMP BUTTON", &"id": "TOMBOL LOMPAT", &"es": "BOTÓN DE SALTO", &"pt": "BOTÃO DE PULO", &"fr": "BOUTON SAUTER", &"de": "SPRUNGTASTE", &"ru": "КНОПКА ПРЫЖКА", &"zh": "单键跳跃", &"ja": "ジャンプ1鍵"},
	&"ctrl_tin_central": {&"en": "EIGHT JACKS + CORDS", &"id": "LUBANG + KABEL", &"es": "8 CLAVIJAS", &"pt": "8 TOMADAS", &"fr": "8 PRISES + FILS", &"de": "8 BUCHSEN", &"ru": "8 ГНЁЗД + КАБЕЛЬ", &"zh": "8 插孔连线", &"ja": "8端子+配線"},
	&"ctrl_tin_safari": {&"en": "A CAMERA TO HOLD", &"id": "KAMERA SAKU", &"es": "CÁMARA DE MANO", &"pt": "CÂMERA DE MÃO", &"fr": "APPAREIL PHOTO", &"de": "HANDKAMERA", &"ru": "КАМЕРА В РУКАХ", &"zh": "手持相机", &"ja": "カメラ撮影"},
	&"ctrl_tin_rocket": {&"en": "FIVE INSTRUMENTS", &"id": "LIMA ALAT UKUR", &"es": "5 INSTRUMENTOS", &"pt": "5 INSTRUMENTOS", &"fr": "5 INSTRUMENTS", &"de": "5 INSTRUMENTE", &"ru": "5 ПРИБОРОВ", &"zh": "五块仪表", &"ja": "5つの計器"},
	&"ctrl_tin_patch": {&"en": "WRENCH, PRESS + PUMP", &"id": "KUNCI, PRES + POMPA", &"es": "LLAVE + PARCHE", &"pt": "CHAVE + REMENDO", &"fr": "CLÉ + RUSTINE", &"de": "SCHLÜS. + FLICKEN", &"ru": "КЛЮЧ, ЛАТКА, НАСОС", &"zh": "扳手 补丁 打气", &"ja": "レンチ・修理・空気"},
}

# printed labels on all 21 physical controller pads (START stays START in every language)
const PAD_LABELS := {
	"START": {&"en": "START", &"id": "START", &"es": "START", &"pt": "START", &"fr": "START", &"de": "START", &"ru": "START", &"zh": "START", &"ja": "START"},
	"OK": {&"en": "OK", &"id": "OK", &"es": "OK", &"pt": "OK", &"fr": "OK", &"de": "OK", &"ru": "OK", &"zh": "确定", &"ja": "決定"},
	"BACK": {&"en": "BACK", &"id": "BALIK", &"es": "ATRÁS", &"pt": "VOLTAR", &"fr": "RETOUR", &"de": "ZURÜCK", &"ru": "НАЗАД", &"zh": "返回", &"ja": "戻る"},
	"CANCEL": {&"en": "CANCEL", &"id": "BATAL", &"es": "ATRÁS", &"pt": "CANCEL.", &"fr": "ANNUL.", &"de": "ABBR.", &"ru": "ОТМЕНА", &"zh": "取消", &"ja": "戻る"},
	"MOVE": {&"en": "MOVE", &"id": "GERAK", &"es": "MOVER", &"pt": "MOVER", &"fr": "BOUGER", &"de": "BEWEG.", &"ru": "ХОД", &"zh": "移动", &"ja": "移動"},
	"AIM / FIRE": {&"en": "AIM / FIRE", &"id": "BIDIK / TEMBAK", &"es": "APUNT. / TIRO", &"pt": "MIRAR / TIRO", &"fr": "VISER / TIR", &"de": "ZIEL / FEUER", &"ru": "ПРИЦЕЛ / ОГОНЬ", &"zh": "瞄准 / 射击", &"ja": "照準 / 射撃"},
	"BRAKE": {&"en": "BRAKE", &"id": "REM", &"es": "FRENO", &"pt": "FREIO", &"fr": "FREIN", &"de": "BREMSE", &"ru": "ТОРМОЗ", &"zh": "刹车", &"ja": "制動"},
	"GAS": {&"en": "GAS", &"id": "GAS", &"es": "GAS", &"pt": "GÁS", &"fr": "GAZ", &"de": "GAS", &"ru": "ГАЗ", &"zh": "油门", &"ja": "加速"},
	"CRANE": {&"en": "CRANE", &"id": "DEREK", &"es": "GRÚA", &"pt": "GUIND.", &"fr": "GRUE", &"de": "KRAN", &"ru": "КРАН", &"zh": "吊车", &"ja": "クレーン"},
	"DROP": {&"en": "DROP", &"id": "LEPAS", &"es": "SOLTAR", &"pt": "SOLTAR", &"fr": "LÂCHER", &"de": "ABWURF", &"ru": "СБРОС", &"zh": "放下", &"ja": "投下"},
	"REEL": {&"en": "REEL", &"id": "GULUNG", &"es": "CARRETE", &"pt": "PUXAR", &"fr": "MOULIN", &"de": "KURBEL", &"ru": "КАТУШ.", &"zh": "收线", &"ja": "巻く"},
	"CAST+PULL": {&"en": "CAST+PULL", &"id": "LEMPAR+TARIK", &"es": "LANZAR+TIRAR", &"pt": "LANÇAR+PUXAR", &"fr": "LANCER+TIR", &"de": "WURF+ZUG", &"ru": "БРОСОК+ТЯГА", &"zh": "抛竿+拉", &"ja": "投+引"},
	"THROTTLE": {&"en": "THROTTLE", &"id": "GAS", &"es": "GAS", &"pt": "ACELER.", &"fr": "GAZ", &"de": "GAS", &"ru": "ГАЗ", &"zh": "油门", &"ja": "加速"},
	"WHISTLE": {&"en": "WHISTLE", &"id": "PELUIT", &"es": "SILBATO", &"pt": "APITO", &"fr": "SIFFLET", &"de": "PFEIFE", &"ru": "СВИСТОК", &"zh": "汽笛", &"ja": "汽笛"},
	"RING": {&"en": "RING", &"id": "BEL", &"es": "TIMBRE", &"pt": "SINO", &"fr": "CLOCHE", &"de": "KLING.", &"ru": "ЗВОНОК", &"zh": "按铃", &"ja": "ベル"},
	"HOLD TO HIDE": {&"en": "HOLD TO HIDE", &"id": "TAHAN SEMBUNYI", &"es": "MANT. OCULTAR", &"pt": "SEG. ESCONDER", &"fr": "TENIR CACHER", &"de": "HALT: VERST.", &"ru": "ДЕРЖИ: ПРЯТ.", &"zh": "按住躲藏", &"ja": "長押で隠れ"},
	"POWER": {&"en": "POWER", &"id": "TENAGA", &"es": "POTENC.", &"pt": "FORÇA", &"fr": "PUISS.", &"de": "SCHUB", &"ru": "ТЯГА", &"zh": "动力", &"ja": "出力"},
	"LEAN": {&"en": "LEAN", &"id": "ARAH", &"es": "GIRO", &"pt": "INCL.", &"fr": "PENCH.", &"de": "NEIG.", &"ru": "КРЕН", &"zh": "方向", &"ja": "傾き"},
	"PULL": {&"en": "PULL", &"id": "TARIK", &"es": "TIRAR", &"pt": "PUXAR", &"fr": "TIRER", &"de": "ZIEHEN", &"ru": "ТЯНУТЬ", &"zh": "拉线", &"ja": "引く"},
	"LEFT": {&"en": "LEFT", &"id": "KIRI", &"es": "IZQ.", &"pt": "ESQ.", &"fr": "GAU.", &"de": "LINKS", &"ru": "ЛЕВО", &"zh": "左", &"ja": "左"},
	"RIGHT": {&"en": "RIGHT", &"id": "KANAN", &"es": "DER.", &"pt": "DIR.", &"fr": "DRO.", &"de": "RECHT", &"ru": "ПРАВО", &"zh": "右", &"ja": "右"},
	"SWIPE\nTO ROLL": {&"en": "SWIPE\nTO ROLL", &"id": "USAP\nGULIR", &"es": "DESLIZA\nRODAR", &"pt": "DESLIZE\nROLAR", &"fr": "GLISSE\nROULER", &"de": "WISCH\nROLLEN", &"ru": "СВАЙП\nКАТИТЬ", &"zh": "滑动\n滚动", &"ja": "スワイプ\n転がす"},
	"HOLD\nTO BRAKE": {&"en": "HOLD\nTO BRAKE", &"id": "TAHAN\nREM", &"es": "MANT.\nFRENAR", &"pt": "SEG.\nFREAR", &"fr": "TIENS\nFREIN", &"de": "HALT\nBREMS.", &"ru": "ДЕРЖИ\nТОРМОЗ", &"zh": "按住\n刹车", &"ja": "長押\nブレーキ"},
	"GUARD": {&"en": "GUARD", &"id": "TANGKIS", &"es": "GUARDIA", &"pt": "GUARDA", &"fr": "GARDE", &"de": "BLOCK", &"ru": "БЛОК", &"zh": "格挡", &"ja": "防御"},
	"PUNCH": {&"en": "PUNCH", &"id": "PUKUL", &"es": "GOLPE", &"pt": "SOCO", &"fr": "POING", &"de": "SCHLAG", &"ru": "УДАР", &"zh": "出拳", &"ja": "打撃"},
	"AIM": {&"en": "AIM", &"id": "ARAH", &"es": "MIRA", &"pt": "MIRA", &"fr": "VISÉE", &"de": "ZIEL", &"ru": "ПРИЦЕЛ", &"zh": "瞄准", &"ja": "照準"},
	"PUMP": {&"en": "PUMP", &"id": "POMPA", &"es": "BOMBA", &"pt": "BOMBA", &"fr": "POMPE", &"de": "PUMPE", &"ru": "НАСОС", &"zh": "打气", &"ja": "ポンプ"},
	"BOULDER": {&"en": "BOULDER", &"id": "BATU", &"es": "ROCA", &"pt": "ROCHA", &"fr": "ROCHER", &"de": "FELS", &"ru": "ВАЛУН", &"zh": "巨石", &"ja": "岩"},
	"PEBBLES": {&"en": "PEBBLES", &"id": "KERIKIL", &"es": "GRAVA", &"pt": "BRITA", &"fr": "CAILLOU", &"de": "KIES", &"ru": "ЩЕБЕНЬ", &"zh": "碎石", &"ja": "小石"},
	"FIRE POT": {&"en": "FIRE POT", &"id": "API", &"es": "FUEGO", &"pt": "FOGO", &"fr": "FEU", &"de": "FEUER", &"ru": "ОГОНЬ", &"zh": "火罐", &"ja": "火壺"},
	"PULL\nLET GO": {&"en": "PULL\nLET GO", &"id": "TARIK\nLEPAS", &"es": "TIRA\nSUELTA", &"pt": "PUXE\nSOLTE", &"fr": "TIRE\nLÂCHE", &"de": "ZIEH\nLOS", &"ru": "ТЯНИ\nПУСК", &"zh": "拉紧\n松开", &"ja": "引いて\n離す"},
	"STEER": {&"en": "STEER", &"id": "BELOK", &"es": "GIRO", &"pt": "VIRAR", &"fr": "DIR.", &"de": "LENK.", &"ru": "РУЛЬ", &"zh": "转向", &"ja": "操舵"},
	"FLY": {&"en": "FLY", &"id": "TERBANG", &"es": "VOLAR", &"pt": "VOAR", &"fr": "VOLER", &"de": "FLUG", &"ru": "ПОЛЁТ", &"zh": "飞行", &"ja": "飛ぶ"},
	"JUMP": {&"en": "JUMP", &"id": "LOMPAT", &"es": "SALTA", &"pt": "PULA", &"fr": "SAUT", &"de": "SPRING", &"ru": "ПРЫГ", &"zh": "跳", &"ja": "跳ぶ"},
	"GRAB": {&"en": "GRAB", &"id": "TANGKAP", &"es": "AGARRA", &"pt": "PEGA", &"fr": "PREND", &"de": "GREIF", &"ru": "ХВАТ", &"zh": "抓", &"ja": "掴む"},
	"TAP ON GREEN": {&"en": "TAP ON GREEN", &"id": "TEKAN SAAT HIJAU", &"es": "TOCA EN VERDE", &"pt": "TOQUE NO VERDE", &"fr": "TAPE AU VERT", &"de": "AUF GRÜN TIPP", &"ru": "ЖМИ НА ЗЕЛЁН.", &"zh": "绿区点击", &"ja": "緑でタップ"},
	"TAP TO CATCH": {&"en": "TAP TO CATCH", &"id": "TEKAN TANGKAP", &"es": "TOCA ATRAPAR", &"pt": "TOQUE PEGAR", &"fr": "TAPE ATTRAP.", &"de": "TIPP FANGEN", &"ru": "ЖМИ ЛОВИТЬ", &"zh": "点击抓住", &"ja": "タップで掴む"},
	"PULL\nTO FLY": {&"en": "PULL\nTO FLY", &"id": "TARIK\nTERBANG", &"es": "TIRA\nVOLAR", &"pt": "PUXE\nVOAR", &"fr": "TIRE\nVOLER", &"de": "ZIEH\nFLUG", &"ru": "ТЯНИ\nВ ПОЛЁТ", &"zh": "拉线\n飞行", &"ja": "引いて\n飛ぶ"},
	"LET GO\nTO TURN": {&"en": "LET GO\nTO TURN", &"id": "LEPAS\nBELOK", &"es": "SUELTA\nGIRAR", &"pt": "SOLTE\nVIRAR", &"fr": "LÂCHE\nVIRER", &"de": "LOS\nLENK.", &"ru": "ОТПУСТИ\nПОВОРОТ", &"zh": "松开\n转向", &"ja": "離して\n旋回"},
	"SLIDE TO SWING": {&"en": "SLIDE TO SWING", &"id": "GESER AYUN", &"es": "DESLIZA BALANC.", &"pt": "DESLIZE BALAN.", &"fr": "GLISSE BALANC.", &"de": "WISCH SCHWUNG", &"ru": "СВАЙП КАЧАТЬСЯ", &"zh": "滑动摆荡", &"ja": "滑らせて揺れ"},
	"LET GO TO FLY": {&"en": "LET GO TO FLY", &"id": "LEPAS TERBANG", &"es": "SUELTA VOLAR", &"pt": "SOLTE VOAR", &"fr": "LÂCHE VOLER", &"de": "LOS FLIEGEN", &"ru": "ОТПУСТИ ЛЕТЕТЬ", &"zh": "松开飞跃", &"ja": "離して飛ぶ"},
	"ZOOM": {&"en": "ZOOM", &"id": "ZOOM", &"es": "ZOOM", &"pt": "ZOOM", &"fr": "ZOOM", &"de": "ZOOM", &"ru": "ЗУМ", &"zh": "变焦", &"ja": "ズーム"},
	"SHUTTER": {&"en": "SHUTTER", &"id": "POTRET", &"es": "FOTO", &"pt": "FOTO", &"fr": "PHOTO", &"de": "FOTO", &"ru": "СНИМОК", &"zh": "快门", &"ja": "撮影"},
	"THRUST": {&"en": "THRUST", &"id": "GAS", &"es": "EMPUJE", &"pt": "EMPUXO", &"fr": "POUSS.", &"de": "SCHUB", &"ru": "ТЯГА", &"zh": "推力", &"ja": "推力"},
	"HEAT": {&"en": "HEAT", &"id": "SUHU", &"es": "CALOR", &"pt": "CALOR", &"fr": "CHAL.", &"de": "HITZE", &"ru": "ЖАР", &"zh": "温度", &"ja": "熱"},
	"TILT": {&"en": "TILT", &"id": "MIRING", &"es": "INCL.", &"pt": "INCL.", &"fr": "INCL.", &"de": "NEIG.", &"ru": "КРЕН", &"zh": "倾角", &"ja": "傾き"},
	"AIR": {&"en": "AIR", &"id": "UDARA", &"es": "AIRE", &"pt": "AR", &"fr": "AIR", &"de": "LUFT", &"ru": "ВОЗДУХ", &"zh": "气压", &"ja": "空気"},
	"STEAM": {&"en": "STEAM", &"id": "UAP", &"es": "VAPOR", &"pt": "VAPOR", &"fr": "VAP.", &"de": "DAMPF", &"ru": "ПАР", &"zh": "蒸汽", &"ja": "蒸気"},
	"WRENCH": {&"en": "WRENCH", &"id": "KUNCI", &"es": "LLAVE", &"pt": "CHAVE", &"fr": "CLÉ", &"de": "SCHL.", &"ru": "КЛЮЧ", &"zh": "扳手", &"ja": "レンチ"},
	"PATCH": {&"en": "PATCH", &"id": "TAMBAL", &"es": "PARCHE", &"pt": "REMENDO", &"fr": "RUST.", &"de": "FLICK.", &"ru": "ЛАТКА", &"zh": "补丁", &"ja": "パッチ"},
}

static var current: StringName = &"en"


static func system_language(raw_locale := OS.get_locale()) -> StringName:
	var lower := raw_locale.to_lower().replace("-", "_")
	var code := lower.split("_")[0]
	match code:
		"id", "in":
			return &"id"
		"es":
			return &"es"
		"pt":
			return &"pt"
		"fr":
			return &"fr"
		"de":
			return &"de"
		"ru":
			return &"ru"
		"zh":
			return &"zh"
		"ja":
			return &"ja"
		_:
			return &"en"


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
