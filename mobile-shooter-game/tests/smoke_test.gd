extends SceneTree

# run all:  godot --headless --fixed-fps 60 --path <project> --script res://tests/smoke_test.gd
# run some: append `-- combat draft`; sections are independent and can run in parallel

# and the cartridge each one needs
const SECTIONS := {
	"console": &"home", "difficulty": &"home", "shelf": &"home", "layout": &"tin_platoon", "multitouch": &"tin_platoon", "desktop": &"tin_platoon",
	"combat": &"tin_platoon", "draft": &"tin_platoon", "pause": &"tin_platoon", "places": &"tin_platoon",
	"endless": &"tin_platoon", "rally": &"tin_rally", "race": &"tin_rally", "cargo": &"tin_cargo", "voyage": &"tin_cargo",
	"angler": &"tin_angler", "fishing": &"tin_angler", "express": &"tin_express", "journey": &"tin_express",
	"signal": &"tin_signal", "shunting": &"tin_signal", "diner": &"tin_diner", "service": &"tin_diner",
	"vault": &"tin_vault", "heist": &"tin_vault", "copter": &"tin_copter", "airlift": &"tin_copter",
	"pinball": &"tin_pinball", "climb": &"tin_pinball",
	"marble": &"tin_marble", "rolling": &"tin_marble",
	"boxer": &"tin_boxer", "bouts": &"tin_boxer",
	"fire": &"tin_fire", "blazes": &"tin_fire",
	"castle": &"tin_castle", "sieges": &"tin_castle",
	"beat": &"tin_beat", "marches": &"tin_beat",
	"shop": &"home",
	"kite": &"tin_kite", "duels": &"tin_kite",
	"trapeze": &"tin_trapeze", "flights": &"tin_trapeze",
	"central": &"tin_central", "switchboard": &"tin_central",
	"safari": &"tin_safari", "photos": &"tin_safari",
	"rocket": &"tin_rocket", "ascent": &"tin_rocket",
	"patch": &"tin_patch", "workshop": &"tin_patch",
	"assets": &"home", "artstyle": &"tin_platoon", "sound": &"home", "android": &"home", "menupad": &"home",
}

var _save_path := "user://smoke_test_%d.cfg" % OS.get_process_id()
var _failures := 0
var _main: Control
var _console: Console
# set while Tin Platoon is in
var _game: TinPlatoon


func _initialize() -> void:
	_run()


func _run() -> void:
	var sections := OS.get_cmdline_user_args()
	if sections.is_empty():
		sections = PackedStringArray(SECTIONS.keys())
	# the headless window is square and ignores resizing
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	_main = load("res://scenes/Main.tscn").instantiate()
	_console = _main.get_node("%Console")
	_console.save = SaveData.new(_save_path)
	_console.save.language = &"en"
	root.add_child(_main)
	await _frames(5)

	for section in sections:
		if section in SECTIONS:
			if section != "console":
				await _insert(SECTIONS[section])
			_console.shop.is_owned = Cartridges.find(SECTIONS[section]).has("is_special")
			await call("_test_" + section)
		else:
			_check(false, "unknown section " + section)

	for cleanup_path: String in [_save_path, _save_path + ".bak"]:
		var g_clean := ProjectSettings.globalize_path(cleanup_path)
		if FileAccess.file_exists(cleanup_path):
			DirAccess.remove_absolute(g_clean)
	_main.queue_free()
	await _frames(2)
	# the audio thread lets go of playbacks a moment later
	OS.delay_msec(300)
	await _frames(2)
	print("smoke test: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(mini(_failures, 1))


# power on, pick a game, play, go back
func _test_console() -> void:
	var home := _console.cartridge as Home
	_check(home != null and home.is_booting, "powers on with the logo")
	_main.get_node("%StartPill").tapped.emit()
	_check(not home.is_booting, "START skips it")
	_check_menus_fit(home.get_node("%HomeHud"))
	var deck: Rect2 = _main.get_node("%ControlDeck").get_global_rect()

	var pad: ButtonPad = _console.pad
	var pill_label: Label = _main.get_node("%StartPill/Print")
	_check(pill_label.text == "SETTINGS", "top pill reads SETTINGS on the main menu")
	_check(pad.mode == ButtonPad.Mode.SHELF and pad.start.visible and not pad.ok.visible and not pad.back.visible,
			"main menu shows one big START button on the right")
	var cross := pad.cross.get_global_rect()
	_touch(2, Vector2(cross.end.x - 20.0, cross.get_center().y), true)
	_check(home.index == 1 and pad.cross.direction == Vector2i.RIGHT, "right on the cross moves to the next cartridge")
	_drag(2, Vector2(cross.position.x + 20.0, cross.get_center().y))
	_check(home.index == 0, "rolling the thumb over moves back")
	_touch(2, Vector2.ZERO, false)
	_check(pad.cross.direction == Vector2i.ZERO, "and lifting it lets go")

	# open global settings via top pill: deck animates to 4-way MenuPad (OK + CANCEL)
	_main.get_node("%StartPill").tapped.emit()
	await _settle_pad()
	var mpad: MenuPad = _console.menu_pad
	var settings: ConsoleSettings = _console._settings
	var mcross := mpad.cross.get_global_rect()
	_check(home.is_settings_open and settings.visible and _console.is_menu_pad_active() and mpad.is_processing_input(),
			"SETTINGS pill opens global settings and switches controller to 4-way MenuPad")
	# row 0: Sound toggle via OK (touch & mouse)
	_touch(2, mpad.ok.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	_check(_console.save.muted, "OK on Sound switches sound off")
	_click(mpad.ok.get_global_rect().get_center(), true)
	_click(mpad.ok.get_global_rect().get_center(), false)
	_check(not _console.save.muted and not mpad.ok.is_held, "a mouse works on OK too")
	# row 1: Skin switch via OK
	_touch(2, Vector2(mcross.get_center().x, mcross.end.y - 20.0), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_index == 1, "down moves to Skin")
	_touch(2, mpad.ok.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	_check(_console.save.skin == 1 and SaveData.new(_save_path).skin == 1, "OK cycles console skin and saves it")
	(_main as ConsoleLayout).apply_skin(0)
	_console.save.skin = 0
	_console.save.write()
	# row 2: Language toggle (EN -> ID -> EN) + localized controller labels (except START)
	_touch(2, Vector2(mcross.get_center().x, mcross.end.y - 20.0), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_index == 2, "down moves to Language")
	_touch(2, mpad.ok.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	_check(Loc.current == &"id" and SaveData.new(_save_path).language == &"id", "OK switches language to Indonesian and saves it")
	_check(pill_label.text == "SETELAN" and mpad.cancel._letter.text == "BATAL" and pad.start._letter.text == "START",
			"controller labels switch to Indonesian while START stays START")
	# verify settings pages (Home 7-row + In-Game 8-row, Privacy, and all 4 Credits/License pages) fit smallest picture in both languages
	var bad_settings := []
	for lang: StringName in Loc.LANGUAGES:
		_console.set_language(lang)
		for in_game_mode: bool in [false, true]:
			settings.in_game = in_game_mode
			for page in [ConsoleSettings.Page.LIST, ConsoleSettings.Page.REMOVE_ADS, ConsoleSettings.Page.PRIVACY, ConsoleSettings.Page.CREDITS]:
				var sub_count := ConsoleSettings.CREDITS_PAGES if page == ConsoleSettings.Page.CREDITS else 1
				for sub in sub_count:
					settings.page = page
					settings.credits_page = sub
					settings.refresh()
					var card_need := settings._card.get_combined_minimum_size()
					if card_need.x > PsxScreen.HUD_SIZE.x or card_need.y > PsxScreen.HUD_SIZE.y:
						bad_settings.append("%s g=%s p%d.%d %s" % [lang, in_game_mode, page, sub, card_need])
					for control: Control in settings._card.find_children("*", "Control", true, false):
						if control.visible and (control is Label or control is Button) and not PixelFont.supports(control.text):
							bad_settings.append("%s g=%s p%d.%d glyph:%s" % [lang, in_game_mode, page, sub, control.text])
	_console.set_language(&"en")
	settings.in_game = false
	settings.page = ConsoleSettings.Page.LIST
	settings.credits_page = 0
	settings.selected = 2
	settings.refresh()
	_check(bad_settings.is_empty(), "all settings pages fit in every language %s" % [bad_settings])
	# row 3: Remove Ads confirmation + CANCEL
	_touch(2, Vector2(mcross.get_center().x, mcross.end.y - 20.0), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_index == 3, "down moves to Remove Ads")
	_touch(2, mpad.ok.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_page == Home.SettingsPage.REMOVE_ADS, "OK opens Remove Ads confirmation")
	_touch(2, mpad.cancel.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_page == Home.SettingsPage.LIST, "CANCEL leaves Remove Ads back to settings")
	# row 4: Privacy + CANCEL
	_touch(2, Vector2(mcross.get_center().x, mcross.end.y - 20.0), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_index == 4, "down moves to Privacy")
	_touch(2, mpad.ok.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_page == Home.SettingsPage.PRIVACY, "OK opens Privacy Policy")
	_touch(2, mpad.cancel.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_page == Home.SettingsPage.LIST, "CANCEL leaves Privacy back to settings")
	# row 5: Credits + MIT Licenses pagination + CANCEL
	_touch(2, Vector2(mcross.get_center().x, mcross.end.y - 20.0), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_index == 5, "down moves to Credits")
	_touch(2, mpad.ok.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_page == Home.SettingsPage.CREDITS and home.credits_page == 0, "OK opens Credits page 1")
	_touch(2, mpad.ok.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_page == Home.SettingsPage.CREDITS and home.credits_page == 1, "OK flips to Godot MIT License")
	_touch(2, Vector2(mcross.end.x - 20.0, mcross.get_center().y), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.credits_page == 2, "right on the cross flips to MIT notice")
	_touch(2, Vector2(mcross.position.x + 20.0, mcross.get_center().y), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.credits_page == 1, "left on the cross flips back")
	_touch(2, mpad.cancel.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	_check(home.settings_page == Home.SettingsPage.LIST, "CANCEL leaves Credits back to settings")
	# CANCEL exits settings to game shelf and restores big START button
	_touch(2, mpad.cancel.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)
	await _settle_pad()
	_check(not home.is_settings_open and not _console.is_menu_pad_active() and pad.mode == ButtonPad.Mode.SHELF and pad.start.visible,
			"CANCEL returns to game shelf with the big START button")

	var shutter: DeckShutter = _main.get_node("%DeckShutter")
	_check(not shutter.visible, "the mechanical shutter rests hidden when idle")
	var kinds := {}
	for i in Cartridges.GAMES.size():
		var game := Cartridges.GAMES[i]
		home = _console.cartridge
		while home.index != i:
			home.move(Vector2i.RIGHT)
		pad = _console.pad
		_touch(2, pad.start.get_global_rect().get_center(), true)
		_touch(2, Vector2.ZERO, false)
		var saw_closed := false
		for k in 240:
			await process_frame
			saw_closed = saw_closed or shutter.is_closed
			var launching := is_instance_valid(home) and home.is_launching()
			if not launching and not _console.is_swapping and not shutter.visible and _console.cartridge.id == game.id:
				break
		await _settle_pad()
		_check(_console.cartridge.id == game.id and not _console.is_swapping, "START plays %s" % game.title)
		_check(pill_label.text == "SETTINGS", "top pill always reads SETTINGS inside %s" % game.title)
		_check(saw_closed and not shutter.visible, "%s swapped behind the mechanical shutter" % game.title)
		var hud: GameHud = _find_hud(_console.cartridge)
		_check(hud != null, "%s has a GameHud" % game.title)
		if hud != null:
			_check_menus_fit(hud)
			_check_hud_in_bounds(hud)
			var menu_panel: BoxContainer = hud._panels.get(&"menu")
			var has_guide_below := false
			if menu_panel != null:
				var start_idx := -1
				var guide_idx := -1
				for idx in menu_panel.get_child_count():
					var child := menu_panel.get_child(idx)
					if child is TapButton:
						if child.text == "START" or child.text == "UNLOCK":
							start_idx = idx
						elif child.text == "HOW TO PLAY":
							guide_idx = idx
				has_guide_below = start_idx >= 0 and guide_idx == start_idx + 1
			_check(has_guide_below, "%s places HOW TO PLAY right below START" % game.title)
		_check(GameGuides.has(game.id), "%s has a readable tutorial" % game.title)
		if i == 0:
			var guide_btn: TapButton = null
			for child in hud._panels[&"menu"].get_children():
				if child is TapButton and child.text == "HOW TO PLAY":
					guide_btn = child
			_click(_on_picture(guide_btn), true)
			_click(_on_picture(guide_btn), false)
			await _frames(2)
			_check(_console._guide.visible and _console._is_held and _console._guide._page == 0,
					"tapping HOW TO PLAY opens page 1 and holds the game behind it")
			_click(_on_picture(_console._guide._right_btn), true)
			_click(_on_picture(_console._guide._right_btn), false)
			await _frames(2)
			_check(_console._guide._page == 1 and _console._guide._counter.text == "2/2",
					"NEXT flips to page 2")
			_click(_on_picture(_console._guide._left_btn), true)
			_click(_on_picture(_console._guide._left_btn), false)
			await _frames(2)
			_check(_console._guide._page == 0 and _console._guide._counter.text == "1/2",
					"PREV returns to page 1")
			_console.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			await _frames(2)
			_check(not _console._guide.visible and not _console._is_held and _console.cartridge.id == game.id,
					"back closes only the tutorial")
		kinds[_console.pad.get_script()] = true
		_check(deck.grow(1.0).encloses(_console.pad.get_global_rect()), "its controls stay on the deck")
		_check(_console.pad.position.is_equal_approx(Vector2.ZERO) and _console.pad.modulate.is_equal_approx(Color.WHITE),
				"%s pad seated flush" % game.title)
		for part in _console.pad.parts:
			_check(part.scale.is_equal_approx(Vector2.ONE), "%s has risen out of the shell" % part.get_class())
			for pill: PillButton in _console.pad.pills:
				if not part is TouchStick and part.get_global_rect().intersects(pill.get_global_rect().grow(4.0)):
					_check(false, "a control reaches into %s" % pill.name)
		var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		_console.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		_console.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await _wait_swap()
		home = _console.cartridge as Home
		_check(home != null and home.index == i and not _console.is_swapping and not shutter.visible,
				"back returns to the shelf, at the same cartridge")
		_check(not home.is_booting, "without the logo")
		_check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= orphans, "and leaves nothing behind")
	_check(kinds.size() == Cartridges.GAMES.size(), "every game has its own set of controls")

	# every game's manual fits the smallest picture on both mobile and desktop, in every language
	var bad_guides := []
	var guide: GameGuide = _console._guide
	for lang: StringName in Loc.LANGUAGES:
		for game in Cartridges.GAMES:
			for is_mobile in [true, false]:
				guide.open(game.id, is_mobile, lang)
				for p in guide._pages.size():
					guide.set_page(p)
					var need := guide._card.get_combined_minimum_size()
					if need.x > PsxScreen.HUD_SIZE.x or need.y > PsxScreen.HUD_SIZE.y:
						bad_guides.append("%s(%s %s p%d %s)" % [game.title, lang, "M" if is_mobile else "D", p + 1, need])
					for control: Control in guide.find_children("*", "Control", true, false):
						if control is Label or control is Button:
							var is_px: bool = control.get_theme_font("font") == PixelFont.get_font() \
									and control.get_theme_font_size("font_size") % PixelFont.SIZE == 0
							if not is_px or not PixelFont.supports(control.text):
								bad_guides.append("%s %s font:%s" % [game.title, lang, control.text])
	guide.close()
	_check(bad_guides.is_empty(), "every game tutorial fits the smallest picture in every language %s" % [bad_guides])
	# verify game pad labels and SETTINGS pill localize to Indonesian
	_console.set_language(&"id")
	await _insert(&"tin_platoon")
	var id_pad: TwinStickPad = _console.pad
	_check(id_pad.left._caption.text == "GERAK" and id_pad.right._caption.text == "BIDIK / TEMBAK" and pill_label.text == "SETELAN",
			"game pad labels and SETTINGS pill localize to Indonesian")
	_console.set_language(&"en")
	await _insert(Cartridges.HOME)

	# progress from before there were cartridges
	var old := ConfigFile.new()
	old.set_value("progress", "high_score", 191)
	old.save(_save_path)
	var save := SaveData.new(_save_path)
	_check(save.best_of(&"tin_platoon") == 191 and save.best_of(&"tin_rally") == 0, "an old high score moves to Tin Platoon")
	save.record(&"tin_rally", 50)
	save = SaveData.new(_save_path)
	_check(save.best_of(&"tin_platoon") == 191 and save.best_of(&"tin_rally") == 50, "each game keeps its own high score")


# Easy / Medium / Hard selector UI, persistence, and gameplay tuning across all 20 games
func _test_difficulty() -> void:
	# 1. picker fits smallest picture in every language and uses only PixelFont glyphs
	var picker: DifficultyPicker = _console._picker
	var bad_picker := []
	for lang: StringName in Loc.LANGUAGES:
		for game in Cartridges.GAMES:
			for level in Difficulty.ALL:
				picker.open(game.id, level, lang)
				var need := picker._card.get_combined_minimum_size()
				if need.x > PsxScreen.HUD_SIZE.x or need.y > PsxScreen.HUD_SIZE.y:
					bad_picker.append("%s(%s %d %s)" % [game.title, lang, level, need])
				for control: Control in picker.find_children("*", "Control", true, false):
					if control is Label or control is Button:
						var is_px: bool = control.get_theme_font("font") == PixelFont.get_font() \
								and control.get_theme_font_size("font_size") % PixelFont.SIZE == 0
						if not is_px or not PixelFont.supports(control.text):
							bad_picker.append("%s %s font:%s" % [game.title, lang, control.text])
	picker.close()
	_check(bad_picker.is_empty(), "difficulty picker fits smallest picture in every language %s" % [bad_picker])

	# 2. interactive START -> picker -> BACK / EASY / HARD + SaveData persistence + Pause badge
	_console.shop.is_owned = true
	await _insert(&"tin_platoon")
	var platoon: TinPlatoon = _console.cartridge
	var platoon_hud: GameHud = _find_hud(platoon)
	var start_btn: TapButton = null
	for child in platoon_hud._panels[&"menu"].get_children():
		if child is TapButton and child.text == Loc.t(&"start"):
			start_btn = child
			break
	_check(start_btn != null, "PLATOON BOXX menu has START button")
	_click(_on_picture(start_btn), true)
	_click(_on_picture(start_btn), false)
	await _frames(2)
	_check(picker.visible and _console._is_held and platoon.state == TinPlatoon.State.MAIN_MENU,
			"tapping START opens difficulty picker and holds the game")
	_click(_on_picture(picker._back_btn), true)
	_click(_on_picture(picker._back_btn), false)
	await _frames(2)
	_check(not picker.visible and not _console._is_held and platoon.state == TinPlatoon.State.MAIN_MENU,
			"BACK closes difficulty picker without starting")

	_click(_on_picture(start_btn), true)
	_click(_on_picture(start_btn), false)
	await _frames(2)
	_click(_on_picture(picker._buttons[Difficulty.Level.EASY]), true)
	_click(_on_picture(picker._buttons[Difficulty.Level.EASY]), false)
	await _frames(3)
	_check(not picker.visible and platoon.state == TinPlatoon.State.PLAYING and platoon.difficulty == Difficulty.Level.EASY,
			"picking EASY starts the run on EASY")
	_check(platoon.player.max_hp == 9 and platoon.player.hp == 9, "PLATOON EASY starts with 9 HP (%d)" % platoon.player.hp)
	_check(SaveData.new(_save_path).difficulty_of(&"tin_platoon") == Difficulty.Level.EASY,
			"chosen difficulty is saved per cartridge")
	platoon.set_paused(true)
	await _frames(2)
	_check(platoon_hud._diff_label != null and "EASY" in platoon_hud._diff_label.text,
			"pause menu shows active difficulty (%s)" % platoon_hud._diff_label.text)
	platoon.set_paused(false)

	# 3. verify EASY vs MEDIUM vs HARD gameplay parameters across all 20 games
	platoon.difficulty = Difficulty.Level.HARD
	platoon._set_state(TinPlatoon.State.GAME_OVER)
	platoon.start_run()
	_check(platoon.player.max_hp == 4 and platoon.spawner.spawn_interval() < 0.85,
			"1. tin_platoon HARD tunes HP & spawn rate (%d, %.2f)" % [platoon.player.max_hp, platoon.spawner.spawn_interval()])

	await _insert(&"tin_rally")
	var rally: TinRally = _console.cartridge
	rally.difficulty = Difficulty.Level.EASY
	rally.start_run()
	var rally_easy := [rally.max_hp(), rally.time_left]
	rally._set_state(TinRally.State.OVER)
	rally.difficulty = Difficulty.Level.HARD
	rally.start_run()
	_check(rally_easy[0] == 4 and rally_easy[1] > 27.0 and rally.max_hp() == 2 and rally.time_left < 19.0,
			"2. tin_rally tunes HP & start clock (E=%s H=[%d, %.0f])" % [rally_easy, rally.max_hp(), rally.time_left])

	await _insert(&"tin_cargo")
	var cargo: TinCargo = _console.cartridge
	cargo.difficulty = Difficulty.Level.EASY
	cargo.start_run()
	var cargo_easy := [cargo.max_buoys(), cargo._hook_time()]
	cargo._set_state(TinCargo.State.OVER)
	cargo.difficulty = Difficulty.Level.HARD
	cargo.start_run()
	_check(cargo_easy[0] == 3 and cargo_easy[1] > TinCargo.HOOK_TIME and cargo.max_buoys() == 1 and cargo._hook_time() < TinCargo.HOOK_TIME,
			"3. tin_cargo tunes buoys & hook patience (E=%s H=[%d, %.2f])" % [cargo_easy, cargo.max_buoys(), cargo._hook_time()])

	await _insert(&"tin_angler")
	var angler: TinAngler = _console.cartridge
	var t_easy := Tussle.new(FishBook.Kind.PERCH, 0, 10.0, 0.0)
	t_easy.apply_difficulty(Difficulty.Level.EASY)
	var t_hard := Tussle.new(FishBook.Kind.PERCH, 0, 10.0, 0.0)
	t_hard.apply_difficulty(Difficulty.Level.HARD)
	angler.difficulty = Difficulty.Level.EASY
	angler.start_run()
	var hooks_easy := angler.max_hooks()
	angler._set_state(TinAngler.State.OVER)
	angler.difficulty = Difficulty.Level.HARD
	angler.start_run()
	_check(hooks_easy == 4 and angler.max_hooks() == 2 and t_easy.pull_scale < 1.0 and t_hard.pull_scale > 1.0,
			"4. tin_angler tunes hooks & tussle pull (hooks %d/%d)" % [hooks_easy, angler.max_hooks()])

	await _insert(&"tin_express")
	var express: TinExpress = _console.cartridge
	express.difficulty = Difficulty.Level.EASY
	express.start_run()
	var exp_easy := [express.soft_lever(), express._good_at()]
	express._set_state(TinExpress.State.OVER)
	express.difficulty = Difficulty.Level.HARD
	express.start_run()
	_check(exp_easy[0] > express.soft_lever() and exp_easy[1] > express._good_at(),
			"5. tin_express tunes comfort & stop tolerance (E=%s H=[%.2f, %.2f])" % [exp_easy, express.soft_lever(), express._good_at()])

	await _insert(&"tin_signal")
	var sig: TinSignal = _console.cartridge
	sig.difficulty = Difficulty.Level.EASY
	sig.start_run()
	var sig_easy := [sig.max_lamps(), sig.traffic.plan.siding_count, sig.traffic.speed_scale]
	sig._set_state(TinSignal.State.OVER)
	sig.difficulty = Difficulty.Level.HARD
	sig.start_run()
	_check(sig_easy[0] == 4 and sig_easy[1] == 2 and sig_easy[2] < 1.0 and sig.max_lamps() == 2 and sig.traffic.plan.siding_count == 3 and sig.traffic.speed_scale > 1.0,
			"6. tin_signal tunes lamps, branches & roll speed (E=%s H=[%d, %d, %.2f])" % [sig_easy, sig.max_lamps(), sig.traffic.plan.siding_count, sig.traffic.speed_scale])

	await _insert(&"tin_diner")
	var diner: TinDiner = _console.cartridge
	diner.difficulty = Difficulty.Level.EASY
	diner.start_run()
	var diner_easy := [diner.max_stars(), diner.kitchen.wait_scale]
	diner._set_state(TinDiner.State.OVER)
	diner.difficulty = Difficulty.Level.HARD
	diner.start_run()
	_check(diner_easy[0] == 4 and diner_easy[1] > 1.0 and diner.max_stars() == 2 and diner.kitchen.wait_scale < 1.0,
			"7. tin_diner tunes stars & guest patience")

	await _insert(&"tin_vault")
	var vault: TinVault = _console.cartridge
	vault.difficulty = Difficulty.Level.EASY
	vault.start_run()
	var vault_easy := [vault.clock.drain_scale, vault.lock.gap, vault.watch.rest_scale]
	vault._set_state(TinVault.State.OVER)
	vault.difficulty = Difficulty.Level.HARD
	vault.start_run()
	_check(vault_easy[0] < vault.clock.drain_scale and vault_easy[1] > vault.lock.gap and vault_easy[2] > vault.watch.rest_scale,
			"8. tin_vault tunes spring drain, dial tolerance & watchman pace")

	await _insert(&"tin_copter")
	var copter: TinCopter = _console.cartridge
	copter.difficulty = Difficulty.Level.EASY
	copter.start_run()
	var copter_easy := [copter.lift.burn_scale, copter.lift.bump_cost, copter.lift.town.flood_scale]
	copter._set_state(TinCopter.State.OVER)
	copter.difficulty = Difficulty.Level.HARD
	copter.start_run()
	_check(copter_easy[0] < copter.lift.burn_scale and copter_easy[1] < copter.lift.bump_cost and copter_easy[2] < copter.lift.town.flood_scale,
			"9. tin_copter tunes fuel burn, bump cost & flood speed")

	await _insert(&"tin_pinball")
	var pin: TinPinball = _console.cartridge
	pin.difficulty = Difficulty.Level.EASY
	pin.start_run()
	var pin_easy := [pin.max_balls(), pin.run().pull, pin.table().pivot_x]
	pin._set_state(TinPinball.State.OVER)
	pin.difficulty = Difficulty.Level.HARD
	pin.start_run()
	_check(pin_easy[0] == 4 and pin.max_balls() == 2 and pin_easy[1] < pin.run().pull and pin.table().pivot_x >= PinTable.PIVOT_X.x,
			"10. tin_pinball tunes balls, slope pull & flipper gap safely")

	await _insert(&"tin_marble")
	var mbl: TinMarble = _console.cartridge
	mbl.difficulty = Difficulty.Level.EASY
	mbl.start_run()
	var mbl_easy := [mbl.clock.left, mbl.clock.fall_cost, mbl.marble.course.hazard_scale]
	mbl._set_state(TinMarble.State.OVER)
	mbl.difficulty = Difficulty.Level.HARD
	mbl.start_run()
	_check(mbl_easy[0] > mbl.clock.left and mbl_easy[1] < mbl.clock.fall_cost and mbl_easy[2] < mbl.marble.course.hazard_scale,
			"11. tin_marble tunes clock, fall penalty & hazard speed")

	await _insert(&"tin_boxer")
	var bxr: TinBoxer = _console.cartridge
	bxr.difficulty = Difficulty.Level.EASY
	bxr.start_run()
	var bxr_easy := [bxr.max_bolts(), bxr.bout.tell_time(), bxr.bout.most_health]
	bxr._set_state(TinBoxer.State.OVER)
	bxr.difficulty = Difficulty.Level.HARD
	bxr.start_run()
	_check(bxr_easy[0] == 6 and bxr.max_bolts() == 4 and bxr_easy[1] > bxr.bout.tell_time() and bxr_easy[2] < bxr.bout.most_health,
			"12. tin_boxer tunes bolts, telegraph & foe health")

	await _insert(&"tin_fire")
	var fire: TinFire = _console.cartridge
	fire.difficulty = Difficulty.Level.EASY
	fire.start_run()
	var fire_easy := [fire.blaze.pace(), fire.blaze.cooling, fire.blaze.limit]
	fire._set_state(TinFire.State.OVER)
	fire.difficulty = Difficulty.Level.HARD
	fire.start_run()
	_check(fire_easy[0] < fire.blaze.pace() and fire_easy[1] > fire.blaze.cooling and fire_easy[2] > fire.blaze.limit,
			"13. tin_fire tunes fire pace, water cooling & window limit")

	await _insert(&"tin_castle")
	var castle: TinCastle = _console.cartridge
	castle.difficulty = Difficulty.Level.EASY
	castle.start_run()
	var castle_easy := [castle.siege.speed(), castle.siege.harm_scale, castle.siege.repair]
	castle._set_state(TinCastle.State.OVER)
	castle.difficulty = Difficulty.Level.HARD
	castle.start_run()
	_check(castle_easy[0] < castle.siege.speed() and castle_easy[1] < castle.siege.harm_scale and castle_easy[2] > castle.siege.repair,
			"14. tin_castle tunes horde speed, damage & gate repair")

	await _insert(&"tin_beat")
	var beat: TinBeat = _console.cartridge
	beat.difficulty = Difficulty.Level.EASY
	beat.start_run()
	var beat_easy := [beat.line.good_at, beat.line.parade, beat.line.miss_cost]
	beat._set_state(TinBeat.State.OVER)
	beat.difficulty = Difficulty.Level.HARD
	beat.start_run()
	_check(beat_easy[0] > beat.line.good_at and beat_easy[1] > beat.line.parade and beat_easy[2] < beat.line.miss_cost,
			"15. tin_beat tunes timing window, parade size & miss cost")

	await _insert(&"tin_kite")
	var kite: TinKite = _console.cartridge
	kite.difficulty = Difficulty.Level.EASY
	kite.start_run()
	var kite_easy := [kite.duel.bite, kite.duel.harm, kite.duel.warn_time]
	kite._set_state(TinKite.State.OVER)
	kite.difficulty = Difficulty.Level.HARD
	kite.start_run()
	_check(kite_easy[0] > kite.duel.bite and kite_easy[1] < kite.duel.harm and kite_easy[2] > kite.duel.warn_time,
			"16. tin_kite tunes cut bite, string damage & rival warning")

	await _insert(&"tin_trapeze")
	var trap: TinTrapeze = _console.cartridge
	trap.difficulty = Difficulty.Level.EASY
	trap.start_run()
	var trap_easy := [trap.act.reach, trap.act.drain(), trap.act.fall_cost, trap.act.max_lives, trap.act.hang_limit]
	trap._set_state(TinTrapeze.State.OVER)
	trap.difficulty = Difficulty.Level.HARD
	trap.start_run()
	_check(trap_easy[0] > trap.act.reach and trap_easy[1] < trap.act.drain() and trap_easy[2] < trap.act.fall_cost \
			and trap_easy[3] > trap.act.max_lives and trap_easy[4] > trap.act.hang_limit,
			"17. tin_trapeze tunes catch reach, cheer drain, fall cost, lives & jump timer")

	await _insert(&"tin_central")
	var cent: TinCentral = _console.cartridge
	cent.difficulty = Difficulty.Level.EASY
	cent.start_run()
	var cent_easy := [cent.exchange.max_fuses, cent.exchange.patience_time(), cent.exchange.wrong_cost]
	cent._set_state(TinCentral.State.OVER)
	cent.difficulty = Difficulty.Level.HARD
	cent.start_run()
	_check(cent_easy[0] == 4 and cent.exchange.max_fuses == 2 and cent_easy[1] > cent.exchange.patience_time() and cent_easy[2] < cent.exchange.wrong_cost,
			"18. tin_central tunes fuses, patience & wrong-number cost")

	await _insert(&"tin_safari")
	var saf: TinSafari = _console.cartridge
	saf.difficulty = Difficulty.Level.EASY
	saf.start_run()
	var saf_easy := [saf.safari.film, saf.safari.card_time(), saf.safari.late_cost]
	saf._set_state(TinSafari.State.OVER)
	saf.difficulty = Difficulty.Level.HARD
	saf.start_run()
	_check(saf_easy[0] == 9 and saf.safari.film == 5 and saf_easy[1] > saf.safari.card_time() and saf_easy[2] < saf.safari.late_cost,
			"19. tin_safari tunes film stock, card timer & late penalty")

	await _insert(&"tin_rocket")
	var rock: TinRocket = _console.cartridge
	rock.difficulty = Difficulty.Level.EASY
	rock.start_run()
	var rock_easy := [rock.cockpit.pace(), rock.cockpit.wear, rock.cockpit.wake_scale]
	rock._set_state(TinRocket.State.OVER)
	rock.difficulty = Difficulty.Level.HARD
	rock.start_run()
	_check(rock_easy[0] < rock.cockpit.pace() and rock_easy[1] < rock.cockpit.wear and rock_easy[2] > rock.cockpit.wake_scale,
			"20. tin_rocket tunes gauge drift, hull wear & wake schedule")

	await _insert(&"tin_patch")
	var pat: TinPatch = _console.cartridge
	pat.difficulty = Difficulty.Level.EASY
	pat.start_run()
	var pat_easy := [pat.shop.max_stars, pat.shop.patience_scale, pat.shop.sweep_scale, pat.shop.zone_scale]
	pat._set_state(TinPatch.State.OVER)
	pat.difficulty = Difficulty.Level.HARD
	pat.start_run()
	_check(pat_easy[0] == 4 and pat.shop.max_stars == 2 and pat_easy[1] > pat.shop.patience_scale
			and pat_easy[2] < pat.shop.sweep_scale and pat_easy[3] > pat.shop.zone_scale,
			"21. tin_patch tunes stars, patience, patch sweep & target zones")

	# restore MEDIUM defaults in save so subsequent sections start on MEDIUM
	for game in Cartridges.GAMES:
		_console.save.set_difficulty(game.id, Difficulty.DEFAULT)
	_console.shop.is_owned = false


# the cabinet with all the games it is meant for
func _test_shelf() -> void:
	var wide := []
	for game in Cartridges.GAMES:
		for entry: Array in [[game.title, HomeHud.title_scale(game.title)], [game.controls, 2]]:
			var label := UiStyle.label(entry[0], entry[1])
			if label.get_minimum_size().x > PsxScreen.HUD_SIZE.x or not PixelFont.supports(entry[0]):
				wide.append(entry[0])
			label.free()
	_check(wide.is_empty(), "titles fit the smallest picture %s" % [wide])
	var furthest := 0
	var count := Cartridges.GAMES.size()
	for from in count:
		var steps := {from: 0}
		var queue := [from]
		while not queue.is_empty():
			var at: int = queue.pop_front()
			for by: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var to := Shelf.next(at, at % Shelf.COLUMNS, by, count)
				if not steps.has(to):
					steps[to] = steps[at] + 1
					queue.append(to)
		furthest = maxi(furthest, steps.values().max() if steps.size() == count else 99)
	_check(furthest <= 4, "with %d games any of them is %d presses away at most" % [count, furthest])
	_check(Shelf.next(2, 2, Vector2i.DOWN, 5) == 4 and Shelf.next(4, 2, Vector2i.UP, 5) == 2, "a short row leads back to the column one came from")

	var clumsy := []
	for game in Cartridges.GAMES:
		var toy: Node3D = game.emblem.new()
		_console.cartridge.get_node("%World3D").add_child(toy)
		var reach := 0.0
		var high := 0.0
		for node: MeshInstance3D in toy.find_children("*", "MeshInstance3D", true, false):
			var box := toy.global_transform.affine_inverse() * node.global_transform * node.get_aabb()
			for i in 8:
				var corner := box.get_endpoint(i)
				reach = maxf(reach, Vector2(corner.x, corner.z).length())
				high = maxf(high, corner.y)
		if reach > Shelf.PITCH.x * 0.5 + 0.1 or high > 2.3:
			clumsy.append("%s %.2f %.2f" % [game.title, reach, high])
		toy.free()
	_check(clumsy.is_empty(), "every toy can turn in its place on the shelf %s" % [clumsy])

	_console.save.last_played = &""
	_console.insert(Cartridges.HOME)
	while _console.is_swapping:
		await process_frame
	var home: Home = _console.cartridge
	if home.is_booting:
		home.press_start()
	var shelf: Shelf = home.get_node("%Shelf")
	var camera: Camera3D = home.get_node("%Camera3D")
	var hud: HomeHud = home.get_node("%HomeHud")
	var free := hud.free_space()
	var hidden := []
	for i in count:
		home.choose(i)
		await _frames(50)
		var foot := camera.unproject_position(Shelf.spot(i))
		var head := camera.unproject_position(Shelf.spot(i) + Vector3(0, 2.7, 0))
		if head.y < free.x or foot.y > free.y or shelf.pick(camera, (foot + head) * 0.5) != i:
			hidden.append(i)
	_check(hidden.is_empty() and home.can_scroll(), "whatever is chosen comes into view %s" % [hidden])

	home.choose(1)
	var cross := (_console.pad as ButtonPad).cross.get_global_rect()
	_touch(2, Vector2(cross.get_center().x, cross.end.y - 20.0), true)
	_check(home.index == 4, "down on the cross goes to the next board")
	var began := Time.get_ticks_msec()
	while home.index != 13 and Time.get_ticks_msec() - began < 3000:
		await process_frame
	_touch(2, Vector2.ZERO, false)
	_check(home.index == 13, "holding it goes on")
	await _frames(30)
	_check(home.index == 13, "until it is let go")

	home.choose(0)
	await _frames(50)
	_touch(3, _on_shelf(home, 4), true)
	_check(home.index == 0, "a finger that comes down has not chosen yet")
	_touch(3, _on_shelf(home, 4), false)
	_check(home.index == 4, "a tap chooses the cartridge under it")
	await _frames(50)
	_click(_on_shelf(home, 2), true)
	_click(_on_shelf(home, 2), false)
	_check(home.index == 2, "so does a click")
	await _frames(50)
	var from := _on_shelf(home, 2)
	var height := camera.position.y
	_touch(3, from, true)
	_touch(4, _on_shelf(home, 0), true)
	_touch(4, _on_shelf(home, 0), false)
	for i in 12:
		_drag(3, from - Vector2(0, 40.0 * i))
		await process_frame
	_check(home.index > 2 and home.index % Shelf.COLUMNS == 2 and camera.position.y < height - 1.0, "dragging moves the shelf along with the choice (%d)" % home.index)
	var row := home.index
	var outside_y := minf(-30.0, from.y - 480.0)
	_drag(3, Vector2(from.x, outside_y))
	_touch(3, Vector2(from.x, outside_y), false)
	await _frames(50)
	_check(home._finger == Home.NOBODY and home.index >= row and _console.cartridge == home, "letting go outside the picture ends it, and starts nothing")
	home.choose(2)
	await _frames(50)
	_touch(3, _on_picture(hud._title), true)
	_touch(3, _on_picture(hud._title), false)
	_check(home.index == 2 and not home._is_launching, "touching the menu chooses nothing")
	home.choose(3)
	await _frames(50)
	_touch(3, _on_shelf(home, 3), true)
	_touch(3, _on_shelf(home, 3), false)
	_check(home._is_launching, "another tap on the chosen one plays it")
	while _console.cartridge.id != Cartridges.GAMES[3].id or _console.is_swapping:
		await process_frame
	_check(SaveData.new(_save_path).last_played == Cartridges.GAMES[3].id, "the console remembers what was played last")
	_console.eject()
	while _console.is_swapping:
		await process_frame
	_check((_console.cartridge as Home).index == 3, "and the shelf opens there")
	await _frames(20)


# middle of a cartridge in window coordinates
func _on_shelf(home: Home, i: int) -> Vector2:
	var at: Vector2 = (home.get_node("%Camera3D") as Camera3D).unproject_position(Shelf.spot(i) + Vector3(0, 1.4, 0))
	return _main.get_node("%SubViewportContainer").get_global_transform() * at


# wheel, pedals and the rules of the race
func _test_rally() -> void:
	var race: TinRally = _console.cartridge
	var pad: WheelPad = _console.pad
	_check(race.state == TinRally.State.MENU and race.speed > 5.0, "a demo drives behind the title")
	_check_menus_fit(race.get_node("%RallyHud"))
	race.start_run()
	await _physics(5)
	_check(race.state == TinRally.State.COUNTDOWN and race.speed == 0.0, "the race waits for the countdown")
	_green(race)

	var hub := pad.wheel.get_global_rect().get_center()
	var right := pad.gas.get_global_rect().get_center()
	_touch(1, hub + Vector2(0, -80), true)
	_check(pad.wheel.value == 0.0, "grabbing the wheel does not turn it")
	_drag(1, hub + Vector2(80, 0))
	_check(absf(pad.wheel.value - PI * 0.5 / SteeringWheel.LOCK) < 0.01, "it follows the thumb around (%.2f)" % pad.wheel.value)
	_drag(1, hub + Vector2(0, 80))
	_check(pad.wheel.value == 1.0, "and stops at the lock")
	_drag(1, hub + Vector2(80, 0))
	_check(pad.wheel.value < 0.2, "turning back works at once")
	_drag(1, hub + Vector2(0, 80))
	_touch(4, right, true)
	_check(pad.gas.is_held and pad.wheel.touch_index == 1, "gas and wheel take a finger each")
	var x := race.x
	await _physics(90)
	_check(race.speed > 15.0 and race.x > x + 1.0, "the car pulls away and steers right (%.0f, %.1f)" % [race.speed, race.x])
	_touch(1, Vector2.ZERO, false)
	await _frames(30)
	_check(pad.wheel.value == 0.0, "the wheel returns to the middle")
	_drag(4, pad.brake.get_global_rect().get_center())
	_check(pad.brake.is_held and not pad.gas.is_held, "the thumb slides from gas to brake")
	await _physics(80)
	_check(race.speed == 0.0, "the brake stops the car")
	_touch(4, Vector2.ZERO, false)

	race.x = 8.5
	race.speed = TinRally.TOP_SPEED
	await _physics(75)
	_check(race.speed <= TinRally.SOFT_TOP_SPEED, "the verge is slow")

	race._traffic.release_all()
	race._next_spawn = INF
	_check(race.hp == TinRally.MAX_HP, "the car starts with full health (%d)" % race.hp)
	race.x = 0.0
	race.speed = 40.0
	var other := race._traffic.acquire() as TrafficCar
	other.activate(CarFactory.Kind.SEDAN, race.distance + 12.0, 0, false)
	await _physics(40)
	_check(other.is_knocked and race.speed < 20.0 and race.hp == TinRally.MAX_HP - 1,
			"running into a car costs speed, health (%d) and sends it off" % race.hp)
	await _physics(120)
	_check(race.traffic().is_empty(), "and it is gone soon after")
	_check(race.bonus == 0, "that is no close call")
	var sedan := race._traffic.acquire() as TrafficCar
	race.x = 0.0
	race.speed = 44.0
	sedan.activate(CarFactory.Kind.SEDAN, race.distance + 14.0, 1, false)
	sedan.x = 2.4
	sedan.lane = 0
	sedan._cruise = 10.0
	sedan.set_process(false)
	for i in 60:
		sedan.x = race.x + 2.4
		race.yaw = 0.0
		await physics_frame
	_check(race.misses == 1 and race.bonus == TinRally.MISS_POINTS, "passing close pays (%d)" % race.bonus)
	race._traffic.release_all()

	var clock := race.time_left
	race.distance = race._gate_at - 1.0
	race.speed = 30.0
	race.x = 0.0
	await _physics(6)
	_check(race.gates == 1 and race.time_left > clock + 15.0 and race.hp == TinRally.MAX_HP - 1,
			"a checkpoint after a crash buys time without repairing")
	race.distance = race._gate_at - 1.0
	race.speed = 30.0
	race.x = 0.0
	await _physics(6)
	_check(race.gates == 2 and race.hp == TinRally.MAX_HP, "a clean leg restores 1 car health")
	var times := range(1, 40).map(TinRally.gate_time)
	_check(times[0] > times[10] and times[-1] < TinRally.GATE_GAP / TinRally.TOP_SPEED, "later ones buy less, in the end too little")

	race.set_paused(true)
	var at := race.distance
	await _physics(10)
	_check(race.distance == at and not race.audio._loops[&"engine"].playing, "pause stops the car and the engine sound")
	_console.press_start()
	_check(not race.paused, "START resumes")
	race.time_left = 0.01
	race.speed = 20.0
	await _physics(4)
	_check(race.state == TinRally.State.COASTING, "an empty clock cuts the engine")
	await _physics(400)
	_check(race.state == TinRally.State.OVER, "the race is over once the car stands")
	_check(SaveData.new(_save_path).best_of(&"tin_rally") == race.score() and race.score() > 0, "the high score is saved")
	race.start_run()
	_check(race.score() == 0 and race.gates == 0 and race.time_left == TinRally.START_TIME and race.hp == TinRally.MAX_HP,
			"restart starts from nothing with full health")

	# crashing repeatedly destroys the car and ends the run
	_green(race)
	race._traffic.release_all()
	race._next_spawn = INF
	for hit in TinRally.MAX_HP:
		race.x = 0.0
		race.yaw = 0.0
		race.speed = 36.0
		var foe := race._traffic.acquire() as TrafficCar
		foe.activate(CarFactory.Kind.SEDAN, race.distance + 8.0, 0, false)
		await _physics(25)
	_check(race.hp == 0 and race.is_wrecked and race.state == TinRally.State.WRECKED and not race.audio._loops[&"engine"].playing,
			"too many crashes wreck the car and cut the engine")
	await _physics(90)
	_check(race.state == TinRally.State.OVER and race.is_wrecked, "a wrecked car ends the run")
	race.start_run()
	_check(race.hp == TinRally.MAX_HP and not race.is_wrecked, "restart repairs the car")


# a bot drives for a few minutes: road, traffic and scenery keep up
func _test_race() -> void:
	var race: TinRally = _console.cartridge
	var pad: WheelPad = _console.pad
	var bright := []
	for place in RallyPlaces.ALL:
		for key: String in ["ground", "verge", "road", "sky", "ridge"]:
			var color: Color = place[key]
			if color.get_luminance() > 0.72 or color.s > 0.6:
				bright.append("%s %s" % [place.name, key])
		if not PixelFont.supports(place.name):
			bright.append(place.name)
	_check(bright.is_empty(), "the country stays muted %s" % [bright])
	race.start_run()
	_green(race)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var seen := {}
	var kinds := {}
	var off := 0
	var walls := 0
	var ticks := 0
	var sky_step := 0.0
	var camera_step := 0.0
	var shifts := 0
	var sky := race._environment.background_color
	var eye := race._camera.position
	while race.elapsed < 150.0:
		await physics_frame
		ticks += 1
		race.time_left = 30.0
		pad.wheel.touch_index = 9
		pad.wheel._turn_to(RallyDriver.steer(race, 90.0) * SteeringWheel.LOCK)
		var brake := RallyDriver.must_brake(race)
		pad.brake.hold(8, brake)
		pad.gas.hold(9, not brake)
		seen[race.road.place_name()] = true
		off += int(race.is_off_road())
		var next_sky := race._environment.background_color
		sky_step = maxf(sky_step, Vector3(next_sky.r - sky.r, next_sky.g - sky.g, next_sky.b - sky.b).length())
		sky = next_sky
		var step := race._camera.position.distance_to(eye)
		eye = race._camera.position
		if step > 100.0:
			shifts += 1
		else:
			camera_step = maxf(camera_step, step)
		var lanes := {}
		for other: TrafficCar in race.traffic():
			kinds[other.kind] = true
			if not other.is_knocked and absf(other.s - race.distance - 25.0) < 4.0:
				lanes[other.lane] = true
		walls += int(lanes.size() == 3)
	pad.reset()
	_check(race.gates >= 5 and seen.size() >= 5, "the bot gets through %d checkpoints and %d places" % [race.gates, seen.size()])
	_check(float(off) / ticks < 0.03, "every bend can be held at speed (%.1f%% off road)" % (100.0 * off / ticks))
	_check(float(walls) / ticks < 0.01, "traffic leaves a way through (%.2f%% blocked)" % (100.0 * walls / ticks))
	_check(kinds.size() == CarFactory.SPECS.size(), "all kinds of traffic show up")
	_check(sky_step < 0.02, "one place fades into the next (%.4f per step)" % sky_step)
	_check(camera_step < 1.5 and shifts >= 1, "the camera never jumps, moving the world back to its origin aside (%.2f, %d)" % [camera_step, shifts])
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "node count stays flat")
	var clear := true
	for chunk in race.road._chunks:
		for k in range(1, RallyRoad.SLOTS):
			var prop := chunk.props[k]
			if prop.visible:
				var where := race.track.at(race.distance)
				clear = clear and (chunk.position + prop.position).distance_to(where) > RallyRoad.VERGE - 1.0
	_check(clear, "no scenery on the road")


# lever and hook, the rules of the deck, and what sinks a run
func _test_cargo() -> void:
	var game: TinCargo = _console.cartridge
	var pad: CranePad = _console.pad
	_check(game.state == TinCargo.State.MENU and game.deck.crates.size() > 3, "a demo loads the ship behind the title")
	_check_menus_fit(game.get_node("%CargoHud"))
	var picture := Rect2(Vector2(0, GameHud.STRIP_HEIGHT - 1.0), Vector2(_console.picture.size) - Vector2(0, GameHud.STRIP_HEIGHT - 2.0))
	var corners := [Vector3(-6.7, -1.5, 1.6), Vector3(6.7, -1.5, 1.6), Vector3(-5.7, CargoShip.BEAM_Y, -1), Vector3(5.7, CargoShip.BEAM_Y, -1)].map(game.on_picture)
	_check(corners.all(picture.has_point), "ship and crane fit under the status strip %s" % [corners])

	game.start_run()
	await _physics(40)
	_check(game.state == TinCargo.State.PLAYING and game.deck.crates.is_empty() and game.crate != null, "a run starts with an empty deck and a crate on the hook")
	game.crate.width = 2.0
	var lever := pad.lever.get_global_rect()
	var right_btn := lever.position + Vector2(lever.size.x * 0.75, lever.size.y * 0.6)
	var left_btn := lever.position + Vector2(lever.size.x * 0.25, lever.size.y * 0.6)
	_touch(1, right_btn, true)
	await _frames(20)
	_touch(1, Vector2.ZERO, false)
	var moved_right := pad.lever.value
	_check(moved_right > 0.3, "holding the right arrow moves the crane right (%.2f)" % moved_right)
	_touch(1, left_btn, true)
	await _frames(8)
	_touch(1, Vector2.ZERO, false)
	_check(pad.lever.value < moved_right, "holding the left arrow moves it back left (%.2f)" % pad.lever.value)
	pad.lever.value = 0.5
	await _physics(70)
	_check(is_equal_approx(pad.lever.value, 0.5) and absf(game.trolley - TinCargo.REACH * 0.5) < 0.05, "it stays put and the crane goes there (%.2f)" % game.trolley)
	var aim := game.landing()
	_tap(pad.drop)
	_check(game.crate == null and game.deck.crates.size() == 1, "DROP lets go")
	while game.crate == null:
		await physics_frame
	_tap(pad.drop)
	_check(game.crate != null and game.deck.crates.size() == 1, "a double tap does not drop two")
	await _physics(20)
	var first := game.deck.crates[0]
	_check(first.y == 0.0 and absf(first.x - aim.x) < 0.4, "it lands where the dashed line pointed (%.2f, %.2f)" % [first.x, aim.x])
	_check(game.points == TinCargo.LAND_POINTS and game.lean > 0.0, "and pulls the ship to its side")
	game._time_left = 0.01
	await _physics(3)
	_check(game.deck.crates.size() == 2, "a crate that hangs for too long comes down by itself")

	var deck := _load_deck([[0, 2.0, 0.0], [0, 1.0, 1.7], [1, 1.0, 2.7], [0, 1.0, 3.7]])
	_check(is_equal_approx(deck.crates[1].x, 1.5) and is_equal_approx(deck.crates[2].x, 2.5), "crates close to each other are pushed together")
	_check(deck.groups(0).size() == 1 and deck.groups(0)[0].size() == 2 and deck.groups(1).is_empty(), "the same stamp side by side is a group, a stranger in between is not")
	_drop_on(deck, 0, 3.0, 2.5)
	_check(deck.groups(0)[0].size() == 4, "a bridge on top joins them all (%d)" % deck.groups(0)[0].size())
	deck = _load_deck([[0, 2.0, 0.0], [1, 2.0, 1.4]])
	_check(deck.crates.size() == 2 and deck.crates.all(func(crate: CargoDeck.Crate) -> bool: return crate.y == 0.0), "a crate without a hold tips off the one below")
	deck = _load_deck([[0, 2.0, 0.0], [1, 2.0, 0.4]])
	_check(deck.top() == 2.0, "one that stands well stays")
	deck.take([deck.crates.filter(func(crate: CargoDeck.Crate) -> bool: return crate.stamp == 0)[0]] as Array[CargoDeck.Crate])
	_settle(deck)
	_check(deck.top() == 1.0, "and comes down when the one below is gone")
	deck = CargoDeck.new()
	_drop_on(deck, 0, 2.0, CargoDeck.HALF + 0.3)
	_check(deck.crates.is_empty(), "one that hangs over the side goes overboard")

	game.deck = _load_deck([[2, 2.0, 3.0]])
	await _physics(2)
	var one_side := game.lean
	game.deck = _load_deck([[2, 2.0, 3.0], [2, 2.0, -3.0]])
	game.crate = null
	game.manifest.clear()
	game._gap_left = 5.0
	await _physics(2)
	_check(one_side > deg_to_rad(2.0) and absf(game.lean) < 0.01, "a counterweight levels her (%.1f to %.1f degrees)" % [rad_to_deg(one_side), rad_to_deg(game.lean)])

	var here := game.coast.place()
	var next := game.next_stop()
	game.deck = _load_deck([[next, 2.0, -1.0], [next, 2.0, 1.0], [next, 1.0, 4.0], [(next + 1) % 6, 1.0, -4.0]])
	var before := game.points
	game._gap_left = 0.0
	await _physics(3)
	_check(game.phase == TinCargo.Phase.SAILING and game.points == before + TinCargo.STEADY_POINTS, "a level ship sails off with a bonus")
	_check(game.coast.is_sailing() and game.port == here, "towards the next port")
	pad.lever.value = 1.0
	await _physics(60)
	var trimmed := game.lean
	pad.lever.value = -1.0
	await _physics(80)
	_check(trimmed > 0.02 and game.lean < -0.02, "at sea the lever trims the ship with a weight")
	pad.lever.value = 0.0
	before = game.points
	for i in 1200:
		await physics_frame
		if game.level == 2:
			break
	_check(game.level == 2 and game.port == next and game.ashore == 2 and game.points == before + TinCargo.GROUP_POINTS * 4, "at the port the pair goes ashore")
	_check(game.deck.crates.size() == 2 and game.phase == TinCargo.Phase.LOADING, "single crates stay aboard")

	game.set_paused(true)
	await _physics(3)
	var state := [game.tilt, game.trolley, game._time_left, game.coast.distance]
	pad.lever.value = 0.8
	_tap(pad.drop)
	await _physics(60)
	_check(state == [game.tilt, game.trolley, game._time_left, game.coast.distance], "pause holds ship, crane and clock")
	pad.lever.value = 0.0
	_console.press_start()
	_check(not game.paused, "START resumes")

	for i in TinCargo.MAX_BUOYS:
		var crate := _crate(0, 1.0, CargoDeck.HALF + 1.0)
		crate.y = 0.5
		game.deck.add(crate)
		await _physics(60)
		if i == 0:
			_check(game.buoys == TinCargo.MAX_BUOYS - 1 and game.phase == TinCargo.Phase.LOADING, "a crate in the water costs a lifebuoy")
	_check(game.phase == TinCargo.Phase.LOST and game.verdict == "CARGO LOST", "the last one ends the run")
	await _physics(80)
	_check(game.state == TinCargo.State.OVER, "and the result comes up")
	_check(SaveData.new(_save_path).best_of(&"tin_cargo") == game.score() and game.score() > 0, "the high score is saved")

	game.start_run()
	_check(game.score() == 0 and game.level == 1 and game.deck.crates.is_empty() and game.buoys == TinCargo.MAX_BUOYS, "restart starts from nothing")
	game.deck = _load_deck([[0, 3.0, 3.3], [0, 3.0, 3.3], [0, 3.0, 3.3], [0, 3.0, 3.3]])
	var most := 0.0
	for i in 400:
		await physics_frame
		most = maxf(most, game.danger())
		if game.state == TinCargo.State.OVER:
			break
	_check(most == 1.0 and game.verdict == "CAPSIZED" and game.state == TinCargo.State.OVER, "too much on one side capsizes her")
	_check(game.deck.crates.is_empty(), "and everything slides into the water (%d left)" % game.deck.crates.size())
	game.start_run()
	var tower := []
	for i in 8:
		tower.append([i % 3, 2.0, 0.0])
	game.deck = _load_deck(tower)
	game.manifest.clear()
	await _physics(40)
	_check(game.verdict == "TOP HEAVY" and game.phase == TinCargo.Phase.LOST, "she does not sail with a pile above the red marks")

	_check(TinCargo.hook_time(1) > 5.0 and TinCargo.hook_time(60) < 0.6, "the crane gets less and less patient")
	_check(TinCargo.swell(1, 1.0) < TinCargo.WARN and TinCargo.swell(60, 1.0) > TinCargo.LIMIT, "waves start harmless and end every run")


# a bot sails for a while: ports, scenery and the crates keep up
func _test_voyage() -> void:
	var game: TinCargo = _console.cartridge
	var bright := []
	for place in CargoPlaces.ALL:
		for key: String in ["ground", "shore", "sea", "sky", "ridge"]:
			var color: Color = place[key]
			if color.get_luminance() > 0.72 or color.s > 0.6:
				bright.append("%s %s" % [place.name, key])
		if not PixelFont.supports(place.name):
			bright.append(place.name)
	_check(bright.is_empty(), "the ports stay muted %s" % [bright])
	seed(4)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := CargoBot.new()
	var known: CargoDeck.Crate
	var seen := {}
	var stamps := {}
	var weights := {}
	var sky := game.coast._environment.background_color
	var sky_step := 0.0
	var slowest := 0
	var nearest := INF
	var restless := 0
	var longest := 0
	var time := 0.0
	var ashore := 0
	var fronts := {}
	while time < 420.0 and (seen.size() < CargoPlaces.ALL.size() or stamps.size() < CargoPlaces.ALL.size() or weights.size() < 2):
		if game.state == TinCargo.State.OVER:
			game.start_run()
		var from := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slowest = maxi(slowest, Time.get_ticks_usec() - from)
		time += 1.0 / 60.0
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
		seen[game.coast.place_name()] = true
		ashore = maxi(ashore, game.ashore)
		var next_sky := game.coast._environment.background_color
		sky_step = maxf(sky_step, Vector3(next_sky.r - sky.r, next_sky.g - sky.g, next_sky.b - sky.b).length())
		sky = next_sky
		if not fronts.has(game.coast._front):
			fronts[game.coast._front] = true
			nearest = minf(nearest, game.on_picture(Vector3(game.coast._front - CargoCoast.CHUNK_WIDTH - game.coast.distance, 0, CargoCoast.SHORE_Z)).x)
		restless = 0 if game.deck.is_settled() else restless + 1
		longest = maxi(longest, restless)
		if game.crate != known:
			known = game.crate
			bot.forget()
			if known:
				stamps[known.stamp] = true
				weights[known.is_heavy] = true
		_console.pad.lever.value = bot.lever(game)
		if bot.is_ready(game):
			game.release()
	game.set_physics_process(true)
	_check(seen.size() == CargoPlaces.ALL.size(), "the bot sees all %d ports (level %d, %.0f s)" % [seen.size(), game.level, time])
	_check(stamps.size() == CargoPlaces.ALL.size() and weights.size() == 2, "with crates for each of them, light and heavy")
	_check(ashore >= 8, "and brings cargo ashore (%d)" % ashore)
	_check(longest < 300, "every pile comes to rest (%.1f s at most)" % (longest / 60.0))
	_check(sky_step < 0.02, "one port fades into the next (%.4f per step)" % sky_step)
	_check(nearest > _console.picture.size.x, "new coast is laid outside the picture (%.0f of %d px)" % [nearest, _console.picture.size.x])
	_check(slowest < 12000, "no step takes long (%.1f ms)" % (slowest / 1000.0))
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "node count stays flat")


func _test_angler() -> void:
	var game: TinAngler = _console.cartridge
	var pad: ReelPad = _console.pad
	var waters := game.waters
	_check(game.state == TinAngler.State.MENU and game.shoal.any(func(one: TinFish) -> bool: return one.is_swimming), "fish swim behind the title")
	_check_menus_fit(game.get_node("%AnglerHud"))
	game.set_physics_process(false)
	game.start_run()
	_check(game.state == TinAngler.State.PLAYING and game.phase == TinAngler.Phase.AIMING, "a run starts with the rod in hand")

	var hub := pad.crank.get_global_rect().get_center()
	pad.crank.take()
	_touch(1, hub + Vector2(0, -70), true)
	_check(pad.crank.take() == 0.0, "touching the crank does not turn it")
	_drag(1, hub + Vector2(50, -50))
	_drag(1, hub + Vector2(80, 0))
	_check(is_equal_approx(pad.crank.take(), 0.25), "it turns with the thumb, wherever that is")
	for i in 40:
		_drag(1, hub + Vector2.RIGHT.rotated((i + 1) * TAU / 8.0) * (60.0 + i % 3 * 20.0))
	_check(absf(pad.crank.take() - 5.0) < 0.001, "round and round without a stop")
	_drag(1, hub + Vector2(0, -80))
	_check(absf(pad.crank.take() + 0.25) < 0.001, "and backwards")
	_drag(1, hub + Vector2(3, -3))
	_drag(1, hub + Vector2(-4, 5))
	_check(absf(pad.crank.take()) < 0.5, "crossing the hub does not make it jump")
	for i in 30:
		pad.crank.turn(2.0 / 60.0)
		game.step(1.0 / 60.0)
	_check(game.aim > 0.2 and game.facing() == game.aim, "turning it clockwise aims to the right (%.2f)" % game.aim)

	var button := pad.rod.get_global_rect().get_center()
	_touch(2, button, true)
	for i in 40:
		game.step(1.0 / 60.0)
	_check(game.is_charging() and game.power > 0.4, "the other thumb holds the button and the ring goes out")
	var spot := game.aim_spot()
	_touch(2, Vector2.ZERO, false)
	_touch(1, Vector2.ZERO, false)
	game.step(1.0 / 60.0)
	_check(game.phase == TinAngler.Phase.CASTING, "letting go casts")
	for one in game.shoal:
		one.leave()
		one.appear(FishBook.Kind.PERCH, Vector2(0, -28))
	_angle_until(game, TinAngler.Phase.WAITING)
	_check(game._bait.distance_to(spot) < 0.3, "the float comes down in the ring")

	var fish := game.shoal[0]
	fish.position = Vector3(game._bait.x + 2.0, 0, game._bait.y)
	fish.goal = fish.spot()
	for i in 90:
		game.step(1.0 / 60.0)
		if fish.spot().distance_to(game._bait) < 0.6:
			break
	_check(game.fish == fish and fish.mode == TinFish.Mode.CURIOUS, "a fish close by comes to look")
	_tap(pad.rod)
	game.step(1.0 / 60.0)
	_check(game.phase == TinAngler.Phase.AIMING and fish.mode == TinFish.Mode.FLEEING and game.hooks == TinAngler.MAX_HOOKS, "pulling too early scares it off")

	_bring_bite(game, FishBook.Kind.PERCH)
	_check(game.met == 1, "the float goes under")
	_tap(pad.rod)
	game.step(1.0 / 60.0)
	_check(game.phase == TinAngler.Phase.FIGHTING and game.tussle.spring < FishBook.SPECS[FishBook.Kind.PERCH].spring, "a quick strike hooks it and tires it")
	var others := game.shoal.filter(func(one: TinFish) -> bool: return one != game.fish and one.is_swimming)
	_check(others.all(func(one: TinFish) -> bool: return one.mode == TinFish.Mode.FLEEING), "the others leave")

	game.set_paused(true)
	var state := [game.tussle.line, game.tussle.tension, game.fish.position, game.elapsed]
	game.set_physics_process(true)
	pad.crank.turn(3.0)
	_tap(pad.rod)
	await _physics(20)
	game.set_physics_process(false)
	_check(state == [game.tussle.line, game.tussle.tension, game.fish.position, game.elapsed], "pause holds fish and line")
	_console.press_start()
	game.step(1.0 / 60.0)
	_check(not game.paused and game.crank < 0.5, "START resumes and forgets what was turned meanwhile")

	var place := waters.place_name()
	_check(_land_fish(game), "reeling while its key stands still lands it")
	_check(game.caught == 1 and game.points > 0 and game.streak == 1, "and scores")
	_angle_until(game, TinAngler.Phase.AIMING)
	for i in TinAngler.PLACE_CATCHES - 1:
		_bring_bite(game, FishBook.Kind.MINNOW)
		_tap(pad.rod)
		game.step(1.0 / 60.0)
		_land_fish(game)
		_angle_until(game, TinAngler.Phase.AIMING if i < TinAngler.PLACE_CATCHES - 2 else TinAngler.Phase.SAILING)
	_check(game.phase == TinAngler.Phase.SAILING, "after %d fish the boat moves on" % TinAngler.PLACE_CATCHES)
	_angle_until(game, TinAngler.Phase.AIMING, 1500)
	_check(waters.place_name() != place and waters.is_moored(), "to other waters")

	game.hooks = 1
	game.streak = TinAngler.HOOK_STREAK - 1
	_bring_bite(game, FishBook.Kind.MINNOW)
	_tap(pad.rod)
	game.step(1.0 / 60.0)
	_land_fish(game)
	_check(game.hooks == 2, "%d in a row bring a hook back" % TinAngler.HOOK_STREAK)
	_angle_until(game, TinAngler.Phase.AIMING)
	_bring_bite(game, FishBook.Kind.CARP)
	_angle_until(game, TinAngler.Phase.LOST)
	_check(game.hooks == 1 and game.verdict == "GOT AWAY" and game.streak == 0, "a missed bite costs a hook and the streak")
	_angle_until(game, TinAngler.Phase.AIMING)
	_bring_bite(game, FishBook.Kind.CARP)
	_tap(pad.rod)
	for i in 1200:
		pad.crank.turn(2.4 / 60.0)
		game.step(1.0 / 60.0)
		if game.phase == TinAngler.Phase.LOST:
			break
	_check(game.verdict == "LINE BROKE" and game.hooks == 0, "reeling against a run breaks the line")
	game.set_physics_process(true)
	await _physics(100)
	_check(game.state == TinAngler.State.OVER, "the last hook ends the run")
	_check(SaveData.new(_save_path).best_of(&"tin_angler") == game.score() and game.score() > 0, "the high score is saved")
	game.start_run()
	_check(game.score() == 0 and game.hooks == TinAngler.MAX_HOOKS and game.phase == TinAngler.Phase.AIMING, "restart starts from nothing")

	var landed := []
	var broken := []
	var slipped := []
	for kind: FishBook.Kind in FishBook.SPECS:
		for met: int in [0, 12]:
			if range(4).any(func(_try: int) -> bool: return _fight(kind, met, true) == Tussle.Result.LANDED):
				landed.append(kind)
		if _fight(kind, 6, false) == Tussle.Result.SNAPPED:
			broken.append(kind)
		if _fight(kind, 6, false, 0.0) in [Tussle.Result.SLIPPED, Tussle.Result.SPOOLED]:
			slipped.append(kind)
	_check(landed.size() == FishBook.SPECS.size() * 2, "every fish can be landed, late in a run too (%d)" % landed.size())
	_check(broken.size() == FishBook.SPECS.size(), "every fish breaks a line that is only reeled in (%d)" % broken.size())
	_check(slipped.size() == FishBook.SPECS.size(), "and get off a line nobody holds (%d)" % slipped.size())
	var fight := Tussle.new(FishBook.Kind.SWORDFISH, 0, 14.0, 0.0)
	fight.mood = Tussle.Mood.LEAPING
	fight.yank()
	_check(fight.line < 12.0 and fight.last_yank_hit and not fight.yank(), "a pull at a leaping fish brings it closer, once")
	_check(Tussle.power(60) > 3.0 and Tussle.wind_time(60) == Tussle.MIN_WIND and TinAngler.bite_time(60) == TinAngler.MIN_BITE,
			"fish get stronger without end, warnings stay long enough to see")


# a bot fishes its way through all waters
func _test_fishing() -> void:
	var game: TinAngler = _console.cartridge
	var bright := []
	for place in WaterPlaces.ALL:
		for key: String in ["ground", "shore", "water", "sky", "ridge"]:
			var color: Color = place[key]
			if color.get_luminance() > 0.72 or color.s > 0.6:
				bright.append("%s %s" % [place.name, key])
		if not PixelFont.supports(place.name):
			bright.append(place.name)
	_check(bright.is_empty(), "the waters stay muted %s" % [bright])
	seed(3)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := AnglerBot.new()
	bot.reflex = 0.18
	bot.lapse = 0.0
	bot.pace = 2.3
	var waters := game.waters
	var seen := {}
	var kinds := {}
	var strangers := []
	var ashore := 0
	var caught := 0
	var sky := waters._environment.background_color
	var sky_step := 0.0
	# new banks are laid dozens of times, a lone spike is another program
	var slow := 0
	var nearest := INF
	var front := waters._front
	var stuck := 0.0
	var longest := 0.0
	var phase := game.phase
	var time := 0.0
	while time < 900.0 and seen.size() < WaterPlaces.ALL.size():
		if game.state == TinAngler.State.OVER:
			game.start_run()
		bot.play(game, 1.0 / 60.0)
		_console.pad.crank.turn(bot.crank / 60.0)
		_console.pad.rod.hold(9, bot.is_pressing)
		var from := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - from > 12000)
		time += 1.0 / 60.0
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
		if waters.is_moored():
			seen[waters.place_name()] = true
		caught = maxi(caught, game.caught)
		var next_sky := waters._environment.background_color
		sky_step = maxf(sky_step, Vector3(next_sky.r - sky.r, next_sky.g - sky.g, next_sky.b - sky.b).length())
		sky = next_sky
		if front != waters._front:
			nearest = minf(nearest, front - waters.distance)
			front = waters._front
		stuck = stuck + 1.0 / 60.0 if phase == game.phase else 0.0
		phase = game.phase
		longest = maxf(longest, stuck)
		for one in game.shoal:
			if not one.is_swimming:
				continue
			kinds[one.kind] = true
			ashore += int(absf(one.position.x) > waters.half_width(one.position.z) and one.mode == TinFish.Mode.ROAMING)
			if game.phase == TinAngler.Phase.AIMING and one._risen < 0.1 and not WaterPlaces.ALL[waters.place()].fish.has(one.kind):
				strangers.append(one.kind)
	_console.pad.rod.hold(9, false)
	game.set_physics_process(true)
	_check(seen.size() == WaterPlaces.ALL.size(), "the bot fishes in all %d waters (%d caught, %.0f s)" % [seen.size(), caught, time])
	_check(kinds.size() == FishBook.SPECS.size() and strangers.is_empty(), "and meets every fish, each where it lives (%d) %s" % [kinds.size(), strangers])
	_check(ashore == 0, "none of them swims into the bank (%d)" % ashore)
	_check(longest < 90.0, "nothing goes on forever (%.0f s at most)" % longest)
	_check(sky_step < 0.02, "one place fades into the next (%.4f per step)" % sky_step)
	var camera: Camera3D = game.get_node("%Camera3D")
	_check(nearest + camera.position.z > waters._environment.fog_depth_end, "new banks are laid behind the fog (%.0f units ahead)" % nearest)
	_check(slow <= 3, "laying new banks does not take long (%d slow steps)" % slow)
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "node count stays flat")


func _angle_until(game: TinAngler, phase: TinAngler.Phase, limit := 400) -> void:
	for i in limit:
		if game.phase == phase:
			return
		game.step(1.0 / 60.0)


# a float in the water and a fish of this kind that has just taken it
func _bring_bite(game: TinAngler, kind: FishBook.Kind) -> void:
	var one := game.shoal[1]
	one.leave()
	one.appear(kind, Vector2(1, -10))
	one.mode = TinFish.Mode.CURIOUS
	game._bait = one.spot()
	game.fish = one
	game.phase = TinAngler.Phase.WAITING
	game._nibbles_left = 0
	game._nibble_left = 0.0
	_angle_until(game, TinAngler.Phase.BITING)


func _land_fish(game: TinAngler) -> bool:
	for i in 6000:
		if game.phase != TinAngler.Phase.FIGHTING:
			break
		if game.tussle.mood == Tussle.Mood.RESTING and game.tussle.tension < 0.75:
			_console.pad.crank.turn(2.0 / 60.0)
		game.step(1.0 / 60.0)
	return game.phase == TinAngler.Phase.LANDING


# with an eye on the key and the gauge, or without
func _fight(kind: FishBook.Kind, met: int, is_careful: bool, speed := 2.2) -> Tussle.Result:
	var fight := Tussle.new(kind, met, 11.0, 0.0)
	for i in 9000:
		var turn := speed
		if is_careful:
			var is_calm := fight.mood == Tussle.Mood.RESTING or fight.is_airborne()
			turn = speed * clampf((0.75 - fight.tension) * 6.0, 0.0, 1.0) if is_calm else (-1.6 if fight.tension > 0.8 else 0.0)
		var result := fight.step(1.0 / 60.0, turn)
		if result != Tussle.Result.NONE:
			return result
	return Tussle.Result.NONE


func _test_express() -> void:
	var game: TinExpress = _console.cartridge
	var pad: ThrottlePad = _console.pad
	var from := game.s
	await _physics(240)
	_check(game.state == TinExpress.State.MENU and game.s > from, "a train runs behind the title")
	_check_menus_fit(game.get_node("%ExpressHud"))
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	_check(game.phase == TinExpress.Phase.LAYING and game.get_node("%ExpressHud")._curtain.visible, "a curtain hides the new line being laid")
	_ride_until(game, TinExpress.Phase.RUNNING)
	await _frames(2)
	_check(game.phase == TinExpress.Phase.RUNNING and not game.get_node("%ExpressHud")._curtain.visible, "then the train may leave")
	_check(game.crowd.aboard().size() == game.train.seats() and game.crowd.hats_on() == game.train.seats(), "with everybody seated")

	var left_rect := pad.throttle.get_global_rect()
	var right_rect := pad.brake.get_global_rect()
	var throttle_up := left_rect.position + Vector2(left_rect.size.x * 0.6, left_rect.size.y * 0.25)
	var throttle_down := left_rect.position + Vector2(left_rect.size.x * 0.6, left_rect.size.y * 0.75)
	for k in 3:
		_touch(1, throttle_up, true)
		_touch(1, Vector2.ZERO, false)
	_check(pad.throttle.notch == 3, "tapping UP climbs throttle and stays where left")
	_ride(game, 2.0)
	_check(game.speed > 4.0, "and the train gets going (%.1f)" % game.speed)
	_touch(2, right_rect.get_center(), true)
	for k in 3:
		_touch(1, throttle_down, true)
		_touch(1, Vector2.ZERO, false)
	await _frames(15)
	_check(pad.throttle.notch == 0 and pad.brake.value > 0.3 and pad.brake.value < 1.0, "throttle DOWN and brake HOLD work together (%.2f)" % pad.brake.value)
	_touch(1, pad.cord.get_global_rect().get_center(), true)
	_ride(game, 0.1)
	_check(game.is_whistling and game.brake > 0.05, "a free thumb blows the whistle while the other one brakes")
	_touch(1, Vector2.ZERO, false)
	_touch(2, Vector2.ZERO, false)
	for i in 60:
		await process_frame
		if pad.brake.value == 0.0:
			break
	_check(pad.brake.value == 0.0 and not pad.cord.is_pulled, "the brake lets go with the thumb")
	for key: Key in [KEY_W, KEY_H, KEY_SPACE]:
		_press_key(key, true)
	await _frames(20)
	_check(pad.throttle.notch == 1 and pad.cord.is_pulled and pad.brake.value > 0.2, "W, H and SPACE work the levers and the whistle")
	for key: Key in [KEY_W, KEY_H, KEY_SPACE]:
		_press_key(key, false)
	_press_key(KEY_S, true)
	await _frames(30)
	_press_key(KEY_S, false)
	_check(pad.throttle.notch == 0 and not pad.cord.is_pulled and pad.brake.value == 0.0, "and S shuts the steam off")

	for lever: float in [0.3, 0.55]:
		# the line is straight here
		game.s = _before_stop(game, 40.0)
		game.speed = 10.0
		game.brake = lever
		pad.brake.touch_index = 9
		pad.brake.value = lever
		var told := game.shown_stop()
		for i in 1200:
			game.step(1.0 / 60.0)
			if game.speed == 0.0:
				break
		_check(absf(game.s - told) < 0.5, "the bar shows where the train will stop (%.2f off)" % (game.s - told))
	_check(game.lost_hats == 0, "braking gently keeps the hats on")
	var clock := game.time_left
	game.s = _before_stop(game, 40.0)
	game.speed = 18.0
	pad.brake.value = 1.0
	_ride(game, 1.5)
	_check(game.lost_hats > 0 and game.time_left < clock - TinExpress.JOLT_COST - 1.0, "braking hard blows hats off and costs time")

	# where the first of the sharpest bends begins
	var bend := game.next_stop() - 150.0
	for back in range(146, 40, -4):
		var at := game.next_stop() - back
		if game.limit(at) < game.limit(bend):
			bend = at
	pad.brake.value = 0.0
	for share: float in [0.85, 1.5]:
		game.s = bend
		game.unease = 0.0
		game.train.force = Vector2.ZERO
		clock = game.time_left
		for i in 45:
			game.speed = game.limit(bend) * share
			game.step(1.0 / 60.0)
		_check((game.time_left < clock - TinExpress.JOLT_COST) == (share > 1.0), "a bend at %d%% of its limit of %.1f (%.1f s lost)" % [roundi(share * 100.0), game.limit(bend), clock - game.time_left])

	game.set_paused(true)
	var state := [game.s, game.speed, game.time_left, game.elapsed]
	game.set_physics_process(true)
	await _physics(20)
	game.set_physics_process(false)
	_check(state == [game.s, game.speed, game.time_left, game.elapsed], "pause holds train and clock")
	_console.press_start()
	_check(not game.paused, "START resumes")

	for is_heard: bool in [true, false]:
		var one := _put_beast(game, 45.0)
		pad.cord.touch_index = 9 if is_heard else -1
		game.speed = 14.0
		for i in 300:
			game.speed = maxf(game.speed, 13.0) if one.toss == Vector3.ZERO else game.speed
			game.step(1.0 / 60.0)
			if game.s > one.s + 1.0 or one.toss != Vector3.ZERO:
				break
		if is_heard:
			_check(one.gone > 0.9 and one.toss == Vector3.ZERO, "the whistle clears the rails")
		else:
			_check(one.toss != Vector3.ZERO and game.speed < 8.0, "without it the train bumps into the animal")
	pad.cord.touch_index = -1

	var stops := game.stops
	_stop_at(game, 0.2)
	_check(game.stops == stops + 1 and game.perfect == 1 and game.streak == 1 and game.points > 0, "stopping on the mark is perfect")
	_ride_until(game, TinExpress.Phase.RUNNING)
	game.time_left = 10.0
	clock = game.time_left
	_stop_at(game, 6.0)
	_check(game.stops == stops + 2 and game.streak == 0 and game.time_left > clock, "stopping far off still counts, but breaks the streak")
	var wagons := game.train.wagons
	while game.stops % TinExpress.WAGON_STOPS != 0:
		_ride_until(game, TinExpress.Phase.RUNNING)
		_stop_at(game, 0.0)
	_ride_until(game, TinExpress.Phase.RUNNING)
	_check(game.train.wagons == wagons + 1 and game.crowd.aboard().size() == game.train.seats(), "every %d stops bring a wagon full of riders" % TinExpress.WAGON_STOPS)
	var missed := game.next_stop()
	game.streak = 3
	game.s = missed + TinExpress.LONG + 0.1
	game.speed = 10.0
	game.step(1.0 / 60.0)
	_check(game.next_stop() > missed + 100.0 and game.streak == 0 and game.phase == TinExpress.Phase.RUNNING, "past the platform it goes on to the next stop")
	_ride(game, 1.0)

	game.s = _before_stop(game, 2.0)
	game.speed = 2.0
	game.time_left = 0.01
	pad.brake.touch_index = 9
	pad.brake.value = 0.4
	stops = game.stops
	_ride_until(game, TinExpress.Phase.BOARDING)
	_check(game.stops == stops + 1 and game.time_left > 10.0, "rolling into the station with an empty clock still counts")
	pad.brake.touch_index = -1
	pad.brake.value = 0.0
	_ride_until(game, TinExpress.Phase.RUNNING)
	game.time_left = 0.01
	for i in 1800:
		game.step(1.0 / 60.0)
		if game.state == TinExpress.State.OVER:
			break
	_check(game.state == TinExpress.State.OVER and game.speed == 0.0, "out of time the train rolls to a stop")
	_check(SaveData.new(_save_path).best_of(&"tin_express") == game.score() and game.score() > 0, "the high score is saved")
	_console.press_start()
	_check(game.state == TinExpress.State.PLAYING and game.points == 0 and game.train.wagons == 1, "START begins again")
	game.set_physics_process(true)


func _test_journey() -> void:
	var game: TinExpress = _console.cartridge
	var bright := []
	for place in ExpressPlaces.ALL:
		for key: String in ["ground", "verge", "bed", "sky", "ridge"]:
			var color: Color = place[key]
			if color.get_luminance() > 0.72 or color.s > 0.6:
				bright.append("%s %s" % [place.name, key])
		# has to fit in a banner
		if not PixelFont.supports(place.name) or place.name.length() > 11:
			bright.append(place.name)
	_check(bright.is_empty(), "the country stays muted %s" % [bright])
	seed(5)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var pad: ThrottlePad = _console.pad
	var bot := ExpressBot.new()
	bot.reflex = 0.16
	bot.miss = 0.4
	bot.ears = 1.0
	bot.lapse = 0.0
	var railway := game.railway
	var seen := {}
	var stops := 0
	var sky := game._environment.background_color
	var sky_step := 0.0
	var slow := 0
	var nearest := INF
	var front := railway._front
	var blocked := []
	var bare := 0
	var time := 0.0
	while time < 1500.0 and seen.size() < ExpressPlaces.ALL.size():
		if game.state == TinExpress.State.OVER:
			game.start_run()
			front = INF
		bot.drive(game, 1.0 / 60.0)
		pad.throttle.notch = bot.notch
		pad.brake.value = bot.brake
		pad.cord.touch_index = 9 if bot.is_whistling else -1
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		time += 1.0 / 60.0
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
		stops = maxi(stops, game.stops)
		if game.phase == TinExpress.Phase.LAYING:
			front = INF
			sky = game._environment.background_color
			continue
		slow += int(Time.get_ticks_usec() - began > 12000)
		seen[railway.place_name()] = true
		var next_sky := game._environment.background_color
		sky_step = maxf(sky_step, Vector3(next_sky.r - sky.r, next_sky.g - sky.g, next_sky.b - sky.b).length())
		sky = next_sky
		if front != railway._front:
			if front != INF:
				nearest = minf(nearest, front - game.s)
				blocked.append_array(_on_the_rails(game))
			front = railway._front
		if game.phase == TinExpress.Phase.RUNNING and game.to_stop() < 60.0:
			bare += int(game.crowd.riders.filter(func(rider: Crowd.Rider) -> bool: return rider.mode == Crowd.Mode.WAITING).is_empty())
	pad.cord.touch_index = -1
	pad.brake.value = 0.0
	game.set_physics_process(true)
	_check(seen.size() == ExpressPlaces.ALL.size(), "the bot drives through all %d places (%d stops, %.0f s)" % [seen.size(), stops, time])
	_check(blocked.is_empty(), "nothing grows on rails or platforms %s" % [blocked.slice(0, 3)])
	_check(bare == 0, "somebody waits at every stop (%d)" % bare)
	_check(sky_step < 0.02, "one place fades into the next (%.4f per step)" % sky_step)
	_check(nearest > game._environment.fog_depth_end - 12.0, "new ground is laid behind the fog (%.0f units ahead)" % nearest)
	_check(slow <= 3, "laying the line does not take long (%d slow steps)" % slow)
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "node count stays flat")


func _before_stop(game: TinExpress, distance: float) -> float:
	return game.next_stop() - distance


func _ride(game: TinExpress, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		game.step(1.0 / 60.0)


func _ride_until(game: TinExpress, phase: TinExpress.Phase, limit := 900) -> void:
	for i in limit:
		if game.phase == phase:
			return
		game.step(1.0 / 60.0)


# at rest this far before the mark, with the brake on
func _stop_at(game: TinExpress, off: float) -> void:
	game.s = _before_stop(game, off)
	game.speed = 0.0
	_console.pad.throttle.notch = 0
	_ride_until(game, TinExpress.Phase.BOARDING, 60)


func _put_beast(game: TinExpress, ahead: float) -> TinExpress.Standing:
	game.s = _before_stop(game, 120.0)
	for one in game.beasts:
		one.is_out = false
	var one := game.beasts[0]
	one.s = game.s + ahead
	one.is_out = true
	one.nerve = 0.8
	one.gone = 0.0
	one.toss = Vector3.ZERO
	one.node.mesh = TrainFactory.beast(one.kind)
	return one


# plants of the chunk laid last that stand in the way
func _on_the_rails(game: TinExpress) -> Array:
	var railway := game.railway
	var found := []
	var chunk: Railway.Chunk = railway._chunks[posmod(railway._next - 1, Railway.CHUNK_COUNT)]
	# the first one is a board next to the rails
	for prop: MeshInstance3D in chunk.props.slice(1):
		if prop.visible and prop.mesh != null:
			for i in 7:
				var at := railway._front - Railway.CHUNK_LENGTH * i / 3.0
				var away := game.line.basis(at).inverse() * (prop.global_position - game.line.at(at))
				var room := 4.6 if away.x > 0.0 and railway.stops.any(func(stop: float) -> bool: return at < stop + 4.0 and at > stop - 14.0) else 2.4
				if absf(away.x) < room and absf(away.z) < 1.0:
					found.append("%s at %.1f" % [prop.mesh.resource_name, away.x])
	return found


func _test_signal() -> void:
	var game: TinSignal = _console.cartridge
	var pad: SwitchPad = _console.pad
	await _physics(420)
	_check(game.state == TinSignal.State.MENU and game.traffic.cuts.size() > 0, "wagons roll behind the title")
	_check_menus_fit(game.get_node("%SignalHud"))
	for sidings: int in YardPlan.TIERS:
		var pool: Array = YardPlan.TIERS[sidings]
		for tree in pool.size():
			var plan := YardPlan.new(tree, sidings)
			var order := range(plan.switch_count).all(func(i: int) -> bool: return i == 0 or plan.switch_at(i).x > plan.switch_at(i - 1).x)
			var ends := range(plan.siding_count).filter(func(i: int) -> bool: return not plan.routes[i].is_empty())
			_check(order and ends.size() == plan.siding_count, "yard %dt-%d: switches count from left to right and reach every siding" % [sidings, tree])
			var tight := plan.posts.filter(func(post: Vector2) -> bool: return plan.room(post.x, post.y - 0.7, post.y + 0.4) < 0.95 or absf(post.x) > TinSignal.HALF_WIDTH - 0.5)
			_check(tight.is_empty(), "yard %dt-%d: no number stands in the way %s" % [sidings, tree, tight])

	game.set_physics_process(false)
	game._move_on()
	var ahead := game._number
	game._run(0.5, pad.sides())
	game.start_run()
	_check(game.phase == TinSignal.Phase.TRAVEL and game.traffic.cuts.is_empty(), "START while the demo travels")
	_until(game, func() -> bool: return game.phase == TinSignal.Phase.SORTING)
	_check(game._number == ahead and game.trains == 0 and game.yards == 0 and game.lamps == TinSignal.LAMPS, "begins in the yard it was on its way to")
	_check(game.traffic.plan.siding_count == 2 and pad.active_count == 1 and pad.switches[0].visible and not pad.switches[1].visible,
			"starts easy with 2 branches and 1 switch")
	await _frames(2)

	# verify gradual progressive growth: 2 yards per tier (2,2 -> 3,3 -> 4,4 -> 5 branches)
	var progression: Array[int] = [game.traffic.plan.siding_count]
	var switch_counts: Array[int] = [pad.active_count]
	for step_idx in TinSignal.YARDS_PER_TIER * (YardPlan.SIDINGS - YardPlan.MIN_SIDINGS):
		_clear_yard(game)
		game.trains_here = game.trains_needed()
		_shunt(game, 0.1)
		_until(game, func() -> bool: return game.phase == TinSignal.Phase.SORTING)
		progression.append(game.traffic.plan.siding_count)
		switch_counts.append(pad.active_count)
	_check(progression == [2, 2, 3, 3, 4, 4, 5] and switch_counts == [1, 1, 2, 2, 3, 3, 4],
			"yards grow slowly from 2 to 5 branches with 2 yards per tier (%s, switches %s)" % [progression, switch_counts])
	_check(Traffic.speed_at(0) < 2.2 and Traffic.gap_at(0) > 4.2 and Traffic.gap_at(22) > 2.3 and Traffic.window_at(22) > 0.75,
			"traffic pace ramps gradually through early tiers (v0=%.2f g0=%.2f g22=%.2f w22=%.2f)" % [
				Traffic.speed_at(0), Traffic.gap_at(0), Traffic.gap_at(22), Traffic.window_at(22)])
	await _frames(2)

	# now on a full 5-branch (4-switch) yard: test all 4 switches, routing, scoring, crashes, and restart
	var before := pad.sides()
	for i in 4:
		_touch(1, _quarter(pad, i), true)
		_touch(1, Vector2.ZERO, false)
		var after := pad.sides()
		_check(range(4).all(func(k: int) -> bool: return (after[k] != before[k]) == (k == i)), "a tap in quarter %d throws switch %d only" % [i + 1, i + 1])
		before = after
	_touch(1, _quarter(pad, 0), true)
	_touch(2, _quarter(pad, 3), true)
	_check(pad.sides()[0] != before[0] and pad.sides()[3] != before[3], "two thumbs throw two switches at once")
	_touch(1, Vector2.ZERO, false)
	_touch(2, Vector2.ZERO, false)
	before = pad.sides()
	_touch(1, _main.get_node("%StartPill").get_global_rect().get_center(), true)
	_touch(1, Vector2.ZERO, false)
	_check(pad.sides() == before and _console._settings.visible, "SETTINGS pill opens settings without throwing a switch")
	_console.close_settings()
	await _frames(2)
	for keys: Array in [[KEY_1, 0], [KEY_J, 2]]:
		_press_key(keys[0], true)
		await _frames(3)
		_press_key(keys[0], false)
		await _frames(2)
		_check(pad.sides()[keys[1]] != before[keys[1]], "key %s throws switch %d once" % [OS.get_keycode_string(keys[0]), keys[1] + 1])

	_clear_yard(game)
	_shunt(game, 0.1)
	_check(game.traffic.points == pad.sides(), "the switches lie the way the levers do")
	var yard: Yard = game._yards[game._number % 2]
	_check(range(8).all(func(i: int) -> bool: return yard._leads[i].visible == (pad.sides()[i / 2] == i % 2)), "and an arrow shows it")

	var kind := game.traffic.sidings[3].kind
	var cut := _roll_in(game, kind)
	_check(game.switch_to_flip() == -1 or game.traffic.points[game.switch_to_flip()] != _side_for(game, 3, game.switch_to_flip()), "the instructions name a switch that lies wrong")
	_set_route(pad, game, 3)
	_shunt(game, 0.1)
	_check(game.switch_to_flip() == -1, "and are quiet once the way is right")
	# on the first switch
	while cut.run < 0.2:
		game.step(1.0 / 60.0)
	var root_switch := game.traffic.plan.root
	pad.switches[root_switch].flip()
	_shunt(game, 0.05)
	var held := game.traffic.points[root_switch] != pad.sides()[root_switch]
	while cut.run < 1.2:
		game.step(1.0 / 60.0)
	_check(held and game.traffic.points[root_switch] == pad.sides()[root_switch], "a switch waits until the wagon is off it")
	_set_route(pad, game, 3)
	_until(game, func() -> bool: return cut.mode == Traffic.Mode.PARKED)
	_check(cut.siding == 3 and game.home == 1 and game.points == TinSignal.WAGON_POINTS, "a wagon stops behind the engine that waits for it")
	for i in 2:
		cut = _roll_in(game, kind)
		_until(game, func() -> bool: return cut.mode >= Traffic.Mode.PARKED)
	_until(game, func() -> bool: return game.trains == 1)
	var others := game.traffic.sidings.map(func(one: Traffic.Siding) -> Goods.Kind: return one.kind)
	_check(game.trains == 1 and game.streak == 1 and game.traffic.sidings[3].is_leaving, "three of a kind leave as a train")
	_check(game.traffic.sidings[3].kind != kind and others.all(func(one: Goods.Kind) -> bool: return others.count(one) == 1), "and its sign asks for something no other siding wants")
	_shunt(game, 0.6)
	_check(yard._boards[3].mesh == YardFactory.board(game.traffic.sidings[3].kind) and yard._bays[3].mesh == YardFactory.bay(game.traffic.sidings[3].kind), "sign and kerbs show it")
	_until(game, func() -> bool: return game.traffic.sidings[3].away == 0.0 and not game.traffic.sidings[3].is_leaving)

	cut = _roll_in(game, game.traffic.sidings[0].kind)
	_set_route(pad, game, 4)
	_until(game, func() -> bool: return game.lamps < TinSignal.LAMPS)
	_check(game.lamps == TinSignal.LAMPS - 1 and game.streak == 0 and not cut in game.traffic.cuts, "the wrong siding costs a lamp")
	cut = _roll_in(game, game.traffic.sidings[1].kind)
	cut.speed = 0.5
	cut.run = -3.0
	var other := _roll_in(game, game.traffic.sidings[1].kind)
	other.run = -6.0
	other.speed = 6.0
	_until(game, func() -> bool: return game.lamps < TinSignal.LAMPS - 1)
	_check(game.lamps == TinSignal.LAMPS - 2 and game.traffic.cuts.is_empty(), "a collision costs one, not two")

	_roll_in(game, game.traffic.sidings[1].kind)
	_shunt(game, 0.5)
	game.set_paused(true)
	var state := [game.traffic.cuts[0].run, game.elapsed, pad.sides()]
	game.set_physics_process(true)
	await _physics(20)
	game.set_physics_process(false)
	_check(state == [game.traffic.cuts[0].run, game.elapsed, pad.sides()], "pause holds everything, the levers stay where they are")
	_console.press_start()
	_check(not game.paused, "START resumes")

	_clear_yard(game)
	game._is_clean = true
	game.trains_here = game.trains_needed()
	var number := game._number
	_shunt(game, 0.1)
	_check(game.phase == TinSignal.Phase.TRAVEL and game._number == number + 1 and game.lamps == TinSignal.LAMPS - 1, "clearing a yard without a mistake brings a lamp back")
	_until(game, func() -> bool: return game.phase == TinSignal.Phase.SORTING)
	_check(game.traffic.plan.siding_count == 5 and game.traffic.plan.index == (number + 1) % YardPlan.TREES.size() and absf(game._camera.position.z - game._eye.z + game._number * YardPlan.DISTANCE) < 0.01, "stays at max 5 branches and moves up to the next tree")
	for i in game.lamps:
		_clear_yard(game)
		_roll_in(game, game.traffic.sidings[0].kind)
		_set_route(pad, game, 4)
		var lit := game.lamps
		_until(game, func() -> bool: return game.lamps < lit)
	_check(game.phase == TinSignal.Phase.LOST and game.state == TinSignal.State.PLAYING, "after the third mistake the crash can still be seen")
	_until(game, func() -> bool: return game.state == TinSignal.State.OVER)
	_check(game.state == TinSignal.State.OVER and SaveData.new(_save_path).best_of(&"tin_signal") == game.score() and game.score() > 0, "then it is over and the high score is saved")
	_console.press_start()
	_check(game.state == TinSignal.State.PLAYING and game.points == 0 and game.lamps == TinSignal.LAMPS and game.traffic.plan.siding_count == 2 and pad.active_count == 1,
			"START after game over resets back to 2 branches and 1 switch")
	game.set_physics_process(true)


func _test_shunting() -> void:
	var game: TinSignal = _console.cartridge
	var bright := []
	for place in YardPlaces.ALL:
		for key: String in ["ground", "verge", "bed"]:
			var color: Color = place[key]
			if color.get_luminance() > 0.72 or color.s > 0.6:
				bright.append("%s %s" % [place.name, key])
		if not PixelFont.supports(place.name) or place.name.length() > 11:
			bright.append(place.name)
	_check(bright.is_empty(), "the yards stay muted %s" % [bright])
	seed(7)
	# nobody could throw a switch that a wagon has not left yet
	var unfair := 0
	for sidings: int in YardPlan.TIERS:
		var pool: Array = YardPlan.TIERS[sidings]
		for tree in pool.size():
			var traffic := Traffic.new()
			traffic.setup(YardPlan.new(tree, sidings))
			traffic.sent = 60
			var quick := _quick_bot()
			for i in 1800:
				quick.think(traffic, 1.0 / 60.0)
				traffic.step(1.0 / 60.0, quick.wanted)
				unfair += traffic.strays.size() + traffic.crashed.size()
	_check(unfair == 0, "however fast it gets, every wagon can be brought home across all branch tiers (%d lost)" % unfair)

	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var pad: SwitchPad = _console.pad
	var bot := _quick_bot()
	var ground := game.ground
	var seen := {}
	var slow := 0
	var time := 0.0
	var light := game._sun.light_color
	var light_step := 0.0
	var front := ground._front
	var nearest := INF
	var blocked := []
	while time < 900.0 and seen.size() < YardPlaces.ALL.size():
		bot.think(game.traffic, 1.0 / 60.0)
		for i in 4:
			pad.switches[i].side = bot.wanted[i]
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
		seen[ground.place_name()] = true
		var next_light := game._sun.light_color
		light_step = maxf(light_step, Vector3(next_light.r - light.r, next_light.g - light.g, next_light.b - light.b).length())
		light = next_light
		if front != ground._front:
			front = ground._front
			var top := game._top + game._camera.position.z - game._eye.z
			nearest = minf(nearest, top - front - YardGround.CHUNK_LENGTH)
			blocked.append_array(_between_the_rails(ground))
	game.set_physics_process(true)
	_check(seen.size() == YardPlaces.ALL.size(), "the bot works in all %d places (%d trains, %.0f s)" % [seen.size(), game.trains, time])
	_check(game.lamps == TinSignal.LAMPS, "without a mistake")
	_check(blocked.is_empty(), "nothing grows on the rails %s" % [blocked.slice(0, 3)])
	_check(light_step < 0.02, "one place fades into the next (%.4f per step)" % light_step)
	_check(nearest > 0.0 and nearest < INF, "new ground is laid above the picture (%.1f units away)" % nearest)
	_check(slow <= 3, "laying it does not take long (%d slow steps)" % slow)
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "node count stays flat")


func _quick_bot() -> SignalBot:
	var bot := SignalBot.new()
	bot.reflex = 0.05
	bot.pause = 0.02
	bot.sight = 6.0
	bot.slip = 0.0
	bot.lapse = 0.0
	return bot


# middle of the part of the deck that belongs to a switch
func _quarter(pad: SwitchPad, i: int) -> Vector2:
	return pad.global_position + Vector2(pad.size.x * (i + 0.5) / 4.0, pad.size.y * 0.75)


func _shunt(game: TinSignal, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		game.step(1.0 / 60.0)


func _until(game: TinSignal, is_done: Callable, limit := 1800) -> void:
	for i in limit:
		if is_done.call():
			return
		game.step(1.0 / 60.0)


# nothing on its way and nothing to come
func _clear_yard(game: TinSignal) -> void:
	for cut in game.traffic.cuts.filter(func(one: Traffic.Cut) -> bool: return one.mode < Traffic.Mode.PARKED):
		game.traffic.cuts.erase(cut)
	game.traffic.is_open = false
	game.traffic.coming = null


func _roll_in(game: TinSignal, kind: Goods.Kind) -> Traffic.Cut:
	game.traffic.is_open = true
	var cut := game.traffic._make_cut()
	game.traffic.is_open = false
	cut.kind = kind
	cut.count = 1
	cut.is_wound = false
	cut.run = -5.0
	cut.speed = Traffic.SPEED.x
	game.traffic.cuts.append(cut)
	return cut


func _set_route(pad: SwitchPad, game: TinSignal, siding: int) -> void:
	for turn: Array in game.traffic.plan.routes[siding]:
		pad.switches[turn[0]].side = turn[1]


func _side_for(game: TinSignal, siding: int, switch: int) -> int:
	for turn: Array in game.traffic.plan.routes[siding]:
		if turn[0] == switch:
			return turn[1]
	return -1


# props of the chunk laid last that stand on a line or hide it
func _between_the_rails(ground: YardGround) -> Array:
	var found := []
	var chunk: YardGround.Chunk = ground._chunks[posmod(ground._next - 1, YardGround.CHUNK_COUNT)]
	for prop: MeshInstance3D in chunk.props:
		if prop.visible:
			var at := chunk.position + prop.position
			if ground.room(at.x, at.z - 0.4, at.z + 0.4) < 1.0:
				found.append(at)
	return found


func _crate(stamp: int, width: float, x: float) -> CargoDeck.Crate:
	var crate := CargoDeck.Crate.new()
	crate.stamp = stamp
	crate.width = width
	crate.x = x
	crate.y = 9.0
	crate.is_new = false
	return crate


# drops crates one after the other: stamp, width, where
func _load_deck(crates: Array) -> CargoDeck:
	var deck := CargoDeck.new()
	for entry: Array in crates:
		_drop_on(deck, entry[0], entry[1], entry[2])
	return deck


func _drop_on(deck: CargoDeck, stamp: int, width: float, x: float) -> void:
	deck.add(_crate(stamp, width, x))
	_settle(deck)


func _settle(deck: CargoDeck) -> void:
	for i in 400:
		deck.step(1.0 / 60.0, 0.0)
		if deck.is_settled():
			return


func _tap(button: Control) -> void:
	_touch(2, button.get_global_rect().get_center(), true)
	_touch(2, Vector2.ZERO, false)


# skips the countdown
func _green(race: TinRally) -> void:
	race._count_left = 0.001
	race.step(0.01)


func _test_layout() -> void:
	_check(_game.state == TinPlatoon.State.MAIN_MENU, "Tin Platoon starts on its title screen")
	var bezel: Rect2 = _main.get_node("%ScreenBezel").get_global_rect()
	var deck: Rect2 = _main.get_node("%ControlDeck").get_global_rect()
	var share := bezel.size.y / (bezel.size.y + deck.size.y)
	_check(share >= 0.72 and share <= 0.78, "screen takes about 75%% of the height (%.2f)" % share)
	_check(not bezel.intersects(deck), "screen and deck do not overlap")
	var view := _game.view.size
	_check(absf(view.x - TinPlatoon.VIEW_SIZE) < 0.1 and view.y > view.x, "portrait view is 12 units wide (%s)" % view)
	_check_menus_fit(_game.get_node("%PlatoonHud"))
	# numbers a skilled player reaches after two hours
	_start()
	_game.wave = 263
	_game.kill_score = 9000000
	_game.distance = 27000.0
	_game.player.max_hp = 184
	await _frames(2)
	var strip: Control = _console.cartridge.get_node("%Hud").get_child(0).get_child(0)
	_check(strip.get_combined_minimum_size().x <= PsxScreen.HUD_SIZE.x - 3.0,
			"status strip still fits after two hours (%d px)" % strip.get_combined_minimum_size().x)
	_game._clear_wave()
	await _frames(2)
	var draft: Control = _game.get_node("%PlatoonHud")._panels[&"draft"]
	_check(draft.get_combined_minimum_size().x <= PsxScreen.HUD_SIZE.x, "so does the upgrade screen (%d px)" % draft.get_combined_minimum_size().x)
	_game._set_state(TinPlatoon.State.MAIN_MENU)
	# small editor windows, phones, tablets, landscape
	for device: Vector2 in [Vector2(180, 230), Vector2(372, 477), Vector2(552, 706), Vector2(684, 876),
			Vector2(1031, 1383), Vector2(1374, 1844), Vector2(1559, 1556), Vector2(980, 432)]:
		var pixel := PsxScreen.pixel_size(device)
		var picture := (device / pixel).ceil()
		_check(picture.x >= PsxScreen.HUD_SIZE.x and picture.y >= PsxScreen.HUD_SIZE.y,
				"menus fit a %s px screen (%s at %.2fx)" % [device, picture, pixel])

	# wide tablet ergonomics: controls hug the left and right edges instead of drifting inward
	var wide_deck := Vector2(1048.0, 314.0)
	var bpad := ButtonPad.new()
	root.add_child(bpad)
	bpad.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bpad.size = wide_deck
	bpad._arrange()
	_check(is_equal_approx(bpad.cross.get_rect().get_center().x, ControlPad.PHONE_WIDTH * 0.25)
			and is_equal_approx(wide_deck.x - bpad.start.get_rect().get_center().x, ControlPad.PHONE_WIDTH * 0.25),
			"wide tablet keeps D-pad and START anchored to the outer edges")
	bpad.free()
	var kpad := KitchenPad.new()
	root.add_child(kpad)
	kpad.set_anchors_preset(Control.PRESET_TOP_LEFT)
	kpad.size = wide_deck
	kpad._arrange()
	_check(wide_deck.x - kpad.bell.get_rect().end.x <= 25.0, "KitchenPad bell hugs the right edge on wide tablets")
	kpad.free()
	var spad := SlingPad.new()
	root.add_child(spad)
	spad.set_anchors_preset(Control.PRESET_TOP_LEFT)
	spad.size = Vector2(ControlPad.PHONE_WIDTH, 314.0)
	spad._arrange()
	var phone_right_corner := spad.takes_right_corner
	spad.size = wide_deck
	spad._arrange()
	_check(not phone_right_corner and spad.takes_right_corner and wide_deck.x - spad.sling.get_rect().end.x <= 25.0 and spad._caption.position.x < 0.0,
			"SlingPad hugs the right edge on wide tablets while keeping phone layout unchanged")
	spad.free()
	var cpad := CameraPad.new()
	root.add_child(cpad)
	cpad.set_anchors_preset(Control.PRESET_TOP_LEFT)
	cpad.size = wide_deck
	cpad._arrange()
	_check(cpad.shutter.position.x - (cpad._wheel.position.x + CameraPad.WHEEL.x) < 60.0,
			"CameraPad keeps zoom wheel grouped beside shutter on wide tablets")
	cpad.free()
	var jpad := JackPad.new()
	root.add_child(jpad)
	jpad.set_anchors_preset(Control.PRESET_TOP_LEFT)
	jpad.size = wide_deck
	jpad._arrange()
	_check(jpad.middle(0).x < 160.0 and wide_deck.x - jpad.middle(3).x < 160.0 and jpad.middle(2).x - jpad.middle(1).x > 300.0,
			"JackPad splits into left and right thumb clusters on wide tablets")
	jpad.free()
	var tpad := TirePad.new()
	root.add_child(tpad)
	tpad.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tpad.size = Vector2(ControlPad.PHONE_WIDTH, 314.0)
	tpad._arrange()
	var phone_patch_center := tpad.patch.get_rect().get_center().x
	tpad.size = wide_deck
	tpad._arrange()
	var wide_wrench_x := tpad.wrench.get_rect().get_center().x
	var wide_patch_x := tpad.patch.get_rect().get_center().x
	var wide_pump_x := tpad.pump.get_rect().get_center().x
	_check(is_equal_approx(phone_patch_center, ControlPad.PHONE_WIDTH * 0.5)
			and wide_wrench_x < 160.0
			and wide_patch_x > wide_deck.x * 0.65
			and wide_pump_x - wide_patch_x < 220.0
			and not tpad.patch.get_rect().intersects(tpad.pump.get_rect()),
			"TirePad keeps PATCH centered on phones and tucks it beside PUMP in the right thumb cluster on wide tablets")
	tpad.free()


func _test_multitouch() -> void:
	_start()
	await _frames(2)
	var left: TouchStick = _console.pad.left
	var right: TouchStick = _console.pad.right
	var left_center := left.get_global_rect().get_center()
	var right_center := right.get_global_rect().get_center()
	_touch(3, left_center, true)
	_touch(7, right_center, true)
	_drag(3, left_center + Vector2(300, 0))
	_drag(7, right_center + Vector2(0, -80))
	_check(left.touch_index == 3 and right.touch_index == 7, "each stick owns one finger")
	_check(_game.sticks.move_vector().is_equal_approx(Vector2.RIGHT), "left stick clamps to unit length")
	_drag(3, left_center + Vector2(300 - TouchStick.RADIUS * 2.0, 0))
	_check(_game.sticks.move_vector().is_equal_approx(Vector2.LEFT), "reversing takes one stroke, not the whole overshoot")
	_drag(3, left_center + Vector2(300, 0))
	_check(_game.sticks.is_firing(), "right stick past the deadzone fires")
	var x := _game.player.position.x
	await _physics(12)
	_check(_game.player.position.x > x + 0.5, "player moves right")
	_check(_game._player_bullets.active.size() > 0, "player shoots")
	_touch(3, left_center, false)
	_check(left.value == Vector2.ZERO and _game.sticks.is_firing(), "releasing one thumb keeps the other")
	_drag(7, right_center + Vector2(0, -10))
	_check(not _game.sticks.is_firing(), "inside the deadzone holds fire")
	_touch(7, right_center, false)
	_touch(4, left.global_position + Vector2(70, 4), true)
	_check(left.touch_index == 4 and left.value == Vector2.ZERO, "landing at the top of the deck stays neutral")
	_touch(4, Vector2.ZERO, false)
	var start: PillButton = _main.get_node("%StartPill")
	_check(_main.get_node_or_null("%SelectPill") == null, "there is no SELECT button on the shell")
	var brand: Label = _main.get_node("%Brand")
	var brand_half := brand.get_theme_font("font").get_string_size(brand.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			brand.get_theme_font_size("font_size")).x * 0.5
	for i in ConsoleSkins.ALL.size():
		(_main as ConsoleLayout).apply_skin(i)
		var middle := brand.get_global_rect().get_center().x
		_check(middle + brand_half < start.get_global_rect().position.x - 8.0,
				"the name clears START on %s" % ConsoleSkins.ALL[i].name)
	(_main as ConsoleLayout).apply_skin(_console.save.skin)
	var button := start.get_global_rect()
	var socket: Rect2 = right._socket.get_global_rect()
	_check(absf(button.get_center().x - socket.get_center().x) < 40.0
			and button.grow(start.touch_margin).end.y <= socket.position.y,
			"StartPill sits above its stick without reaching into it")
	_touch(5, start.get_global_rect().get_center() + Vector2(0, 24), true)
	_check(_console._settings.visible and _console.is_held(), "SETTINGS pill opens global settings and holds gameplay, near misses included")
	_check(left.touch_index < 0 and right.touch_index < 0, "SETTINGS pill does not grab a stick")
	_touch(5, Vector2.ZERO, false)
	_touch(5, start.get_global_rect().get_center(), true)
	_check(not _console._settings.visible and not _console.is_held(), "tapping SETTINGS again closes it and resumes")
	_touch(5, Vector2.ZERO, false)
	(_main as ConsoleLayout).next_skin()
	_check(SaveData.new(_save_path).skin == 1, "cycling the shell changes it and saves it")


func _test_desktop() -> void:
	var start_button: TapButton = _console.cartridge.get_node("%Hud").find_children("*", "Button", true, false).filter(
			func(button: Button) -> bool: return button.text == "START")[0]
	_click(_on_picture(start_button), true)
	_click(_on_picture(start_button), false)
	_check(_game.state == TinPlatoon.State.PLAYING, "clicking START in the picture starts a run")
	_game._set_state(TinPlatoon.State.MAIN_MENU)
	# even with a menu button hanging out of the picture underneath the pill
	var pill: PillButton = _main.get_node("%StartPill")
	var stray := TapButton.new()
	_console.cartridge.get_node("%Hud").add_child(stray)
	stray.size = Vector2(4000, 4000)
	_click(pill.get_global_rect().get_center(), true)
	_click(pill.get_global_rect().get_center(), false)
	stray.free()
	_check(_console._settings.visible and _console.is_held(), "clicking the SETTINGS pill opens global settings even over stray menu controls")
	_click(pill.get_global_rect().get_center(), true)
	_click(pill.get_global_rect().get_center(), false)
	_check(not _console._settings.visible and not _console.is_held(), "clicking the SETTINGS pill again closes it")
	_start()
	_game.spawner._timer = 999.0
	var container: SubViewportContainer = _main.get_node("%SubViewportContainer")
	var camera: Camera3D = _game.get_node("%Camera3D")
	var view: SubViewport = _main.get_node("%SubViewport")
	var target := _game.player.position + Vector3(3, TinPlatoon.COMBAT_HEIGHT, -3)
	var at := camera.unproject_position(target) / Vector2(view.size) * container.get_global_rect().size + container.global_position
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion, true)
	var aim := _game.sticks.aim_vector(_game.player.position)
	_check(aim.distance_to(Vector2(1, -1).normalized()) < 0.05, "mouse aims at the point under the cursor %s" % aim)
	_press_key(KEY_W, true)
	_check(_game.sticks.move_vector() == Vector2.UP, "W moves forward")
	_press_key(KEY_W, false)
	_click(at, true)
	_check(_game.sticks.is_firing(), "left click fires")
	_click(at, false)
	_check(not _game.sticks.is_firing(), "releasing the button holds fire")
	_press_key(KEY_P, true)
	_check(_game.paused, "P pauses")
	_press_key(KEY_P, false)
	_press_key(KEY_P, true)
	_press_key(KEY_P, false)
	_check(not _game.paused, "and resumes")


func _test_combat() -> void:
	_start()
	_game.spawner._timer = 999.0
	var player := _game.player
	_check(player.hp == PlayerController.BASE_HP and player.damage == 1, "baseline stats")

	var at := player.position + Vector3(0, 0, -4)
	var enemy := _game.spawn_enemy(MeshFactory.Kind.GRUNT, at, 1)
	_game.fire_player_bullet(player.position + Vector3(0, 0.9, -0.8), Vector3.FORWARD, 24.0, 1)
	await _physics(30)
	_check(not enemy.alive and _game.kills == 1, "one bullet kills a grunt")

	_game.fire_enemy_bullet(player.position + Vector3(0, 0.9, -2), Vector3.BACK, 8.5)
	await _physics(30)
	_check(player.hp == PlayerController.BASE_HP - 1, "enemy bullet costs 1 hp (hp %d)" % player.hp)

	_game.fire_enemy_bullet(player.position + Vector3(0.6, 0.9, -2), Vector3.BACK, 8.5)
	await _physics(30)
	_check(player.hp == PlayerController.BASE_HP - 1, "near miss does not hurt")

	_game.spawn_enemy(MeshFactory.Kind.RUSHER, player.position + Vector3(0, 0, -1.5), 1)
	await _physics(60)
	_check(player.hp == PlayerController.BASE_HP - 2, "ramming costs 1 hp (hp %d)" % player.hp)

	var shooter := _game.spawn_enemy(MeshFactory.Kind.GRUNT, player.position + Vector3(2, 0, -7), 1)
	shooter._timer = 0.0
	var telegraph_frames := 0
	for i in 60:
		await physics_frame
		if shooter._telegraph.visible:
			telegraph_frames += 1
		elif telegraph_frames > 0:
			break
	_check(telegraph_frames >= 12 and telegraph_frames <= 20, "shot is telegraphed (%d frames)" % telegraph_frames)

	# commander health bar only shows while an actual commander is on screen, never when its pooled node is reused
	var hud: PlatoonHud = _game.get_node("%PlatoonHud")
	var boss := _game.spawn_enemy(MeshFactory.Kind.COMMANDER, Vector3(0, 0, _game.view.position.y - 1.0), 4)
	await _frames(2)
	_check(not hud._boss_box.visible, "commander bar stays hidden before the commander enters view")
	boss.position.z = _game.view.position.y + 2.0
	await _frames(2)
	_check(hud._boss_box.visible, "commander bar shows once the commander is on screen")
	boss.take_hit(10)
	await _physics(3)
	await _frames(2)
	_check(_game.commander == null and not hud._boss_box.visible, "killing the commander clears the commander bar")
	var reused := _game.spawn_enemy(MeshFactory.Kind.GRUNT, Vector3(0, 0, _game.view.position.y + 2.0), 2)
	await _frames(2)
	_check(reused == boss and _game.commander == null and not hud._boss_box.visible,
			"reusing the commander pool slot for a grunt does not show the commander bar")
	reused.take_hit(10)
	await _physics(3)
	var leaving := _game.spawn_enemy(MeshFactory.Kind.COMMANDER, Vector3(0, 0, _game.view.end.y + 2.0), 4)
	await _physics(3)
	var after_leave := _game.spawn_enemy(MeshFactory.Kind.GRUNT, Vector3(0, 0, _game.view.position.y + 2.0), 2)
	await _frames(2)
	_check(after_leave == leaving and _game.commander == null and not hud._boss_box.visible,
			"a commander that walks off screen clears its bar even after its slot is reused")
	after_leave.take_hit(10)
	await _physics(3)

	player.hp = 1
	_game.fire_enemy_bullet(player.position + Vector3(0, 0.9, -1), Vector3.BACK, 8.5)
	await _physics(20)
	_check(_game.state == TinPlatoon.State.GAME_OVER, "0 hp ends the run")
	_check(SaveData.new(_save_path).best_of(&"tin_platoon") == _game.score(), "high score is saved")
	_start()
	_check(_game.state == TinPlatoon.State.PLAYING and player.hp == PlayerController.BASE_HP, "restart resets the run")
	_check(_game._enemies.active.is_empty() and _game.kills == 0, "restart clears the field")


func _test_draft() -> void:
	_start()
	_game.player.hp = 5
	_game._wave_time = TinPlatoon.WAVE_DURATION
	await _physics(3)
	_check(_game.state == TinPlatoon.State.UPGRADE_SELECT, "wave clear opens the draft")
	_check(_game.upgrade_options.size() == 3, "draft offers 3 cards")
	var hud: PlatoonHud = _game.get_node("%PlatoonHud")
	hud._draft_opened_at = -1000
	await _frames(2)
	_touch(0, _console.pad.left.get_global_rect().get_center(), true)
	_touch(1, _on_picture(hud._cards[1]), true)
	_check(_game.state == TinPlatoon.State.PLAYING and _game.wave == 2, "second finger can pick a card")
	_touch(1, Vector2.ZERO, false)
	_touch(0, Vector2.ZERO, false)

	var player := _game.player
	player.reset()
	player.hp = 5
	for id: StringName in UpgradeSystem.TITLES:
		var before := UpgradeSystem.describe(id, player)
		UpgradeSystem.apply(id, player)
		_check(UpgradeSystem.describe(id, player) != before, "upgrade %s changes a stat" % id)

	_start()
	_game.wave = 20
	var calm := _game.threat()
	_game._clear_wave()
	_check(_game.streak == 1 and _game.streak_bonus == 400 and _game.kill_score == 400, "a wave without hits pays a bonus")
	_check(_game.threat() > calm, "and makes the next one harder")
	_game.choose_upgrade(0)
	_game.player.take_hit(1)
	_check(_game.streak == 0 and _game.threat() == _game.wave, "a hit ends the streak at once")
	_game._clear_wave()
	_check(_game.streak_bonus == 0, "a wave with a hit pays nothing extra")

	_start()
	var first := range(1, 40).filter(func(wave: int) -> bool: return UpgradeSystem._is_available(&"barrel", player, wave))
	player.barrels = 2
	var second := range(1, 40).filter(func(wave: int) -> bool: return UpgradeSystem._is_available(&"barrel", player, wave))
	_check(first[0] == 6 and second[0] == 12, "extra barrels unlock one at a time (waves %d, %d)" % [first[0], second[0]])
	var pressure := []
	for wave: int in [1, 20, 40, 60]:
		_game.wave = wave
		pressure.append((1 + _game.spawner.burst_extra()) / _game.spawner.reload_scale())
	_check(pressure[0] < pressure[1] and pressure[1] < pressure[2] and pressure[2] < pressure[3],
			"enemy fire keeps growing past wave 40 %s" % [pressure.map(func(x: float) -> float: return snappedf(x, 0.1))])


func _test_pause() -> void:
	_start()
	await _physics(5)
	_console.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var elapsed := _game.elapsed
	await _physics(5)
	_check(_game.paused and _game.elapsed == elapsed, "backgrounding pauses the run")
	_check(AudioServer.is_bus_mute(0), "backgrounding mutes audio")
	_console.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_check(not AudioServer.is_bus_mute(0), "resume restores audio")
	_game.set_paused(false)
	_console.toggle_mute()
	_check(AudioServer.is_bus_mute(0) and SaveData.new(_save_path).muted, "mute is applied and saved")
	_game.audio.set_suspended(false)
	_check(AudioServer.is_bus_mute(0), "resume keeps the player's mute")
	_console.toggle_mute()
	var rates := [60.0, 90.0, 120.0, 144.0, -1.0].map(Console.tick_rate)
	_check(rates == [60, 90, 60, 72, 60], "physics rate matches the display %s" % [rates])


# the march goes through every place, and each change has to be gradual
func _test_places() -> void:
	var world := _game.scroller
	var hud: PlatoonHud = _game.get_node("%PlatoonHud")
	var bright := []
	var wide := []
	for place: Biomes.Place in Biomes.ALL:
		var title: String = Biomes.ALL[place].name
		hud._banner.text = title
		if not PixelFont.supports(title) or hud._banner.get_minimum_size().x > PsxScreen.HUD_SIZE.x:
			wide.append(title)
		for i in 400:
			var color := Biomes.ground(place, i % 25 - 12.0, (i / 25) / 7.5 - 1.0)
			if color.get_luminance() > 0.65 or color.s > 0.6:
				bright.append(title)
				break
	_check(wide.is_empty(), "place names fit the banner %s" % [wide])
	_check(bright.is_empty(), "ground stays muted so bullets stand out %s" % [bright])

	_start()
	# an earlier section may have left it between two places
	while world._travelled < world._legs.back().start + WorldScroller.BORDER + 30.0:
		world.step(0.25)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var arrivals := [0]
	var count := func() -> void: arrivals[0] += 1
	world.arrived.connect(count)
	var sudden := []
	var blocked := 0
	var drowned := 0
	var light_step := 0.0
	var limit_step := 0.0
	var seen := {}
	for i in Biomes.ALL.size():
		seen[world.place_name()] = true
		world.travel()
		var start: float = world._legs.back().start
		if start < world._travelled - _game.view.position.y:
			sudden.append("%s starts on screen" % world.place_name())
		var shades: Array[Vector3] = []
		for z in range(-8, int(WorldScroller.BORDER) + 9, 4):
			shades.append(_ground_shade(start + z))
		var total := (shades[-1] - shades[0]).length()
		var biggest := 0.0
		for k in range(1, shades.size()):
			biggest = maxf(biggest, (shades[k] - shades[k - 1]).length())
		if biggest > maxf(total * 0.55, 0.05):
			sudden.append("%s %.2f of %.2f" % [world.place_name(), biggest, total])
		while world._travelled < start + WorldScroller.BORDER + 30.0:
			var light := world._sun.light_color
			var limit := world.walk_limit(0.0)
			world.step(0.25)
			var now := world._sun.light_color
			light_step = maxf(light_step, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
			limit_step = maxf(limit_step, absf(world.walk_limit(0.0) - limit))
		for chunk in world._chunks:
			for k in WorldScroller.SLOTS * 3 + WorldScroller.SCATTER:
				var prop := chunk.props[k]
				if not prop.visible:
					continue
				var is_decal := k < WorldScroller.SLOTS * 3 and k % 3 == 2
				var is_wall: bool = not is_decal and k < WorldScroller.SLOTS * 3 and prop.rotation.y == 0.0
				var at := chunk.position + prop.position
				if is_wall and absf(at.x) - prop.mesh.get_aabb().size.x * 0.5 < world.walk_limit(at.z):
					blocked += 1
				var may_wade := WorldScroller.WADING.any(
						func(kind: MeshFactory.Prop) -> bool: return prop.mesh == MeshFactory.prop(kind))
				if world.is_water(at) and not may_wade:
					drowned += 1
	world.arrived.disconnect(count)
	_check(seen.size() == Biomes.ALL.size() and arrivals[0] == seen.size(), "the march reaches all %d places" % seen.size())
	_check(sudden.is_empty(), "ground changes gradually and out of sight at first %s" % [sudden])
	_check(light_step < 0.02 and limit_step < 0.02, "light and path width drift (%.4f, %.4f per step)" % [light_step, limit_step])
	_check(blocked == 0 and drowned == 0, "no walls in the path, nothing but wading props in water (%d, %d)" % [blocked, drowned])
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "travelling adds no nodes")

	var place := world.place_name()
	_game._begin_wave(3)
	_check(world._legs.back().start < world._travelled, "the place stays for the commander")
	_game._begin_wave(4)
	_check(world._legs.back().start > world._travelled and world.place_name() == place, "wave 4 sets off for the next place")
	var outside := 0
	for i in 1500:
		await physics_frame
		_game.player.hp = _game.player.max_hp
		_game._wave_time = 1.0
		_game.player.position.x += 0.4 if i % 200 < 100 else -0.4
		_game.player.clamp_to_view()
		for enemy: EnemyAI in _game._enemies.active:
			outside += int(enemy.alive and absf(enemy.position.x) > world.walk_limit(enemy.position.z) + 0.1)
		outside += int(absf(_game.player.position.x) > world.walk_limit(_game.player.position.z) + 0.01)
	_check(outside == 0, "everyone stays on the path while it changes width (%d)" % outside)
	_check(world.place_name() != place, "the squad arrives during the wave")


func _ground_shade(ground: float) -> Vector3:
	var sum := Vector3.ZERO
	for i in 100:
		var color := _game.scroller._paint((i % 25) * 0.5 - 6.0, ground + i / 25)
		sum += Vector3(color.r, color.g, color.b)
	return sum / 100.0


# bot plays with refilled hp, counts must stay flat
func _test_endless() -> void:
	_start()
	var nodes := 0
	var peak_enemies := 0
	var seen := {}
	var right: TouchStick = _console.pad.right
	while _game.wave < 10 and _game.elapsed < 400.0:
		await physics_frame
		if nodes == 0:
			nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if _game.state == TinPlatoon.State.UPGRADE_SELECT:
			_game.choose_upgrade(0)
			continue
		_game.player.hp = _game.player.max_hp
		peak_enemies = maxi(peak_enemies, _game._enemies.active.size())
		var target := Vector3.INF
		for enemy: EnemyAI in _game._enemies.active:
			seen[enemy.kind] = true
			if enemy.alive and enemy.position.distance_to(_game.player.position) < target.distance_to(_game.player.position):
				target = enemy.position
		var to := target - _game.player.position
		right.value = Vector2(to.x, to.z).normalized() if target != Vector3.INF else Vector2.ZERO
	right.release()
	_check(_game.wave >= 10, "bot reaches wave 10 (wave %d, %.0fs, %d kills, peak %d enemies)" % [
		_game.wave, _game.elapsed, _game.kills, peak_enemies])
	_check(seen.size() == 6, "all six enemy types appear (%d)" % seen.size())
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "node count stays flat")
	for pool: ObjectPool in [_game._enemies, _game._player_bullets, _game._enemy_bullets]:
		_check(pool.active.size() <= pool.capacity(), "pool stays within capacity")
	for i in TinPlatoon.MAX_ENEMY_BULLETS + 10:
		_game.fire_enemy_bullet(Vector3(0, 0.9, 0), Vector3.FORWARD, 9.0)
	_check(_game._enemy_bullets.active.size() == TinPlatoon.MAX_ENEMY_BULLETS, "full pool reuses the oldest bullet")


func _test_diner() -> void:
	var game: TinDiner = _console.cartridge
	var pad: KitchenPad = _console.pad
	await _physics(200)
	_check(game.state == TinDiner.State.MENU and not game.kitchen.is_empty(), "guests come and go behind the title")
	_check_menus_fit(game.get_node("%DinerHud"))
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	_check(game.kitchen.is_empty() and game.stars == TinDiner.STARS and game.points == 0, "START clears the counter")
	_check(not _main.get_node("SafeArea/Rows/ControlDeck/SpeakerL").visible, "no speaker holes under the keys")
	var small := pad.keys.filter(func(one: PartKey) -> bool: return one.size.x < 96.0 or one.size.y < 90.0)
	var lowest: Control = pad.keys[5]
	_check(small.is_empty() and lowest.position.y + lowest.size.y <= pad.size.y, "all keys are large and on the deck")

	for i in 6:
		_touch(1, _middle(pad.keys[i]), true)
		_touch(1, Vector2.ZERO, false)
	_check(game.kitchen.pile == [0, 1, 2, 3, 4, 5], "each key puts its own part on the plate %s" % [game.kitchen.pile])
	_touch(1, _middle(pad.bell), true)
	_touch(1, Vector2.ZERO, false)
	_check(game.kitchen.pile.is_empty() and game.binned == 1 and game.stars == TinDiner.STARS, "a pile nobody ordered is thrown away and costs only time")
	_touch(1, _middle(pad.bell), true)
	_touch(1, Vector2.ZERO, false)
	_check(game.binned == 1, "ringing with an empty plate does nothing")
	_touch(1, _middle(pad.keys[0]), true)
	_touch(2, _middle(pad.keys[4]), true)
	_check(game.kitchen.pile == [0, 4], "two thumbs may overlap")
	_touch(1, Vector2.ZERO, false)
	_touch(2, Vector2.ZERO, false)
	_touch(1, _main.get_node("%StartPill").get_global_rect().get_center(), true)
	_touch(1, Vector2.ZERO, false)
	_check(game.kitchen.pile.size() == 2 and _console._settings.visible, "SETTINGS pill opens settings without adding a part")
	_console.close_settings()
	await _frames(2)
	_press_key(KEY_S, true)
	await _frames(3)
	_press_key(KEY_S, false)
	_press_key(KEY_SPACE, true)
	await _frames(3)
	_press_key(KEY_SPACE, false)
	await _frames(2)
	_check(game.kitchen.pile.is_empty() and game.binned == 2, "keyboard: S adds one part, SPACE rings once")
	for i in 12:
		game.add_part(Parts.Kind.NUT)
	_check(game.kitchen.pile.size() == Kitchen.PILE_MAX, "a plate holds %d parts at most" % Kitchen.PILE_MAX)
	game.ring()

	var guest := _seat(game, 0, [0, 1])
	var hurried := _seat(game, 2, [0, 1])
	hurried.patience = 0.4
	await _frames(2)
	var hud: DinerHud = game.get_node("%DinerHud")
	_check(hud._tickets[0].visible and not hud._tickets[1].visible and hud._tickets[2].visible, "every guest hangs up a ticket over its own head")
	_check(hud._hint.text == "NUT", "the instructions name the lowest part first (%s)" % hud._hint.text)
	game.add_part(Parts.Kind.NUT)
	await _frames(2)
	_check(hud._hint.text == "GEAR" and game.kitchen.matched(guest) == 1, "and then the one on top of it")
	game.add_part(Parts.Kind.GEAR)
	await _frames(2)
	_check(hud._hint.text == "RING!" and hud._tickets[0].is_ready(), "a finished pile says RING!")
	game.ring()
	_check(hurried.mood == Kitchen.Mood.EATING and guest.mood == Kitchen.Mood.WAITING, "of two guests with the same order the hurried one eats first")
	_check(game.served == 1 and game.points > 0 and game.streak == 1, "a served guest pays (%d)" % game.points)
	var plain := game.points
	guest.is_vip = true
	guest.patience = hurried.patience
	game.streak = 0
	for part in guest.order:
		game.add_part(part)
	game.ring()
	_check(absi(game.points - plain * 3) <= 5, "a golden one pays twice as much")

	game.kitchen.reset(5)
	guest = _seat(game, 1, [2, 3, 4])
	guest.patience = 0.01
	game.streak = 5
	_dine(game, guest.wait * 0.02)
	_check(game.stars == TinDiner.STARS - 1 and game.streak == 0 and guest.mood == Kitchen.Mood.ANGRY, "a guest who waited too long leaves with a star")
	_check(game._guests[1]._eyes.material_override == MaterialFactory.unshaded(GuestView.CROSS), "with red eyes")
	game.streak = TinDiner.COMEBACK - 1
	_seat(game, 0, [5, 0])
	game.add_part(5)
	game.add_part(0)
	game.ring()
	_check(game.stars == TinDiner.STARS and game.streak == TinDiner.COMEBACK, "%d served in a row bring it back" % TinDiner.COMEBACK)

	game.kitchen.reset(5)
	guest = _seat(game, 0, [1, 2])
	game.add_part(1)
	_dine(game, 0.3)
	game.set_paused(true)
	var state := [guest.patience, game.elapsed, game.street.distance]
	_touch(1, _middle(pad.keys[2]), true)
	_touch(1, Vector2.ZERO, false)
	game.set_physics_process(true)
	await _physics(20)
	game.set_physics_process(false)
	_check(state == [guest.patience, game.elapsed, game.street.distance] and game.kitchen.pile.size() == 1, "pause holds everything, and the keys")
	_console.press_start()
	_check(not game.paused, "START resumes")

	game.kitchen.reset(5)
	game.here = TinDiner.GUESTS_PER_PLACE
	game.kitchen.is_open = false
	var place := game.street.place()
	_dine(game, 0.1)
	_check(game.phase == TinDiner.Phase.DRIVING, "once everybody has gone the truck drives on")
	game.add_part(3)
	var took := 0.0
	while game.phase == TinDiner.Phase.DRIVING and took < 20.0:
		_dine(game, 0.1)
		took += 0.1
	_check(took < 6.0 and game.street.place() == (place + 1) % DinerPlaces.ALL.size() and game.street.speed == 0.0, "and stands still at the next place (%.1f s)" % took)
	_check(game.here == 0 and game.kitchen.pile.is_empty(), "with a clean plate")

	game.stars = 1
	guest = _seat(game, 1, [2, 3, 4])
	guest.patience = 0.0
	_dine(game, 0.1)
	_check(game.phase == TinDiner.Phase.LOST and game.state == TinDiner.State.PLAYING, "the last star gone, the guest can still be seen leaving")
	_dine(game, TinDiner.LOST_TIME)
	_check(game.state == TinDiner.State.OVER and SaveData.new(_save_path).best_of(&"tin_diner") == game.score() and game.score() > 0, "then it is over and the high score is saved")
	_console.press_start()
	_check(game.state == TinDiner.State.PLAYING and game.points == 0 and game.stars == TinDiner.STARS, "START begins again")
	game.set_physics_process(true)
	await _insert(&"tin_signal")
	_check(_main.get_node("SafeArea/Rows/ControlDeck/SpeakerL").visible, "the speaker holes come back with the next cartridge")


func _test_service() -> void:
	var game: TinDiner = _console.cartridge
	_check_places(DinerPlaces.ALL, ["road", "ground", "sky", "ridge"])
	seed(5)
	var sizes := []
	for after in 200:
		sizes.append(Kitchen.sizes(after).y)
	_check(sizes.max() < Kitchen.PILE_MAX and Kitchen.wait_for(4, 200) < Kitchen.wait_for(4, 20), "orders fit on the plate, and patience shrinks without end")
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := DinerBot.new()
	bot.read = 0.15
	bot.glance = 0.03
	bot.pace = 0.17
	bot.slip = 0.0
	bot.lapse = 0.0
	var seen := {}
	var time := 0.0
	var slow := 0
	var nearest := INF
	var front := game.street._front
	var light := game.street._sun.light_color
	var light_step := 0.0
	while time < 900.0 and seen.size() < DinerPlaces.ALL.size():
		var act := bot.think(game.kitchen, 1.0 / 60.0)
		if act == DinerBot.BELL:
			game.pad.bell.hold(1, true)
			game.pad.bell.hold(1, false)
		elif act != DinerBot.NOTHING:
			game.pad.keys[act].hold(1, true)
			game.pad.keys[act].hold(1, false)
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
		seen[game.street.place_name()] = true
		var next_light := game.street._sun.light_color
		light_step = maxf(light_step, Vector3(next_light.r - light.r, next_light.g - light.g, next_light.b - light.b).length())
		light = next_light
		if front != game.street._front:
			front = game.street._front
			nearest = minf(nearest, front - Street.CHUNK_WIDTH - game.street.distance)
	game.set_physics_process(true)
	_check(seen.size() == DinerPlaces.ALL.size(), "the bot cooks at all %d places (%d guests, %.0f s)" % [seen.size(), game.served, time])
	_check(game.stars == TinDiner.STARS and game.binned == 0, "without losing one")
	_check(light_step < 0.02, "one place fades into the next (%.4f per step)" % light_step)
	# the view widens towards the ridge, but there the fog has closed
	_check(nearest > 20.0, "new ground is laid beyond the edge (%.1f units away)" % nearest)
	_check(slow <= 3, "laying it does not take long (%d slow steps)" % slow)
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "node count stays flat")


# a guest who has just sat down
func _seat(game: TinDiner, slot: int, order: Array) -> Kitchen.Guest:
	var guest := Kitchen.Guest.new()
	guest.slot = slot
	guest.look = slot
	guest.order.assign(order)
	guest.mood = Kitchen.Mood.WAITING
	guest.wait = 20.0
	game.kitchen.guests[slot] = guest
	return guest


func _dine(game: TinDiner, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		game.step(1.0 / 60.0)


# middle of a control on the deck, in window coordinates
func _middle(control: Control) -> Vector2:
	return control.global_position + control.size * 0.5


# muted colours, names that fit the banner
func _check_places(places: Array[Dictionary], keys: Array) -> void:
	var odd := []
	for place in places:
		for key: String in keys:
			var color: Color = place[key]
			if color.get_luminance() > 0.72 or color.s > 0.6:
				odd.append("%s %s" % [place.name, key])
		if not PixelFont.supports(place.name) or place.name.length() > 11:
			odd.append(place.name)
	_check(odd.is_empty(), "the places stay muted %s" % [odd])


func _test_vault() -> void:
	var game: TinVault = _console.cartridge
	var pad: DialPad = _console.pad
	await _physics(420)
	_check(game.state == TinVault.State.MENU and (game.lock.done > 0 or game.lock.at != 0.0), "the mouse works behind the title")
	_check_menus_fit(game.get_node("%VaultHud"))
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	_check(game.lock.done == 0 and game.clock.left == Clockwork.START and game.points == 0, "START begins with a wound spring")
	_calm(game)

	var middle := _middle(pad.dial)
	_touch(1, middle + Vector2(0, -80), true)
	for i in 6:
		_drag(1, middle + Vector2(0, -80).rotated(deg_to_rad(15.0 * (i + 1))))
	_heist(game, 0.05)
	_check(absf(game.lock.at - 6.0) < 0.05, "a quarter turn of the dial is six marks to the right (%.2f)" % game.lock.at)
	_check(absf(game._safes[game._number % 2]._dial.rotation.z + PI * 0.5) < 0.02, "the dial on the safe turns along")
	_touch(2, _middle(pad.hide_button), true)
	_heist(game, 0.05)
	for i in 6:
		_drag(1, middle + Vector2(80, 0).rotated(deg_to_rad(-15.0 * (i + 1))))
	_heist(game, 0.2)
	_check(game.is_hiding and absf(game.lock.at - 6.0) < 0.05, "under the can the dial stands still")
	_check(game._burglar._can.position.length() < 0.05, "and the can is over the mouse")
	_touch(2, Vector2.ZERO, false)
	_touch(1, Vector2.ZERO, false)
	_heist(game, 0.4)
	_check(not game.is_hiding and game._burglar._can.position.x < -1.0, "letting go puts it back")
	_press_key(KEY_D, true)
	await _frames(20)
	_press_key(KEY_D, false)
	await _frames(2)
	var before := game.lock.at
	_heist(game, 0.02)
	_check(game.lock.at > before, "keyboard: D turns to the right")
	_press_key(KEY_SPACE, true)
	await _frames(3)
	_heist(game, 0.05)
	var was_hiding := game.is_hiding
	_press_key(KEY_SPACE, false)
	await _frames(3)
	_heist(game, 0.05)
	_check(was_hiding and not game.is_hiding, "SPACE hides while it is held")

	var lock := game.lock
	lock.setup(0)
	var goal := lock.numbers[0]
	var way := signf(goal)
	lock.at = goal - way * (lock.gap + lock.reach + 0.5)
	var far := lock.level()
	lock.at = goal - way * (lock.gap + lock.reach * 0.3)
	var near := lock.level()
	lock.at = goal
	_check(far == 0.0 and near > 0.3 and near < 0.9 and lock.level() == 1.0, "the needle rises towards a number (%.2f, %.2f, %.2f)" % [far, near, lock.level()])
	_check(game.advice() == "HOLD IT THERE", "the instructions say when it is there")
	_heist(game, SafeLock.HOLD_TIME * 0.5)
	_check(lock.done == 0 and lock.held > 0.2, "a tumbler takes a moment")
	_touch(2, _middle(pad.hide_button), true)
	_heist(game, 0.3)
	_touch(2, Vector2.ZERO, false)
	_check(lock.done == 0 and lock.held == 0.0, "hiding starts it over")
	_heist(game, SafeLock.HOLD_TIME + 0.15)
	_check(lock.done == 1 and game.points == TinVault.TUMBLER_POINTS, "staying on the number sets it, also after hiding")
	_check(signf(lock.numbers[1] - lock.numbers[0]) == -way, "the next one lies the other way")
	lock.at = lock.numbers[1]
	for i in 30:
		pad.dial.turn(0.02 if i % 2 else -0.02)
		game.step(1.0 / 60.0)
	_check(lock.done == 1, "a dial in motion sets nothing")
	game.clock.left = 20.0
	_heist(game, SafeLock.HOLD_TIME + 0.3)
	_check(game.phase == TinVault.Phase.OPENING and game.safes == 1 and game.clock.left > 25.0, "the last number opens the safe and winds the spring")
	_check(game.points > TinVault.SAFE_POINTS * 2 and game.streak == 1, "and pays (%d)" % game.points)
	_heist(game, 0.8)
	_check(game._safes[game._number % 2]._hinge.rotation.y > 1.0, "the door swings open")
	var at := game.corridor.distance
	_heist(game, TinVault.OPEN_TIME + TinVault.WALK_TIME)
	_check(game.phase == TinVault.Phase.CRACKING and absf(game.corridor.distance - at - Corridor.EVERY) < 0.01 and game.lock.done == 0, "the mouse walks on to the next one")

	game.watch.reset()
	game.watch.rest = 0.0
	game.watch.pace = 3.0
	_heist(game, 0.05)
	_check(game.watch.mode == Watchman.Mode.WALKING and not game.watch.is_lit(), "the watchman sets out from outside the picture")
	var hud: VaultHud = game.get_node("%VaultHud")
	await _frames(2)
	_check(hud._glow._strength > 0 and hud._glow._side == int(-game.watch.way), "his light shows at the edge he comes from")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.watch.arrives_in() < 0.6)
	_check(game.advice() == "HIDE!", "the instructions say when to hide")
	game.lock.at = game.lock.numbers[0]
	_heist(game, 0.5)
	_touch(2, _middle(pad.hide_button), true)
	var left := game.clock.left
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.watch.mode == Watchman.Mode.AWAY)
	_check(game.seen == 0 and left - game.clock.left < 20.0, "who hides is not seen, but the spring runs on")
	_touch(2, Vector2.ZERO, false)
	game.lock.done = 1
	game.watch.rest = 0.0
	left = 40.0
	game.clock.left = left
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.seen > 0)
	_check(game.seen == 1 and game.streak == 0 and game.clock.left < left - Clockwork.SEEN_COST, "who doesn't is seen, and that costs a good part of the spring")
	_check(game.lock.done == 0, "and the last tumbler")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.watch.mode == Watchman.Mode.AWAY)
	_check(game.seen == 1, "only once per round")

	_calm(game)
	game.set_paused(true)
	var state := [game.clock.left, game.elapsed, game.lock.at]
	pad.dial.turn(0.5)
	game.set_physics_process(true)
	await _physics(20)
	game.set_physics_process(false)
	_check(state == [game.clock.left, game.elapsed, game.lock.at], "pause holds everything")
	_console.press_start()
	_check(not game.paused, "START resumes")
	game.clock.left = 0.05
	_heist(game, 0.2)
	_check(game.phase == TinVault.Phase.LOST and game.state == TinVault.State.PLAYING, "a spring that has run down ends it")
	_heist(game, TinVault.LOST_TIME)
	_check(absf(game.watch.x) < 1.0 and game.state == TinVault.State.OVER, "once the watchman has found the mouse")
	_check(SaveData.new(_save_path).best_of(&"tin_vault") == game.score() and game.score() > 0, "the high score is saved")
	_console.press_start()
	_heist(game, 0.1)
	_check(game.state == TinVault.State.PLAYING and game.points == 0 and game.watch.mode == Watchman.Mode.AWAY and game.phase == TinVault.Phase.CRACKING, "START begins again")
	game.set_physics_process(true)


func _test_heist() -> void:
	var game: TinVault = _console.cartridge
	_check_places(VaultPlaces.ALL, ["wall", "panel", "trim", "floor", "floor_alt", "safe"])
	_check(Clockwork.gain(6, 200) < Clockwork.gain(6, 20) and SafeLock.count_for(200) <= SafeLock.MOST, "the spring gets less and less out of a safe")
	seed(4)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := VaultBot.new()
	bot.reflex = 0.08
	bot.notice = 0.1
	bot.haste = 26.0
	bot.care = 7.0
	bot.margin = 0.3
	bot.miss = 0.0
	bot.shiver = 0.0
	var places := {}
	var time := 0.0
	var slow := 0
	var nearest := INF
	var front := game.corridor._front
	var light := game.corridor._sun.light_color
	var light_step := 0.0
	var longest := 0.0
	var since := 0.0
	var safes := 0
	while time < 900.0 and places.size() < VaultPlaces.ALL.size() and game.state == TinVault.State.PLAYING:
		bot.think(game.lock, game.watch, 1.0 / 60.0)
		game.pad.dial.turn(bot.turned / SafeLock.MARKS)
		game.pad.hide_button.hold(1, bot.is_hiding)
		# this run is about the way, not about the end
		game.clock.left = maxf(game.clock.left, 20.0)
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		since += 1.0 / 60.0
		if game.safes != safes:
			safes = game.safes
			longest = maxf(longest, since)
			since = 0.0
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
		places[game.corridor.place_name()] = true
		var next_light := game.corridor._sun.light_color
		light_step = maxf(light_step, Vector3(next_light.r - light.r, next_light.g - light.g, next_light.b - light.b).length())
		light = next_light
		if front != game.corridor._front:
			front = game.corridor._front
			nearest = minf(nearest, front - Corridor.CHUNK_WIDTH - game.corridor.distance)
	game.pad.reset()
	game.set_physics_process(true)
	_check(places.size() == VaultPlaces.ALL.size(), "the bot opens safes in all %d places (%d safes, %.0f s)" % [places.size(), game.safes, time])
	_check(game.seen == 0 and longest < 60.0, "without being seen, none takes too long (%.0f s)" % longest)
	_check(light_step < 0.02, "one place fades into the next (%.4f per step)" % light_step)
	_check(nearest > 9.0, "new rooms are laid beyond the edge (%.1f units away)" % nearest)
	_check(slow <= 3, "laying them does not take long (%d slow steps)" % slow)
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "node count stays flat")


func _test_copter() -> void:
	var game: TinCopter = _console.cartridge
	var pad: CopterPad = _console.pad
	await _physics(420)
	_check(game.state == TinCopter.State.MENU and game.lift.s > 3.0, "the copter flies behind the title")
	_check_menus_fit(game.get_node("%CopterHud"))
	game.set_physics_process(false)
	game.start_run()
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.phase == TinCopter.Phase.FLYING)
	await _frames(2)
	var lift := game.lift
	_check(game.points == 0 and lift.s == 0.0 and lift.fuel > Airlift.TANK - 0.5 and pad.power.notch == Airlift.HOVER, "START begins over a barge with a full tank")
	var height := lift.y
	_airlift(game, 1.0)
	_check(absf(lift.y - height) < 0.01 and absf(lift.x) < 0.01, "with the lever in the middle it keeps its height")

	var power_rect := pad.power.get_global_rect()
	var power_up := power_rect.position + Vector2(power_rect.size.x * 0.6, power_rect.size.y * 0.25)
	var power_down := power_rect.position + Vector2(power_rect.size.x * 0.6, power_rect.size.y * 0.75)
	_touch(1, power_up, true)
	game.step(1.0 / 60.0)
	_check(lift.lift > 3.0 and lift.y > height, "holding UP climbs immediately on the very first frame (lift %.2f)" % lift.lift)
	_airlift(game, 0.35)
	var climbed_y := lift.y
	_check(climbed_y > height + 1.0, "holding UP climbs briskly")
	# reversing straight to DOWN responds on the exact same tick with zero delay
	_drag(1, power_down)
	game.step(1.0 / 60.0)
	_check(lift.lift < -3.0 and lift.y < climbed_y, "switching to DOWN descends immediately with zero delay (lift %.2f)" % lift.lift)
	_touch(1, Vector2.ZERO, false)
	game.step(1.0 / 60.0)
	_check(absf(lift.lift) < 0.01 and pad.power.notch == lift.hover(), "releasing UP/DOWN immediately levels out and hovers")
	var stick := _middle(pad.stick)
	_touch(2, stick, true)
	_drag(2, stick + Vector2(80, -80))
	_airlift(game, 0.7)
	_check(lift.x > 0.8 and lift.s > 0.8, "the stick leans it to the right and forwards")
	_check(lift.swing.x < -0.05 and lift.swing.y < -0.05, "the ladder lags behind")
	_touch(2, Vector2.ZERO, false)
	var before_w := lift.y
	_press_key(KEY_W, true)
	await _frames(2)
	game.step(1.0 / 60.0)
	_check(lift.lift > 3.0 and lift.y > before_w, "keyboard: holding W climbs immediately")
	_press_key(KEY_W, false)
	await _frames(2)
	game.step(1.0 / 60.0)
	_check(absf(lift.lift) < 0.01, "keyboard: releasing W hovers immediately")
	_press_key(KEY_LEFT, true)
	await _frames(2)
	_check(pad.lean().x < -0.9, "arrows lean")
	_press_key(KEY_LEFT, false)
	await _frames(2)

	# one roof, two people
	var roof := _roof_below(game, RoofTown.Size.BIG, 2)
	pad.power.notch = Airlift.HOVER
	lift.y = roof.top + Airlift.BELLY + Airlift.LADDER + Airlift.REACH + 0.6
	_airlift(game, 0.4)
	_check(lift.riders.is_empty() and lift.is_wanted() and not lift.reaches(roof.top), "nobody can reach a ladder that hangs too high")
	_check(game.advice() == "LESS POWER", "the instructions say so")
	lift.y = roof.top + Airlift.BELLY + Airlift.LADDER * 0.7
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return lift.riders.size() == 1)
	_check(lift.riders.size() == 1 and lift.hover() == Airlift.HOVER + 1, "one climbs on and weighs a notch")
	_airlift(game, 0.45)
	_check(lift.lift < -0.4, "the copter sags")
	pad.power.notch += 1
	_airlift(game, 0.02)
	_until_true(func() -> void: pad.power.notch = lift.hover(); game.step(1.0 / 60.0), func() -> bool: return lift.riders.size() == 2)
	pad.power.notch = lift.hover()
	_airlift(game, 1.5)
	_check(lift.riders.size() == 2 and absf(lift.lift) < 0.05, "a notch for each of them holds it")
	var node: MeshInstance3D = game._castaways._nodes[lift.riders[0]]
	_check(node.mesh == CopterFactory.person(lift.riders[0].look, CopterFactory.Pose.HANG) and node.position.y < lift.y - Airlift.BELLY, "they hang on the ladder in the picture")
	var gauge: LiftGauge = (game.get_node("%CopterHud") as CopterHud)._gauge
	await _frames(2)
	_check(gauge._hover == Airlift.HOVER + 2 and gauge._notch == gauge._hover, "the gauge shows the notch that holds it")

	var barge := _roof_below(game, RoofTown.Size.BARGE, 0)
	lift.y = barge.top + Airlift.BELLY + Airlift.LADDER * 0.7
	lift.fuel = 20.0
	var points := game.points
	_until_true(func() -> void: pad.power.notch = lift.hover(); game.step(1.0 / 60.0), func() -> bool: return lift.riders.is_empty())
	_check(lift.saved == 2 and lift.fuel > 20.0 + Airlift.GAIN, "over the H they climb off and bring fuel (%.0f)" % lift.fuel)
	_check(game.points - points >= TinCopter.PERSON_POINTS * 3, "the second one in one go pays more (%d)" % (game.points - points))
	_check(Airlift.gain(400) < Airlift.gain(40) and Airlift.gain(40) < Airlift.gain(0), "the fuel gets less and less")

	roof = _roof_below(game, RoofTown.Size.SMALL, 1)
	lift.y = roof.top + Airlift.BELLY + Airlift.LADDER * 0.7
	_until_true(func() -> void: pad.power.notch = lift.hover(); game.step(1.0 / 60.0), func() -> bool: return lift.riders.size() == 1)
	var left := lift.fuel
	pad.power.notch = 0
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return lift.fuel < left - 3.0)
	_check(lift.y - Airlift.BELLY >= roof.top - 0.05 and lift.lift > 0.0, "it bounces off a roof")
	_check(lift.riders.is_empty() and lift.town.people.any(func(p: RoofTown.Person) -> bool: return p.mode == RoofTown.Mode.SWIMMING), "which costs fuel, and the last one falls into the water")
	var wet: RoofTown.Person = lift.town.people.filter(func(p: RoofTown.Person) -> bool: return p.mode == RoofTown.Mode.SWIMMING)[0]
	lift.town.blocks.clear()
	lift.town.people.assign([wet])
	pad.power.notch = Airlift.HOVER
	lift.x = wet.x
	lift.s = wet.s
	lift.y = Airlift.BELLY + Airlift.LADDER * 0.7
	lift.velocity = Vector2.ZERO
	lift.lift = 0.0
	lift.swing = Vector2.ZERO
	lift.fuel = 40.0
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return lift.riders.size() == 1)
	_check(lift.riders.size() == 1, "who floats can be fetched again")

	lift.riders.clear()
	roof = _roof_below(game, RoofTown.Size.MIDDLE, 1)
	lift.x = 7.0 if roof.x < 0.0 else -7.0
	roof.top = 0.13
	_until_true(func() -> void: lift.y = 6.0; game.step(1.0 / 60.0), func() -> bool: return lift.town.people[0].mode == RoofTown.Mode.SWIMMING)
	_check(roof.top < 0.13 and lift.town.people[0].mode == RoofTown.Mode.SWIMMING, "the water rises until people have to swim")

	game.set_paused(true)
	var state := [lift.fuel, lift.y, game.elapsed]
	game.set_physics_process(true)
	await _physics(20)
	game.set_physics_process(false)
	_check(state == [lift.fuel, lift.y, game.elapsed], "pause holds everything")
	_console.press_start()
	_check(not game.paused, "START resumes")
	lift.fuel = 0.01
	lift.town.blocks.clear()
	_airlift(game, 0.1)
	_check(game.phase == TinCopter.Phase.FALLING and game.state == TinCopter.State.PLAYING, "an empty tank ends it")
	_airlift(game, TinCopter.FALL_TIME)
	_check(lift.y < Airlift.BELLY and game.state == TinCopter.State.OVER, "once the copter floats on the water")
	_check(SaveData.new(_save_path).best_of(&"tin_copter") == game.score() and game.score() > 0, "the high score is saved")
	_console.press_start()
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.phase == TinCopter.Phase.FLYING)
	_check(game.state == TinCopter.State.PLAYING and game.points == 0 and lift.saved == 0 and lift.riders.is_empty(), "START begins again")
	game.set_physics_process(true)


func _test_airlift() -> void:
	var game: TinCopter = _console.cartridge
	_check_places(CopterPlaces.ALL, ["water", "shore", "ground"])
	var lift := game.lift
	seed(4)
	game.set_physics_process(false)
	game.start_run()
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.phase == TinCopter.Phase.FLYING)
	var bot := CopterBot.new()
	bot.reflex = 0.1
	bot.notice = 0.15
	bot.shiver = 0.0
	bot.lapse = 0.0
	var places := {}
	var time := 0.0
	var slow := 0
	var nearest := INF
	var front := game.water._front
	var light := game.water._sun.light_color
	var light_step := 0.0
	var longest := 0.0
	var since := 0.0
	var leg := lift.leg
	var narrow := 0
	var most_nodes := 0
	while time < 900.0 and places.size() < CopterPlaces.ALL.size() and game.state == TinCopter.State.PLAYING:
		bot.think(lift, 1.0 / 60.0)
		game.pad.power.notch = bot.lever
		game.pad.stick.touch_index = 9
		game.pad.stick.value = Vector2(bot.stick.x, -bot.stick.y)
		# this run is about the way, not about the end
		lift.fuel = maxf(lift.fuel, 20.0)
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		since += 1.0 / 60.0
		if lift.leg != leg:
			leg = lift.leg
			longest = maxf(longest, since)
			since = 0.0
			for a in lift.town.blocks:
				for b in lift.town.blocks:
					if a != b and a.holds(b.x, b.s, 0.0) and b.top > 0.0:
						narrow += 1
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
			most_nodes = maxi(most_nodes, game.water._roofs.size() + game.water._spare.size() + game._castaways.get_child_count())
		places[game.water.place_name()] = true
		var next_light := game.water._sun.light_color
		light_step = maxf(light_step, Vector3(next_light.r - light.r, next_light.g - light.g, next_light.b - light.b).length())
		light = next_light
		if front != game.water._front:
			front = game.water._front
			nearest = minf(nearest, front - FloodWater.CHUNK_LENGTH - lift.s)
	game.pad.reset()
	game.set_physics_process(true)
	_check(places.size() == CopterPlaces.ALL.size(), "the bot flies through all %d places (%d saved, %.0f s)" % [places.size(), lift.saved, time])
	_check(lift.saved > leg * 3 and longest < 70.0, "and brings most people home (%d in %d legs, %.0f s at most)" % [lift.saved, leg, longest])
	_check(narrow == 0, "no roof stands in another one")
	_check(light_step < 0.02, "one place fades into the next (%.4f per step)" % light_step)
	_check(nearest > 38.0, "new water is laid out of sight (%.1f units away)" % nearest)
	_check(slow <= 3, "laying it does not take long (%d slow steps)" % slow)
	_check(most_nodes < 90, "roofs and people are used again (%d nodes)" % most_nodes)


# nothing but this under the copter, with so many people on it
func _roof_below(game: TinCopter, size: RoofTown.Size, people: int) -> RoofTown.Block:
	var lift := game.lift
	var town := lift.town
	town.people.assign(lift.riders)
	town.blocks.clear()
	lift.velocity = Vector2.ZERO
	lift.lift = 0.0
	lift.swing = Vector2.ZERO
	lift.wind = 0.0
	lift.gust = 0.0
	lift._calm_left = 99.0
	lift.y = 6.0
	town.barges[1].s = maxf(town.barges[1].s, lift.s + 10.0)
	var block := town._add(size, lift.x, lift.s, 2.0 if size != RoofTown.Size.BARGE else RoofTown.BARGE_TOP)
	for i in people:
		town._seat(block, i, people)
	return block


func _airlift(game: TinCopter, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		game.step(1.0 / 60.0)


func _test_pinball() -> void:
	var game: TinPinball = _console.cartridge
	var pad: FlipperPad = _console.pad
	await _physics(420)
	_check(game.state == TinPinball.State.MENU and not (game.run().is_waiting and game.table().done() == 0), "the bot plays behind the title")
	_check_menus_fit(game.get_node("%PinHud"))
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var run := game.run()
	_check(game.balls == TinPinball.BALLS and run.is_waiting and game.table().done() == 0 and game.points == 0, "START sets everything up again")

	var knob := _middle(pad.plunger)
	_touch(1, knob, true)
	await _frames(15)
	_play(game, 0.05)
	_check(game.pull > 0.15 and game.pull < 0.6 and run.is_waiting, "holding the pull button charges the plunger (%.2f)" % game.pull)
	_touch(1, Vector2.ZERO, false)
	_play(game, 0.05)
	_check(not run.is_waiting and run.velocity.y > 3.0, "letting go shoots the ball")
	_play(game, 4.0)
	_check(run.is_waiting and game.balls == TinPinball.BALLS, "a weak shot rolls back to the plunger")
	_press_key(KEY_SPACE, true)
	await _frames(100)
	_play(game, 0.05)
	_check(game.pull > 0.8, "keyboard: SPACE pulls")
	_press_key(KEY_SPACE, false)
	await _frames(2)
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return not run.in_lane)
	_check(not run.in_lane and game.safe_left > TinPinball.SAFE.x - 0.5, "a good shot gets into the field, and the drain is closed at first")

	for side in 2:
		var button: PadButton = [pad.left, pad.right][side]
		_put(run, run.hinge(side) + run.flipper_way(side) * PinRun.LENGTH * 0.6 + Vector2(0, 0.6))
		_play(game, 0.12)
		_check(run.ball.y < 3.0, "the ball lies on the %s flipper" % ["left", "right"][side])
		_touch(2, _middle(button), true)
		_play(game, 0.1)
		_check(run.velocity.y > 9.0 and run.angles[side] > PinRun.RAISED - 0.01 and run.angles[1 - side] < PinRun.REST + 0.01, "which throws it up (%.0f)" % run.velocity.y)
		_touch(2, Vector2.ZERO, false)
		_play(game, 0.3)
	_touch(1, _middle(pad.left), true)
	_touch(2, _middle(pad.right), true)
	_play(game, 0.15)
	_check(run.angles[0] > 0.5 and run.angles[1] > 0.5, "both at once")
	_put(run, run.hinge(0) + run.flipper_way(0) * 0.7 + Vector2(0, 0.6))
	_play(game, 2.0)
	_check(run.ball.y > 1.5 and run.velocity.length() < 1.5, "a raised flipper holds the ball")
	_touch(1, Vector2.ZERO, false)
	_touch(2, Vector2.ZERO, false)
	_press_key(KEY_D, true)
	await _frames(3)
	_check(pad.right.is_held and not pad.left.is_held, "keyboard: D is the right one")
	_press_key(KEY_D, false)
	await _frames(3)

	var escaped := 0
	seed(6)
	for theme in PinThemes.ALL.size() * 2:
		var other := PinRun.new()
		other.setup(theme, 0)
		for i in 24:
			_put(other, Vector2(randf_range(-4.0, 3.5), randf_range(5.0, 13.0)))
			other.velocity = Vector2.from_angle(randf() * TAU) * PinRun.FASTEST
			for k in 45:
				other.step(1.0 / 60.0, k % 20 < 8, k % 14 < 6)
				if other.is_gone or other.is_waiting:
					break
				escaped += int(absf(other.ball.x) > PinTable.HALF or other.ball.y > PinTable.HEIGHT or (other.ball.y < 1.0 and absf(other.ball.x - PinTable.MIDDLE) > 2.8 and other.ball.x < PinTable.LANE))
	_check(escaped == 0, "no wall lets a fast ball through (%d)" % escaped)

	# from here on in the circus, with everything standing
	game._first = 0
	game.toys = 0
	game._lay(0)
	game._lay(1)
	var table := game.table()
	var bumper := table.bumpers[0]
	var points := game.points
	_put(run, bumper.a + Vector2(0, 1.1))
	_play(game, 0.25)
	_check(run.velocity.length() > 5.0 and game.points == points + TinPinball.BUMPER_POINTS, "a bumper kicks and pays")
	_put(run, table.stars[0])
	_play(game, 0.02)
	_check(table.stars_lit[0] and table.done() == 1, "a star lights up")
	points = game.points
	for i in 2:
		_put(run, table.toys[0].a + Vector2(0, 0.62))
		run.velocity = Vector2(0, -6.0)
		_play(game, 0.05)
	_check(not table.toys_up[0] and game.points == points + TinPinball.TOY_POINTS and game.toys == 1, "a toy falls over, once")
	_check(run.ball.y < table.toys[0].a.y + 0.55, "and is out of the way after that")
	_put(run, table.hatch)
	_play(game, 0.02)
	_check(game.phase == TinPinball.Phase.ROLLING, "a closed hatch doesn't catch the ball")
	for i in table.toys.size() - 1:
		table.toys_up[i] = false
	for i in table.stars.size():
		table.stars_lit[i] = true
	var last: Vector2 = table.toys[-1].a
	_put(run, last + Vector2(0, 0.62))
	run.velocity = Vector2(0, -6.0)
	_play(game, 0.02)
	_check(table.is_open() and game._views[game._spot % TinPinball.VIEWS]._arrow.visible, "the last toy opens the hatch")
	_put(run, table.hatch)
	_play(game, 0.02)
	_check(game.phase == TinPinball.Phase.CLIMBING, "which takes the ball")
	var theme := table.theme
	var at := game._camera.position.z
	_play(game, TinPinball.CLIMB_TIME + 0.05)
	run = game.run()
	_check(game.number == 1 and game.table().theme == (theme + 1) % PinThemes.ALL.size() and absf(at - game._camera.position.z - TinPinball.DISTANCE) < 0.1, "and throws it up to the next table")
	_check(run.is_waiting and game.worth() > 1.2, "where it lies in front of the plunger and all is worth more")
	var steep := PinRun.new()
	steep.setup(12, 0)
	_check(steep.pull > run.pull and steep.table.pivot_x > table.pivot_x, "higher tables are steeper, the gap is wider")

	run.launch(0.9)
	game.safe_left = 2.0
	_put(run, Vector2(PinTable.MIDDLE, 0.2))
	_play(game, 1.5)
	_check(game.balls == TinPinball.BALLS and run.is_waiting, "the net gives a lost ball back")
	run.launch(0.9)
	game.safe_left = 0.0
	_put(run, Vector2(PinTable.MIDDLE, 0.2))
	_play(game, 1.5)
	_check(game.balls == TinPinball.BALLS - 1 and run.is_waiting and game.phase == TinPinball.Phase.ROLLING, "without it the ball is gone")
	game._on_fell_in()
	_play(game, TinPinball.CLIMB_TIME + 0.05)
	_check(game.number == 2 and game.balls == TinPinball.BALLS, "every second table brings one back")

	run = game.run()
	run.launch(0.9)
	_put(run, Vector2(0, 9.0))
	game.set_paused(true)
	var state := [run.ball, game.elapsed]
	game.set_physics_process(true)
	await _physics(20)
	game.set_physics_process(false)
	_check(state == [run.ball, game.elapsed], "pause holds everything")
	_console.press_start()
	_check(not game.paused, "START resumes")
	game.balls = 1
	game.safe_left = 0.0
	_put(run, Vector2(PinTable.MIDDLE, 0.2))
	_play(game, 0.5)
	_check(game.phase == TinPinball.Phase.LOST and game.state == TinPinball.State.PLAYING, "the last ball ends it")
	_play(game, TinPinball.LOST_TIME)
	_check(game.state == TinPinball.State.OVER and SaveData.new(_save_path).best_of(&"tin_pinball") == game.score() and game.score() > 0, "the high score is saved")
	theme = game.table().theme
	_console.press_start()
	_play(game, 0.1)
	_check(game.state == TinPinball.State.PLAYING and game.points == 0 and game.number == 0 and game.table().theme == theme and game.table().done() == 0, "START begins again on the same table")
	game.set_physics_process(true)


func _test_climb() -> void:
	var game: TinPinball = _console.cartridge
	_check_places(PinThemes.ALL, ["felt", "felt_alt", "rail", "room"])
	var traps := []
	for number in PinThemes.ALL.size() * 2:
		var table := PinTable.new()
		table.setup(number, 0)
		var solid := table.parts.filter(func(part: PinTable.Part) -> bool: return part.kind == PinTable.Kind.BUMPER or part.kind == PinTable.Kind.POST)
		for part: PinTable.Part in solid:
			for other: PinTable.Part in table.parts:
				if other == part or other.kind == PinTable.Kind.TOY:
					continue
				var gap := Geometry2D.get_closest_point_to_segment(part.a, other.a, other.b).distance_to(part.a) - part.radius - other.radius
				if gap < PinRun.BALL * 2.0 + 0.04:
					traps.append("%s %s %.2f" % [PinThemes.ALL[table.theme].name, part.a, gap])
		for star in table.stars:
			for part: PinTable.Part in table.parts:
				if part.kind != PinTable.Kind.TOY and Geometry2D.get_closest_point_to_segment(star, part.a, part.b).distance_to(star) < part.radius + PinRun.BALL:
					traps.append("%s star %s" % [PinThemes.ALL[table.theme].name, star])
		for part: PinTable.Part in table.parts:
			if Geometry2D.get_closest_point_to_segment(table.hatch, part.a, part.b).distance_to(table.hatch) < part.radius + PinRun.BALL:
				traps.append("%s hatch" % PinThemes.ALL[table.theme].name)
	_check(traps.is_empty(), "the ball fits through everywhere %s" % [traps])
	seed(4)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := PinBot.new()
	bot.jitter = 0.0
	bot.miss = 0.0
	var themes := {}
	var time := 0.0
	var slow := 0
	var longest := 0.0
	var since := 0.0
	var number := 0
	var idle := 0.0
	var most_idle := 0.0
	var last := Vector2.ZERO
	while time < 1200.0 and themes.size() < PinThemes.ALL.size() and game.state == TinPinball.State.PLAYING:
		bot.think(game.run(), 1.0 / 60.0)
		game.pad.left.hold(1, bot.left)
		game.pad.right.hold(1, bot.right)
		game.pad.plunger.touch_index = 7 if bot.pulling > 0.0 else -1
		game.pad.plunger.value = bot.pulling
		# this run is about the way, not about the end
		game.balls = TinPinball.BALLS
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		since += 1.0 / 60.0
		idle = idle + 1.0 / 60.0 if game.run().ball.distance_to(last) < 0.02 and not game.run().is_waiting and game.phase == TinPinball.Phase.ROLLING else 0.0
		most_idle = maxf(most_idle, idle)
		last = game.run().ball
		if game.number != number:
			number = game.number
			longest = maxf(longest, since)
			since = 0.0
			themes[game.table().theme] = true
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
	game.pad.reset()
	game.set_physics_process(true)
	_check(themes.size() == PinThemes.ALL.size(), "the bot climbs through all %d tables (%.0f s, %.0f s for the longest)" % [themes.size(), time, longest])
	_check(most_idle < PinRun.STUCK_TIME + 0.3, "the ball never lies about for long (%.1f s)" % most_idle)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	_check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == nodes, "node count stays flat")


# the ball in play, at rest in this spot
func _put(run: PinRun, at: Vector2) -> void:
	run.is_waiting = false
	run.is_gone = false
	run.in_lane = false
	run.ball = at
	run.velocity = Vector2.ZERO


func _play(game: TinPinball, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		game.step(1.0 / 60.0)


# no watchman for the time being
func _calm(game: TinVault) -> void:
	game.watch.reset()
	game.watch.rest = 9999.0


func _heist(game: TinVault, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		game.step(1.0 / 60.0)


func _until_true(run: Callable, is_done: Callable) -> void:
	for i in 3000:
		if is_done.call():
			return
		run.call()


func _test_marble() -> void:
	var game: TinMarble = _console.cartridge
	var pad: BallPad = _console.pad
	await _physics(240)
	_check(game.state == TinMarble.State.MENU and game.marble.s > 3.0, "the marble rolls behind the title")
	_check_menus_fit(game.get_node("%MarbleHud"))
	game.set_physics_process(false)
	game.start_run()
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.phase == TinMarble.Phase.ROLLING)
	await _frames(2)
	var marble := game.marble
	_check(marble.s == 0.0 and marble.slab != null and game.clock.left == MarbleClock.START, "START begins at rest with a full clock")

	# the ball on the deck
	var ball := _middle(pad.ball)
	_touch(1, ball, true)
	for i in 6:
		_drag(1, ball + Vector2(0, -14.0 * (i + 1)))
		await process_frame
	_check(pad.ball.is_held and pad.ball.spin.y < -100.0, "a swipe turns the ball (%s)" % pad.ball.spin)
	_touch(1, Vector2.ZERO, false)
	await _frames(3)
	var spin := pad.ball.spin.length()
	_check(not pad.ball.is_held and spin > 50.0, "it goes on turning when let go")
	await _frames(40)
	_check(pad.ball.spin.length() < spin * 0.9, "but slows down")
	_touch(1, pad.global_position + Vector2(40, pad.size.y - 30.0), true)
	await _frames(20)
	_check(pad.ball.is_held and pad.ball.spin.length() < 5.0, "a still thumb anywhere on the deck stops it")
	_touch(1, Vector2.ZERO, false)
	_press_key(KEY_UP, true)
	await _frames(15)
	_check(pad.ball.spin.y < -300.0, "arrow keys turn it too")
	_press_key(KEY_UP, false)
	pad.reset()

	pad.ball.spin = Vector2(0, -600)
	_roll(game, 0.6)
	_check(marble.s > 0.8 and absf(marble.velocity.y - 600.0 * TinMarble.GEAR) < 0.5, "the marble takes on the spin (%.1f)" % marble.velocity.y)
	pad.ball.spin = Vector2.ZERO
	var pace := marble.velocity.y
	_roll(game, 0.4)
	_check(marble.velocity.y > pace * 0.8, "left alone it rolls on")
	pad.ball.touch_index = 3
	_roll(game, 0.6)
	_check(marble.velocity.length() < 0.1, "a hand on the ball brakes")
	pad.reset()

	# rims keep it in at first
	var slab := marble.slab
	marble._put(Vector3(slab.x, slab.height(slab.x, slab.from + 2.0), slab.from + 2.0))
	marble.velocity = Vector2(8, 0)
	pad.ball.spin = Vector2(1000, 0)
	_roll(game, 0.8)
	_check(marble.slab != null and absf(marble.x - slab.x) < slab.half, "the first slabs have rims")
	pad.reset()

	# without them it falls, which costs time and the row
	var one := Course.Little.new()
	one.is_waiting = false
	marble.tail.assign([one])
	slab.has_rims = false
	var left := game.clock.left
	marble.velocity = Vector2(8, 0)
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return marble.away > 0.0)
	_check(game.clock.left < left - MarbleClock.FALL_COST and marble.tail.is_empty(), "a fall costs time and the row")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return marble.away <= 0.0)
	_check(marble.slab != null and marble.velocity == Vector2.ZERO, "and puts it back on the way")

	# the little ones
	var waiting: Course.Little = marble.course.little.filter(func(some: Course.Little) -> bool: return some.is_waiting and some.slab.tilt == 0.0)[0]
	marble._put(Vector3(waiting.x, waiting.y, waiting.s))
	_roll(game, 0.1)
	_check(marble.tail.size() >= 1 and not waiting.is_waiting, "touching a little one makes it follow")
	marble._put(Vector3(waiting.slab.x, waiting.slab.height(waiting.slab.x, waiting.slab.from + 0.3), waiting.slab.from + 0.3))
	marble.velocity = Vector2(0, 3)
	_roll(game, 0.5)
	_check(marble.trail_at(Marble.APART).z < marble.s - Marble.APART * 0.8, "it rolls behind")
	var gate := marble.course.next_gate(marble.s)
	marble._put(Vector3(gate.x, gate.low, Course.gate_at(gate) - 0.3))
	marble.tail.assign([one, one, one])
	left = game.clock.left
	marble.velocity = Vector2(0, 5)
	_roll(game, 0.2)
	_check(game.leg == 1 and game.points == TinMarble.GATE_POINTS + TinMarble.LITTLE_POINTS * 6 and marble.tail.is_empty(), "the bell takes them, a longer row is worth more (%d)" % game.points)
	_check(game.clock.left > left + 5.0, "and gives time")

	# a hammer
	var beater := Course.Beater.new()
	beater.reach = 2.0
	beater.pace = 3.0
	beater.x = marble.x
	beater.s = marble.s
	beater.y = marble.y
	beater.phase = -marble.course.time * beater.pace - 0.6
	marble.course.beaters.push_front(beater)
	marble.velocity = Vector2.ZERO
	_roll(game, 0.15)
	_check(marble.velocity.x > 2.0, "a hammer knocks it aside (%.1f)" % marble.velocity.x)
	marble.course.beaters.erase(beater)

	# a mover takes it along
	marble._put(marble.place())
	var lift := Course.Slab.new()
	lift.kind = Course.Kind.MOVER
	lift.from = marble.s - 1.5
	lift.to = marble.s + 1.5
	lift.low = marble.y + 0.2
	lift.high = lift.low
	lift.x = marble.x
	lift._rest = marble.x
	lift.half = 1.4
	lift.swing = 2.0
	lift.pace = 1.0
	lift.phase = -marble.course.time
	marble.course.slabs.push_front(lift)
	marble._put(Vector3(marble.x, lift.low, marble.s))
	var x := marble.x
	_roll(game, 0.8)
	_check(marble.slab == lift and marble.x > x + 1.0 and absf(marble.x - lift.x) < 0.3, "a lift takes it along")
	marble.course.slabs.erase(lift)

	# START, pause, the end
	game.press_start()
	_check(game.paused and not _console.audio._loops[&"rumble"].playing, "START pauses and silences the rolling")
	game.press_start()
	game.clock.left = 0.05
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinMarble.State.OVER)
	_check(game.state == TinMarble.State.OVER and _console.save.best_of(&"tin_marble") == game.score(), "no time left ends it and the score is kept")
	game.start_run()
	_check(game.points == 0 and game.leg == 0 and game.clock.left == MarbleClock.START, "a new run starts from nothing")
	game.state = TinMarble.State.MENU
	game.set_physics_process(true)


# a bot rolls through all the places
func _test_rolling() -> void:
	var game: TinMarble = _console.cartridge
	_check_places(MarblePlaces.ALL, ["sky", "cloud", "plank", "plank_alt", "under"])
	seed(8)
	# every way can be rolled: nothing starts higher than the marble can climb
	var steps := []
	var pieces := {}
	for run in 6:
		var course := Course.new()
		course.reset()
		for i in 14:
			course._grow()
		var solid := course.slabs.filter(func(slab: Course.Slab) -> bool: return slab.kind != Course.Kind.POCKET)
		for i in solid.size() - 1:
			var a: Course.Slab = solid[i]
			var b: Course.Slab = solid[i + 1]
			var gap := b.from - a.to
			pieces[a.kind] = true
			if b.low > a.high + 0.01 or gap > 2.6 or gap < -0.01:
				steps.append("%.1f/%.1f" % [b.low - a.high, gap])
			if gap < 0.01 and minf(a.x + a.half, b.x + b.half) - maxf(a.x - a.half, b.x - b.half) < 1.2:
				steps.append("no way on at %.0f" % a.to)
		for one in course.little:
			if course.slab_at(one.x, one.s, one.y + 0.01) == null:
				steps.append("a little one in the air")
	_check(steps.is_empty(), "the way always goes on %s" % [steps])
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := MarbleBot.new()
	bot.reflex = 0.08
	bot.haste = 0.75
	bot.wobble = 0.03
	bot.lapse = 0.0
	var places := {}
	var time := 0.0
	var slow := 0
	var stuck := 0.0
	var longest := 0.0
	var far := 0.0
	var sudden := 0.0
	var sky: Color = game.get_node("%WorldEnvironment").environment.background_color
	while time < 420.0 and places.size() < MarblePlaces.ALL.size():
		bot.think(game.marble, 1.0 / 60.0)
		game.pad.ball.touch_index = 5
		game.pad.ball.spin = Vector2(bot.spin.x, -bot.spin.y) / TinMarble.GEAR
		# this run is about the way, not about the end
		game.clock.left = 30.0
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		stuck = stuck + 1.0 / 60.0 if game.marble.s < far + 0.3 else 0.0
		if game.marble.s > far + 0.3:
			far = game.marble.s
		longest = maxf(longest, stuck)
		places[game.way.place()] = true
		var now: Color = game.get_node("%WorldEnvironment").environment.background_color
		sudden = maxf(sudden, Vector3(now.r - sky.r, now.g - sky.g, now.b - sky.b).length())
		sky = now
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
	game.pad.reset()
	game.set_physics_process(true)
	_check(places.size() == MarblePlaces.ALL.size(), "the bot rolls through all %d places (%.0f s, %d gates)" % [places.size(), time, game.leg])
	_check(longest < 40.0, "and never gets stuck (%.0f s at most)" % longest)
	_check(sudden < 0.02, "the sky changes gradually (%.3f)" % sudden)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 60, "old pieces are cleared away (%d nodes more)" % (int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes))


func _roll(game: TinMarble, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		game.step(1.0 / 60.0)


func _test_boxer() -> void:
	var game: TinBoxer = _console.cartridge
	var pad: GuardPad = _console.pad
	var bout := game.bout
	await _physics(200)
	_check(game.state == TinBoxer.State.MENU and bout.mood != Bout.Mood.COMING, "two boxers are at it behind the title")
	_check_menus_fit(game.get_node("%BoxerHud"))
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	_check(game.bolts == TinBoxer.BOLTS and game.wins == 0 and bout.health == bout.most_health, "START begins with all bolts and the first boxer")

	# the slide has three places, a tap jumps to one
	for i in 3:
		_touch(1, pad.guard.get_global_rect().get_center() + Vector2((i - 1) * 90.0, 0) * pad.guard.get_global_transform().get_scale(), true)
		await _frames(2)
		_check(pad.guard.place == i - 1, "a tap puts the guard at place %d (%d)" % [i - 1, pad.guard.place])
		_touch(1, Vector2.ZERO, false)
	await _frames(30)
	_check(pad.guard.place == 1 and absf(pad.guard.value - 1.0) < 0.02, "it stays where it was put")
	_touch(1, _middle(pad.guard) + Vector2(60, 0), true)
	_drag(1, _middle(pad.guard) + Vector2(-70, 0))
	await _frames(2)
	_check(pad.guard.place == -1, "and can be dragged across")
	_touch(1, Vector2.ZERO, false)
	_press_key(KEY_S, true)
	await _frames(3)
	_press_key(KEY_S, false)
	_check(pad.guard.place == 0, "keys move it too")
	_box(game, 0.05)
	_check(bout.guard == 0, "the lid follows")

	# a blow is announced, and a guard at the right side stops it
	seed(4)
	var bolts := game.bolts
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return bout.mood == Bout.Mood.AIMING)
	_check(bout.length > 0.9 and bout.to_come() == bout.count, "the first blow is announced for long (%.2f s)" % bout.length)
	while not bout.mood in [Bout.Mood.OPEN]:
		if bout.mood == Bout.Mood.AIMING:
			pad.guard._go(bout.side)
		game.step(1.0 / 60.0)
	_check(game.bolts == bolts and game.points > 0, "blocked blows cost nothing and give points")
	_check(bout.length > 2.0, "then it stands open (%.1f s)" % bout.length)
	bout.cover = 1
	var health := bout.health
	_tap(pad.left)
	_box(game, 0.1)
	_check(bout.health == health - 1.0 and bout.streak == 1, "a punch at the open cheek hits")
	_box(game, 0.2)
	bout.cover = -1
	_tap(pad.left)
	_box(game, 0.1)
	_check(bout.health == health - 1.0 and bout.streak == 0, "the covered one doesn't")
	_box(game, 0.2)
	_tap(pad.right)
	_box(game, 0.03)
	_check(not bout.is_guard_up(), "there is no guard while a glove is out")

	# the wrong side
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return bout.mood == Bout.Mood.AIMING)
	pad.guard._go(-1 if bout.side >= 0 else 1)
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return bout.mood != Bout.Mood.AIMING and bout.mood != Bout.Mood.STRIKING)
	_check(game.bolts == bolts - 1, "a blow that gets through costs a bolt")

	# a feint changes sides and says so
	var tricky := Bout.new()
	var turns := [0]
	tricky.setup(3)
	tricky.feinted.connect(func(_side: int) -> void: turns[0] += 1)
	var left_after := 9.0
	for i in 60 * 60:
		var side := tricky.side
		var was_aiming := tricky.mood == Bout.Mood.AIMING
		tricky.step(1.0 / 60.0)
		if was_aiming and tricky.mood == Bout.Mood.AIMING and tricky.side != side:
			left_after = minf(left_after, tricky.length)
	_check(turns[0] > 3 and left_after >= 0.38, "a feint leaves time to change over (%d, at least %.2f s)" % [turns[0], left_after])

	# knocked out, and on to the next
	bout._enter(Bout.Mood.OPEN, 3.0)
	bout.health = 1.0
	bout.cover = 1
	_tap(pad.left)
	_box(game, 0.2)
	_check(bout.mood == Bout.Mood.FLOORED and game.wins == 1, "the last hit is a knockout")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.phase == TinBoxer.Phase.DRIVING)
	_check(game.bolts == bolts, "a win brings bolts back")
	var time := 0.0
	while game.phase == TinBoxer.Phase.DRIVING and time < 9.0:
		game.step(1.0 / 60.0)
		time += 1.0 / 60.0
	_check(time < 4.0 and bout.number == 1 and bout.health > 1.0, "the wagon drives on to the next one (%.1f s)" % time)

	game.set_paused(true)
	_check(not game.is_simulating(), "START pauses")
	game.set_paused(false)
	game.bolts = 1
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return bout.mood == Bout.Mood.AIMING)
	pad.guard._go(-1 if bout.side >= 0 else 1)
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinBoxer.State.OVER)
	_check(game.state == TinBoxer.State.OVER and _console.save.best_of(&"tin_boxer") == game.points, "the last bolt ends it, the score is kept")
	game.set_physics_process(true)


# a bot boxes its way through all the places
func _test_bouts() -> void:
	var game: TinBoxer = _console.cartridge
	_check_places(BoxerPlaces.ALL, ["road", "ground", "sky", "ridge"])
	seed(5)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := BoxerBot.new()
	bot.reflex = 0.16
	bot.slip = 0.0
	bot.blind = 0.0
	bot.greed = 0.0
	var places := {}
	var foes := {}
	var time := 0.0
	var slow := 0
	var sudden := 0.0
	var nearest := INF
	var front := game.street._front
	var light := game.street._sun.light_color
	while time < 420.0 and (places.size() < BoxerPlaces.ALL.size() or foes.size() < Foes.ALL.size()):
		bot.think(game.bout, 1.0 / 60.0)
		game.pad.guard._go(bot.guard)
		if bot.punch != 0:
			game._punch(bot.punch)
		game.bolts = maxi(game.bolts, 2)
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		places[game.street.place()] = true
		foes[game.bout.foe.look] = true
		var now := game.street._sun.light_color
		sudden = maxf(sudden, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
		light = now
		if front != game.street._front:
			front = game.street._front
			nearest = minf(nearest, front - Street.CHUNK_WIDTH - game.street.distance)
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
	game.set_physics_process(true)
	_check(places.size() == BoxerPlaces.ALL.size() and foes.size() == Foes.ALL.size(), "the bot meets all %d boxers at %d places (%.0f s)" % [foes.size(), places.size(), time])
	_check(sudden < 0.02, "the light changes gradually (%.3f)" % sudden)
	_check(nearest > 12.0, "new ground is laid out of sight (%.0f units away)" % nearest)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 20, "nothing piles up")


func _box(game: TinBoxer, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		game.step(1.0 / 60.0)


func _test_fire() -> void:
	var game: TinFire = _console.cartridge
	var pad: PumpPad = _console.pad
	var hose := game.hose
	var blaze := game.blaze
	await _physics(200)
	_check(game.state == TinFire.State.MENU and hose.pressure > Hose.LOWEST, "somebody pumps behind the title")
	_check_menus_fit(game.get_node("%FireHud"))
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	_check(blaze.size == Blaze.SMALLEST and hose.wind == 0.0 and blaze.lost == 0, "START begins with a small house and no wind")

	# one stroke, one floor
	_touch(1, _middle(pad.left), true)
	_douse(game, 0.15)
	_check(absf(hose.height - (Hose.LOWEST + 1.0)) < 0.1, "a stroke lifts the water by a floor (%.2f)" % hose.height)
	_touch(2, _middle(pad.right), true)
	_touch(1, Vector2.ZERO, false)
	_douse(game, 0.15)
	_check(absf(hose.height - (Hose.LOWEST + 2.0)) < 0.15, "the other pedal by another one (%.2f)" % hose.height)
	_douse(game, 1.0)
	var held := hose.height
	_check(held > Hose.LOWEST + 1.7, "it stays up while a pedal is held (%.2f)" % held)
	_touch(2, Vector2.ZERO, false)
	_douse(game, 0.3)
	_check(hose.height < held - 0.5, "and sinks once both are let go")
	hose.pressure = 0.0
	hose.height = 0.0
	_tap(pad.right)
	_check(hose.pressure < 0.5, "the same pedal again does little (%.2f)" % hose.pressure)
	_touch(3, _middle(pad.left), true)
	var pumped := hose.pressure
	_drag(3, _middle(pad.right))
	_check(pad.right.is_held and not pad.left.is_held and hose.pressure > pumped + 0.9, "a thumb can roll from pedal to pedal")
	_touch(3, Vector2.ZERO, false)

	# the lever reaches the whole house, whatever the wind does
	for wind: float in [-1.0, 0.0, 1.0]:
		var probe := Hose.new()
		probe.setup(Blaze.LARGEST, wind)
		var ends := []
		for share: float in [-1.0, 1.0]:
			probe.pressure = Blaze.LARGEST.y - 1.0
			for i in 90:
				probe.step(1.0 / 60.0, share, Blaze.LARGEST.x, true)
			ends.append(probe.hit.x)
		_check(ends[0] < 0.4 and ends[1] > Blaze.LARGEST.x - 1.4, "every window can be reached with wind %d (%.1f to %.1f)" % [wind, ends[0], ends[1]])
	var fire_rect := pad.lever.get_global_rect()
	_touch(1, fire_rect.position + Vector2(fire_rect.size.x * 0.75, fire_rect.size.y * 0.6), true)
	await _frames(25)
	_touch(1, Vector2.ZERO, false)
	_douse(game, 0.4)
	_check(pad.lever.value > 0.5 and hose.aim > 1.4, "holding the right arrow turns the nozzle and stays where it is")

	# water puts fire out, without it the fire grows, climbs and eats the window
	var one := _burn_at(game, 1, 1, 0.5)
	one.has_person = true
	var points := game.points
	pad.lever.value = 0.0
	hose.aim = 1.0
	for i in 90:
		hose.pressure = 1.0
		game.step(1.0 / 60.0)
	_check(one.heat == 0.0 and one.wet > 0.5 and not one.is_gone, "water puts a fire out")
	_check(game.points == points + TinFire.FIRE_POINTS + TinFire.PERSON_POINTS and game.rescued == 1, "and whoever waved there is safe")
	_check(not blaze._light(one), "a wet window doesn't catch fire")
	seed(3)
	one = _burn_at(game, 0, 0, 0.3)
	hose.pressure = Hose.LOWEST
	hose.height = Hose.LOWEST
	_douse(game, 5.0)
	_check(one.heat > 0.7, "without water it grows (%.2f)" % one.heat)
	_douse(game, 9.0)
	_check(one.is_gone and blaze.lost >= 1, "and in the end the window is lost")
	var catches := [0]
	for run in 12:
		var wild := Blaze.new()
		wild.setup(6)
		wild.lit.connect(func(_one: Blaze.Pane) -> void: catches[0] += 1)
		wild.sparks = 0
		wild._light(wild.at(2, 2))
		for i in 60 * 14:
			wild.step(1.0 / 60.0, Vector2.ZERO, false)
	_check(catches[0] >= 24, "it spreads to its neighbours (%d from 12 fires)" % catches[0])
	var store := Blaze.new()
	store.setup(0)
	store.sparks = 0
	store.at(1, 1).has_paint = true
	store._light(store.at(1, 1))
	var burst := [0]
	store.burst.connect(func(_one: Blaze.Pane) -> void: burst[0] += 1)
	var fuse := 0.0
	while burst[0] == 0 and fuse < 20.0:
		store.step(1.0 / 60.0, Vector2.ZERO, false)
		fuse += 1.0 / 60.0
	_check(burst[0] == 1 and fuse > 4.0 and store.burning().size() == 5, "paint bursts after a while and lights all around (%.1f s)" % fuse)

	# saved, and on to the next (reset after the unattended burnout test above)
	blaze.lost = 0
	blaze.is_over = false
	blaze.sparks = 0
	game.phase = TinFire.Phase.FIGHTING
	game.state = TinFire.State.PLAYING
	for pane in blaze.windows:
		pane.heat = 0.0
	_douse(game, 0.05)
	_check(game.houses == 1 and game.phase == TinFire.Phase.CHEERING, "no fire left: the house is saved")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.phase == TinFire.Phase.DRIVING)
	var time := 0.0
	while game.phase == TinFire.Phase.DRIVING and time < 9.0:
		game.step(1.0 / 60.0)
		time += 1.0 / 60.0
	_check(time < 5.0 and blaze.windows.size() == 12 and blaze.lost == 0, "the engine drives on to a larger one (%.1f s)" % time)
	_check(absf(game._views[game._now].position.x) < 0.1, "which stands right in front of it (%.2f)" % game._views[game._now].position.x)

	game.set_paused(true)
	_check(not game.is_simulating(), "START pauses")
	game.set_paused(false)
	blaze.lost = blaze.limit
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinFire.State.OVER)
	_check(game.state == TinFire.State.OVER and _console.save.best_of(&"tin_fire") == game.points, "too many lost windows end it, the score is kept")
	game.set_physics_process(true)


# a bot saves houses in all the places
func _test_blazes() -> void:
	var game: TinFire = _console.cartridge
	_check_places(FirePlaces.ALL, ["road", "ground", "sky", "ridge"])
	seed(5)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := FireBot.new()
	bot.reflex = 0.15
	bot.haste = 0.16
	bot.shiver = 0.03
	bot.wit = 1.0
	bot.lapse = 0.0
	var places := {}
	var time := 0.0
	var slow := 0
	var sudden := 0.0
	var nearest := INF
	var strokes := [0]
	var fighting := 0.0
	game.hose.stroked.connect(func(_side: int, _good: bool) -> void: strokes[0] += 1)
	var front := game.street._front
	var light := game.street._sun.light_color
	while time < 500.0 and places.size() < FirePlaces.ALL.size():
		bot.think(game.blaze, game.hose, 1.0 / 60.0)
		game.pad.lever.value = bot.lever
		if bot.stroke != 0:
			game._pump(bot.stroke)
		game.pad.left._holders = {5: true} if bot.is_held else {}
		# this run is about the way, not about the end
		game.blaze.lost = mini(game.blaze.lost, 1)
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		fighting += 1.0 / 60.0 if game.phase == TinFire.Phase.FIGHTING else 0.0
		places[game.street.place()] = true
		var now := game.street._sun.light_color
		sudden = maxf(sudden, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
		light = now
		if front != game.street._front:
			front = game.street._front
			nearest = minf(nearest, front - Street.CHUNK_WIDTH - game.street.distance)
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
	game.pad.reset()
	game.set_physics_process(true)
	_check(places.size() == FirePlaces.ALL.size(), "the bot saves houses at all %d places (%d houses, %.0f s)" % [places.size(), game.houses, time])
	_check(strokes[0] / fighting < 2.0, "without pumping itself to death (%.1f strokes a second)" % (strokes[0] / fighting))
	_check(sudden < 0.02, "the light changes gradually (%.3f)" % sudden)
	_check(nearest > 12.0, "new ground is laid out of sight (%.0f units away)" % nearest)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 20, "nothing piles up")


func _douse(game: TinFire, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		game.step(1.0 / 60.0)


# this fire and no other
func _burn_at(game: TinFire, column: int, floor_number: int, heat: float) -> Blaze.Pane:
	game.blaze.sparks = 1
	game.blaze._next_spark = 999.0
	for one in game.blaze.windows:
		one.heat = 0.0
		one.wet = 0.0
		one.has_person = false
	var one := game.blaze.at(column, floor_number)
	one.heat = heat
	one.soot = 0.0
	return one


func _test_castle() -> void:
	var game: TinCastle = _console.cartridge
	var pad: SlingPad = _console.pad
	var siege := game.siege
	await _physics(240)
	_check(game.state == TinCastle.State.MENU and siege.units.size() > 0, "somebody defends the wall behind the title")
	_check_menus_fit(game.get_node("%CastleHud"))
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	_check(siege.wave == 0 and siege.gate == Siege.GATE and siege.load == Siege.Load.BOULDER, "START begins with a whole wall")

	# the sling
	var spot := pad.sling.global_position + SlingShot.REST
	_touch(1, spot, true)
	_check(not pad.sling.is_pulled, "a thumb on the pouch does nothing yet")
	_drag(1, spot + Vector2(SlingShot.REACH.x * 0.5, SlingShot.REACH.y * 0.5))
	_hold_wall(game, 0.2)
	var target := Siege.target_of(pad.sling.pull)
	_check(pad.sling.pull.is_equal_approx(Vector2(0.5, 0.5)) and target.x < -2.0 and absf(target.y - 11.6) < 0.2, "it throws the other way, further the further it is pulled (%.1f, %.1f)" % [target.x, target.y])
	_check(game.horde._rings[Siege.Load.BOULDER].visible and game.horde._rings[Siege.Load.BOULDER].position.distance_to(Horde.place(target, 0.1)) < 0.01, "a ring shows where it comes down")
	_touch(1, Vector2.ZERO, false)
	_check(siege.shots.size() == 1 and siege.shots[0].target.distance_to(target) < 0.01 and not pad.sling.is_pulled, "letting go throws")
	_hold_wall(game, 0.1)
	_check(not game.horde._rings[Siege.Load.BOULDER].visible, "and the ring is gone")
	_touch(1, spot + Vector2(0, 170), true)
	_check(pad.sling.pull.y > 0.7, "a thumb that lands low has pulled already (%.2f)" % pad.sling.pull.y)
	_drag(1, spot - Vector2(0, 20))
	_touch(1, Vector2.ZERO, false)
	_check(siege.shots.size() == 1 and game._waiting_left <= 0.0, "pushing it back up changes one's mind")
	_touch(1, spot, true)
	_drag(1, spot + Vector2(0, 80))
	_touch(1, Vector2.ZERO, false)
	_check(siege.shots.size() == 1 and game._waiting_left > 0.0, "too early: the shot waits")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game._waiting_left <= 0.0)
	_check(siege.shots.size() == 1 and siege.shots[0].clock < 0.05 and siege.reload > 1.0, "until the catapult is ready")
	for i in 3:
		_tap(pad.keys[i])
		_check(siege.load == i and pad.keys[i].is_chosen and not pad.keys[(i + 1) % 3].is_chosen, "key %d takes the %s" % [i + 1, SlingPad.WORDS[i]])
	for way: Vector2 in [Vector2(-3.0, 4.0), Vector2(4.6, 19.0), Vector2(0.0, 11.0)]:
		_check(Siege.target_of(Siege.pull_for(way)).distance_to(way) < 0.01, "every spot of the field can be reached %s" % way)

	# what helps against whom
	var results := {}
	for kind: Siege.Kind in Siege.SPECS:
		results[kind] = []
		for load: Siege.Load in Siege.LOADS:
			results[kind].append(_bombard(kind, load))
	_check(results[Siege.Kind.SOLDIER][Siege.Load.BOULDER] == 1 and results[Siege.Kind.RIDER][Siege.Load.PEBBLES] == 1, "one hit is enough for soldiers and riders")
	_check(results[Siege.Kind.SHIELD][Siege.Load.BOULDER] == 1 and results[Siege.Kind.SHIELD][Siege.Load.PEBBLES] > 6, "pebbles bounce off shields, a boulder breaks them")
	for kind: Siege.Kind in Siege.WOODEN:
		_check(results[kind][Siege.Load.PEBBLES] > 6 and results[kind][Siege.Load.BOULDER] in [3, 4, 5], "wood takes a few boulders, pebbles do nothing %s" % [results[kind]])
	var burnt := _empty_siege()
	burnt._enter(Siege.Kind.TOWER, 0.0)
	burnt.units[0].d = 15.0
	burnt.load = Siege.Load.POT
	burnt.fling(Siege.pull_for(Vector2(0, 14)))
	for i in 60 * 11:
		burnt.step(1.0 / 60.0)
	var lost := burnt.units[0].most - burnt.units[0].health if not burnt.units.is_empty() else INF
	_check(lost > float(Siege.LOADS[Siege.Load.BOULDER].harm) * 2.0, "one pot does more than two boulders, if it gets the time (%.1f)" % lost)
	var crowd := _empty_siege()
	for x: float in [-1.8, -0.6, 0.6, 1.8]:
		crowd._enter(Siege.Kind.SOLDIER, x)
	for unit in crowd.units:
		unit.d = 12.0
		unit.pace = 0.0
	var felled := [0]
	crowd.landed.connect(func(_shot: Siege.Shot, count: int) -> void: felled[0] = count)
	crowd.load = Siege.Load.PEBBLES
	crowd.fling(Siege.pull_for(Vector2(0, 12)))
	for i in 120:
		crowd.step(1.0 / 60.0)
	_check(felled[0] == 4, "pebbles hit a whole row (%d)" % felled[0])

	# at the wall
	var harms := {}
	for kind: Siege.Kind in Siege.SPECS:
		var one := _empty_siege()
		one._enter(kind, 0.0)
		one.units[0].d = 1.5
		for i in 60 * 6:
			one.step(1.0 / 60.0)
		harms[kind] = Siege.GATE - one.gate
	_check(harms.values().all(func(harm: float) -> bool: return harm > 5.0) and harms[Siege.Kind.RAM] > harms[Siege.Kind.SHIELD] * 2.0, "everybody harms the wall, the ram most of all %s" % harms)
	siege.units.clear()
	siege.gate = 52.0
	_hold_wall(game, 1.0)
	_check(game.rampart._blocks.filter(func(block: MeshInstance3D) -> bool: return block.visible).size() == 6, "the blocks on the edge show what is left of it")

	# after a wave
	siege.is_resting = false
	siege._queue.clear()
	siege.units.clear()
	var before := game.field.distance
	game.step(1.0 / 60.0)
	_check(siege.wave == 1 and is_equal_approx(siege.gate, 52.0 + Siege.REPAIR) and game.phase == TinCastle.Phase.ROLLING, "a wave is over: the wall is mended and the castle rolls on")
	var time := 0.0
	while game.phase == TinCastle.Phase.ROLLING and time < 9.0:
		game.step(1.0 / 60.0)
		time += 1.0 / 60.0
	_check(time < 4.0 and absf(game.field.distance - before - TinCastle.SHORT_WAY) < 0.1 and siege.units.is_empty(), "nobody comes until it stands again (%.1f s)" % time)
	_tap(pad.keys[0])
	game.set_paused(true)
	_tap(pad.keys[1])
	_check(not game.is_simulating() and siege.load == Siege.Load.BOULDER, "START pauses, the keys too")
	game.set_paused(false)
	siege.gate = 0.0
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinCastle.State.OVER)
	_check(game.state == TinCastle.State.OVER and _console.save.best_of(&"tin_castle") == game.points, "a broken wall ends it, the score is kept")
	game.set_physics_process(true)


# a bot holds the wall in all the places
func _test_sieges() -> void:
	var game: TinCastle = _console.cartridge
	_check_places(CastlePlaces.ALL, ["road", "ground", "sky"])
	seed(4)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := CastleBot.new()
	bot.reflex = 0.15
	bot.haste = 0.3
	bot.shiver = 0.1
	bot.lead = 1.0
	bot.muddle = 0.0
	var places := {}
	var kinds := {}
	var time := 0.0
	var slow := 0
	var sudden := 0.0
	var nearest := INF
	var most := 0
	var front := game.field._front
	var light := game.field._sun.light_color
	while time < 600.0 and places.size() < CastlePlaces.ALL.size():
		bot.think(game.siege, 1.0 / 60.0)
		game.pad.sling.pull = bot.pull
		if bot.is_letting_go:
			game._choose(bot.wanted)
			game._let_go(bot.pull)
		# this run is about the way, not about the end
		game.siege.gate = maxf(game.siege.gate, 40.0)
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		places[game.field.place()] = true
		most = maxi(most, game.siege.units.size())
		for unit in game.siege.units:
			kinds[unit.kind] = true
		var now := game.field._sun.light_color
		sudden = maxf(sudden, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
		light = now
		if front != game.field._front:
			front = game.field._front
			nearest = minf(nearest, front - CastleField.CHUNK_LENGTH - game.field.distance)
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
	game.pad.reset()
	game.set_physics_process(true)
	_check(places.size() == CastlePlaces.ALL.size(), "the bot holds the wall at all %d places (%d waves, %.0f s)" % [places.size(), game.siege.wave, time])
	_check(kinds.size() == Siege.SPECS.size(), "against everybody there is (up to %d at once)" % most)
	_check(sudden < 0.02, "the light changes gradually (%.3f)" % sudden)
	_check(nearest > 32.0, "new ground is laid out of sight (%.0f units away)" % nearest)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 60, "nothing piles up (%d nodes more)" % (int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes))


func _hold_wall(game: TinCastle, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		game.step(1.0 / 60.0)


# nobody comes by themselves
func _empty_siege() -> Siege:
	var siege := Siege.new()
	siege.reset()
	siege.is_held = true
	return siege


# shots of one kind until one of a kind falls
func _bombard(kind: Siege.Kind, load: Siege.Load) -> int:
	var siege := _empty_siege()
	siege._enter(kind, 0.0)
	siege.units[0].pace = 0.0
	siege.units[0].d = 12.0
	siege.load = load
	var shots := 0
	while not siege.units.is_empty() and shots < 7:
		if siege.fling(Siege.pull_for(Vector2(0, 12))):
			shots += 1
		siege.step(1.0 / 60.0)
	return shots


func _test_beat() -> void:
	var game: TinBeat = _console.cartridge
	var pad: DrumPad = _console.pad
	var line := game.line
	await _physics(300)
	_check(game.state == TinBeat.State.MENU and line.hits > 0, "somebody drums behind the title")
	_check_menus_fit(game.get_node("%BeatHud"))
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	_check(line.number() == 0 and line.marchers() == int(Drumline.START) and line.time < -2.0, "START counts in first")

	# the drums
	var struck: Array[int] = []
	pad.struck.connect(func(column: int) -> void: struck.append(column))
	var deck := pad.get_global_rect()
	for i in Drumline.COLUMNS:
		_touch(i, pad.drums[i].get_global_rect().get_center(), true)
	_check(struck == [0, 1, 2, 3], "four thumbs strike four drums at once %s" % [struck])
	for i in Drumline.COLUMNS:
		_touch(i, Vector2.ZERO, false)
	struck.clear()
	for i in Drumline.COLUMNS:
		_tap_at(Vector2(deck.position.x + deck.size.x * (i + 0.9) / 4.0, deck.end.y - 20.0))
	_check(struck == [0, 1, 2, 3], "a whole quarter of the deck belongs to each %s" % [struck])
	struck.clear()
	_press_key(KEY_J, true)
	await _frames(2)
	_press_key(KEY_J, false)
	_check(struck == [2], "keys strike too")
	# input-wiring taps above legitimately drain the tighter parade, so restore before timing checks
	line.parade = Drumline.START
	line.is_over = false
	line.streak = 0
	var picture: SubViewportContainer = _main.get_node("%SubViewportContainer")
	var off := 0.0
	for i in Drumline.COLUMNS:
		var tip := picture.get_global_transform() * game.barrel.get_viewport().get_camera_3d().unproject_position(BarrelView.tip(i))
		off = maxf(off, absf(tip.x - pad.drums[i].get_global_rect().get_center().x))
	_check(off < 14.0, "every lane ends right above its drum (%.0f px off)" % off)

	# visual timing cues: count-in, lane deltas, DrumPad approach rings & BeatHud strike-line/offset meter
	var beat_hud: BeatHud = game.get_node("%BeatHud")
	var beat_sec := 60.0 / Drumline.bpm_of(0)
	line.time = -3.5 * beat_sec
	var ci_1 := line.count_in_beat(TinBeat.COUNT_IN)
	line.time = -0.2 * beat_sec
	var ci_4 := line.count_in_beat(TinBeat.COUNT_IN)
	line.time = 0.1
	var ci_0 := line.count_in_beat(TinBeat.COUNT_IN)
	_check(ci_1 == 1 and ci_4 == 4 and ci_0 == 0, "count_in_beat counts 1..4 cleanly before beat 0 (%d, %d, %d)" % [ci_1, ci_4, ci_0])
	_pins(line, [[0, 1.0], [2, 1.2]])
	line.time = 0.98
	game._show(1.0 / 60.0)
	var deltas := line.lane_deltas()
	_check(pad._active and is_equal_approx(deltas[0], 0.02) and is_equal_approx(deltas[2], 0.22) and deltas[1] == INF
			and is_equal_approx(pad._deltas[0], 0.02),
			"DrumPad receives exact per-lane arrival deltas for approach rings & PERFECT rim glow")
	line.strike(0)
	_check(pad._hit_flash[0] > 0.0 and pad._hit_perfect[0] and is_equal_approx(beat_hud._receptors.last_off, -0.02),
			"PERFECT hit triggers gold DrumPad flash and plots exact timing offset on BeatHud meter")
	var bad_beat_loc := []
	for lang: StringName in Loc.LANGUAGES:
		_console.set_language(lang)
		for key: StringName in [&"beat_hint_line", &"beat_hint_match", &"beat_perfect", &"beat_early", &"beat_late", &"beat_missed", &"beat_stray", &"beat_menu_mobile", &"beat_menu_desktop"]:
			if not PixelFont.supports(Loc.t(key)):
				bad_beat_loc.append("%s:%s" % [lang, key])
	_console.set_language(&"en")
	_check(bad_beat_loc.is_empty(), "all BEAT BOXX timing labels use PixelFont in every language %s" % [bad_beat_loc])
	await _frames(2)
	_check_hud_in_bounds(beat_hud)

	# in time, early, late, too late
	var grades := []
	line.hit.connect(func(_pin: Drumline.Pin, grade: Drumline.Grade, by: float) -> void: grades.append([grade, signf(by)]))
	_pins(line, [[0, 1.0], [1, 2.0], [2, 3.0]])
	line.streak = 0
	var points := line.points
	for at: float in [1.01, 1.9, 3.1]:
		line.time = at
		line.strike(roundi(at) - 1)
	_check(grades == [[Drumline.Grade.PERFECT, 1.0], [Drumline.Grade.GOOD, -1.0], [Drumline.Grade.GOOD, 1.0]], "in time is perfect, a bit off still counts %s" % [grades])
	_check(line.points - points == 40 and line.streak == 3, "and pays less")
	_pins(line, [[0, 1.0], [0, 1.2]])
	line.time = 1.09
	line.strike(0)
	_check(line.pins[0].is_hit and not line.pins[1].is_done, "of two pins the first one is meant")
	var parade := line.parade
	line.strike(3)
	_check(line.streak == 0 and is_equal_approx(parade - line.parade, Drumline.STRAY_COST), "a stroke where nothing is costs a little and the streak")
	parade = line.parade
	line.time = 1.32
	line.step(0.02)
	_check(line.misses == 1 and line.pins[1].is_done and is_equal_approx(parade - line.parade, Drumline.MISS_COST), "a missed pin costs more")
	line.strike(0)
	_check(not line.pins[1].is_hit, "and cannot be struck any more")
	line.streak = Drumline.STREAK_STEP * 2 - 1
	_pins(line, [[1, 1.0]])
	line.time = 1.0
	points = line.points
	line.strike(1)
	_check(line.points - points == 60, "a long row pays up to %d times as much" % Drumline.MOST_TIMES)

	# who marches along
	line.parade = 5.01
	_pins(line, [[1, 1.0]])
	line.time = 1.0
	line.strike(0)
	_check(line.marchers() == 5, "somebody loses heart")
	line.parade = 4.99
	line.strike(1)
	_check(line.marchers() == 6, "and comes back to good drumming")
	game._show(0.5)
	var seen := game.parade._all.filter(func(one: Parade.Musician) -> bool: return one.is_with).size()
	_check(seen == 6, "the street shows as many (%d)" % seen)

	# what the barrel asks for
	var few := _verse_pins(0)
	var many := _verse_pins(12)
	_check(few.size() < many.size() * 0.5 and few.size() >= Tunes.BARS * 2, "verses get denser (%d, %d pins)" % [few.size(), many.size()])
	var first := few.filter(func(pin: Drumline.Pin) -> bool: return pin.beat < 16.0)
	_check(first.all(func(pin: Drumline.Pin) -> bool: return pin.column == int(pin.beat / 4.0)), "the first bars show one drum after the other")
	var crowded := 0
	for i in range(2, many.size()):
		crowded += int(many[i].time - many[i - 2].time < 0.01)
	_check(crowded == 0, "never more than two at once")
	_check(Drumline.bpm_of(30) > Drumline.bpm_of(10) + 60.0, "and faster without end")

	# the tunes
	var wrong := []
	for tune in Tunes.ALL.size():
		var chords: Array = Tunes.ALL[tune].chords
		var bars := Tunes.melody(tune)
		for bar in Tunes.BARS:
			for note: Array in bars[bar]:
				if note[0] % 4 == 0 and bar < Tunes.BARS - 1 and not posmod(note[1] - chords[bar], 7) in [0, 2, 4]:
					wrong.append([tune, bar])
		if posmod(bars[-1][-1][1], 7) != 0:
			wrong.append(tune)
	_check(wrong.is_empty() and Tunes.ALL.size() == BeatPlaces.ALL.size(), "every place has a tune that fits its chords and comes home %s" % [wrong])
	var loudest := 0.0
	var level := -INF
	var hurt := _level_of(_console.audio._sounds[&"hurt"]) + AudioSynth.MIX[&"hurt"] + AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"SFX"))
	for tune in Tunes.ALL.size():
		var frames := MusicPlayer.render(Tunes.notes(tune, 0, 0.6), 2.4)
		for frame in frames:
			loudest = maxf(loudest, absf(frame.x))
		level = maxf(level, _level_of(frames) + AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")))
	_check(loudest < MusicPlayer.PEAK and level <= hurt - 12.0, "music is unclipped and 12 db below hurt (peak %.2f, %.1f and %.1f db)" % [loudest, level, hurt])

	# the clock and the music
	game.set_physics_process(true)
	game.has_music = true
	game.state = TinBeat.State.OVER
	game.start_run()
	var music := _console.audio.music
	var began := Time.get_ticks_msec()
	var gaps: Array[float] = []
	while Time.get_ticks_msec() - began < 1500:
		OS.delay_msec(12)
		await physics_frame
		if Time.get_ticks_msec() - began > 700:
			gaps.append(absf(music.time() - line.time))
	gaps.sort()
	# a busy machine may stall for a moment, so not the worst one
	var apart := gaps[gaps.size() / 2]
	_check(music.is_playing() and apart < 0.04, "the barrel turns with what can be heard (%.0f ms apart)" % (apart * 1000.0))
	game.set_paused(true)
	var stood := line.time
	await _physics(5)
	_check(line.time == stood and not music.is_playing(), "START stops both")
	game.set_paused(false)
	_check(line.time < stood and music.is_playing(), "and afterwards it steps back a little")
	game.has_music = false
	music.clear()

	# the end
	game.set_physics_process(false)
	line.points = 777
	line.parade = 0.1
	line.strike(0)
	_check(game.phase == TinBeat.Phase.SCATTERED and not music.is_playing(), "with nobody left the music stops")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinBeat.State.OVER)
	_check(game.state == TinBeat.State.OVER and _console.save.best_of(&"tin_beat") == 777, "that ends it, the score is kept")
	game.set_physics_process(true)

	# sound that comes late
	await _insert(&"home")
	await _insert(&"tin_beat")
	game = _console.cartridge
	game.set_physics_process(false)
	game.start_sync()
	_check(game.state == TinBeat.State.SYNC, "SYNC listens")
	for i in LagMeter.COUNT + LagMeter.WARM_UP:
		game._sync_time = i * LagMeter.BEAT + (0.5 if i == 5 else 0.18)
		_tap_at(_console.pad.drums[i % 4].get_global_rect().get_center())
	_check(absf(_console.save.lag - 0.18) < 0.001 and absf(SaveData.new(_save_path).lag - 0.18) < 0.001, "it finds out how late the sound is, one slip does no harm (%.2f s)" % _console.save.lag)
	_press_key(KEY_ENTER, true)
	_press_key(KEY_ENTER, false)
	await _frames(2)
	_check(game.state == TinBeat.State.MENU, "and goes back to the title")
	_console.save.lag = 0.0
	game.set_physics_process(true)


# a bot marches through all the places
func _test_marches() -> void:
	var game: TinBeat = _console.cartridge
	_check_places(BeatPlaces.ALL, ["road", "ground", "sky", "ridge"])
	seed(6)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := BeatBot.new()
	bot.jitter = 0.015
	bot.blind = 0.0
	bot.hand = 0.05
	bot.reading = 50.0
	var places := {}
	var time := 0.0
	var slow := 0
	var sudden := 0.0
	var nearest := INF
	var most := 0
	var front := game.street._front
	var light := game.street._sun.light_color
	while time < 420.0 and places.size() < BeatPlaces.ALL.size():
		bot.think(game.line, 1.0 / 60.0)
		for column in bot.strokes:
			game._strike(column)
		var began := Time.get_ticks_usec()
		game.step(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		places[game.street.place()] = true
		most = maxi(most, game.barrel._pins.filter(func(pin: MeshInstance3D) -> bool: return pin.visible).size())
		var now := game.street._sun.light_color
		sudden = maxf(sudden, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
		light = now
		if front != game.street._front:
			front = game.street._front
			nearest = minf(nearest, front - Street.CHUNK_WIDTH - game.street.distance)
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
	game.set_physics_process(true)
	_check(places.size() == BeatPlaces.ALL.size(), "the parade comes through all %d places (%d verses, %.0f s)" % [places.size(), game.line.number() + 1, time])
	_check(game.line.marchers() == Drumline.MOST and game.line.misses == 0, "good drumming brings everybody along (%d, %d missed)" % [game.line.marchers(), game.line.misses])
	_check(most < BarrelView.PINS, "there are pins enough (%d)" % most)
	_check(sudden < 0.02, "the light changes gradually (%.3f)" % sudden)
	_check(nearest > 12.0, "new ground is laid out of sight (%.0f units away)" % nearest)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 20, "nothing piles up")


# only these pins, as [column, time]
func _pins(line: Drumline, list: Array) -> void:
	line.pins.clear()
	for entry: Array in list:
		var pin := Drumline.Pin.new()
		pin.column = entry[0]
		pin.time = entry[1]
		pin.beat = line.beat_at(pin.time)
		line.pins.append(pin)


func _verse_pins(number: int) -> Array[Drumline.Pin]:
	var line := Drumline.new()
	line.reset(0, 0.0)
	var verse := Drumline.Verse.new()
	verse.number = number
	verse.bpm = Drumline.bpm_of(number)
	line._fill(verse)
	return line.pins


func _level_of(frames: PackedVector2Array) -> float:
	var energy := 0.0
	for frame in frames:
		energy += frame.x * frame.x
	return linear_to_db(sqrt(energy / frames.size()))


func _tap_at(at: Vector2) -> void:
	_touch(0, at, true)
	_touch(0, at, false)


class TestStore extends StoreLink:
	var asked := 0

	func open() -> void:
		priced.emit("Rp 49.000")

	func buy() -> void:
		asked += 1

	func restore() -> void:
		asked += 1


class TestAds extends AdLink:
	signal closed
	var shown := 0
	var is_loaded := true

	func is_ready() -> bool:
		return is_loaded

	func show_ad() -> void:
		shown += 1
		await closed


# all 21 games free & unlocked; ad plays immediately on eject after >= 60s active play, removable via No Ads
func _test_shop() -> void:
	var shop := _console.shop
	_check(shop.store.get_script() == StoreLink and not shop.ads.is_ready() and not shop.is_owned, "without the plugins the shop is closed and there are no ads")
	_check(ShopConfig.AD_UNITS.values().all(func(unit: String) -> bool: return unit.begins_with("ca-app-pub-")), "every platform has an ad unit")
	_check(ShopConfig.APP_IDS.Android.begins_with("ca-app-pub-") and "~" in ShopConfig.APP_IDS.Android
			and AdMobLink.unit_for(&"eject", true, "Android").begins_with(ShopConfig.TEST_PUBLISHER)
			and AdMobLink.unit_for(&"game_over", true, "Android").begins_with(ShopConfig.TEST_PUBLISHER)
			and AdMobLink.unit_for(&"eject", false, "Android") == "ca-app-pub-4245861986187797/1342532363"
			and AdMobLink.unit_for(&"game_over", false, "Android") == "ca-app-pub-4245861986187797/7489655232"
			and AdMobLink.unit_for(&"eject", false, "Android") != AdMobLink.unit_for(&"game_over", false, "Android")
			and ResourceLoader.exists(AdMobLink.API + "InterstitialAdLoader.gd")
			and ResourceLoader.exists(AdMobLink.API + "listeners/OnInitializationCompleteListener.gd"),
			"AdMob plugin installed with test IDs in debug and distinct eject/game_over IDs in release")
	shop.buy()
	_check(not shop.is_waiting and not shop.is_owned, "a closed shop sells nothing")

	# AdBreaks: 60s eject rule + 3x short-play eject rule + 3x game-over rule, delta clamping & resets
	var breaks := AdBreaks.new()
	_check(is_equal_approx(AdBreaks.EJECT_MIN_PLAY, 60.0) and AdBreaks.EJECT_AD_COUNT == 3 and AdBreaks.GAME_OVER_AD_COUNT == 3,
			"ad thresholds are 60s eject, 3 short ejects, and 3 game overs")
	_check(not breaks.take_eject(true) and breaks.short_ejects == 0 and not breaks.take_game_over(true),
			"opening without playing shows no ad and does not count as a short eject")
	for _i in 239:
		breaks.add_play_time(0.25)
	_check(not breaks.can_show_on_eject() and not breaks.take_eject(true) and breaks.short_ejects == 1,
			"1st under-60s eject shows no ad and counts 1/3")
	breaks.add_play_time(0.25)
	_check(not breaks.take_eject(true) and breaks.short_ejects == 2,
			"2nd under-60s eject shows no ad and counts 2/3")
	breaks.add_play_time(0.25)
	breaks.record_game_over()
	_check(breaks.can_show_on_eject() and breaks.take_eject(true) and breaks.short_ejects == 0 and breaks.game_overs == 0 and is_equal_approx(breaks.play_time, 0.0),
			"3rd under-60s eject triggers ad once and resets all counters")
	breaks.add_play_time(100.0)
	_check(is_equal_approx(breaks.play_time, 0.25), "huge frame delta is clamped safely")
	breaks.reset_play_time()
	for _i in 240:
		breaks.add_play_time(0.25)
	_check(breaks.can_show_on_eject() and breaks.take_eject(true) and not breaks.take_eject(true), "60s active play triggers ad on eject once and resets")
	for _i in 240:
		breaks.add_play_time(0.25)
	_check(not breaks.take_eject(false) and not breaks.take_eject(true), "unready ad is skipped and does not linger")
	breaks.add_play_time(0.25)
	breaks.take_eject(true)
	breaks.record_game_over()
	breaks.record_game_over()
	_check(not breaks.is_game_over_ad_pending() and not breaks.take_game_over(true), "first 2 game overs show no ad")
	breaks.record_game_over()
	breaks.add_play_time(0.25)
	_check(breaks.is_game_over_ad_pending() and breaks.take_game_over(true) and breaks.game_overs == 0 and breaks.short_ejects == 0 and is_equal_approx(breaks.play_time, 0.0),
			"3rd game over triggers ad once and resets all counters")
	breaks.record_game_over()
	breaks.record_game_over()
	breaks.record_game_over()
	_check(not breaks.take_game_over(false) and not breaks.is_game_over_ad_pending() and breaks.game_overs == 0,
			"unready 3rd game-over ad is skipped and resets counter")
	breaks.record_game_over()
	breaks.record_game_over()
	for _i in 240:
		breaks.add_play_time(0.25)
	_check(breaks.take_eject(true) and breaks.game_overs == 0 and breaks.short_ejects == 0 and is_equal_approx(breaks.play_time, 0.0),
			"eject ad resets all counters so next death does not double-ad")

	# zero premium/locked games: every game (including former special games) is playable for free
	var store := TestStore.new()
	var ads := TestAds.new()
	shop.use(store, ads)
	_check(Cartridges.special().is_empty(), "no games are marked premium/special anymore")
	_check(Cartridges.GAMES.all(func(game: Dictionary) -> bool: return _console.may_play(game.id)), "all 21 games are playable without purchase")
	var home: Home = _console.cartridge
	if home.is_booting:
		home.press_start()
	var hud: HomeHud = home.get_node("%HomeHud")
	_check(hud._menu.find_children("*", "Button", true, false).is_empty(), "shelf footer has no PLAY or sound buttons")
	home.choose(Cartridges.GAMES.size() - 1)
	await _frames(3)
	_check(not home.is_locked(Cartridges.GAMES[-1]) and hud._best.text.begins_with("BEST "), "PATCH BOXX is unlocked and shows BEST score on the shelf")
	_check(home._shelf._items[-1].lock == null, "shelf cartridge has no padlock mesh")
	home.choose(0)
	await _frames(3)
	_check(hud._best.text.begins_with("BEST "), "first game shows its best score")

	# former special game (KITE BOXX / PATCH BOXX) starts directly via difficulty picker without Offer
	await _insert(&"tin_patch")
	_check(_console.cartridge.get("state") == 0, "PATCH BOXX demo runs")
	_console.press_start()
	await _frames(2)
	_check(not _console._offer.visible and _console._picker.visible, "START opens difficulty picker directly (no premium gate)")
	_console.press_start()
	await _frames(2)
	_check(_console.cartridge.get("state") == 1 and ads.shown == 0, "game starts immediately with no ad")
	# ejecting after < 60s shows no ad
	_console.breaks.add_play_time(0.25)
	_console.eject()
	await _wait_swap()
	_check(ads.shown == 0 and _console.cartridge is Home, "ejecting under 60s shows no ad")

	# No Ads offer (opened from Home strip REMOVE ADS pill) fits smallest picture in pixel font across languages
	home = _console.cartridge as Home
	hud = home.get_node("%HomeHud")
	# All 9 languages: system locale detection, reminder messages, and Home strip pill fit
	_check(Loc.system_language("en_US") == &"en" and Loc.system_language("id_ID") == &"id"
			and Loc.system_language("in_ID") == &"id" and Loc.system_language("es_MX") == &"es"
			and Loc.system_language("pt_BR") == &"pt" and Loc.system_language("fr_FR") == &"fr"
			and Loc.system_language("de_DE") == &"de" and Loc.system_language("ru_RU") == &"ru"
			and Loc.system_language("zh-Hans-CN") == &"zh" and Loc.system_language("ja_JP") == &"ja"
			and Loc.system_language("it_IT") == &"en",
			"Loc.system_language maps device locales and falls back to English")
	var fresh_save := SaveData.new("user://smoke_fresh_lang_%d.cfg" % OS.get_process_id())
	_check(fresh_save.language == Loc.system_language(), "fresh SaveData defaults to device system language")
	var bad_pill := []
	var bad_rem := []
	for pair: Array in [
		[&"en", "REMOVE ADS"], [&"id", "HILANGKAN IKLAN"], [&"es", "QUITAR ANUNCIOS"],
		[&"pt", "REMOVER ANÚNCIOS"], [&"fr", "RETIRER PUBS"], [&"de", "WERBUNG WEG"],
		[&"ru", "УБРАТЬ РЕКЛАМУ"], [&"zh", "去除广告"], [&"ja", "広告を削除"],
	]:
		_console.set_language(pair[0])
		if hud._no_ads.text != pair[1] or not PixelFont.supports(hud._no_ads.text) or hud._no_ads.get_combined_minimum_size().x > PsxScreen.HUD_SIZE.x - 100.0:
			bad_pill.append("%s:%s(%.0f)" % [pair[0], hud._no_ads.text, hud._no_ads.get_combined_minimum_size().x])
		var msg := _console.reminder.pick_message(pair[0], "RALLY BOXX", 0)
		var gmsg := _console.reminder.pick_message(pair[0], "RALLY BOXX", 3)
		if msg.is_empty() or not ("RALLY BOXX" in gmsg):
			bad_rem.append(pair[0])
	_console.set_language(&"en")
	_check(bad_pill.is_empty(), "shelf pill fits strip in all 9 languages %s" % [bad_pill])
	_check(bad_rem.is_empty(), "12h reminder messages exist in all 9 languages %s" % [bad_rem])
	_console.show_offer()
	await _frames(2)
	var offer := _console._offer
	_check(offer.visible and offer._buy.text == "BUY  Rp 49.000", "NO ADS offer opens with store price (%s)" % offer._buy.text)
	var bad_offer := []
	for lang: StringName in Loc.LANGUAGES:
		_console.set_language(lang)
		offer._localize()
		var need := offer._column.get_combined_minimum_size()
		if need.x > PsxScreen.HUD_SIZE.x or need.y > PsxScreen.HUD_SIZE.y:
			bad_offer.append("%s size %s" % [lang, need])
		for control: Control in offer.find_children("*", "Control", true, false):
			if (control is Label or control is Button) and (control.get_theme_font("font") != PixelFont.get_font() or not PixelFont.supports(control.text)):
				bad_offer.append("%s glyph:%s" % [lang, control.text])
	_console.set_language(&"en")
	offer._localize()
	_check(bad_offer.is_empty(), "NO ADS offer fits smallest picture in pixel font %s" % [bad_offer])

	# buying & restoring No Ads
	_tap_at(_on_picture(offer._buy))
	await _frames(2)
	_check(store.asked == 1 and shop.is_waiting and offer._buy.disabled, "BUY asks the store once")
	shop.buy()
	_check(store.asked == 1, "and not twice")
	store.refused.emit("WAITING FOR PAYMENT")
	await _frames(2)
	_check(not shop.is_owned and offer._note.text == "WAITING FOR PAYMENT" and not offer._buy.disabled, "failed payment leaves ads active")
	_tap_at(_on_picture(offer._restore))
	_check(store.asked == 2 and shop.is_waiting, "a purchase can be restored")
	store.bought.emit()
	await _frames(2)
	_check(shop.is_owned and not offer.visible, "once paid, the offer closes")
	_check(SaveData.new(_save_path).is_owned, "the console remembers No Ads")
	hud = home.get_node("%HomeHud")
	_check(not hud._no_ads.visible, "the shelf hides NO ADS pill when owned")

	# owning No Ads skips eject ad even after >= 60s
	await _insert(&"tin_rally")
	_console.breaks.play_time = 65.0
	_console.eject()
	await _wait_swap()
	_check(ads.shown == 0 and _console.cartridge is Home, "owning No Ads skips eject ad even after >= 60s")

	# ToyStoreLink purchase is never persisted
	_console.save.is_owned = false
	_console.save.write()
	shop.use(ToyStoreLink.new(), TestAds.new())
	shop.is_owned = false
	shop.store.bought.emit()
	_check(shop.is_owned and not _console.save.is_owned and not SaveData.new(_save_path).is_owned, "what the toy store sells is not kept")

	# Eject ad triggers immediately after >= 60s active play (cumulative across restarts in same cartridge)
	shop.is_owned = false
	ads = TestAds.new()
	shop.use(TestStore.new(), ads)
	await _insert(&"tin_rally")
	_check(ads.shown == 0 and is_equal_approx(_console.breaks.play_time, 0.0), "fresh cartridge starts at 0s play time with no ad")
	var rally: TinRally = _console.cartridge
	# menu demo does NOT count as play time
	var before_menu_t := _console.breaks.play_time
	await _frames(6)
	_check(is_equal_approx(_console.breaks.play_time, before_menu_t), "title menu demo does not count toward 60s ad timer")
	rally.start_run()
	await _frames(6)
	_check(_console.breaks.play_time > 0.0, "active gameplay accumulates 60s ad timer (%.3f s)" % _console.breaks.play_time)
	# simulate 28s + restart + 33s (= 61s total in same cartridge) -> pause does NOT count
	_console.breaks.play_time = 28.0
	rally.set_paused(true)
	var paused_t := _console.breaks.play_time
	await _frames(6)
	_check(is_equal_approx(_console.breaks.play_time, paused_t), "paused time does not count toward 60s ad timer")
	rally.set_paused(false)
	rally._end_run()
	_console.press_start()
	await _frames(2)
	_console.press_start()
	await _frames(3)
	_check(ads.shown == 0 and _console.breaks.play_time >= 28.0, "restarting within cartridge shows no ad and keeps play time")
	_console.breaks.play_time = 61.0
	_console.eject()
	await _frames(3)
	_check(ads.shown == 1 and _console.is_held() and _console.cartridge.id == &"tin_rally", "ejecting after >= 60s shows ad immediately before returning to Home")
	ads.closed.emit()
	await _wait_swap()
	_check(ads.shown == 1 and _console.cartridge is Home and not _console.is_held(), "after ad closes, eject completes to Home shelf")

	# SETTINGS -> EJECT GAME after >= 60s also shows ad immediately
	await _insert(&"tin_kite")
	_console.open_settings()
	await _frames(2)
	_console.breaks.play_time = 60.0
	_console.eject_from_settings()
	await _frames(3)
	_check(ads.shown == 2 and _console.is_held() and _console.cartridge.id == &"tin_kite", "SETTINGS -> EJECT GAME after 60s shows ad immediately")
	ads.closed.emit()
	await _wait_swap()
	_check(ads.shown == 2 and _console.cartridge is Home and is_equal_approx(_console.breaks.play_time, 0.0), "eject completes to Home and resets timer")

	# 3x game over shows an ad immediately when the 3rd Game Over screen appears (even under 60s)
	_console.breaks.game_overs = 0
	await _insert(&"tin_rally")
	rally = _console.cartridge
	rally.start_run()
	rally._end_run()
	await _frames(3)
	_check(ads.shown == 2 and _console.breaks.game_overs == 1, "1st game over shows no ad")
	rally.start_run()
	rally._end_run()
	await _frames(3)
	_check(ads.shown == 2 and _console.breaks.game_overs == 2, "2nd game over shows no ad")
	rally.start_run()
	_console.breaks.play_time = 60.0
	rally._end_run()
	await _frames(4)
	_check(ads.shown == 3 and _console.is_held() and _console.breaks.game_overs == 0 and is_equal_approx(_console.breaks.play_time, 0.0),
			"3rd game over shows ad immediately and resets both counters")
	ads.closed.emit()
	await _settle_pad()
	_check(not _console.is_held() and _console.is_menu_pad_active(), "after 3x game-over ad closes, Game Over MenuPad resumes cleanly")
	_console.eject()
	await _wait_swap()
	_check(ads.shown == 3 and _console.cartridge is Home, "ejecting right after 3x game-over ad does not double-ad")

	# 3x short-play eject across same/different games shows the eject ad on the 3rd eject
	_console.breaks.short_ejects = 0
	_console.breaks.game_overs = 0
	await _insert(&"tin_rally")
	_console.breaks.play_time = 10.0
	_console.eject()
	await _wait_swap()
	_check(ads.shown == 3 and _console.breaks.short_ejects == 1, "1st short-play eject shows no ad")
	await _insert(&"tin_rally")
	_console.breaks.play_time = 15.0
	_console.eject()
	await _wait_swap()
	_check(ads.shown == 3 and _console.breaks.short_ejects == 2, "2nd short-play eject (same game) shows no ad")
	await _insert(&"tin_kite")
	_console.breaks.play_time = 8.0
	_console.eject()
	await _frames(3)
	_check(ads.shown == 4 and _console.is_held() and _console.breaks.short_ejects == 0, "3rd short-play eject (different game) shows eject ad immediately")
	ads.closed.emit()
	await _wait_swap()

	# owning No Ads skips 3x game-over ad too
	shop.is_owned = true
	await _insert(&"tin_rally")
	rally = _console.cartridge
	for _g in 3:
		rally.start_run()
		rally._end_run()
		await _frames(2)
	_check(ads.shown == 4 and not _console.is_held(), "owning No Ads skips 3x game-over ad")
	shop.is_owned = false
	shop.use(StoreLink.new(), AdLink.new())


func _test_kite() -> void:
	var game: TinKite = _console.cartridge
	var pad: KitePad = _console.pad
	var duel := game.duel
	await _physics(400)
	_check(game.state == TinKite.State.MENU and duel.met > 0, "somebody flies behind the title")
	_check_menus_fit(game.get_node("%KiteHud"))
	game.set_physics_process(false)
	game.street._legs = [{"place": 0, "start": -INF}]
	game.start_run()
	await _frames(2)
	_check(duel.rivals.is_empty() and duel.mine.wear == 0.0, "START begins with an empty sky and a new string")

	# left/right steer buttons + big PULL button on the deck
	var mine := duel.mine
	mine.nose = 0.0
	_touch(0, pad.right.get_global_rect().get_center(), true)
	_fly_kite(game, 0.3)
	_check(mine.nose > 0.7 and pad.steer() > 0.0, "holding RIGHT steers clockwise (%.2f)" % mine.nose)
	var turned := mine.nose
	_drag(0, pad.left.get_global_rect().get_center())
	_fly_kite(game, 0.3)
	_check(mine.nose < turned - 0.5 and pad.steer() < 0.0, "sliding to LEFT steers counter-clockwise (%.2f)" % mine.nose)
	_touch(0, Vector2.ZERO, false)
	mine.nose = PI * 0.5
	mine.velocity = Vector2.ZERO
	mine.at = Vector2(0, 6)
	_fly_kite(game, 0.3)
	var glide := mine.at.x
	mine.at = Vector2(0, 6)
	mine.velocity = Vector2.ZERO
	_touch(1, pad.pull.get_global_rect().get_center(), true)
	_fly_kite(game, 0.35)
	_check(pad.is_pulling() and glide > 0.2 and mine.at.x > glide * 2.5 and absf(mine.at.y - 6.0) < 0.7,
			"holding PULL flies fast where the nose points (%.1f, %.1f)" % [glide, mine.at.x])
	_touch(0, pad.left.get_global_rect().get_center(), true)
	_check(pad.is_pulling() and pad.steer() < 0.0, "two thumbs steer and pull together")
	_touch(0, Vector2.ZERO, false)
	_touch(1, Vector2.ZERO, false)
	_check(not pad.is_pulling() and is_zero_approx(pad.steer()), "lifting both thumbs releases cleanly")
	mine.at = Vector2(0, KiteDuel.FLOOR + 0.02)
	mine.velocity = Vector2(0, -2)
	_fly_kite(game, 0.1)
	_check(is_equal_approx(mine.wear, KiteDuel.SCRAPE) and mine.velocity.y > 0.0, "too low costs string, and it bounces up again")
	mine.at = Vector2(KiteDuel.WIDTH + 3.0, 40.0)
	_fly_kite(game, 0.05)
	_check(mine.at.x <= KiteDuel.WIDTH and mine.at.y <= KiteDuel.CEILING, "it stays in the picture")

	# strings that cross
	var still := _rubbed(false, KiteDuel.Mood.REST)
	var pulled := _rubbed(true, KiteDuel.Mood.REST)
	_check(pulled.x > still.x * 3.0, "holding PULL slices a resting string fast (%.2f against %.2f)" % [pulled.x, still.x])
	var hit := _rubbed(false, KiteDuel.Mood.PULL)
	var parried := _rubbed(true, KiteDuel.Mood.PULL)
	_check(hit.y > 0.05 and still.y < 0.03 and parried.y < hit.y * 0.4, "and blocks most damage from rival pulls (%.2f, %.2f)" % [hit.y, parried.y])
	var apart := KiteDuel.new()
	apart.reset()
	apart.rivals.append(_kite_at(Vector2(3.7, 0), Vector2(3.0, 8.0), KiteDuel.Mood.REST))
	apart.step(0.02, 0.0, true)
	_check(apart.rivals[0].touch == Vector2.INF, "side by side nothing happens")

	# warning, cut and catch
	var warnings := [0, 0]
	var watched := KiteDuel.new()
	watched.reset()
	watched.is_calm = true
	watched.warned.connect(func(_rival: KiteDuel.Kite) -> void: warnings[0] += 1)
	watched.struck.connect(func(_rival: KiteDuel.Kite) -> void: warnings[1] += 1)
	watched.mine.at = Vector2(3.6, 8.5)
	watched.rivals.append(_kite_at(Vector2(3.7, 0), Vector2(1.2, 8.0), KiteDuel.Mood.STALK))
	for i in 2:
		watched.step(0.01, 0.0, true)
	_check(warnings == [1, 0] and watched.rivals[0].left >= KiteDuel.WARN_LEAST, "a string flashes before it is pulled")
	watched.met = 500
	_check(watched._warn_time() >= KiteDuel.WARN_LEAST, "even late in a run")
	duel.is_calm = true
	mine.at = Vector2(-3.0, 7.0)
	mine.velocity = Vector2.ZERO
	mine.wear = 0.5
	var points := game.points
	var rival := _kite_at(Vector2(-3.7, 0), Vector2(1.0, 8.0), KiteDuel.Mood.REST)
	rival.wear = 0.999
	duel.rivals.append(rival)
	pad.pull.hold(0, true)
	game.step(1.0 / 60.0)
	_check(rival.mood == KiteDuel.Mood.FALLING and duel.cuts == 1 and game.points == points + 100, "a string that is through lets its kite fall")
	mine.at = rival.at
	_fly_kite(game, 0.25)
	_check(not rival.is_gone, "it falls for a moment first")
	_until_true(func() -> void:
		mine.at = rival.at
		game.step(1.0 / 60.0), func() -> bool: return rival.is_gone)
	_check(game.fetched == 1 and is_equal_approx(mine.wear, 0.5 - KiteDuel.HEAL), "who catches it wins some string back (%.2f)" % mine.wear)
	pad.reset()

	# on to the next place
	game._cuts_here = TinKite.CUTS_PER_PLACE
	_fly_kite(game, 0.1)
	_check(game.phase == TinKite.Phase.ROLLING and duel.is_calm, "after %d cuts the becak rolls on" % TinKite.CUTS_PER_PLACE)
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.phase == TinKite.Phase.FLYING)
	_check(game.street.place() == 1 and not duel.is_calm, "to the next place, where others are waiting")

	# the end
	game.points = 640
	mine.wear = 0.999
	mine.at.y = KiteDuel.FLOOR
	duel._scraped = 0.0
	mine.velocity.y = -3.0
	_fly_kite(game, 0.1)
	_check(game.phase == TinKite.Phase.LOST, "without a string the kite is gone")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinKite.State.OVER)
	_check(game.state == TinKite.State.OVER and _console.save.best_of(&"tin_kite") == 640, "that ends it, the score is kept")
	game.set_physics_process(true)


# a bot flies through all the places
func _test_duels() -> void:
	var game: TinKite = _console.cartridge
	_check_places(KitePlaces.ALL, ["road", "ground", "sky", "ridge", "cloud"])
	seed(5)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := KiteBot.new()
	bot.reflex = 0.2
	bot.lapse = 0.0
	var places := {}
	var kinds := {}
	var time := 0.0
	var slow := 0
	var outside := 0
	var most := 0
	var light := game.street._sun.light_color
	var sudden := 0.0
	var camera := game.get_viewport().get_camera_3d()
	var picture := game.get_viewport().get_visible_rect().size
	while time < 500.0 and places.size() < KitePlaces.ALL.size():
		bot.think(game.duel, 1.0 / 60.0)
		game.duel.mine.wear = minf(game.duel.mine.wear, 0.6)
		var began := Time.get_ticks_usec()
		game._run(1.0 / 60.0, bot.steer, bot.is_pulling)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		places[game.street.place()] = true
		most = maxi(most, game.duel.rivals.size())
		for rival in game.duel.rivals:
			kinds[rival.kind] = true
			if rival.mood != KiteDuel.Mood.ARRIVE and rival.mood != KiteDuel.Mood.FALLING:
				var at := camera.unproject_position(Kites.place(rival.at))
				outside += int(at.x < 8.0 or at.x > picture.x - 8.0 or at.y < GameHud.STRIP_HEIGHT)
		var now := game.street._sun.light_color
		sudden = maxf(sudden, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
		light = now
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
	game.set_physics_process(true)
	_check(places.size() == KitePlaces.ALL.size(), "the becak comes to all %d places (%d cuts, %.0f s)" % [places.size(), game.duel.cuts, time])
	_check(kinds.size() == KiteDuel.Kind.size(), "every kind of kite turns up (%d)" % kinds.size())
	_check(outside == 0, "nobody fights outside the picture (%d)" % outside)
	_check(most <= Kites.RIVALS, "there are kites enough (%d)" % most)
	_check(sudden < 0.02, "the light changes gradually (%.3f)" % sudden)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 20, "nothing piles up")


func _fly_kite(game: TinKite, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		game.step(1.0 / 60.0)


func _kite_at(hand: Vector2, at: Vector2, mood: KiteDuel.Mood) -> KiteDuel.Kite:
	var kite := KiteDuel.Kite.new()
	kite.hand = hand
	kite.home = hand.x
	kite.at = at
	kite.goal = at
	kite.mood = mood
	kite.left = 99.0
	return kite


# half a second of two crossed strings: how much theirs suffers, and ours
func _rubbed(is_pulling: bool, mood: KiteDuel.Mood) -> Vector2:
	var duel := KiteDuel.new()
	duel.reset()
	duel.is_calm = true
	var rival := _kite_at(Vector2(3.7, 0), Vector2(0.6, 8.0), mood)
	duel.rivals.append(rival)
	for i in 30:
		duel.mine.at = Vector2(3.4, 8.0)
		rival.at = Vector2(0.6, 8.0)
		duel.step(1.0 / 60.0, 0.0, is_pulling)
	return Vector2(rival.wear, duel.mine.wear)


func _test_trapeze() -> void:
	var game: TinTrapeze = _console.cartridge
	var pad: TrapezePad = _console.pad
	var act := game.act
	await _physics(500)
	_check(game.state == TinTrapeze.State.MENU and act.catches > 0, "the monkey performs behind the title")
	_check_menus_fit(game.get_node("%TrapezeHud"))
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	_swing_act(game, 1.8)
	_check(act.mode == TrapezeAct.Mode.HANG and act.catches == 0 and absf(act.rig().angle) > 0.6,
			"auto-swing builds momentum safely without falling (angle %.2f)" % act.rig().angle)

	# one big JUMP / GRAB button on the deck
	var deck := pad.get_global_rect()
	var at := Vector2(deck.position.x + 150.0, deck.end.y - 40.0)
	_check(pad.action._letter.text == "JUMP", "button reads JUMP while hanging")
	_touch(0, at, true)
	_swing_act(game, 0.05)
	_check(pad.is_held() and act.mode == TrapezeAct.Mode.FLY and pad.action._letter.text == "GRAB",
			"tapping anywhere on the deck jumps and flips button to GRAB")
	_touch(0, Vector2.ZERO, false)

	# the way through the air
	var worst := 0.0
	for speed: float in [1.2, 1.9]:
		var one := TrapezeAct.new()
		one.reset()
		one.rig().angle = 0.6
		one.rig().speed = speed
		one.at = one.rig().bar(0.0)
		var shown := one.path(0.5)
		one.velocity = one._launch()
		one.mode = TrapezeAct.Mode.FLY
		one.is_held = false
		for i in 30:
			one.step(1.0 / 60.0, false)
		worst = maxf(worst, shown.distance_to(one.at))
	_check(worst < 0.12, "the dots show the way it really takes (%.2f off)" % worst)

	var next := act.next_rig()
	act.at = next.bar(act.time) + Vector2(-0.3, -0.2)
	act.velocity = Vector2(3, 0)
	_swing_act(game, 0.02)
	_check(act.mode == TrapezeAct.Mode.FLY, "untapped hands wait for GRAB")
	act.at = next.bar(act.time) + Vector2(-0.3, -0.2)
	act.turned = 1.0
	var cheer := act.cheer
	_touch(0, at, true)
	_swing_act(game, 0.02)
	_check(act.mode == TrapezeAct.Mode.HANG and act.on == 1 and act.catches == 1, "tapping GRAB catches the next bar")
	_check(game.points == TinTrapeze.CATCH_POINTS + TinTrapeze.TURN_POINTS + TinTrapeze.CLEAN_POINTS and act.cheer > cheer, "a salto and a clean catch pay more (%d)" % game.points)
	_swing_act(game, 0.2)
	_check(act.mode == TrapezeAct.Mode.HANG, "holding GRAB through a catch does not accidentally jump")
	_touch(0, Vector2.ZERO, false)
	_swing_act(game, 0.02)

	# holding GRAB early in mid-air stays ready and catches smoothly
	var early := TrapezeAct.new()
	early.reset()
	early._let_go()
	early.at = early.next_rig().bar(0.0) + Vector2(-3.0, 0.8)
	early.velocity = Vector2(5.5, 1.5)
	early.is_held = false
	for i in 120:
		early.step(1.0 / 60.0, true)
		if early.mode == TrapezeAct.Mode.HANG and early.on == 1:
			break
	_check(early.mode == TrapezeAct.Mode.HANG and early.on == 1, "holding GRAB early still catches the next bar")

	# falling into the net costs cheer and 1 life, then returns safely while lives remain
	_touch(0, at, true)
	_swing_act(game, 0.02)
	_touch(0, Vector2.ZERO, false)
	act.at = Vector2(act.rig().x, 2.7)
	act.velocity = Vector2(0, -3)
	cheer = act.cheer
	var lives_before := act.lives
	_swing_act(game, 0.05)
	_check(act.mode == TrapezeAct.Mode.FALL and cheer - act.cheer > TrapezeAct.FALL_COST * 0.9 and act.lives == lives_before - 1,
			"a fall costs cheer and 1 life")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return act.mode == TrapezeAct.Mode.HANG)
	_swing_act(game, 0.4)
	_check(act.mode == TrapezeAct.Mode.HANG, "and returns safely swinging on the last bar")

	# waiting too long on a bar runs out the jump timer and slips into the net
	lives_before = act.lives
	_swing_act(game, act.hang_limit_now() + 0.2)
	_check(act.mode == TrapezeAct.Mode.FALL and act.lives == lives_before - 1,
			"waiting too long to jump slips off the bar and costs 1 life")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return act.mode == TrapezeAct.Mode.HANG)

	# repeated failures until 0 lives trigger Game Over even with cheer remaining
	game.start_run()
	act.cheer = 0.9
	act.lives = 1
	act.hang_left = 0.05
	_swing_act(game, 0.1)
	_check(act.lives == 0 and act.is_over and game.phase == TinTrapeze.Phase.QUIET,
			"losing the last life ends the run immediately")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinTrapeze.State.OVER)
	_check(game.state == TinTrapeze.State.OVER, "repeated falls reach GAME OVER")

	# what hangs there
	var kinds := {}
	var far := 0.0
	var long := TrapezeAct.new()
	long.reset()
	for i in 200:
		long._hang_next()
		kinds[long.rigs[-1].kind] = true
		far = maxf(far, long.rigs[-1].x - long.rigs[-2].x)
	_check(kinds.size() == TrapezeAct.Kind.size() and far < 6.8, "all kinds of bars turn up, none out of reach (%.1f)" % far)

	# the end (cheer empty also triggers Game Over and saves score)
	game.start_run()
	game.points = 480
	act.cheer = 0.0001
	_swing_act(game, 0.1)
	_check(game.phase == TinTrapeze.Phase.QUIET, "without cheers it is over")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinTrapeze.State.OVER)
	_check(game.state == TinTrapeze.State.OVER and _console.save.best_of(&"tin_trapeze") == 480, "the score is kept")
	game.set_physics_process(true)


# a bot flies through all the places
func _test_flights() -> void:
	var game: TinTrapeze = _console.cartridge
	_check_places(TrapezePlaces.ALL, ["road", "ground", "sky", "ridge", "cloud"])
	seed(4)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var bot := TrapezeBot.new()
	bot.care = 0.6
	bot.jitter = 0.01
	bot.lapse = 0.0
	var falls := [0]
	game.act.fell.connect(func() -> void: falls[0] += 1)
	var places := {}
	var time := 0.0
	var slow := 0
	var outside := 0
	var hidden := 0
	var light := game.street._sun.light_color
	var sudden := 0.0
	var camera := game.get_viewport().get_camera_3d()
	var picture := game.get_viewport().get_visible_rect().size
	while time < 300.0 and places.size() < TrapezePlaces.ALL.size():
		# this run is about the way, not about the end
		game.act.cheer = maxf(game.act.cheer, 0.4)
		game.act.lives = maxi(game.act.lives, 2)
		bot.think(game.act, 1.0 / 60.0)
		var began := Time.get_ticks_usec()
		game._run(1.0 / 60.0, bot.is_held)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		places[game.street.place()] = true
		var at := camera.unproject_position(game._acrobat.global_position)
		outside += int(at.x < 10.0 or at.x > picture.x - 10.0 or at.y < GameHud.STRIP_HEIGHT or at.y > picture.y)
		if game.act.mode == TrapezeAct.Mode.HANG and game.act.rig().speed > 0.5 and game.act.rig().angle > 0.15:
			var bar := camera.unproject_position(game._spot(game.act.next_rig().bar(game.act.time)))
			hidden += int(bar.x > picture.x - 6.0)
		var now := game.street._sun.light_color
		sudden = maxf(sudden, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
		light = now
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
	game.set_physics_process(true)
	_check(places.size() == TrapezePlaces.ALL.size(), "the circus comes to all %d places (%d catches, %.0f s)" % [places.size(), game.act.catches, time])
	_check(falls[0] <= 2, "every bar can be reached (%d falls)" % falls[0])
	_check(outside == 0, "the monkey stays in the picture (%d)" % outside)
	_check(hidden < time * 60.0 * 0.02, "and the next bar in sight (%d)" % hidden)
	_check(sudden < 0.03, "the light changes gradually (%.3f)" % sudden)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 20, "nothing piles up")


func _swing_act(game: TinTrapeze, seconds: float) -> void:
	for i in maxi(roundi(seconds * 60.0), 1):
		game.step(1.0 / 60.0)


func _test_central() -> void:
	var game: TinCentral = _console.cartridge
	var pad: JackPad = _console.pad
	var exchange := game.exchange
	await _physics(900)
	_check(game.state == TinCentral.State.MENU and exchange.linked > 0, "somebody works the switchboard behind the title")
	_check_menus_fit(game.get_node("%CentralHud"))
	game.set_physics_process(false)
	game.street._legs = [{"place": 0, "start": -INF}]
	game.street.distance = 0.0
	game.start_run()
	await _frames(2)
	_check(exchange.is_silent() and exchange.fuses == Exchange.FUSES and game.phase == TinCentral.Phase.WORKING, "START begins with a quiet town and all fuses")
	var signs := {}
	for one in exchange.houses:
		signs[one.sign] = true
	_check(signs.size() == Exchange.HOUSES, "every house has a picture of its own")

	# the holes lie on the deck as the houses do in the picture
	var camera := game.get_viewport().get_camera_3d()
	var is_alike := true
	for i in Exchange.HOUSES:
		for k in Exchange.HOUSES:
			var jack := pad.middle(k) - pad.middle(i)
			var house := camera.unproject_position(TownView.spot(k)) - camera.unproject_position(TownView.spot(i))
			is_alike = is_alike and (i == k or (absf(jack.x) > 9.0 and signf(jack.x) == signf(house.x)) or (absf(jack.x) < 9.0 and signf(jack.y) == signf(house.y)))
	_check(is_alike, "the holes lie as the houses stand")
	var deck := pad.get_global_rect()
	var inside := true
	for i in JackPad.COUNT:
		var area := Rect2(pad.global_position + pad.middle(i) - JackPad.AREA * 0.5, JackPad.AREA)
		inside = inside and deck.encloses(area) and not pad.pills.any(func(pill: PillButton) -> bool: return pill.covers(area.get_center()) or pill.covers(area.position) or pill.covers(Vector2(area.end.x, area.position.y)))
	_check(inside, "all holes fit on the deck and stay clear of START")

	# drawing a cord
	exchange.is_calm = true
	_call(exchange, 1, 6)
	var at := func(jack: int) -> Vector2: return pad.global_position + pad.middle(jack)
	_touch(0, at.call(1), true)
	_check(pad.chosen == 1, "a cord starts where the thumb goes down")
	_drag(0, at.call(4))
	_drag(0, at.call(6) + Vector2(20, -14))
	_touch(0, Vector2.ZERO, false)
	_check(exchange.linked == 1 and exchange.houses[1].state == Exchange.State.TALKING and exchange.houses[6].cord == exchange.houses[1].cord, "drawn from the caller to the picture it connects the two")
	_check(game.points > 0 and pad.chosen < 0, "that gives points")
	_work(game, 0.1)
	_check(pad._cords[1] == 0 and pad._cords[6] == 0 and pad._lamps[1] == JackPad.Lamp.TALKING, "the cord stays in, both lamps are green")
	_tap_at(at.call(1))
	_check(exchange.houses[1].state == Exchange.State.TALKING, "nobody is cut off")
	_work(game, 9.0)
	_check(exchange.houses[1].state == Exchange.State.DONE and pad._lamps[6] == JackPad.Lamp.DONE, "they hang up by themselves")
	_tap_at(at.call(6))
	_check(exchange.houses[1].state == Exchange.State.IDLE and exchange.houses[6].cord < 0, "a tap on either end pulls the cord")

	# tapping both ends, with one thumb or two
	exchange.houses[2].quiet = 0.0
	_call(exchange, 2, 3)
	_tap_at(at.call(2))
	_check(pad.chosen == 2, "a tap chooses a hole")
	_tap_at(at.call(3))
	_check(exchange.linked == 2 and exchange.houses[3].state == Exchange.State.TALKING, "a tap on another one connects them")
	_call(exchange, 0, 5)
	_touch(0, at.call(5), true)
	_touch(1, at.call(0), true)
	_touch(1, Vector2.ZERO, false)
	_touch(0, Vector2.ZERO, false)
	_check(exchange.linked == 3 and pad.chosen < 0, "so do two thumbs at once, and the wrong way round")
	_touch(0, at.call(4), true)
	_drag(0, at.call(4) + Vector2(-300, 0))
	_touch(0, Vector2.ZERO, false)
	_check(pad.chosen < 0, "a cord let go beside the holes falls back")
	_tap_at(at.call(4))
	_tap_at(at.call(4))
	_check(pad.chosen < 0, "a second tap lets go of a hole again")

	# mistakes
	exchange.reset()
	exchange.is_calm = true
	_call(exchange, 0, 7)
	exchange.streak = 9
	game.join(0, 6)
	_check(exchange.linked == 0 and exchange.streak == 0 and is_equal_approx(exchange.houses[0].patience, 1.0 - Exchange.WRONG_COST), "a wrong number costs patience and the streak")
	for i: int in [1, 2, 3]:
		_call(exchange, i, i + 3)
		game.join(i, i + 3)
	_call(exchange, 0, 7)
	game.join(0, 7)
	_check(exchange.linked == 4 and exchange.free_cord() < 0, "there are four cords")
	exchange.reset()
	exchange.is_calm = true
	_call(exchange, 0, 7)
	_call(exchange, 1, 6)
	game.join(1, 6)
	exchange.houses[1].left = 30.0
	exchange.houses[6].left = 30.0
	exchange.houses[0].other = 6
	_work(game, 3.0)
	_check(is_equal_approx(exchange.houses[0].patience, 1.0), "nobody gets angry while the other one is still talking")
	exchange.houses[0].other = 7
	exchange.houses[0].patience = 0.01
	_work(game, 0.5)
	_check(exchange.fuses == Exchange.FUSES - 1 and exchange.houses[0].state == Exchange.State.IDLE, "whoever waits too long blows a fuse")
	exchange.streak = Exchange.FUSE_STREAK - 1
	_call(exchange, 0, 7)
	game.join(0, 7)
	_check(exchange.fuses == Exchange.FUSES, "many right ones in a row bring one back")

	# on to the next town
	exchange.here = TinCentral.CALLS_PER_PLACE
	exchange.houses[1].left = 0.1
	exchange.houses[6].left = 0.1
	exchange.houses[0].left = 0.1
	exchange.houses[7].left = 0.1
	_work(game, 0.3)
	game.pull(0)
	_check(game.phase == TinCentral.Phase.WORKING, "the cart stays until the last cord is out")
	game.pull(1)
	_work(game, 0.1)
	_check(game.phase == TinCentral.Phase.ROLLING, "then it rolls on")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.phase == TinCentral.Phase.WORKING)
	_check(game.street.place() == 1 and absf(game.towns[game._here].position.x) < 0.1, "to the next town, which stops right in front of it")

	# the end
	game.points = 720
	exchange.fuses = 1
	exchange.is_calm = true
	_call(exchange, 0, 1)
	exchange.houses[0].patience = 0.001
	_work(game, 0.1)
	_check(game.phase == TinCentral.Phase.DARK, "without a fuse the lines are down")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinCentral.State.OVER)
	_check(game.state == TinCentral.State.OVER and _console.save.best_of(&"tin_central") == 720, "that ends it, the score is kept")
	game.set_physics_process(true)


# a bot runs the exchange in all the towns
func _test_switchboard() -> void:
	var game: TinCentral = _console.cartridge
	_check_places(CentralPlaces.ALL, ["road", "ground", "sky", "ridge", "cloud", "wall"])
	seed(6)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var exchange := game.exchange
	var bot := CentralBot.new()
	bot.read = 0.4
	bot.pace = 0.25
	bot.slip = 0.0
	bot.lapse = 0.0
	var places := {}
	var time := 0.0
	var slow := 0
	var outside := 0
	var impossible := 0
	var light := game.street._sun.light_color
	var sudden := 0.0
	var camera := game.get_viewport().get_camera_3d()
	var picture := game.get_viewport().get_visible_rect().size
	while time < 500.0 and places.size() < CentralPlaces.ALL.size():
		bot.think(exchange, 1.0 / 60.0)
		if bot.pulls >= 0:
			game.pull(bot.pulls)
		if bot.from >= 0:
			game.join(bot.from, bot.to)
		exchange.calls = mini(exchange.calls, 60)
		var began := Time.get_ticks_usec()
		game._run(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		places[game.street.place()] = true
		var wanted := {}
		for i in Exchange.HOUSES:
			if exchange.houses[i].state == Exchange.State.RINGING:
				var other := exchange.houses[i].other
				impossible += int(other == i or wanted.has(other) or exchange.houses[other].state == Exchange.State.RINGING)
				wanted[other] = true
				for corner: Vector3 in [Vector3(-0.6, 3.4, TownView.BUBBLE_Z), Vector3(0.6, 3.4, TownView.BUBBLE_Z)]:
					var at := camera.unproject_position(TownView.spot(i) + corner)
					outside += int(at.x < 0.0 or at.x > picture.x or at.y < GameHud.STRIP_HEIGHT)
		var now := game.street._sun.light_color
		sudden = maxf(sudden, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
		light = now
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
	game.set_physics_process(true)
	_check(places.size() == CentralPlaces.ALL.size(), "the cart comes to all %d towns (%d calls, %.0f s)" % [places.size(), exchange.linked, time])
	_check(exchange.fuses == Exchange.FUSES, "somebody quick loses nobody (%d fuses)" % exchange.fuses)
	_check(impossible == 0, "nobody wants what cannot be done (%d)" % impossible)
	_check(outside == 0, "every bubble is in the picture (%d)" % outside)
	_check(sudden < 0.02, "the light changes gradually (%.3f)" % sudden)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 20, "nothing piles up")


func _work(game: TinCentral, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		game.step(1.0 / 60.0)


func _call(exchange: Exchange, from: int, to: int) -> void:
	var one := exchange.houses[from]
	one.state = Exchange.State.RINGING
	one.other = to
	one.patience = 1.0
	one.is_urgent = false


func _test_safari() -> void:
	var game: TinSafari = _console.cartridge
	var pad: CameraPad = _console.pad
	var safari := game.safari
	await _physics(900)
	_check(game.state == TinSafari.State.MENU and safari.printed > 0, "somebody takes pictures behind the title")
	_check_menus_fit(game.get_node("%SafariHud"))
	game.set_physics_process(false)
	game.land._legs = [{"place": 0, "start": -INF}]
	game.land.distance = 0.0
	seed(3)
	game.start_run()
	await _frames(2)
	_check(safari.film == Safari.FILM and not safari.has_card() and safari.herd.size() == Safari.HERD, "START begins with a full film")
	_check(safari.herd.all(func(one: Safari.Animal) -> bool: return one.kind in SafariPlaces.ALL[0].kinds), "with the animals of the place")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return safari.has_card())
	_check(safari.wish_act == Safari.Act.ANY and safari.cards == 1, "the first card is content with any pose")

	# the pane, the wheel and the button
	var deck := pad.get_global_rect()
	var pane := pad._pane.get_global_rect()
	var yaw := safari.yaw
	_touch(0, pane.get_center(), true)
	_drag(0, pane.get_center() + Vector2(60, 0))
	game.step(1.0 / 60.0)
	_check(safari.yaw > yaw + 0.1, "sliding to the right on the pane looks to the right (%.2f)" % (safari.yaw - yaw))
	var wide := safari.yaw - yaw
	var wheel := pad._wheel.get_global_rect()
	_touch(1, wheel.get_center() + Vector2(0, 80), true)
	_drag(1, wheel.get_center() + Vector2(0, -190))
	_touch(1, Vector2.ZERO, false)
	game.step(1.0 / 60.0)
	_check(is_equal_approx(safari.zoom, 1.0) and is_equal_approx(safari.half(), Safari.TELE), "a second thumb turns the wheel up to zoom in")
	yaw = safari.yaw
	_drag(0, pane.get_center())
	game.step(1.0 / 60.0)
	_check(yaw - safari.yaw < wide * 0.4, "zoomed in, the camera turns more finely (%.3f against %.3f)" % [yaw - safari.yaw, wide])
	_drag(0, pane.get_center() + Vector2(-9000, 0))
	game.step(1.0 / 60.0)
	_check(is_equal_approx(safari.yaw, -Safari.SIDE), "it does not turn all the way round")
	_touch(0, Vector2.ZERO, false)
	_check(not pad.pills.any(func(pill: PillButton) -> bool: return pill.covers(wheel.position) or pill.covers(wheel.position + Vector2(wheel.size.x, 0)) or pill.covers(pane.position) or pill.covers(pane.position + Vector2(pane.size.x, 0))), "START stays clear of them")
	_check(deck.encloses(pane) and deck.encloses(wheel) and deck.encloses(pad.shutter.get_global_rect()), "everything fits on the deck")

	# judging a photo
	safari.is_calm = false
	var lion := _alone(safari, Safari.Kind.LION, Vector2(0, 9.0))
	_look_at(safari, lion, 0.6)
	pad.zoom = safari.zoom
	var film := safari.film
	_touch(0, pad.shutter.get_global_rect().get_center(), true)
	_touch(0, Vector2.ZERO, false)
	_check(safari.printed == 1 and safari.film == film + 1 and game.points > 0, "the right animal, large and in the middle, brings film back (%d)" % safari.film)
	_check(game.lab.best >= 0 and game.lab.best_photo() != null, "the photo is kept")
	_check(safari.shoot() == null, "the camera needs a moment between two photos")
	var verdicts := {
		"TOO SMALL": func() -> void: safari.zoom = 0.0; lion.at.y = 24.0,
		"CUT OFF": func() -> void: safari.yaw += safari.half() * 0.9,
		"NOT THE CAMEL": func() -> void: safari.wish = Safari.Kind.CAMEL,
		"WRONG MOMENT": func() -> void: safari.wish_act = Safari.Act.HOP,
		"NOBODY THERE": func() -> void: safari.yaw = Safari.SIDE,
	}
	for text: String in verdicts:
		lion = _alone(safari, Safari.Kind.LION, Vector2(0, 9.0))
		_look_at(safari, lion, 0.6)
		(verdicts[text] as Callable).call()
		film = safari.film
		var photo := safari.shoot()
		_check(photo.text == text and not photo.is_wanted and safari.film == film - 1, "%s costs a picture (%s)" % [text, photo.text])
		safari.film = 10
	lion = _alone(safari, Safari.Kind.LION, Vector2(2.0, 9.0))
	safari.wish_act = Safari.Act.SPIN
	lion.mood = Safari.Mood.ACT
	lion.act = Safari.Act.SPIN
	lion.left = 5.0
	_look_at(safari, lion, 0.6)
	_check(game.framing() == 3, "the corners tell when to shoot")
	_check(safari.shoot().stars == 3, "caught in the act it is perfect")
	lion = _alone(safari, Safari.Kind.LION, Vector2(0, 9.0))
	_look_at(safari, lion, 0.35)
	_check(safari.shoot().stars < 3, "a small one is worth less")

	# keys that warn, and time
	lion = _alone(safari, Safari.Kind.LION, Vector2(0, 9.0))
	lion.left = 0.01
	safari.step(0.02)
	_check(lion.mood == Safari.Mood.WIND and is_equal_approx(lion.left, Safari.WARN_TIME), "a key runs backwards before anything happens")
	safari.cards = 500
	_check(safari.act_time(Safari.Act.HOP) >= Safari.ACT_LEAST, "even late in a run there is time to press")
	safari.cards = 1
	safari.film = 8
	safari.time_left = 0.001
	safari.step(0.05)
	_check(safari.film == 8 - Safari.LATE_COST and not safari.has_card(), "a card that runs out costs film")

	# on to the next place
	safari.here = TinSafari.CARDS_PER_PLACE
	_shoot_on(game, 0.1)
	_check(game.phase == TinSafari.Phase.ROLLING and safari.is_calm, "after %d cards the jeep drives on" % TinSafari.CARDS_PER_PLACE)
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.phase == TinSafari.Phase.WATCHING)
	_check(game.land.place() == 1 and safari.herd.all(func(one: Safari.Animal) -> bool: return one.kind in SafariPlaces.ALL[1].kinds), "to other animals")

	# the end
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return safari.has_card())
	game.points = 830
	safari.film = 1
	safari.yaw = Safari.SIDE
	safari.herd[4].at.x = 0.0
	game.press_shutter()
	_check(game.phase == TinSafari.Phase.DONE, "without film it is over")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinSafari.State.OVER)
	_check(game.state == TinSafari.State.OVER and _console.save.best_of(&"tin_safari") >= 830, "the score is kept")
	await _frames(2)
	_check(game.get_node("%SafariHud")._over_print.visible, "the best photo is shown at the end")
	game.set_physics_process(true)


# a bot takes pictures in all the places
func _test_photos() -> void:
	var game: TinSafari = _console.cartridge
	_check_places(SafariPlaces.ALL, ["road", "ground", "sky", "ridge", "cloud"])
	seed(8)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var safari := game.safari
	var bot := SafariBot.new()
	bot.reflex = 0.17
	bot.shiver = 0.07
	bot.pace = 4.5
	bot.haste = 0.0
	bot.lapse = 0.0
	var places := {}
	var kinds := {}
	var acts := {}
	var missed := [0]
	safari.missed.connect(func() -> void: missed[0] += 1)
	var time := 0.0
	var slow := 0
	var light := game.land._sun.light_color
	var sudden := 0.0
	var clear := 0
	while time < 400.0 and places.size() < SafariPlaces.ALL.size():
		bot.think(safari, 1.0 / 60.0)
		safari.turn(bot.by)
		safari.zoom = bot.zoom
		if bot.presses:
			game.press_shutter()
		safari.film = maxi(safari.film, 6)
		var began := Time.get_ticks_usec()
		game._run(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		places[game.land.place()] = true
		if safari.has_card():
			kinds[safari.wish] = true
			acts[safari.wish_act] = true
		var now := game.land._sun.light_color
		sudden = maxf(sudden, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
		light = now
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
			# nothing tall may stand between the jeep and the animals
			if game.phase == TinSafari.Phase.WATCHING:
				for chunk in game.land._chunks:
					for prop in chunk.props:
						var at := prop.global_position
						if prop.visible and absf(at.x) < 20.0 and at.z < -3.0 and at.z > -24.0 and prop.get_aabb().size.y * prop.basis.get_scale().y > 1.6:
							clear += 1
	game.set_physics_process(true)
	_check(places.size() == SafariPlaces.ALL.size(), "the jeep comes to all %d places (%d photos, %.0f s)" % [places.size(), safari.printed, time])
	_check(kinds.size() >= 9 and acts.size() == Safari.Act.size(), "nearly every animal and every act is asked for (%d, %d)" % [kinds.size(), acts.size()])
	_check(missed[0] <= 2, "somebody quick is hardly ever late (%d of %d)" % [missed[0], safari.cards])
	_check(clear == 0, "nothing tall stands in the way (%d)" % clear)
	_check(sudden < 0.02, "the light changes gradually (%.3f)" % sudden)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 20, "nothing piles up")


func _shoot_on(game: TinSafari, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		game.step(1.0 / 60.0)


# one animal in the open, asked for, and a camera that is ready
func _alone(safari: Safari, kind: Safari.Kind, at: Vector2) -> Safari.Animal:
	for one in safari.herd:
		one.at = Vector2(-14.0, 12.0)
		one.kind = Safari.Kind.GIRAFFE
		one.mood = Safari.Mood.STAND
		one.left = 99.0
	var animal := safari.herd[0]
	animal.kind = kind
	animal.at = at
	animal.act = Safari.Act.ANY
	safari.wish = kind
	safari.wish_act = Safari.Act.ANY
	safari.time_left = 1.0
	safari._pause = 0.0
	safari._reload = 0.0
	return animal


func _look_at(safari: Safari, animal: Safari.Animal, size: float) -> void:
	safari.zoom = clampf(inverse_lerp(Safari.WIDE, Safari.TELE, safari.fill(animal) * safari.half() / size), 0.0, 1.0)
	safari.turn(safari.offset(animal))


func _test_rocket() -> void:
	var game: TinRocket = _console.cartridge
	var pad: RocketPad = _console.pad
	var cockpit := game.cockpit
	await _physics(600)
	_check(game.state == TinRocket.State.MENU and game.climbed > 20.0 and cockpit.hull > 0.5, "somebody flies the rocket behind the title")
	_check_menus_fit(game.get_node("%RocketHud"))
	game.set_physics_process(false)
	pad.lever.notch = 7
	game.start_run()
	await _frames(2)
	_fly(game, 1.5)
	_check(game.phase == TinRocket.Phase.READY and pad.lever.notch == 0 and cockpit.time == 0.0, "the rocket waits on its island with the lever down")
	_check(game.advice() != "" and game._gantry.visible and absf(game._gantry.position.y + RocketFactory.TAIL) < 0.01, "and stands on it")

	# one control right below each gauge
	var deck := pad.get_global_rect()
	var picture: Control = _main.get_node("%SubViewport").get_parent()
	var frame := picture.get_global_transform() * Rect2(Vector2.ZERO, picture.size)
	var is_alike := true
	var inside := true
	for i in RocketPad.COLUMNS:
		var gauge := frame.position.x + frame.size.x * (i + 0.5) / Cockpit.COUNT
		is_alike = is_alike and absf(pad.global_position.x + pad.middle(i) - gauge) < 12.0
		var part := pad.parts[i].get_global_rect()
		inside = inside and part.position.x >= deck.position.x and part.end.x <= deck.end.x and part.position.y > deck.position.y + 40.0
		var lamp := pad.global_position + pad.lamp_at(i)
		inside = inside and not pad.pills.any(func(pill: PillButton) -> bool: return pill.covers(lamp) or pill.covers(Vector2(part.get_center().x, part.position.y)))
	_check(is_alike, "every gauge is right above its control")
	_check(inside, "all controls fit on the deck and stay clear of START")
	var at := func(column: int, y := 176.0) -> Vector2: return pad.global_position + Vector2(pad.middle(column), y)

	# thrust UP/DOWN buttons
	var thrust_rect := pad.parts[0].get_global_rect()
	var thrust_up := thrust_rect.position + Vector2(thrust_rect.size.x * 0.6, thrust_rect.size.y * 0.25)
	for k in 5:
		_touch(0, thrust_up, true)
		_touch(0, Vector2.ZERO, false)
	_check(pad.lever.notch in [4, 5], "tapping UP sets thrust and stays where it is put (%d)" % pad.lever.notch)
	_fly(game, 0.1)
	_check(game.phase == TinRocket.Phase.CLIMBING, "pushing it up starts the engine")
	_fly(game, 2.0)
	_check(game.climbed > 3.0 and game.speed > 2.0, "and up it goes")
	_check(cockpit.gauges[Cockpit.System.THRUST].is_awake and not cockpit.gauges[Cockpit.System.AIR].is_awake, "only one gauge is awake at first")
	_check(pad._lights[1] == RocketPad.Light.OFF and pad._lights[0] != RocketPad.Light.OFF, "its lamp is lit, the others are dark")
	cockpit._need = 0.4
	cockpit._need_goal = 0.4
	cockpit._need_left = 99.0
	cockpit.gauges[0].value = 0.5
	pad.lever.notch = 8
	_fly(game, 1.0)
	_check(cockpit.gauges[0].value > 0.55, "too much steam ahead lets the needle rise")
	pad.lever.notch = 1
	_fly(game, 2.0)
	_check(cockpit.gauges[0].value < 0.5, "too little lets it fall")
	pad.lever.notch = 4
	for gauge in cockpit.gauges:
		gauge.is_awake = true
		gauge.value = 0.5

	# dial
	cockpit.gauges[Cockpit.System.HEAT].value = 0.8
	var middle: Vector2 = pad.parts[1].get_global_rect().get_center()
	_touch(0, middle + Vector2(0, -44), true)
	for i in 9:
		_drag(0, middle + Vector2(0, -44).rotated(TAU * 0.25 * i / 8.0))
	_touch(0, Vector2.ZERO, false)
	_fly(game, 0.02)
	_check(absf(cockpit.gauges[Cockpit.System.HEAT].value - (0.8 - 0.25 * Cockpit.HEAT_TURN)) < 0.03, "turning the dial right cools (%.2f)" % cockpit.gauges[Cockpit.System.HEAT].value)

	# switch
	var side := pad.toggle.side
	_touch(0, at.call(2), true)
	_touch(0, Vector2.ZERO, false)
	_check(pad.toggle.side == 1 - side, "a tap flips the switch")
	var tilt := cockpit.gauges[Cockpit.System.TILT].value
	_fly(game, 0.5)
	_check(signf(cockpit.gauges[Cockpit.System.TILT].value - tilt) == (1.0 if pad.toggle.side == 1 else -1.0), "the rocket leans to where it points")

	# pump, while the other thumb does something else
	cockpit.gauges[Cockpit.System.AIR].value = 0.3
	_touch(0, at.call(3), true)
	_touch(1, at.call(2), true)
	_touch(1, Vector2.ZERO, false)
	_fly(game, 0.5)
	_check(pad.pump.is_held and cockpit.gauges[Cockpit.System.AIR].value > 0.45, "holding the pump brings air (%.2f)" % cockpit.gauges[Cockpit.System.AIR].value)
	_touch(0, Vector2.ZERO, false)
	var air := cockpit.gauges[Cockpit.System.AIR].value
	_fly(game, 0.5)
	_check(cockpit.gauges[Cockpit.System.AIR].value < air, "without it the air runs out")

	# cord
	cockpit.gauges[Cockpit.System.STEAM].value = 0.8
	_touch(0, at.call(4), true)
	await _frames(2)
	_touch(0, Vector2.ZERO, false)
	_fly(game, 0.4)
	_check(absf(cockpit.gauges[Cockpit.System.STEAM].value - (0.8 - Cockpit.STEAM_VENT)) < 0.06, "a pull at the cord lets steam off (%.2f)" % cockpit.gauges[Cockpit.System.STEAM].value)

	# streak, hull and stones
	_all_green(cockpit)
	cockpit.hull = 0.5
	cockpit.calm_time = 0.0
	for i in 8:
		_all_green(cockpit)
		_fly(game, 1.0)
	_check(cockpit.times() == 2 and cockpit.hull > 0.55, "with everything green the hull mends and points count twice")
	cockpit.gauges[Cockpit.System.AIR].value = 0.05
	var hull := cockpit.hull
	_fly(game, 1.0)
	_check(cockpit.times() == 1 and cockpit.hull < hull and pad._lights[3] == RocketPad.Light.BAD, "red costs the streak and wears the hull")
	_all_green(cockpit)
	cockpit.gauges[Cockpit.System.HEAT].value = 0.62
	cockpit.gauges[Cockpit.System.HEAT].knock = Cockpit.KNOCK_WARN
	_fly(game, 0.5)
	_check(pad._lights[1] == RocketPad.Light.COMING and game._rocket._stone.visible and cockpit.gauges[Cockpit.System.HEAT].value < 0.7, "a stone shows itself before it hits")
	_fly(game, 1.0)
	_check(cockpit.gauges[Cockpit.System.HEAT].value > 0.75 and not game._rocket._stone.visible, "and throws its needle out of the green")

	# the end
	_all_green(cockpit)
	cockpit.points = 840.0
	cockpit.gauges[Cockpit.System.AIR].value = 0.0
	cockpit.hull = 0.001
	_fly(game, 0.1)
	_check(game.phase == TinRocket.Phase.FALLING and game._rocket.has_crashed, "without a hull the rocket comes apart")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinRocket.State.OVER)
	_check(game.state == TinRocket.State.OVER and _console.save.best_of(&"tin_rocket") >= 840, "that ends it, the score is kept")
	game.start_run()
	_fly(game, 1.5)
	_check(game.phase == TinRocket.Phase.READY and not game._rocket.has_crashed and cockpit.hull == 1.0 and absf(game._rocket.position.y) < 0.01, "a new rocket is waiting after that")
	game.set_physics_process(true)


# a bot climbs through all the places
func _test_ascent() -> void:
	var game: TinRocket = _console.cartridge
	_check_places(RocketPlaces.ALL, ["sky", "puff"])
	seed(4)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var cockpit := game.cockpit
	var bot := RocketBot.new()
	bot.glance = 0.22
	bot.ease_off = 0.05
	bot.shiver = 0.01
	bot.lapse = 0.0
	bot.wit = 1.0
	var places := {}
	var woken: Array[int] = []
	cockpit.woke.connect(func(system: int) -> void: woken.append(system))
	var time := 0.0
	var slow := 0
	var bare := 0
	var hidden := 0
	var light := game.heavens._sun.light_color
	var sudden := 0.0
	var camera := game.get_viewport().get_camera_3d()
	var picture := game.get_viewport().get_visible_rect().size
	game._rise = 1.0
	cockpit.lever = 0.4
	while time < 420.0 and places.size() < RocketPlaces.ALL.size():
		bot.think(cockpit, 1.0 / 60.0)
		cockpit.turn(bot.turns)
		if bot.pulls:
			cockpit.vent()
		var began := Time.get_ticks_usec()
		game._run(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		places[game.heavens.place()] = true
		var now := game.heavens._sun.light_color
		sudden = maxf(sudden, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
		light = now
		if roundi(time * 60.0) % 60 == 0:
			var seen := 0
			for thing in game.heavens._things:
				var spot := camera.unproject_position(thing.position)
				seen += int(Rect2(Vector2.ZERO, picture).grow(20.0).has_point(spot))
			bare += int(seen == 0)
			for end: Vector3 in [Vector3(0, RocketFactory.NECK + 1.2, 0), Vector3(1.1, -1.6, 0), Vector3(-1.1, -1.6, 0)]:
				var spot := camera.unproject_position(game._rocket.transform * game._rocket._body.transform * end)
				hidden += int(spot.x < 0.0 or spot.x > picture.x or spot.y < GameHud.STRIP_HEIGHT or spot.y > picture.y - RocketHud.GAUGES)
			await process_frame
	game.set_physics_process(true)
	_check(places.size() == RocketPlaces.ALL.size(), "the rocket climbs through all %d places (%.0f s, %d points)" % [places.size(), time, game.score()])
	_check(woken == [Cockpit.System.AIR, Cockpit.System.TILT, Cockpit.System.STEAM, Cockpit.System.HEAT], "the gauges wake up one after another")
	_check(cockpit.hull > 0.8, "somebody quick keeps the hull whole (%.2f)" % cockpit.hull)
	_check(bare == 0, "there is always something to pass (%d)" % bare)
	_check(hidden == 0, "strip and gauges never cover the rocket (%d)" % hidden)
	_check(sudden < 0.02, "the light changes gradually (%.3f)" % sudden)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 20, "nothing piles up")


func _fly(game: TinRocket, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		game.step(1.0 / 60.0)


func _all_green(cockpit: Cockpit) -> void:
	for gauge in cockpit.gauges:
		gauge.is_awake = true
		gauge.value = 0.5


func _test_patch() -> void:
	var game: TinPatch = _console.cartridge
	var pad: TirePad = _console.pad
	var shop := game.shop
	await _physics(720)
	_check(game.state == TinPatch.State.MENU and shop.fixed > 0, "somebody patches tires behind the title (%d fixed)" % shop.fixed)
	_check_menus_fit(game.get_node("%PatchHud"))

	game.set_physics_process(false)
	seed(5)
	game.difficulty = Difficulty.Level.EASY
	game.start_run()
	await _frames(2)
	shop.seat(Vehicles.Kind.SEDAN, 0)
	shop.seat(Vehicles.Kind.ONTHEL, 1)
	shop.seat(Vehicles.Kind.TRUCK, 2)
	game.step(1.0 / 60.0)
	await _frames(2)
	_check_hud_in_bounds(game.get_node("%PatchHud"))
	game._set_state(TinPatch.State.OVER)
	game.difficulty = Difficulty.Level.MEDIUM
	game.start_run()
	await _frames(2)
	_check(shop.stars == shop.max_stars and shop.fixed == 0 and game.phase == TinPatch.Phase.WORKING, "START opens the stall with full stars")

	# controls fit on the deck and stay clear of START
	var deck := pad.get_global_rect()
	for i in 3:
		var btn: PadButton = [pad.wrench, pad.patch, pad.pump][i]
		var rect := btn.get_global_rect()
		var lamp := pad.global_position + pad.lamp_at(i)
		_check(deck.grow(1.0).encloses(rect), "tire button %d fits on the deck" % i)
		_check(not pad.pills.any(func(pill: PillButton) -> bool: return pill.covers(lamp) or pill.covers(Vector2(rect.get_center().x, rect.position.y))),
				"START stays clear of tire button %d and its lamp" % i)

	# 1. ONTHEL bicycle has 0 bolts and jumps straight to PATCH
	shop.reset()
	shop.is_open = false
	var bike := shop.seat(Vehicles.Kind.ONTHEL, 0)
	game.step(1.0 / 60.0)
	_check(bike != null and shop.stage == TireShop.Stage.PATCH and pad._lights == [TirePad.Light.DONE, TirePad.Light.ACTIVE, TirePad.Light.OFF],
			"ONTHEL skips bolts straight to PATCH and lights the middle lamp")

	# Stage 2 miss freezes cursor; gold center hit pre-fills 12.5 PSI
	shop.cursor = 0.02
	_touch(0, pad.patch.get_global_rect().get_center(), true)
	_touch(0, Vector2.ZERO, false)
	_check(shop.stage == TireShop.Stage.PATCH and shop.freeze_left > 0.0, "missing the patch zone freezes the bar briefly")
	shop.freeze_left = 0.0
	shop.cursor = 0.5
	_touch(0, pad.patch.get_global_rect().get_center(), true)
	_touch(0, Vector2.ZERO, false)
	_check(shop.stage == TireShop.Stage.PUMP and shop.got_perfect and is_equal_approx(shop.psi, TireShop.PERFECT_PREFILL_PSI),
			"gold patch pre-fills %.1f PSI and advances to PUMP" % shop.psi)
	game.step(1.0 / 60.0)
	_check(pad._lights == [TirePad.Light.DONE, TirePad.Light.DONE, TirePad.Light.ACTIVE], "lamp moves to PUMP")

	# Stage 3 hold pump into green band and release completes vehicle
	var pump_pt := pad.pump.get_global_rect().get_center()
	_touch(0, pump_pt, true)
	var guard := 0
	while shop.psi < (shop.zone_min + shop.zone_max) * 0.5 and guard < 180:
		game.step(1.0 / 60.0)
		guard += 1
	_check(shop.psi >= shop.zone_min and shop.psi <= shop.zone_max, "holding PUMP raises PSI into the green band (%.1f)" % shop.psi)
	_touch(0, Vector2.ZERO, false)
	game.step(1.0 / 60.0)
	_check(shop.fixed == 1 and shop.streak == 1 and game.points > 0, "releasing in green finishes the tire (%d pts)" % game.points)

	# 2. SEDAN requires 4 wrench taps, wrong tool stalls briefly, overpressure explodes
	shop.seat(Vehicles.Kind.SEDAN, 0)
	game.step(1.0 / 60.0)
	_check(shop.stage == TireShop.Stage.BOLTS and shop.bolts_total == 4, "SEDAN starts on BOLTS with 4 nuts")
	_touch(0, pad.patch.get_global_rect().get_center(), true)
	_touch(0, Vector2.ZERO, false)
	_check(shop.lock_left > 0.0 and shop.bolts_done == 0, "pressing PATCH during BOLTS stalls instead of unbolting")
	shop.lock_left = 0.0
	for _k in 4:
		_touch(0, pad.wrench.get_global_rect().get_center(), true)
		_touch(0, Vector2.ZERO, false)
	_check(shop.stage == TireShop.Stage.PATCH, "4 wrench taps move SEDAN to PATCH")
	shop.cursor = 0.5 + shop.green_half * 0.65
	shop.press_patch()
	_check(shop.stage == TireShop.Stage.PUMP and not shop.got_perfect and is_equal_approx(shop.psi, 0.0),
			"green non-gold patch starts PUMP at 0 PSI")
	# hold pump past zone_max + OVERPRESSURE_TOL -> BOOM!
	_touch(0, pump_pt, true)
	guard = 0
	while shop.overpressure_left <= 0.0 and guard < 240:
		game.step(1.0 / 60.0)
		guard += 1
	_touch(0, Vector2.ZERO, false)
	_check(shop.overpressure_left > 0.0, "overpumping explodes the tire and cools down")
	for _k in roundi((TireShop.EXPLODE_PENALTY + 0.1) * 60.0):
		game.step(1.0 / 60.0)
	_check(is_equal_approx(shop.psi, 0.0) and shop.overpressure_left == 0.0, "after explosion cooldown PSI resets to 0")

	# 3. OJOL speed tip & VIP mistake penalty & 8-streak star comeback
	shop.reset()
	shop.is_open = false
	var ojol := shop.seat(Vehicles.Kind.OJOL, 0)
	var tips := [false]
	shop.finished.connect(func(_c: TireShop.Customer, _g: int, _p: bool, tip: bool) -> void: tips[0] = tip)
	shop.bolts_done = shop.bolts_total
	shop._enter_pump(true)
	shop.psi = (shop.zone_min + shop.zone_max) * 0.5
	ojol.patience = 0.85
	shop.is_pumping = true
	shop.pump_up()
	_check(tips[0], "fast OJOL service pays a speed tip bonus")

	var vip := shop.seat(Vehicles.Kind.VIP, 0)
	var before_p := vip.patience
	shop.press_patch()
	_check(vip.patience < before_p - 0.05, "mistake on VIP costs extra patience (%.2f -> %.2f)" % [before_p, vip.patience])

	shop.stars = 1
	shop.clean_run = TireShop.COMEBACK - 1
	shop._enter_pump(true)
	shop.psi = (shop.zone_min + shop.zone_max) * 0.5
	shop.is_pumping = true
	shop.pump_up()
	_check(shop.stars == 2, "%d clean vehicles in a row restore a lost star" % TireShop.COMEBACK)

	# 4. Special absurd visitors: TANK (TAP_LEFT + FILL), HELI (TIMING + ALTERNATE),
	# PLANE (ALTERNATE + HOLD_ZONE), DRONE (TAP_MID + TIMING), and UFO (ALTERNATE + SIMON)
	shop.reset()
	shop.is_open = false
	var wrench_pt := pad.wrench.get_global_rect().get_center()
	var patch_pt := pad.patch.get_global_rect().get_center()
	var pts_before := game.points

	# TANK: 4 wrench taps (tracks) + pump fill (yank red cork!)
	shop.seat(Vehicles.Kind.TANK, 0)
	game.step(1.0 / 60.0)
	_check(shop.stage == TireShop.Stage.SPECIAL_1 and shop.special_action == Vehicles.Action.TAP_LEFT
			and pad._lights == [TirePad.Light.ACTIVE, TirePad.Light.OFF, TirePad.Light.OFF],
			"TANK starts on SPECIAL_1 TRACKS and lights WRENCH LED")
	for _k in 4:
		_touch(0, wrench_pt, true)
		_touch(0, Vector2.ZERO, false)
	game.step(1.0 / 60.0)
	_check(shop.stage == TireShop.Stage.SPECIAL_2 and shop.special_action == Vehicles.Action.FILL
			and pad._lights == [TirePad.Light.OFF, TirePad.Light.OFF, TirePad.Light.ACTIVE],
			"4 wrench taps move TANK to SPECIAL_2 CORK and light PUMP LED")
	_touch(0, pump_pt, true)
	guard = 0
	while shop.stage != TireShop.Stage.NONE and guard < 180:
		game.step(1.0 / 60.0)
		guard += 1
	_touch(0, Vector2.ZERO, false)
	_check(shop.stage == TireShop.Stage.NONE and game.points > pts_before, "pumping yanks TANK cork and pays bonus (%d pts)" % (game.points - pts_before))

	# HELI: TIMING rotor + ALTERNATE tail (WRENCH <-> PUMP)
	shop.seat(Vehicles.Kind.HELI, 0)
	game.step(1.0 / 60.0)
	shop.cursor = 0.5
	_touch(0, patch_pt, true)
	_touch(0, Vector2.ZERO, false)
	game.step(1.0 / 60.0)
	_check(shop.stage == TireShop.Stage.SPECIAL_2 and shop.special_action == Vehicles.Action.ALTERNATE,
			"HELI rotor timing advances to ALTERNATE tail balance")
	for step_i in 4:
		var side_pt := wrench_pt if (step_i % 2 == 0) else pump_pt
		_touch(0, side_pt, true)
		_touch(0, Vector2.ZERO, false)
		game.step(1.0 / 60.0)
	_check(shop.stage == TireShop.Stage.NONE, "4 alternating WRENCH/PUMP taps finish HELI")

	# PLANE: ALTERNATE crank + HOLD_ZONE takeoff throttle
	shop.seat(Vehicles.Kind.PLANE, 0)
	for step_i in 4:
		var side_pt := wrench_pt if (step_i % 2 == 0) else pump_pt
		_touch(0, side_pt, true)
		_touch(0, Vector2.ZERO, false)
		game.step(1.0 / 60.0)
	_check(shop.stage == TireShop.Stage.SPECIAL_2 and shop.special_action == Vehicles.Action.HOLD_ZONE,
			"cranking PLANE moves to HOLD_ZONE takeoff throttle")
	_touch(0, pump_pt, true)
	guard = 0
	while shop.special_fill < (shop.special_zone_min + shop.special_zone_max) * 0.5 and guard < 180:
		game.step(1.0 / 60.0)
		guard += 1
	_touch(0, Vector2.ZERO, false)
	game.step(1.0 / 60.0)
	_check(shop.stage == TireShop.Stage.NONE, "releasing throttle in green launches PLANE")

	# DRONE: TAP_MID duct tape + TIMING parcel lock
	shop.seat(Vehicles.Kind.DRONE, 0)
	for _k in 3:
		_touch(0, patch_pt, true)
		_touch(0, Vector2.ZERO, false)
	_check(shop.stage == TireShop.Stage.SPECIAL_2 and shop.special_action == Vehicles.Action.TIMING,
			"3 PATCH taps tape DRONE and move to PARCEL timing")
	shop.cursor = 0.5
	shop.press_patch()
	_check(shop.stage == TireShop.Stage.NONE, "timing hit finishes DRONE")

	# UFO: ALTERNATE alien wires + SIMON 3-button code across WRENCH/PATCH/PUMP
	shop.seat(Vehicles.Kind.UFO, 0)
	for step_i in 4:
		var side_pt := wrench_pt if (step_i % 2 == 0) else pump_pt
		_touch(0, side_pt, true)
		_touch(0, Vector2.ZERO, false)
		game.step(1.0 / 60.0)
	_check(shop.stage == TireShop.Stage.SPECIAL_2 and shop.special_action == Vehicles.Action.SIMON and shop.simon_demo_left > 0.0,
			"UFO wires advance to SIMON code and play demo flash")
	while shop.simon_demo_left > 0.0:
		game.step(1.0 / 60.0)
	var btn_pts: Array[Vector2] = [wrench_pt, patch_pt, pump_pt]
	# wrong button triggers replay demo
	var wrong_btn := (shop.simon_seq[0] + 1) % 3
	_touch(0, btn_pts[wrong_btn], true)
	_touch(0, Vector2.ZERO, false)
	game.step(1.0 / 60.0)
	_check(shop.simon_demo_left > 0.0 and shop.special_done == 0, "wrong UFO code button replays the signal demo")
	while shop.simon_demo_left > 0.0:
		game.step(1.0 / 60.0)
	var seq := shop.simon_seq.duplicate()
	for code_btn: int in seq:
		_touch(0, btn_pts[code_btn], true)
		_touch(0, Vector2.ZERO, false)
		game.step(1.0 / 60.0)
	_check(shop.stage == TireShop.Stage.NONE, "repeating 3-button alien code beams UFO away")

	# 4b. Unmistakable button guidance across EVERY regular & special state (EN + ID, even after fixed > 10)
	shop.reset()
	shop.is_open = false
	shop.fixed = 20
	var bad_patch_prompts := []
	for lang: StringName in Loc.LANGUAGES:
		_console.set_language(lang)
		# regular BOLTS -> LEFT button highlighted, others dimmed
		shop.reset()
		shop.is_open = false
		shop.fixed = 20
		shop.seat(Vehicles.Kind.SEDAN, 0)
		game.step(1.0 / 60.0)
		if game.advice() == "" or not PixelFont.supports(game.advice()) or pad._guide_cols != [0] or pad._cue != TirePad.Cue.PRESS or pad.patch.modulate.r >= 0.9:
			bad_patch_prompts.append("%s:BOLTS(%s)" % [lang, game.advice()])
		# wrong tool flash highlights wrong button in red
		_touch(0, patch_pt, true)
		_touch(0, Vector2.ZERO, false)
		if pad._wrong_col != 1 or pad._wrong_left <= 0.0:
			bad_patch_prompts.append("%s:WRONG_FLASH" % lang)
		# regular PATCH outside green vs inside green
		shop._enter_patch()
		shop.cursor = 0.05
		game.step(1.0 / 60.0)
		if pad._guide_cols != [1] or pad._cue != TirePad.Cue.TIMING_WAIT or game.advice_tone() != &"amber":
			bad_patch_prompts.append("%s:PATCH_WAIT" % lang)
		shop.cursor = 0.5
		game.step(1.0 / 60.0)
		if pad._guide_cols != [1] or pad._cue != TirePad.Cue.TIMING_NOW or game.advice_tone() != &"green" or not PixelFont.supports(game.advice()):
			bad_patch_prompts.append("%s:PATCH_NOW" % lang)
		# regular PUMP hold vs release in green
		shop._enter_pump(false)
		shop.psi = 5.0
		game.step(1.0 / 60.0)
		if pad._guide_cols != [2] or pad._cue != TirePad.Cue.HOLD or game.advice_tone() != &"amber":
			bad_patch_prompts.append("%s:PUMP_HOLD" % lang)
		shop.psi = (shop.zone_min + shop.zone_max) * 0.5
		game.step(1.0 / 60.0)
		if pad._guide_cols != [2] or pad._cue != TirePad.Cue.RELEASE or game.advice_tone() != &"green":
			bad_patch_prompts.append("%s:PUMP_RELEASE" % lang)
		# ALTERNATE switches highlighted button live between LEFT (0) and RIGHT (2)
		shop.reset()
		shop.is_open = false
		shop.seat(Vehicles.Kind.PLANE, 0)
		game.step(1.0 / 60.0)
		var alt_left := pad._guide_cols == [0]
		_touch(0, wrench_pt, true)
		_touch(0, Vector2.ZERO, false)
		game.step(1.0 / 60.0)
		var alt_right := pad._guide_cols == [2]
		if not (alt_left and alt_right):
			bad_patch_prompts.append("%s:ALT(%s,%s)" % [lang, alt_left, alt_right])
		# UFO SIMON highlights exact flashing button during demo and all 3 color-coded buttons during repeat
		shop.reset()
		shop.is_open = false
		shop.seat(Vehicles.Kind.UFO, 0)
		shop._enter_special(2)
		game.step(1.0 / 60.0)
		var simon_demo_ok := pad._cue == TirePad.Cue.SIMON_WATCH and pad._simon_colors and pad._guide_cols == [shop.simon_show]
		while shop.simon_demo_left > 0.0:
			game.step(1.0 / 60.0)
		var simon_in_ok := pad._cue == TirePad.Cue.SIMON_INPUT and pad._simon_colors and pad._guide_cols == [0, 1, 2]
		if not (simon_demo_ok and simon_in_ok):
			bad_patch_prompts.append("%s:SIMON(%s,%s)" % [lang, simon_demo_ok, simon_in_ok])
		await _frames(2)
		_check_hud_in_bounds(game.get_node("%PatchHud"))
	_console.set_language(&"en")
	_check(bad_patch_prompts.is_empty(), "PATCH BOXX clearly highlights active button & prompt in every state (EN+ID) %s" % [bad_patch_prompts])

	# 5. Pause freezes everything & cancels pumping
	shop.seat(Vehicles.Kind.TRUCK, 0)
	shop._enter_pump(false)
	_touch(0, pump_pt, true)
	game.step(0.25)
	var psi_before := shop.psi
	game.set_paused(true)
	_check(game.paused and not shop.is_pumping and not pad.pump.is_held, "pause cancels an active pump hold")
	_touch(0, Vector2.ZERO, false)
	game.set_paused(false)
	_check(not game.paused and is_equal_approx(shop.psi, psi_before), "resuming keeps PSI intact")

	# 5. Losing all stars triggers LOST -> OVER and records best score
	game.points = 1450
	shop.stars = 1
	shop.active().patience = 0.01
	game.step(0.4)
	_check(game.phase == TinPatch.Phase.LOST and shop.stars == 0, "running out of stars closes the stall")
	_until_true(func() -> void: game.step(1.0 / 60.0), func() -> bool: return game.state == TinPatch.State.OVER)
	_check(game.state == TinPatch.State.OVER and _console.save.best_of(&"tin_patch") >= 1450,
			"game over keeps the high score (%d)" % _console.save.best_of(&"tin_patch"))
	game.start_run()
	_check(game.state == TinPatch.State.PLAYING and shop.stars == shop.max_stars and game.points == 0,
			"START restarts cleanly after game over")
	game.set_physics_process(true)


# a bot fixes tires through all 5 Indonesian roadside places
func _test_workshop() -> void:
	var game: TinPatch = _console.cartridge
	_check_places(PatchPlaces.ALL, ["road", "ground", "sky", "ridge"])
	seed(7)
	game.set_physics_process(false)
	game.start_run()
	await _frames(2)
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var shop := game.shop
	var bot := PatchBot.new()
	bot.bolt_pace = 0.14
	bot.aim_error = 0.01
	bot.pump_margin = 0.12
	bot.slip = 0.0
	var places := {}
	var seen_kinds := {}
	var time := 0.0
	var slow := 0
	var light := game.street._sun.light_color
	var sudden := 0.0
	var was_pumping := false
	while time < 420.0 and places.size() < PatchPlaces.ALL.size():
		bot.think(shop, 1.0 / 60.0)
		if bot.wrench_tap:
			shop.press_wrench()
		if bot.patch_tap:
			shop.press_patch()
		if bot.pump_tap:
			shop.pump_down()
			shop.pump_up()
		elif bot.pump_hold and not was_pumping:
			shop.pump_down()
		elif not bot.pump_hold and was_pumping:
			shop.pump_up()
		was_pumping = bot.pump_hold
		if shop.active() != null:
			seen_kinds[shop.active().kind] = true
		shop.stars = maxi(shop.stars, 2)
		var began := Time.get_ticks_usec()
		game._run(1.0 / 60.0)
		slow += int(Time.get_ticks_usec() - began > 12000)
		time += 1.0 / 60.0
		places[game.street.place()] = true
		var now := game.street._sun.light_color
		sudden = maxf(sudden, Vector3(now.r - light.r, now.g - light.g, now.b - light.b).length())
		light = now
		if roundi(time * 60.0) % 60 == 0:
			await process_frame
	game.set_physics_process(true)
	_check(places.size() == PatchPlaces.ALL.size(), "the stall moves through all %d places (%d fixed, %.0f s)" % [places.size(), shop.fixed, time])
	_check(seen_kinds.size() >= 15 and seen_kinds.has(Vehicles.Kind.TANK) and seen_kinds.has(Vehicles.Kind.HELI) and seen_kinds.has(Vehicles.Kind.UFO),
			"nearly every regular & special vehicle visits (%d of %d)" % [seen_kinds.size(), Vehicles.Kind.size()])
	_check(sudden < 0.02, "the light changes gradually (%.3f)" % sudden)
	_check(slow <= 3, "a step does not take long (%d slow steps)" % slow)
	await _frames(3)
	_check(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 20, "nothing piles up (%d vs %d)" % [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), nodes])


func _test_assets() -> void:
	var banned := ["png", "jpg", "glb", "gltf", "obj", "wav", "ogg", "mp3"]
	var found := _find_files("res://", banned)
	_check(found.is_empty(), "no external assets %s" % [found])


# the look is a project rule, see art_and_sound_style_guide.md
func _test_artstyle() -> void:
	var viewport: SubViewport = _main.get_node("%SubViewport")
	var container: SubViewportContainer = _main.get_node("%SubViewportContainer")
	_check(viewport.size.x >= 300 and viewport.size.x <= 400, "picture is ps1 sized (%s)" % viewport.size)
	for width: float in [720.0, 1080.0, 1440.0]:
		var picture := width / PsxScreen.pixel_size(Vector2(width, width * 1.3))
		_check(picture >= 240.0 and picture <= 400.0, "a %d px phone gets a ps1 sized picture (%d px)" % [width, picture])
	_check(viewport.msaa_3d == Viewport.MSAA_DISABLED and viewport.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED,
			"no anti-aliasing")
	_check(container.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "picture is enlarged without smoothing")
	_check(container.material is ShaderMaterial, "picture goes through the 15 bit dither")
	for kind: MeshFactory.Kind in MeshFactory.Kind.values():
		var count := _triangles(MeshFactory.infantry_upper(kind)) + _triangles(MeshFactory.infantry_leg(kind)) * 2
		_check(count <= 500, "%s stays under 500 triangles (%d)" % [MeshFactory.Kind.keys()[kind], count])
	var shapes := {}
	for kind: MeshFactory.Kind in MeshFactory.Kind.values():
		shapes[MeshFactory.infantry_upper(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
	_check(shapes.size() == MeshFactory.Kind.size(), "every unit has its own silhouette, not just a colour (%d)" % shapes.size())
	var bullet := Color("ff3a1a")
	for kind: MeshFactory.Kind in MeshFactory.Kind.values():
		var debris := MeshFactory.debris(kind)
		var gap := Vector3(debris.r - bullet.r, debris.g - bullet.g, debris.b - bullet.b).length()
		_check(gap > 0.3, "%s debris does not look like an enemy bullet (%.2f)" % [MeshFactory.Kind.keys()[kind], gap])
	var heavy := MeshFactory.Prop.values().filter(func(kind: MeshFactory.Prop) -> bool: return _triangles(MeshFactory.prop(kind)) > 120)
	_check(heavy.is_empty(), "all %d props stay under 120 triangles %s" % [MeshFactory.Prop.size(), heavy])
	_start()
	for kind: MeshFactory.Kind in EnemyAI.SPECS:
		_game.spawn_enemy(kind, Vector3.ZERO, 1)
	_check_look()
	var soft := []
	for id: StringName in UpgradeSystem.TITLES:
		if not PixelFont.supports(UpgradeSystem.TITLES[id] + UpgradeSystem.describe(id, _game.player)):
			soft.append(id)
	_check(soft.is_empty(), "upgrade cards use the pixel font %s" % [soft])

	for kind: CarFactory.Kind in CarFactory.SPECS:
		shapes[CarFactory.traffic(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = "car %d" % kind
		_check(_triangles(CarFactory.traffic(kind)) <= 500, "%s stays under 500 triangles" % CarFactory.Kind.keys()[kind])
	_check(shapes.size() == MeshFactory.Kind.size() + CarFactory.SPECS.size(), "every vehicle has its own silhouette")
	_check(_triangles(CarFactory.player()) + _triangles(CarFactory.wheel()) * 4 <= 500, "so does the player's car")
	var fronts := {}
	var heaviest := 0
	for stamp in CargoPlaces.ALL.size():
		for width: float in CrateFactory.WIDTHS:
			for is_heavy: bool in [false, true]:
				heaviest = maxi(heaviest, _triangles(CrateFactory.crate(stamp, width, is_heavy)))
		fronts[CrateFactory.crate(stamp, 1.0, false).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = stamp
	_check(heaviest <= 120, "crates stay under 120 triangles (%d)" % heaviest)
	_check(fronts.size() == CargoPlaces.ALL.size(), "every port has its own stamp, not just a colour (%d)" % fronts.size())
	_check(_triangles(CrateFactory.freighter()) <= 1000, "the ship stays under 1000 triangles (%d)" % _triangles(CrateFactory.freighter()))
	fronts.clear()
	for kind: FishBook.Kind in FishBook.SPECS:
		fronts[FishFactory.fish(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
		_check(_triangles(FishFactory.fish(kind)) <= 500, "%s stays under 500 triangles" % FishBook.SPECS[kind].title)
	_check(fronts.size() == FishBook.SPECS.size(), "every fish has its own silhouette (%d)" % fronts.size())
	var crew := _triangles(FishFactory.boat()) + _triangles(FishFactory.angler()) + _triangles(FishFactory.leg()) * 2
	_check(crew <= 1000, "boat and angler stay under 1000 triangles (%d)" % crew)
	fronts.clear()
	for kind: TrainFactory.Beast in TrainFactory.Beast.values():
		fronts[TrainFactory.beast(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
	for look: TrainFactory.Look in TrainFactory.Look.values():
		fronts[TrainFactory.rider(look, true).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = "rider %d" % look
		_check(_triangles(TrainFactory.rider(look, true)) <= 500, "rider %d stays under 500 triangles" % look)
	_check(fronts.size() == TrainFactory.Beast.size() + TrainFactory.Look.size(), "every animal and rider has its own silhouette (%d)" % fronts.size())
	_check(_triangles(TrainFactory.engine()) <= 500 and _triangles(TrainFactory.wagon(0)) <= 500, "engine and wagons stay under 500 triangles (%d, %d)" % [_triangles(TrainFactory.engine()), _triangles(TrainFactory.wagon(0))])
	fronts.clear()
	var tones := {"arrow": YardFactory.LEAD}
	for kind: Goods.Kind in Goods.Kind.values():
		fronts[YardFactory.wagon(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
		_check(_triangles(YardFactory.wagon(kind)) <= 500, "wagon %d stays under 500 triangles (%d)" % [kind, _triangles(YardFactory.wagon(kind))])
		for other: Variant in tones:
			var tone: Color = Goods.COLORS[kind]
			var gap := Vector3(tone.r - tones[other].r, tone.g - tones[other].g, tone.b - tones[other].b).length()
			_check(gap > 0.3, "%s can be told from %s (%.2f)" % [Goods.Kind.keys()[kind], other, gap])
		tones[Goods.Kind.keys()[kind]] = Goods.COLORS[kind]
	_check(fronts.size() == Goods.Kind.size(), "all goods have their own silhouette, not just a colour (%d)" % fronts.size())
	_check(_triangles(YardFactory.engine()) <= 500 and _triangles(YardFactory.tower()) <= 500, "so do engine and tower (%d, %d)" % [_triangles(YardFactory.engine()), _triangles(YardFactory.tower())])
	fronts.clear()
	var guests := 0
	for look in Kitchen.LOOKS:
		fronts[DinerFactory.head(look, false).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = look
		guests = maxi(guests, _triangles(DinerFactory.head(look, true)) + _triangles(DinerFactory.body(look, true)) + _triangles(DinerFactory.eyes()) + _triangles(DinerFactory.key()))
	for part: Parts.Kind in Parts.Kind.values():
		fronts[DinerFactory.part(part).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = "part %d" % part
		_check(_triangles(DinerFactory.part(part)) <= 180, "%s stays under 180 triangles (%d)" % [Parts.NAMES[part], _triangles(DinerFactory.part(part))])
	_check(fronts.size() == Kitchen.LOOKS + Parts.Kind.size() and guests <= 500, "every guest and part has its own silhouette (%d, up to %d triangles)" % [fronts.size(), guests])
	fronts.clear()
	heaviest = 0
	for kind: VaultFactory.Decor in VaultFactory.Decor.values():
		fronts[VaultFactory.decor(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
		heaviest = maxi(heaviest, _triangles(VaultFactory.decor(kind)))
	_check(fronts.size() == VaultFactory.Decor.size() and heaviest <= 120, "what stands in the rooms stays light (up to %d triangles)" % heaviest)
	heaviest = 0
	fronts.clear()
	for tower: CopterFactory.Tower in CopterFactory.Tower.values():
		heaviest = maxi(heaviest, _triangles(CopterFactory.tower(tower)))
		fronts[CopterFactory.tower(tower).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = tower
	for place in CopterPlaces.ALL.size():
		for look in 4:
			heaviest = maxi(heaviest, _triangles(CopterFactory.roof(place, RoofTown.Size.BIG, look)))
	_check(fronts.size() == CopterFactory.Tower.size() and heaviest <= 120, "roofs and towers stay light (up to %d triangles)" % heaviest)
	var copter := _triangles(CopterFactory.body()) + _triangles(CopterFactory.rotor()) + _triangles(CopterFactory.tail_rotor())
	heaviest = 0
	for pose: CopterFactory.Pose in CopterFactory.Pose.values():
		heaviest = maxi(heaviest, _triangles(CopterFactory.person(0, pose)))
	_check(copter <= 500 and heaviest <= 260 and _triangles(CopterFactory.barge()) <= 260, "copter %d, person %d, barge %d triangles" % [copter, heaviest, _triangles(CopterFactory.barge())])
	heaviest = 0
	fronts.clear()
	for kind: PinFactory.Toy in PinFactory.Toy.values():
		heaviest = maxi(heaviest, _triangles(PinFactory.toy(kind, true)))
		fronts[PinFactory.toy(kind, true).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
	_check(fronts.size() == PinFactory.Toy.size() and heaviest <= 180, "every table has toys of its own (up to %d triangles)" % heaviest)
	heaviest = 0
	for theme in PinThemes.ALL.size():
		var table := PinTable.new()
		table.setup(theme, 0)
		heaviest = maxi(heaviest, _triangles(PinFactory.floor_of(theme)) + _triangles(PinFactory.cabinet(theme)) + _triangles(PinFactory.inner(table)))
	_check(heaviest <= 1000, "a table stays under 1000 triangles (%d)" % heaviest)
	heaviest = 0
	fronts.clear()
	for kind: MarbleFactory.Scene in MarbleFactory.Scene.values():
		heaviest = maxi(heaviest, _triangles(MarbleFactory.scene(kind)))
		fronts[MarbleFactory.scene(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
	_check(fronts.size() == MarbleFactory.Scene.size() and heaviest <= 240, "what floats beside the way stays light (up to %d triangles)" % heaviest)
	_check(_triangles(MarbleFactory.marble()) <= 180 and _triangles(MarbleFactory.little(0)) <= 60, "so do the marbles (%d, %d)" % [_triangles(MarbleFactory.marble()), _triangles(MarbleFactory.little(0))])
	fronts.clear()
	heaviest = 0
	for look: Foes.Look in Foes.Look.values():
		fronts[BoxerFactory.body(look).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = look
		heaviest = maxi(heaviest, _triangles(BoxerFactory.body(look)) + _triangles(BoxerFactory.legs(look)) + _triangles(BoxerFactory.pad(look)) * 4 + _triangles(BoxerFactory.crossed_eyes()))
	heaviest += (_triangles(BoxerFactory.shears()) + _triangles(BoxerFactory.glove(false))) * 2
	_check(fronts.size() == Foes.ALL.size() and heaviest <= 1000, "every boxer has its own silhouette (up to %d triangles)" % heaviest)
	heaviest = 0
	for mesh: ArrayMesh in [BoxerFactory.floodlight(), BoxerFactory.stand(), BoxerFactory.tank(), BoxerFactory.fan(0), BoxerFactory.fan(3)]:
		heaviest = maxi(heaviest, _triangles(mesh))
	_check(heaviest <= 120, "what stands around the ring stays light (up to %d triangles)" % heaviest)
	heaviest = 0
	fronts.clear()
	for style: FireFactory.Style in FireFactory.Style.values():
		var across := Blaze.LARGEST.x
		fronts[FireFactory.roof(style, across).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = style
		heaviest = maxi(heaviest, _triangles(FireFactory.ground_floor(style, across)) + _triangles(FireFactory.storey(style, across)) * Blaze.LARGEST.y + _triangles(FireFactory.roof(style, across)))
	_check(fronts.size() == FireFactory.Style.size() and heaviest <= 1600, "every place has houses of its own (up to %d triangles)" % heaviest)
	heaviest = 0
	for mesh: ArrayMesh in [FireFactory.flame(), FireFactory.soot(), FireFactory.boards(), FireFactory.drips(), FireFactory.person(0), FireFactory.paint_tins()]:
		heaviest = maxi(heaviest, _triangles(mesh))
	_check(heaviest <= 120, "what goes on in a window stays light (up to %d triangles)" % heaviest)
	var pump := _triangles(FireFactory.engine()) + _triangles(FireFactory.wheel()) * 4 + _triangles(FireFactory.rocker()) + _triangles(FireFactory.nozzle())
	_check(pump <= 1000 and _triangles(FireFactory.fireman()) <= 500, "engine and crew stay light (%d, %d)" % [pump, _triangles(FireFactory.fireman())])
	var army := {}
	heaviest = 0
	for kind: Siege.Kind in Siege.SPECS:
		army[CastleFactory.unit(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
		heaviest = maxi(heaviest, _triangles(CastleFactory.unit(kind)) + _triangles(CastleFactory.key()))
	_check(army.size() == Siege.SPECS.size() and heaviest <= 500, "everybody in the army has a shape of their own (up to %d triangles)" % heaviest)
	var wall := _triangles(CastleFactory.castle(Rampart.WIDE, Rampart.FRONT, Rampart.BACK, Rampart.TOP)) + _triangles(CastleFactory.merlon()) * Rampart.BLOCKS + _triangles(CastleFactory.big_wheel()) * 6
	var sling := _triangles(CastleFactory.frame()) + _triangles(CastleFactory.arm())
	_check(wall <= 1300 and sling <= 500 and _triangles(CastleFactory.fire()) <= 180, "castle, catapult and fire stay light (%d, %d, %d)" % [wall, sling, _triangles(CastleFactory.fire())])
	var band := {}
	heaviest = 0
	for player: BeatFactory.Player in BeatFactory.Player.values():
		band[BeatFactory.musician(player).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = player
		heaviest = maxi(heaviest, _triangles(BeatFactory.musician(player)) + _triangles(BeatFactory.leg()) * 2)
	_check(band.size() == BeatFactory.Player.size() and heaviest <= 500, "every musician has their own silhouette (up to %d triangles)" % heaviest)
	band.clear()
	for column in Drumline.COLUMNS:
		band[BeatFactory.pin(column).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = column
	_check(band.size() == Drumline.COLUMNS, "every drum has pins of its own shape, not just a colour")
	_check(_triangles(BeatFactory.barrel()) <= 1000 and _triangles(BeatFactory.lanterns()) <= 120, "barrel and lanterns stay light (%d, %d)" % [_triangles(BeatFactory.barrel()), _triangles(BeatFactory.lanterns())])
	var mouse := _triangles(VaultFactory.mouse_body()) + _triangles(VaultFactory.mouse_head()) + _triangles(VaultFactory.key()) + _triangles(VaultFactory.can())
	var cat := _triangles(VaultFactory.cat()) + _triangles(VaultFactory.cat_leg()) * 2
	var safe := _triangles(VaultFactory.safe_body(Color.GRAY)) + _triangles(VaultFactory.safe_door(Color.GRAY)) + _triangles(VaultFactory.dial())
	_check(mouse <= 500 and cat <= 500 and safe <= 500, "mouse, cat and safe stay under 500 triangles (%d, %d, %d)" % [mouse, cat, safe])
	var sky := {}
	heaviest = 0
	for kind: KiteDuel.Kind in KiteDuel.Kind.values():
		sky[KiteFactory.rival(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
		heaviest = maxi(heaviest, _triangles(KiteFactory.rival(kind)) + _triangles(KiteFactory.link(true)) * (KiteView.LINKS if kind == KiteDuel.Kind.DRAGON else 0))
	_check(sky.size() == KiteDuel.Kind.size() and heaviest <= 500, "every kite has its own silhouette (up to %d triangles)" % heaviest)
	var cart := _triangles(KiteFactory.becak()) + _triangles(KiteFactory.wheel()) * 3 + _triangles(KiteFactory.driver())
	_check(cart <= 1000 and _triangles(KiteFactory.flier(0)) + _triangles(KiteFactory.arms(0)) <= 500, "so do the fliers, and the becak stays light (%d)" % cart)
	var monkey := 0
	for mesh: ArrayMesh in [TrapezeFactory.monkey(), TrapezeFactory.arms(), TrapezeFactory.legs(), TrapezeFactory.tail()]:
		monkey += _triangles(mesh)
	heaviest = 0
	for mesh: ArrayMesh in [TrapezeFactory.mast(11.0, 0), TrapezeFactory.net(4.0), TrapezeFactory.hoop(), TrapezeFactory.partner(3.0), TrapezeFactory.swing(3.2), TrapezeFactory.bunting(6.0)]:
		heaviest = maxi(heaviest, _triangles(mesh))
	_check(monkey <= 500 and heaviest <= 250, "the monkey and what it hangs on stay light (%d, up to %d triangles)" % [monkey, heaviest])
	var octopus := _triangles(CentralFactory.octopus()) + _triangles(CentralFactory.arm(JackPad.COLORS[0], true)) * Exchange.CORDS
	heaviest = 0
	for kind: CentralPlaces.House in CentralPlaces.House.values():
		heaviest = maxi(heaviest, maxi(_triangles(CentralFactory.house(kind, 0)), _triangles(CentralFactory.house(kind, 1))))
	_check(octopus <= 1000 and heaviest <= 150, "the octopus and its towns stay light (%d, houses up to %d)" % [octopus, heaviest])
	var pictures := {}
	for kind: Exchange.Sign in Exchange.Sign.values():
		pictures[CentralFactory.sign(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
	_check(pictures.size() == Exchange.HOUSES, "every house picture has an outline of its own, not just a colour")
	var zoo := {}
	heaviest = 0
	for kind: Safari.Kind in Safari.Kind.values():
		zoo[SafariFactory.body(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
		heaviest = maxi(heaviest, _triangles(SafariFactory.body(kind)) + _triangles(SafariFactory.head(kind)) + _triangles(SafariFactory.key())
				+ _triangles(SafariFactory.leg(kind)) * (2 if kind in SafariFactory.BIPEDS else 4))
	_check(zoo.size() == Safari.Kind.size() and heaviest <= 500, "every animal has its own silhouette (up to %d triangles)" % heaviest)
	var sights := {}
	heaviest = 0
	for kind: RocketFactory.Scene in RocketFactory.Scene.values():
		sights[RocketFactory.scene(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
		heaviest = maxi(heaviest, _triangles(RocketFactory.scene(kind)))
	_check(sights.size() == RocketFactory.Scene.size() and heaviest <= 240, "what the rocket passes stays light (up to %d triangles)" % heaviest)
	var rocket := _triangles(RocketFactory.hull()) + _triangles(RocketFactory.nose(0)) + _triangles(RocketFactory.pane(0)) + _triangles(RocketFactory.pilot(true))
	_check(rocket <= 1000 and _triangles(RocketFactory.jumper()) <= 500 and _triangles(RocketFactory.gantry()) <= 500, "so do rocket, pilot and island (%d, %d, %d)" % [rocket, _triangles(RocketFactory.jumper()), _triangles(RocketFactory.gantry())])
	var fleet := {}
	heaviest = 0
	for kind: Vehicles.Kind in Vehicles.Kind.values():
		fleet[PatchFactory.vehicle(kind).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]] = kind
		heaviest = maxi(heaviest, _triangles(PatchFactory.vehicle(kind)))
	_check(fleet.size() == Vehicles.Kind.size() and heaviest <= 500, "all %d tire-shop vehicles have unique silhouettes (up to %d triangles)" % [fleet.size(), heaviest])
	var heaviest_bench := 0
	for kind: Vehicles.Kind in Vehicles.SPECIAL:
		heaviest_bench = maxi(heaviest_bench, _triangles(PatchFactory.special_bench(kind)))
	var bench_tris := _triangles(PatchFactory.workbench()) + _triangles(PatchFactory.tire()) + _triangles(PatchFactory.rim()) + _triangles(PatchFactory.wrench()) + _triangles(PatchFactory.patch_clamp()) + _triangles(PatchFactory.pump_body()) + _triangles(PatchFactory.pump_handle())
	_check(_triangles(PatchFactory.tent()) <= 120 and bench_tris <= 600 and heaviest_bench <= 240
			and _triangles(PatchFactory.rotor_blades()) <= 60 and _triangles(PatchFactory.prop_blade()) <= 60 and _triangles(PatchFactory.ufo_ring()) <= 120,
			"roadside tent, workbench & special props stay light (%d, %d, special up to %d)" % [_triangles(PatchFactory.tent()), bench_tris, heaviest_bench])
	for id: StringName in [&"tin_rally", &"tin_cargo", &"tin_angler", &"tin_express", &"tin_signal", &"tin_diner", &"tin_vault", &"tin_copter", &"tin_pinball", &"tin_marble", &"tin_boxer", &"tin_fire", &"tin_castle", &"tin_beat", &"tin_kite", &"tin_trapeze", &"tin_central", &"tin_safari", &"tin_rocket", &"tin_patch", &"home"]:
		await _insert(id)
		_check_look()


# levels and character of the sounds, see art_and_sound_style_guide.md
func _test_sound() -> void:
	var sounds := _console.audio._sounds
	_check(sounds.keys() == AudioSynth.MIX.keys(), "every sound has a level in the mix")
	var loudness := {}
	var brightness := {}
	for id: StringName in sounds:
		var frames: PackedVector2Array = sounds[id]
		var peak := 0.0
		var energy := 0.0
		var crossings := 0
		for i in frames.size():
			peak = maxf(peak, absf(frames[i].x))
			energy += frames[i].x * frames[i].x
			crossings += int(i > 0 and signf(frames[i].x) != signf(frames[i - 1].x))
		var seconds := frames.size() / AudioSynth.RATE
		var bus := &"Ambient" if id in AudioSynth.AMBIENT else &"SFX"
		loudness[id] = linear_to_db(sqrt(energy / frames.size())) + AudioSynth.MIX[id] \
				+ AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))
		brightness[id] = crossings / seconds
		_check(seconds <= 0.5 and peak <= 0.95 and absf(frames[0].x) < 0.01 and absf(frames[-1].x) < 0.01,
				"%s is short, unclipped and ends in silence (%.2f s, peak %.2f, %.1f db)" % [id, seconds, peak, loudness[id]])
	_check(loudness.values().max() == loudness[&"hurt"], "getting hurt is the loudest sound")
	for id: StringName in [&"shot", &"enemy_shot", &"hit", &"step", &"move", &"latch", &"servo", &"land", &"release", &"link", &"creak", &"cast", &"plop", &"click", &"wind", &"chuff", &"clack", &"stack", &"munch", &"catch", &"clank", &"paw", &"aboard", &"bop", &"boing", &"tock", &"punch", &"pump", &"hiss", &"fling", &"kick", &"snare", &"tom", &"cymbal", &"ring", &"shutter"]:
		_check(loudness[id] <= loudness[&"hurt"] - 6.0, "%s repeats often and stays 6 db below hurt" % id)
	_check(loudness[&"enemy_shot"] < loudness[&"shot"] and brightness[&"enemy_shot"] < brightness[&"shot"],
			"enemy shots are quieter and darker than the player's")
	_check(_console.audio._loops.keys() == AudioSynth.LOOPS.keys(), "every held note has a level in the mix")
	for id: StringName in AudioSynth.LOOPS:
		var stream: AudioStreamWAV = _console.audio._loops[id].stream
		var energy := 0.0
		for i in stream.loop_end:
			energy += pow(stream.data.decode_s16(i * 2) / 32768.0, 2.0)
		var level: float = linear_to_db(sqrt(energy / stream.loop_end)) + AudioSynth.LOOPS[id] \
				+ AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"SFX"))
		_check(level <= loudness[&"hurt"] - 12.0, "%s never stops and stays 12 db below hurt (%.1f db)" % [id, level])
		var tail_ok := not stream.stereo and stream.loop_begin == 0 \
				and stream.data.size() >= (stream.loop_end + AudioSynth.TAIL_PAD) * 2
		if tail_ok:
			for p in AudioSynth.TAIL_PAD:
				if stream.data.decode_s16((stream.loop_end + p) * 2) != stream.data.decode_s16((p % stream.loop_end) * 2):
					tail_ok = false
					break
		_check(tail_ok, "%s loop has %d wrapped tail pad samples past loop_end" % [id, AudioSynth.TAIL_PAD])
	_check(AudioServer.get_bus_name(0) == "Master" and AudioServer.get_bus_index(&"SFX") > 0 \
			and AudioServer.get_bus_index(&"Ambient") > 0 and AudioServer.get_bus_index(&"Music") > 0,
			"audio buses keep Master at index 0")

	# procedural BGM covers Home + all 20 non-rhythm cartridges, stays unclipped & >= 12 dB below hurt
	var missing_bgm := []
	if not ConsoleBgm.has_theme(Cartridges.HOME):
		missing_bgm.append(Cartridges.HOME)
	for game in Cartridges.GAMES:
		if game.id != &"tin_beat" and not ConsoleBgm.has_theme(game.id):
			missing_bgm.append(game.id)
	_check(missing_bgm.is_empty() and not ConsoleBgm.has_theme(&"tin_beat"),
			"ConsoleBgm defines original themes for Home + all 20 non-rhythm games (yielding to BEAT BOXX) %s" % [missing_bgm])
	var bgm_peak := 0.0
	var bgm_level := -INF
	var music_bus_db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music"))
	var seen_grooves := {}
	var seen_bpms := {}
	var seen_keys := {}
	var seen_chords := {}
	var seen_rhythms := {}
	var seen_sigs := {}
	var bgm_dupes := []
	for id: StringName in ConsoleBgm.theme_ids():
		var spec: Dictionary = ConsoleBgm.THEMES[id]
		var key_sig := "%d:%s" % [int(spec.root), str(spec.scale)]
		var chord_sig := str(spec.chords)
		var rhythm_sig := str(ConsoleBgm.MOTIF_RHYTHMS[spec.groove])
		if seen_grooves.has(spec.groove): bgm_dupes.append("%s:groove" % id)
		if seen_bpms.has(spec.bpm): bgm_dupes.append("%s:bpm" % id)
		if seen_keys.has(key_sig): bgm_dupes.append("%s:key" % id)
		if seen_chords.has(chord_sig): bgm_dupes.append("%s:chords" % id)
		if seen_rhythms.has(rhythm_sig): bgm_dupes.append("%s:rhythm" % id)
		seen_grooves[spec.groove] = true
		seen_bpms[spec.bpm] = true
		seen_keys[key_sig] = true
		seen_chords[chord_sig] = true
		seen_rhythms[rhythm_sig] = true
		var bar_frames := ConsoleBgm.render_bar(id, 0)
		var wave_sig := "%d:%.4f:%.4f" % [bar_frames.size(), bar_frames[bar_frames.size() / 3].x, bar_frames[bar_frames.size() * 2 / 3].x]
		if seen_sigs.has(wave_sig): bgm_dupes.append("%s:wave" % id)
		seen_sigs[wave_sig] = true
		for frame in bar_frames:
			bgm_peak = maxf(bgm_peak, maxf(absf(frame.x), absf(frame.y)))
		bgm_level = maxf(bgm_level, _level_of(bar_frames) + ConsoleBgm.BASE_DB + music_bus_db)
	_check(bgm_dupes.is_empty(), "every single BGM theme has unique groove, BPM, key/scale, chords, rhythm & waveform %s" % [bgm_dupes])
	_check(bgm_peak < MusicPlayer.PEAK and bgm_level <= loudness[&"hurt"] - 12.0,
			"all %d BGM themes stay unclipped and >= 12 dB below hurt (peak %.2f, %.1f vs %.1f dB)" % [
				ConsoleBgm.theme_ids().size(), bgm_peak, bgm_level, loudness[&"hurt"]])

	# Settings row 8 toggles MUSIC independently from Master sound and persists
	var music_bus := AudioServer.get_bus_index(&"Music")
	var home := _console.cartridge as Home
	if home != null and home.is_booting:
		home._finish_boot()
	home.open_settings()
	await _frames(2)
	home.select_setting(8)
	var muted_only_music := _console.save.music_muted and SaveData.new(_save_path).music_muted \
			and AudioServer.is_bus_mute(music_bus) and not AudioServer.is_bus_mute(0)
	home.select_setting(8)
	var unmuted_music := not _console.save.music_muted and not SaveData.new(_save_path).music_muted \
			and not AudioServer.is_bus_mute(music_bus)
	home.close_settings()
	await _settle_pad()
	_check(muted_only_music and unmuted_music,
			"Settings row 8 toggles MUSIC independently from SFX and saves it")


# Android stability, low-end optimization, Back/Exit confirmation, atomic save, and release preset guards
func _test_android() -> void:
	# 1. Rendering & GLES3 MSAA mobile lock
	_check(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile") == "gl_compatibility",
			"mobile renderer is gl_compatibility")
	_check(bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc")),
			"ETC2/ASTC VRAM compression enabled")
	_check(int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d.mobile")) == 0,
			"project.godot locks msaa_3d.mobile to 0")
	_check(not bool(ProjectSettings.get_setting("application/config/quit_on_go_back")),
			"project.godot disables quit_on_go_back")
	_check(int(ProjectSettings.get_setting("display/window/handheld/orientation")) == 1,
			"handheld orientation locked to portrait")
	var msaa_locked := true
	for preset_msaa in [0, 1, 2]:
		if GraphicsQuality.effective_msaa_3d(preset_msaa, true) != Viewport.MSAA_DISABLED:
			msaa_locked = false
	_check(msaa_locked, "GraphicsQuality forces MSAA_DISABLED on mobile for every preset")
	_check(GraphicsQuality.effective_resolution_scale(GraphicsQuality.Preset.AUTO, true) <= 0.85 \
			and GraphicsQuality.effective_resolution_scale(GraphicsQuality.Preset.LOW, true) <= 0.85,
			"mobile Auto and Low cap 3D resolution scale at <= 0.85")
	_check(GraphicsQuality.particle_scale(GraphicsQuality.Preset.LOW, true) < GraphicsQuality.particle_scale(GraphicsQuality.Preset.HIGH, true),
			"Low preset reduces particle count")
	_check(GraphicsQuality.is_low_end_gpu_name("Mali-400 MP") and GraphicsQuality.is_low_end_gpu_name("PowerVR Rogue GE8320") \
			and GraphicsQuality.is_low_end_gpu_name("Adreno (TM) 308") and not GraphicsQuality.is_low_end_gpu_name("Adreno (TM) 750"),
			"GraphicsQuality classifies low-end mobile GPUs accurately")

	# every SubViewport in the scene (including BakedRect, CardView, PhotoLab) must keep msaa_3d disabled
	var bad_viewports := []
	for vp: Node in _main.find_children("*", "SubViewport", true, false):
		if (vp as SubViewport).msaa_3d != Viewport.MSAA_DISABLED:
			bad_viewports.append(vp.name)
	await _insert(&"tin_safari")
	for vp: Node in _main.find_children("*", "SubViewport", true, false):
		if (vp as SubViewport).msaa_3d != Viewport.MSAA_DISABLED:
			bad_viewports.append("safari:" + vp.name)
	await _insert(Cartridges.HOME)
	_check(bad_viewports.is_empty(), "every SubViewport keeps msaa_3d disabled %s" % [bad_viewports])

	# quality setting in Home persists and updates scaling_3d_scale
	_console.set_quality(GraphicsQuality.Preset.LOW)
	_check(is_equal_approx(_console.picture.scaling_3d_scale, 0.75) and SaveData.new(_save_path).quality == GraphicsQuality.Preset.LOW,
			"Low quality applies 0.75 scaling_3d_scale and saves")
	_console.set_quality(GraphicsQuality.Preset.AUTO)
	_check(_console.picture.msaa_3d == Viewport.MSAA_DISABLED and SaveData.new(_save_path).quality == GraphicsQuality.Preset.AUTO,
			"Auto quality restores cleanly with MSAA disabled")

	# 2. Procedural AudioStreamWAV helper tail padding & deterministic cache
	var test_pcm := PackedFloat32Array()
	test_pcm.resize(64)
	for i in 64:
		test_pcm[i] = sin(TAU * float(i) / 64.0) * 0.5
	var loop_wav := AudioSynth.make_pcm16_wav(test_pcm, 22050, true)
	var one_wav := AudioSynth.make_pcm16_wav(test_pcm, 22050, false)
	var wav_ok := loop_wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and loop_wav.loop_end == 64 \
			and loop_wav.data.size() == (64 + AudioSynth.TAIL_PAD) * 2 \
			and one_wav.data.size() == (64 + AudioSynth.TAIL_PAD) * 2 \
			and loop_wav.data.decode_s16(64 * 2) == loop_wav.data.decode_s16(0) \
			and one_wav.data.decode_s16(64 * 2) == 0
	_check(wav_ok, "make_pcm16_wav writes 16-sample wrapped/zero tail padding")
	var key_a := _console.audio.cache_key()
	var key_b := _console.audio.cache_key()
	_check(key_a.length() == 16 and key_a == key_b and FileAccess.file_exists(_console.audio.cache_path()),
			"AudioSynth disk cache key is deterministic and stored in user://")

	# 3. Android Back routing, CanvasLayer ordering, ExitDialog & orphan check
	_check(_console._confirm_layer.layer > _console._modal_layer.layer and _console._modal_layer.layer > 0,
			"CanvasLayer hierarchy puts ExitDialog above modals and cartridge/splash")
	var bad_exit := []
	for lang: StringName in Loc.LANGUAGES:
		_console._exit_dialog.open(lang)
		var need := _console._exit_dialog._card.get_combined_minimum_size()
		if need.x > PsxScreen.HUD_SIZE.x or need.y > PsxScreen.HUD_SIZE.y:
			bad_exit.append("%s %s" % [lang, need])
		for control: Control in _console._exit_dialog.find_children("*", "Control", true, false):
			if control is Label or control is Button:
				var is_px: bool = control.get_theme_font("font") == PixelFont.get_font() \
						and control.get_theme_font_size("font_size") % PixelFont.SIZE == 0
				if not is_px or not PixelFont.supports(control.text):
					bad_exit.append("%s font:%s" % [lang, control.text])
	_console._exit_dialog.visible = false
	_check(bad_exit.is_empty(), "ExitDialog fits smallest picture with PixelFont in every language %s" % [bad_exit])

	var home := _console.cartridge as Home
	if home.is_booting:
		_main.get_node("%StartPill").tapped.emit()
		await _frames(2)
	home.open_settings()
	await _frames(2)
	# verify Quality row (index 6) cycles preset and persists
	home.select_setting(6)
	var after_quality := _console.save.quality
	_console.set_quality(GraphicsQuality.Preset.AUTO)
	_check(after_quality == GraphicsQuality.Preset.LOW, "Settings row 6 cycles GraphicsQuality to LOW")
	_console.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	_check(not home.is_settings_open and not _console._exit_dialog.visible,
			"Back closes Settings before showing ExitDialog")
	_console.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	_check(_console._exit_dialog.visible and _console._is_held,
			"Back on Home opens ExitDialog instead of quitting immediately")
	# tapping outside ExitDialog must not leak to Home or dismiss splash
	var before_idx := home.index
	_touch(4, Vector2(20, 20), true)
	_touch(4, Vector2(20, 20), false)
	_check(home.index == before_idx and _console._exit_dialog.visible,
			"ExitDialog blocks taps outside the card")
	_console.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	_check(not _console._exit_dialog.visible and not _console._is_held,
			"Back while ExitDialog is open cancels exit")

	# Splash + Back opens ExitDialog above splash and cancelling keeps splash state intact
	home.is_booting = true
	await _frames(1)
	_console.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(1)
	_check(_console._exit_dialog.visible and home.is_booting,
			"Back during splash opens ExitDialog without dismissing splash")
	_console.press_start()
	_check(_console._exit_dialog.visible and home.is_booting,
			"StartPill is ignored while ExitDialog is open")
	_console.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(1)
	_check(not _console._exit_dialog.visible and home.is_booting,
			"cancelling ExitDialog returns to splash cleanly")
	home.is_booting = false

	# reference-counted hold reasons
	_console._push_hold(&"test_a")
	_console._push_hold(&"test_b")
	_console._pop_hold(&"test_a")
	var still_held := _console._is_held
	_console._pop_hold(&"test_b")
	_check(still_held and not _console._is_held, "reference-counted hold stays active until all reasons clear")

	# orphan node check across repeated modal open/close cycles
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for _cycle in 5:
		home.open_settings()
		home.close_settings()
		_console.show_guide(&"tin_platoon")
		_console._guide.close()
		_console.confirm_exit()
		_console._exit_dialog.close()
	await _frames(3)
	_check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= orphans_before,
			"repeated modal open/close leaks zero orphan nodes")

	# 4. Atomic save (write -> verify -> backup -> rename) & corruption recovery + lifecycle flush
	var atomic_path := "user://smoke_atomic_%d.cfg" % OS.get_process_id()
	var s1 := SaveData.new(atomic_path)
	s1.best[&"tin_platoon"] = 777
	s1.lag = NAN
	var wrote1 := s1.write()
	s1.best[&"tin_platoon"] = 999
	var wrote2 := s1.write()
	var tmp_leftover := FileAccess.file_exists("%s.%d.tmp" % [atomic_path, OS.get_process_id()])
	var s2 := SaveData.new(atomic_path)
	_check(wrote1 and wrote2 and not tmp_leftover and s2.best_of(&"tin_platoon") == 999 and is_finite(s2.lag) and s2.lag == 0.0,
			"atomic save sanitizes NaN, writes cleanly with no .tmp leftover")
	# corrupt primary file and verify recovery from .bak
	var corrupt := FileAccess.open(atomic_path, FileAccess.WRITE)
	corrupt.store_string("[[[CORRUPTED GARBAGE\n=broken")
	corrupt.close()
	var s3 := SaveData.new(atomic_path)
	_check(s3.recovered_from_backup and s3.best_of(&"tin_platoon") == 777,
			"corrupt primary save recovers automatically from valid .bak")
	for p: String in [atomic_path, atomic_path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	# pause lifecycle saves dirty state immediately
	var prev_rally_best := _console.save.best_of(&"tin_rally")
	_console.save.best[&"tin_rally"] = 4321
	_console.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(SaveData.new(_save_path).best_of(&"tin_rally") == 4321,
			"NOTIFICATION_APPLICATION_PAUSED flushes SaveData immediately")
	_console.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	if prev_rally_best == 0:
		_console.save.best.erase(&"tin_rally")
	else:
		_console.save.best[&"tin_rally"] = prev_rally_best
	_console.save.write()

	# 5. Export presets & keystore secret hygiene
	var presets := ConfigFile.new()
	var loaded_presets := presets.load("res://export_presets.cfg") == OK
	var has_apk := false
	var has_aab := false
	var secrets_clean := true
	if loaded_presets:
		for sec in presets.get_sections():
			if sec.ends_with(".options"):
				for key in ["keystore/debug", "keystore/debug_user", "keystore/debug_password",
						"keystore/release", "keystore/release_user", "keystore/release_password"]:
					if String(presets.get_value(sec, key, "")) != "":
						secrets_clean = false
				var fmt := int(presets.get_value(sec, "gradle_build/export_format", -1))
				var use_gradle := bool(presets.get_value(sec, "gradle_build/use_gradle_build", false))
				var arm32 := bool(presets.get_value(sec, "architectures/armeabi-v7a", false))
				var arm64 := bool(presets.get_value(sec, "architectures/arm64-v8a", false))
				var x86 := bool(presets.get_value(sec, "architectures/x86", false))
				var x64 := bool(presets.get_value(sec, "architectures/x86_64", false))
				var min_sdk_raw := String(presets.get_value(sec, "gradle_build/min_sdk", ""))
				var target_sdk_raw := String(presets.get_value(sec, "gradle_build/target_sdk", ""))
				var min_sdk := int(min_sdk_raw) if min_sdk_raw != "" else 0
				var target_sdk := int(target_sdk_raw) if target_sdk_raw != "" else 0
				if fmt == 0 and arm32 and arm64 and (use_gradle or (min_sdk_raw == "" and target_sdk_raw == "")):
					has_apk = true
				if fmt == 1 and use_gradle and arm32 and arm64 and not x86 and not x64 and min_sdk >= 24 and target_sdk >= 35:
					has_aab = true
	_check(loaded_presets and has_apk and has_aab and secrets_clean,
			"export_presets.cfg defines Test APK + Play Store AAB (arm32+arm64, SDK 24..35) with zero keystore secrets")

	# 6. 12-hour local play reminder (ReminderScheduler + Settings toggle + native Android v2 plugin)
	_check(ReminderScheduler.DELAY_HOURS == 12 and ReminderScheduler.DELAY_SECONDS == 43200,
			"ReminderScheduler targets exactly 12 hours (43200 seconds)")
	var fake_notify := FakeNotifyPlugin.new()
	var prev_enabled := _console.save.notifications_enabled
	var prev_prompted := _console.save.notification_prompted
	var prev_lang := _console.save.language
	var prev_last := _console.save.last_played
	_console.reminder.set_plugin_for_test(fake_notify)
	_console.reminder.enabled = true
	_console.reminder.permission_asked = false
	_console.save.notifications_enabled = true
	_console.save.notification_prompted = false
	_console.save.last_played = &"tin_patch"
	# one-time permission prompt when Android 13+ permission is not yet granted
	var asked_first := _console.reminder.maybe_request_permission()
	var asked_second := _console.reminder.maybe_request_permission()
	_check(asked_first and not asked_second and fake_notify.permission_requests == 1,
			"POST_NOTIFICATIONS permission is requested politely once")
	# pause schedules 12-hour localized reminder; resume cancels immediately
	_console.set_language(&"id")
	_console.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var id_ok: bool = fake_notify.schedules.size() == 1 \
			and int(fake_notify.schedules[0]["delay"]) == 43200 \
			and String(fake_notify.schedules[0]["title"]) == "ONEBOXX MANYGAMES" \
			and String(fake_notify.schedules[0]["body"]) != ""
	_console.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	var resumed_cancelled := fake_notify.cancels >= 1
	_console.set_language(&"en")
	var en_game_msg := _console.reminder.pick_message(&"en", "PATCH BOXX", 3)
	var id_game_msg := _console.reminder.pick_message(&"id", "PATCH BOXX", 3)
	_check(id_ok and resumed_cancelled and "PATCH BOXX" in en_game_msg and "PATCH BOXX" in id_game_msg,
			"pause schedules 12h localized reminder and resume cancels it immediately")
	# Settings row 7 toggles REMINDER OFF -> persists, cancels, and suppresses background scheduling
	home.open_settings()
	await _frames(2)
	var cancels_before_off := fake_notify.cancels
	home.select_setting(7)
	var off_saved := not _console.save.notifications_enabled and not SaveData.new(_save_path).notifications_enabled
	var sched_before_off := fake_notify.schedules.size()
	_console.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(off_saved and fake_notify.cancels > cancels_before_off and fake_notify.schedules.size() == sched_before_off,
			"Settings row 7 disables 12h reminder, persists OFF, and suppresses pause scheduling")
	# toggling row 7 back ON re-enables reminder and schedules again on exit
	home.select_setting(7)
	var on_saved := _console.save.notifications_enabled and SaveData.new(_save_path).notifications_enabled
	_console.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(on_saved and fake_notify.schedules.size() == sched_before_off + 1 and fake_notify.schedules[-1].delay == 43200,
			"re-enabling Settings row 7 persists ON and schedules 12h reminder on exit")
	home.close_settings()
	await _settle_pad()
	# restore console state cleanly
	_console.reminder.set_plugin_for_test(null)
	_console.save.notifications_enabled = prev_enabled
	_console.save.notification_prompted = prev_prompted
	_console.save.last_played = prev_last
	_console.reminder.enabled = prev_enabled
	_console.reminder.permission_asked = prev_prompted
	_console.set_language(prev_lang)
	_console.save.write()
	# verify native Android v2 plugin files and project.godot activation
	var proj_cfg := ConfigFile.new()
	var proj_ok := proj_cfg.load("res://project.godot") == OK
	var enabled_plugins: PackedStringArray = proj_cfg.get_value("editor_plugins", "enabled", PackedStringArray()) if proj_ok else PackedStringArray()
	var plugin_files_ok := FileAccess.file_exists("res://addons/oneboxx_notify/plugin.cfg") \
			and FileAccess.file_exists("res://addons/oneboxx_notify/export_plugin.gd") \
			and FileAccess.file_exists("res://addons/oneboxx_notify/bin/OneBoxxNotify.aar")
	var apk_uses_gradle := loaded_presets and bool(presets.get_value("preset.0.options", "gradle_build/use_gradle_build", false))
	_check(plugin_files_ok and "res://addons/oneboxx_notify/plugin.cfg" in enabled_plugins and apk_uses_gradle,
			"OneBoxxNotify Android v2 plugin AAR is packaged, enabled in project.godot, and wired to Gradle export")


# animated 4-way D-pad + OK/CANCEL menu controller across ExitDialog, minigame menus, difficulty picker, pause, draft, over & beat sync
func _test_menupad() -> void:
	var deck: Rect2 = _main.get_node("%ControlDeck").get_global_rect()
	var mpad: MenuPad = _console.menu_pad
	_check(mpad != null and not _console.is_menu_pad_active() and not _console._menu_bay.visible,
			"Home shelf starts with ButtonPad rather than MenuPad")

	# wide tablet ergonomics for MenuPad
	var wide_deck := Vector2(1048.0, 314.0)
	var wide_menu := MenuPad.new()
	root.add_child(wide_menu)
	wide_menu.set_anchors_preset(Control.PRESET_TOP_LEFT)
	wide_menu.size = wide_deck
	wide_menu._arrange()
	_check(is_equal_approx(wide_menu.cross.get_rect().get_center().x, ControlPad.PHONE_WIDTH * 0.25)
			and wide_deck.x - wide_menu.ok.get_rect().end.x < 120.0,
			"MenuPad anchors 4-way D-pad and OK/CANCEL to the outer edges on wide tablets")
	wide_menu.free()

	var cross_arm := func(way: Vector2) -> Vector2:
		var rect := mpad.cross.get_global_rect()
		return rect.get_center() + way * (rect.size.x * 0.32)

	# ExitDialog on Home activates MenuPad with 4-way D-pad: LEFT/RIGHT selects STAY vs EXIT safely
	var home := _console.cartridge as Home
	if home.is_booting:
		_main.get_node("%StartPill").tapped.emit()
		await _frames(2)
	_console.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _settle_pad()
	_check(_console._exit_dialog.visible and _console.is_menu_pad_active() and mpad.is_processing_input(),
			"ExitDialog activates 4-way MenuPad")
	_check(_console._exit_dialog._selected == 0, "ExitDialog starts focused on STAY (left button)")
	_tap_at(cross_arm.call(Vector2.LEFT))
	_check(_console._exit_dialog._selected == 0, "LEFT on STAY does not accidentally wrap onto EXIT")
	_tap_at(cross_arm.call(Vector2.RIGHT))
	_check(_console._exit_dialog._selected == 1, "RIGHT moves ExitDialog focus to EXIT")
	_tap_at(cross_arm.call(Vector2.LEFT))
	_check(_console._exit_dialog._selected == 0, "LEFT moves ExitDialog focus back to STAY")
	_tap_at(_middle(mpad.ok))
	await _settle_pad()
	_check(not _console._exit_dialog.visible and not _console.is_menu_pad_active() and _console._game_bay.visible,
			"OK on STAY closes ExitDialog and returns to Home ButtonPad")

	# enter a minigame: MenuPad rises behind the opening shutter on its title menu
	_console.shop.is_owned = true
	await _insert(&"tin_platoon")
	var platoon: TinPlatoon = _console.cartridge
	var hud: PlatoonHud = _find_hud(platoon)
	_check(_console.is_menu_pad_active() and _console._menu_bay.visible and not _console._game_bay.visible,
			"minigame title menu activates MenuPad")
	_check(mpad.is_processing_input() and not _console.pad.is_processing_input(),
			"MenuPad owns deck input while gameplay pad stays muted on title menu")
	_check(deck.grow(1.0).encloses(mpad.get_global_rect()), "MenuPad stays inside the deck")
	for part in mpad.parts:
		_check(part.scale.is_equal_approx(Vector2.ONE), "MenuPad part %s seated cleanly" % part.get_class())
		for pill: PillButton in mpad.pills:
			_check(not part.get_global_rect().intersects(pill.get_global_rect().grow(4.0)),
					"MenuPad part stays clear of %s" % pill.name)

	# Indonesian localization switches CANCEL -> BATAL while OK stays OK
	_check(mpad.ok._letter.text == "OK" and mpad.cancel._letter.text == "CANCEL",
			"MenuPad reads OK and CANCEL in English")
	_console.set_language(&"id")
	_check(mpad.ok._letter.text == "OK" and mpad.cancel._letter.text == "BATAL",
			"MenuPad switches CANCEL to BATAL in Indonesian")
	_console.set_language(&"en")

	# navigate Title Menu using UP / DOWN / OK
	_check(hud.active_menu() == &"menu" and hud.menu_index() == 0, "title menu starts focused on START")
	_tap_at(cross_arm.call(Vector2.DOWN))
	_check(hud.menu_index() == 1, "DOWN moves focus to HOW TO PLAY")
	_tap_at(cross_arm.call(Vector2.DOWN))
	_check(hud.menu_index() == 2, "DOWN moves focus to SOUND")
	var was_muted := _console.save.muted
	_tap_at(_middle(mpad.ok))
	_check(_console.save.muted != was_muted, "OK on SOUND toggles mute")
	_tap_at(_middle(mpad.ok))
	_check(_console.save.muted == was_muted, "OK again restores mute")

	# open HOW TO PLAY via MenuPad, flip pages with RIGHT and LEFT, close with CANCEL
	_tap_at(cross_arm.call(Vector2.UP))
	_check(hud.menu_index() == 1, "UP moves focus back to HOW TO PLAY")
	_tap_at(_middle(mpad.ok))
	await _frames(2)
	_check(_console._guide.visible and _console.is_menu_pad_active() and _console._guide._page == 0,
			"OK opens HOW TO PLAY while keeping MenuPad active")
	_tap_at(cross_arm.call(Vector2.RIGHT))
	_check(_console._guide._page == 1, "RIGHT flips tutorial to page 2")
	_tap_at(cross_arm.call(Vector2.LEFT))
	_check(_console._guide._page == 0, "LEFT flips tutorial back to page 1")
	_tap_at(_middle(mpad.cancel))
	await _frames(2)
	_check(not _console._guide.visible and _console.is_menu_pad_active(),
			"CANCEL closes tutorial and stays on title menu")

	# open Difficulty Picker via MenuPad OK on START, navigate with UP/DOWN, test CANCEL and OK
	_tap_at(cross_arm.call(Vector2.UP))
	_check(hud.menu_index() == 0, "UP returns focus to START")
	_tap_at(_middle(mpad.ok))
	await _frames(2)
	var picker: DifficultyPicker = _console._picker
	_check(picker.visible and _console.is_menu_pad_active(),
			"OK on START opens difficulty picker with MenuPad active")
	var start_diff := picker._selected
	_tap_at(cross_arm.call(Vector2.DOWN))
	_check(picker._selected == Difficulty.clamp_level(posmod(int(start_diff) + 1, Difficulty.ALL.size())),
			"DOWN steps difficulty selection")
	_tap_at(cross_arm.call(Vector2.UP))
	_check(picker._selected == start_diff, "UP steps difficulty selection back")
	_tap_at(_middle(mpad.cancel))
	await _frames(2)
	_check(not picker.visible and platoon.state == TinPlatoon.State.MAIN_MENU and _console.is_menu_pad_active(),
			"CANCEL closes difficulty picker without starting")

	# confirm difficulty -> animated transition from MenuPad to TwinStickPad
	_tap_at(_middle(mpad.ok))
	await _frames(2)
	picker._selected = Difficulty.Level.EASY
	picker._render()
	_tap_at(_middle(mpad.ok))
	await _frames(2)
	var animated_to_game := _console._bay_tween != null and _console._bay_tween.is_running()
	_check(not picker.visible and platoon.state == TinPlatoon.State.PLAYING and platoon.difficulty == Difficulty.Level.EASY,
			"OK on difficulty picker starts the run on chosen difficulty")
	_check(animated_to_game, "switching from MenuPad to gameplay pad animates smoothly")
	await _settle_pad()
	_check(not _console.is_menu_pad_active() and _console._game_bay.visible and not _console._menu_bay.visible
			and _console._game_bay.position.is_equal_approx(Vector2.ZERO) and _console.pad.is_processing_input(),
			"after transition, gameplay pad is seated and active")

	# pause -> animated transition to MenuPad, CANCEL resumes and animates back to gameplay pad
	platoon.set_paused(true)
	await _frames(2)
	var animated_to_menu := _console._bay_tween != null and _console._bay_tween.is_running()
	_check(animated_to_menu and _console.is_menu_pad_active(), "opening Pause animates deck to MenuPad")
	await _settle_pad()
	_check(_console._menu_bay.visible and not _console._game_bay.visible and mpad.is_processing_input()
			and _console._menu_bay.position.is_equal_approx(Vector2.ZERO),
			"MenuPad settles flush on Pause menu")
	_tap_at(cross_arm.call(Vector2.DOWN))
	_check(hud.menu_index() == 1, "DOWN navigates Pause menu items")
	_tap_at(_middle(mpad.cancel))
	await _settle_pad()
	_check(not platoon.paused and not _console.is_menu_pad_active() and _console._game_bay.visible,
			"CANCEL on Pause menu resumes gameplay and animates back to gameplay pad")

	# Platoon Upgrade Draft -> MenuPad picks card with DOWN + OK
	platoon._clear_wave()
	hud._draft_opened_at = -1000
	await _settle_pad()
	_check(platoon.state == TinPlatoon.State.UPGRADE_SELECT and _console.is_menu_pad_active() and hud.active_menu() == &"draft",
			"upgrade draft switches deck to MenuPad")
	_tap_at(cross_arm.call(Vector2.DOWN))
	_check(hud.menu_index() == 1, "DOWN selects second upgrade card")
	_tap_at(_middle(mpad.ok))
	await _settle_pad()
	_check(platoon.state == TinPlatoon.State.PLAYING and platoon.wave == 2 and not _console.is_menu_pad_active(),
			"OK picks highlighted upgrade card and animates back to TwinStickPad")

	# Game Over -> MenuPad active, CANCEL ejects back to Home shelf (ButtonPad)
	platoon._end_run()
	await _settle_pad()
	_check(platoon.state == TinPlatoon.State.GAME_OVER and _console.is_menu_pad_active() and hud.active_menu() == &"over",
			"Game Over menu switches deck to MenuPad")
	_tap_at(_middle(mpad.cancel))
	await _wait_swap()
	_check(_console.cartridge.id == Cartridges.HOME and not _console.is_menu_pad_active() and _console._game_bay.visible,
			"CANCEL on Game Over ejects back to Home shelf with ButtonPad")

	# Beat BOXX SYNC mode keeps DrumPad active instead of MenuPad
	await _insert(&"tin_beat")
	var beat: TinBeat = _console.cartridge
	_check(_console.is_menu_pad_active(), "BEAT BOXX starts with MenuPad on title menu")
	beat.start_sync()
	await _settle_pad()
	_check(beat.state == TinBeat.State.SYNC and not _console.is_menu_pad_active() and _console._game_bay.visible,
			"BEAT BOXX SYNC mode switches to DrumPad so player can strike drums")
	beat.end_sync()
	await _settle_pad()
	_check(beat.state == TinBeat.State.MENU and _console.is_menu_pad_active(),
			"leaving SYNC switches back to MenuPad")

	# Global SETTINGS pill inside a running minigame pauses/holds gameplay, shows EJECT GAME (row 8), and can resume or eject to Home
	await _insert(&"tin_rally")
	var rally: TinRally = _console.cartridge
	rally.start_run()
	await _settle_pad()
	_check(not _console.is_menu_pad_active() and _main.get_node("%StartPill/Print").text == "SETTINGS",
			"top pill reads SETTINGS during gameplay")
	_main.get_node("%StartPill").tapped.emit()
	await _settle_pad()
	_check(_console._settings.visible and _console._settings.in_game and _console._settings.row_count() == ConsoleSettings.GAME_COUNT
			and _console.is_held() and _console.is_menu_pad_active() and mpad.is_processing_input(),
			"SETTINGS pill pauses minigame, activates 4-way MenuPad, and shows EJECT GAME row")
	_tap_at(_middle(mpad.cancel))
	await _settle_pad()
	_check(not _console._settings.visible and not _console.is_held() and not _console.is_menu_pad_active()
			and rally.is_simulating(),
			"CANCEL closes global Settings and resumes minigame gameplay")
	_main.get_node("%StartPill").tapped.emit()
	await _settle_pad()
	# UP wraps from row 0 directly to row 9 (EJECT GAME), OK ejects straight back to Home shelf
	_tap_at(cross_arm.call(Vector2.UP))
	_check(_console._settings.selected == 9, "UP wraps to EJECT GAME inside minigame Settings")
	_tap_at(_middle(mpad.ok))
	await _wait_swap()
	_check(_console.cartridge.id == Cartridges.HOME and not _console._settings.visible and not _console.is_held(),
			"OK on EJECT GAME closes Settings and ejects cleanly back to Home shelf")


# lit surfaces and pixel text, for whatever cartridge is in
func _check_look() -> void:
	var viewport: SubViewport = _main.get_node("%SubViewport")
	var title: String = Cartridges.find(_console.cartridge.id).title
	var checked := 0
	var plain := 0
	for node: GeometryInstance3D in viewport.find_children("*", "GeometryInstance3D", true, false):
		# pooled rigs have no mesh until their first spawn
		if node is MeshInstance3D and node.mesh == null:
			continue
		checked += 1
		var surface := node.material_override
		var is_unshaded := surface is BaseMaterial3D \
				and (surface as BaseMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		if surface != MaterialFactory.lit() and not is_unshaded:
			plain += 1
	_check(plain == 0, "%s: every lit mesh uses the ps1 surface (%d checked, %d do not)" % [title, checked, plain])

	var soft := []
	for control: Control in _console.cartridge.get_node("%Hud").find_children("*", "Control", true, false):
		if not (control is Label or control is Button):
			continue
		var is_pixel_font: bool = control.get_theme_font("font") == PixelFont.get_font() \
				and control.get_theme_font_size("font_size") % PixelFont.SIZE == 0
		if not is_pixel_font or not PixelFont.supports(control.text):
			soft.append(control.text)
	_check(soft.is_empty(), "%s: hud and menu text uses the pixel font %s" % [title, soft])


func _find_hud(root_node: Node) -> GameHud:
	for child in root_node.get_children():
		if child is GameHud:
			return child
	return null


func _check_menus_fit(hud: GameHud) -> void:
	var need := Vector2.ZERO
	for panel: Control in hud._panels.values():
		need = need.max(panel.get_combined_minimum_size() + Vector2(0, GameHud.STRIP_HEIGHT + maxf(panel.offset_top, 0.0) - panel.offset_bottom))
	_check(need.x <= PsxScreen.HUD_SIZE.x and need.y <= PsxScreen.HUD_SIZE.y,
			"%s: every menu fits the smallest picture (%s)" % [Cartridges.find(_console.cartridge.id).title, need])


func _check_hud_in_bounds(hud: GameHud) -> void:
	var pic_rect := Rect2(Vector2.ZERO, Vector2(_main.get_node("%SubViewport").size))
	var readings: Variant = hud.get("_readings")
	if not (readings is Control):
		return
	var clipped := []
	for child in (readings as Control).get_children():
		if not (child is Control):
			continue
		var c := child as Control
		var r := c.get_global_rect()
		var min_sz := c.get_combined_minimum_size()
		var eff := Rect2(r.position, Vector2(maxf(r.size.x, min_sz.x), maxf(r.size.y, min_sz.y)))
		if eff.size.x <= 0.1 and eff.size.y <= 0.1:
			continue
		# skip full-rect overlays intentionally offset upward (e.g. Safari Marks covering strip)
		if is_equal_approx(c.anchor_left, 0.0) and is_equal_approx(c.anchor_right, 1.0) \
				and is_equal_approx(c.anchor_top, 0.0) and is_equal_approx(c.anchor_bottom, 1.0):
			continue
		var out := eff.position.x < -0.5 or eff.position.y < -0.5 \
				or eff.end.x > pic_rect.end.x + 0.5 or eff.end.y > pic_rect.end.y + 0.5
		var off_center := is_equal_approx(c.anchor_left, 0.5) and is_equal_approx(c.anchor_right, 0.5) \
				and eff.size.x > 4.0 and absf(eff.get_center().x - pic_rect.get_center().x) > 3.0
		if out or off_center:
			var scr: Script = c.get_script()
			var label: String = String(scr.get_global_name()) if scr != null and scr.get_global_name() != &"" else c.get_class()
			clipped.append("%s(%s)" % [label, eff])
	_check(clipped.is_empty(), "%s: all gameplay HUD indicators stay inside screen bounds %s" % [
		Cartridges.find(_console.cartridge.id).title, clipped])


func _triangles(mesh: ArrayMesh) -> int:
	return mesh.surface_get_array_len(0) / 3


func _find_files(dir: String, extensions: Array) -> Array:
	var found := []
	for file in DirAccess.get_files_at(dir):
		if file.get_extension().to_lower() in extensions:
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			found.append_array(_find_files(dir.path_join(sub), extensions))
	return found


func _insert(id: StringName) -> void:
	if _console.cartridge.id != id:
		_console.insert(id)
		await _wait_swap()
	_game = _console.cartridge as TinPlatoon


func _wait_swap() -> void:
	await _frames(2)
	var guard := 0
	while (_console.is_swapping or _console._shutter.visible) and guard < 240:
		await process_frame
		guard += 1
	await _settle_pad()


func _settle_pad() -> void:
	await _frames(2)
	var guard := 0
	while _console._bay_tween != null and _console._bay_tween.is_running() and guard < 180:
		await process_frame
		guard += 1
	await _frames(2)


func _start() -> void:
	_game.state = TinPlatoon.State.MAIN_MENU
	_game.start_run()


func _press_key(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


# centre of a control drawn inside the ps1 picture, in window coordinates
func _on_picture(control: Control) -> Vector2:
	return _main.get_node("%SubViewportContainer").get_global_transform() * control.get_global_rect().get_center()


func _click(at: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	click.position = at
	click.pressed = pressed
	root.push_input(click, true)


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	root.push_input(event, true)


func _drag(index: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = at
	root.push_input(event, true)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _physics(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


class FakeNotifyPlugin extends RefCounted:
	var granted := false
	var permission_requests := 0
	var schedules: Array[Dictionary] = []
	var cancels := 0

	func hasPermission() -> bool:
		return granted

	func requestPermission() -> void:
		permission_requests += 1

	func scheduleReminder(delay_seconds: int, title: String, body: String) -> void:
		schedules.append({"delay": delay_seconds, "title": title, "body": body})

	func cancelReminder() -> void:
		cancels += 1
