class_name FireHud
extends GameHud

const POPUP_TIME := 0.9

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _lost: Label
var _health: MeterBar
var _wind: Label
# the most fires this house still had to come
var _most := 1
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1
var _last_lost := -1
var _last_limit := -1
var _last_wind_key := 0

@onready var _game: TinFire = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinFire.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.street.place_name())
	var blaze := _game.blaze
	_progress.set_ratio(1.0 - float(blaze.fires_left()) / _most)
	_most = maxi(blaze.fires_left(), _most) if blaze.clock > 0.0 else blaze.fires_left()
	if blaze.lost != _last_lost or blaze.limit != _last_limit:
		_last_lost = blaze.lost
		_last_limit = blaze.limit
		_lost.text = "LOST %d/%d" % [blaze.lost, blaze.limit]
	set_label_color(_lost, UiStyle.RED if blaze.lost >= blaze.limit - 1 else UiStyle.INK)
	_health.set_ratio(1.0 - float(blaze.lost) / blaze.limit)
	var blows := _game.hose.wind
	_wind.visible = absf(blows) > 0.05
	if _wind.visible:
		var strength := clampi(ceili(absf(blows) * 3.0), 1, 3)
		var wind_key := strength if blows > 0.0 else -strength
		if wind_key != _last_wind_key:
			_last_wind_key = wind_key
			_wind.text = "WIND " + (">" if blows > 0.0 else "<").repeat(strength)
	var text := _game.advice()
	_hint.visible = text != "" and _popup_left <= 0.0
	set_label(_hint, text)
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinFire.State.PLAYING:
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
	var house := _column(_readings)
	house.position = Vector2(7, 5)
	house.add_theme_constant_override("separation", 3)
	_lost = UiStyle.label("", 2, UiStyle.INK)
	_lost.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	house.add_child(_lost)
	_health = MeterBar.new()
	_health.fill = UiStyle.RED
	_health.custom_minimum_size = Vector2(110, 5)
	house.add_child(_health)
	_wind = UiStyle.label("", 2, UiStyle.INK)
	_wind.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wind.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_wind.offset_right = -7.0
	_wind.offset_top = 5.0
	_readings.add_child(_wind)

	_hint = UiStyle.label("", 2, UiStyle.INK)
	_high(_hint, 34.0)
	_readings.add_child(_hint)
	_popup = UiStyle.label("", 2, UiStyle.AMBER)
	_high(_popup, 92.0)
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("FIRE", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "ONE STROKE, ONE FLOOR\nHOLD A PEDAL TO STAY"
	if not OS.has_feature("mobile"):
		hint = "J AND K TO PUMP\nARROW KEYS TO AIM"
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


func _high(label: Label, down: float) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = down


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinFire.State) -> void:
	match state:
		TinFire.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinFire.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "BURNT DOWN"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d HOUSES SAVED\n%d RESCUED" % [
				_game.score(), _console.save.best_of(_game.id), _game.houses, _game.rescued]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinFire.State.PLAYING
	_panels[&"menu"].visible = state == TinFire.State.MENU
	_panels[&"over"].visible = state == TinFire.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinFire.State.MENU else 0.72)
