class_name KiteHud
extends GameHud

const POPUP_TIME := 0.9
const WEAR_BAR := Vector2(34, 4)

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _string: Label
var _health: MeterBar
var _streak: Label
var _wears: Array[MeterBar] = []
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1
var _last_cuts := -1

@onready var _game: TinKite = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinKite.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.street.place_name())
	var ratio := 1.0 - _game.duel.mine.wear
	_health.set_ratio(ratio)
	set_label_color(_string, UiStyle.RED if ratio < 0.3 else UiStyle.INK)
	_progress.set_ratio(float(_game._cuts_here) / TinKite.CUTS_PER_PLACE)
	if _game.duel.cuts != _last_cuts:
		_last_cuts = _game.duel.cuts
		_streak.text = "%d CUT" % _last_cuts
	_show_wear()
	var text := _game.advice()
	_hint.visible = text != "" and _popup_left <= 0.0
	set_label(_hint, text)
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinKite.State.PLAYING:
		if key == KEY_ESCAPE or key == KEY_P:
			_console.press_start()
	elif key == KEY_ENTER or key == KEY_SPACE:
		_console.press_start()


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
	var string := _column(_readings)
	string.position = Vector2(7, 5)
	string.add_theme_constant_override("separation", 3)
	_string = UiStyle.label("STRING", 2, UiStyle.INK)
	_string.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	string.add_child(_string)
	_health = MeterBar.new()
	_health.fill = UiStyle.RED
	_health.custom_minimum_size = Vector2(110, 5)
	string.add_child(_health)
	_streak = UiStyle.label("", 2, UiStyle.AMBER)
	_streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_streak.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_streak.offset_right = -7.0
	_streak.offset_top = 5.0
	_readings.add_child(_streak)

	for i in Kites.RIVALS:
		var bar := MeterBar.new()
		bar.size = WEAR_BAR
		bar.fill = UiStyle.INK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_readings.add_child(bar)
		_wears.append(bar)

	_hint = UiStyle.label("", 2, UiStyle.INK)
	_low(_hint)
	_readings.add_child(_hint)
	_popup = UiStyle.label("", 2, UiStyle.AMBER)
	_low(_popup)
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("KITE", 5, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "STEER LEFT / RIGHT\nHOLD PULL TO FLY + CUT"
	if not OS.has_feature("mobile"):
		hint = "A D: STEER\nHOLD SPACE: PULL + CUT"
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


# above the becak, further up it would hide the kites
func _low(label: Label) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.anchor_top = 0.7
	label.anchor_bottom = 0.7


# how much of the string is left, next to every kite that was rubbed
func _show_wear() -> void:
	var camera := _hud.get_viewport().get_camera_3d()
	var rivals := _game.duel.rivals
	for i in _wears.size():
		var bar := _wears[i]
		bar.visible = i < rivals.size() and rivals[i].wear > 0.03 and rivals[i].mood != KiteDuel.Mood.FALLING
		if bar.visible:
			var next_pos := (camera.unproject_position(Kites.place(rivals[i].at + Vector2(0, 1.45))) - WEAR_BAR * 0.5 - Vector2(0, STRIP_HEIGHT)).round()
			if bar.position != next_pos:
				bar.position = next_pos
			bar.set_ratio(1.0 - rivals[i].wear)


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinKite.State) -> void:
	match state:
		TinKite.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinKite.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "STRING CUT"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d KITES CUT\n%d CAUGHT" % [
				_game.score(), _console.save.best_of(_game.id), _game.duel.cuts, _game.fetched]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinKite.State.PLAYING
	_panels[&"menu"].visible = state == TinKite.State.MENU
	_panels[&"over"].visible = state == TinKite.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinKite.State.MENU else 0.72)
