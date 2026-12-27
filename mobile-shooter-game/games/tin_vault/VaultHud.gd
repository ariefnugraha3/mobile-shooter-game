class_name VaultHud
extends GameHud

const POPUP_TIME := 1.3
const KEY := [".##...##.", "####.####", "####.####", ".#######.", "...###...", "....#....", "....#....", "...###..."]
# further out than this the watchman is not in the picture yet
const OUTSIDE := 4.0

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _gauge := NeedleGauge.new()
var _glow := TorchGlow.new()
var _key: PipRow
var _spring := MeterBar.new()
var _worth: Label
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _time := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1
var _last_streak := -1

@onready var _game: TinVault = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinVault.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.corridor.place_name())
	_progress.set_ratio(float(_game.safes % TinVault.SAFES_PER_PLACE) / TinVault.SAFES_PER_PLACE)
	if _game.streak != _last_streak:
		_last_streak = _game.streak
		_worth.text = "X%s" % String.num(_game.worth(), 2) if _game.streak > 0 else ""
	var still := 0.0 if _game.paused else delta
	_time += still
	_gauge.show_lock(_game.lock, _game.phase == TinVault.Phase.CRACKING and not _game.is_hiding, still)
	var watch := _game.watch
	var is_coming := watch.mode != Watchman.Mode.AWAY and signf(watch.x) != watch.way and absf(watch.x) > OUTSIDE
	_glow.show_glow(signf(watch.x), watch.nearness() + 0.35 if is_coming else 0.0)
	_spring.set_ratio(_game.clock.ratio())
	var is_low := _game.clock.left < TinVault.LOW
	_spring.fill = UiStyle.RED if is_low else UiStyle.AMBER
	_key.show_lit(0 if is_low and fmod(_time, 0.5) < 0.2 else 1)
	var text := _game.advice()
	_hint.visible = text != "" and _banner.modulate.a < 0.1
	set_label(_hint, text)
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0 and _banner.modulate.a < 0.1


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinVault.State.PLAYING:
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
	_readings.add_child(_glow)
	_readings.add_child(_gauge)
	_gauge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	_gauge.offset_top = 6.0

	_key = PipRow.new(KEY, 1, {"#": UiStyle.AMBER}, {"#": UiStyle.RED})
	_readings.add_child(_key)
	_key.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	_readings.add_child(_spring)
	_spring.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_spring.offset_left = 32.0
	_spring.offset_right = -8.0
	_spring.offset_top = -18.0
	_spring.offset_bottom = -9.0
	_worth = UiStyle.label("", 2, UiStyle.AMBER)
	_worth.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_low(_worth, -38.0)
	_worth.offset_right = -8.0
	_readings.add_child(_worth)

	_hint = UiStyle.label("", 2, UiStyle.INK)
	_low(_hint, -38.0)
	_readings.add_child(_hint)
	_popup = UiStyle.label("", 2, UiStyle.AMBER)
	_low(_popup, -58.0)
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("VAULT", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "FEEL FOR THE NUMBERS\nHIDE FROM THE TORCH"
	if not OS.has_feature("mobile"):
		hint = "A AND D TURN\nHOLD SPACE TO HIDE"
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
	_low(_banner, -66.0)


# on the floor in front of the safe
func _low(label: Label, up: float) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = up


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinVault.State) -> void:
	match state:
		TinVault.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinVault.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "RUN DOWN"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d SAFES OPENED\nSEEN %d TIMES" % [
				_game.score(), _console.save.best_of(_game.id), _game.safes, _game.seen]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinVault.State.PLAYING
	_panels[&"menu"].visible = state == TinVault.State.MENU
	_panels[&"over"].visible = state == TinVault.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinVault.State.MENU else 0.72)
