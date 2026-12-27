class_name AnglerHud
extends GameHud

const POPUP_TIME := 1.2

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _hooks: HookPips
var _streak: Label
var _pull: Control
var _gauge: TensionGauge
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _blink := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1
var _last_streak := -1

@onready var _game: TinAngler = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinAngler.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.waters.place_name())
	_progress.set_ratio(_game.progress())
	_hooks.total = _game.max_hooks()
	_hooks.count = _game.hooks
	if _game.streak != _last_streak:
		_last_streak = _game.streak
		_streak.text = "X%d" % _game.streak if _game.streak > 1 else ""
	_blink = fposmod(_blink + delta * 5.0, 1.0)
	var is_fighting := _game.phase == TinAngler.Phase.FIGHTING
	_pull.visible = is_fighting
	if is_fighting:
		var fight := _game.tussle
		var is_warning := _game.danger() > 0.0 or fight.slack() > 0.2
		_gauge.show_pull(fight.tension, fight.vigor(), is_warning and _blink < 0.6)
	_show_hint()
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinAngler.State.PLAYING:
		if key == KEY_ESCAPE or key == KEY_P:
			_console.press_start()
	elif key == KEY_ENTER or key == KEY_SPACE:
		_console.press_start()


# what to do right now, until it should be known
func _show_hint() -> void:
	var text := ""
	var color := UiStyle.INK
	match _game.phase:
		TinAngler.Phase.AIMING:
			text = "LET GO TO CAST" if _game.is_charging() else "TURN: AIM  HOLD: CAST"
		TinAngler.Phase.WAITING:
			text = "WAIT FOR A BITE"
		TinAngler.Phase.FIGHTING:
			if _game.tussle.mood == Tussle.Mood.RESTING:
				text = "REEL IT IN!"
				color = UiStyle.AMBER
			elif _game.tussle.is_airborne():
				text = "PULL THE ROD!"
			else:
				text = "LET IT RUN!"
				color = UiStyle.RED
		TinAngler.Phase.SAILING:
			text = "TURN TO GO FASTER"
	_hint.visible = text != "" and _game.is_teaching()
	set_label(_hint, text)
	set_label_color(_hint, color)


func _build_strip() -> void:
	var strip := _make_strip()
	var left := _column(strip)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_place = UiStyle.label("", 2, UiStyle.INK_DIM)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	left.add_child(_place)
	_progress = MeterBar.new()
	_progress.custom_minimum_size = Vector2(0, 3)
	left.add_child(_progress)
	_score = UiStyle.label("", 2)
	strip.add_child(_score)


func _build_overlay() -> void:
	_make_overlay()
	_readings = Control.new()
	_readings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_readings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_readings)

	_hooks = HookPips.new()
	_readings.add_child(_hooks)
	_hooks.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	_streak = UiStyle.label("", 2, UiStyle.AMBER)
	_streak.position = Vector2(6, 6)
	_readings.add_child(_streak)

	_pull = _column(_readings)
	_pull.add_theme_constant_override("separation", 4)
	_gauge = TensionGauge.new()
	_pull.add_child(_gauge)
	_pull.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 8)

	_hint = UiStyle.label("", 2)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 34.0
	_readings.add_child(_hint)

	_popup = UiStyle.label("", 2, UiStyle.INK)
	_popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_popup.offset_top = 92.0
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("ANGLER", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "KEY TURNS: LET IT RUN\nKEY STOPS: REEL IN"
	if not OS.has_feature("mobile"):
		hint = "D: REEL  A: GIVE LINE\nSPACE: CAST, STRIKE"
	menu.add_child(UiStyle.label(hint, 2))
	_add_spacer(menu)
	_add_menu_footer(menu)

	var pause := _add_panel(&"pause")
	pause.add_child(UiStyle.label("PAUSED", 4))
	_add_action(pause, "RESUME", func() -> void: _game.set_paused(false))
	_add_guide_button(pause)
	_add_sound_button(pause)
	_add_eject_button(pause)

	var over := _add_panel(&"over")
	_over_title = UiStyle.label("", 4, UiStyle.RED)
	over.add_child(_over_title)
	_over_stats = UiStyle.label("", 2)
	over.add_child(_over_stats)
	_add_action(over, "RESTART", _game.start_run)
	_add_eject_button(over)
	_make_banner()
	_banner.offset_top = 56.0


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinAngler.State) -> void:
	match state:
		TinAngler.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinAngler.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else _game.verdict
			var heaviest := "NOTHING CAUGHT"
			if _game.caught > 0:
				heaviest = "%s %.1f KG" % [_game.heaviest_title, _game.heaviest]
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d FISH, %d IN A ROW\nHEAVIEST:\n%s" % [
				_game.score(), _console.save.best_of(_game.id), _game.caught, _game.best_streak, heaviest]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinAngler.State.PLAYING
	_panels[&"menu"].visible = state == TinAngler.State.MENU
	_panels[&"over"].visible = state == TinAngler.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.45 if state == TinAngler.State.MENU else 0.72)
