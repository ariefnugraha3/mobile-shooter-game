class_name CentralHud
extends GameHud

const POPUP_TIME := 0.9
const FUSE := [".###.", "#...#", "#.o.#", "#.o.#", ".###.", "..#.."]

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _fuses: PipRow
var _streak: Label
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label

@onready var _game: TinCentral = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinCentral.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	_score.text = "%06d" % _game.score()
	_place.text = _game.street.place_name()
	_fuses.show_lit(_game.exchange.fuses, _game.exchange.max_fuses)
	_progress.set_ratio(float(_game.exchange.here) / TinCentral.CALLS_PER_PLACE)
	_streak.visible = _game.exchange.streak > 0
	_streak.text = "%d  X%d" % [_game.exchange.streak, _game.exchange.times()]
	var text := _game.advice()
	_hint.visible = text != "" and _popup_left <= 0.0
	if _hint.text != text:
		_hint.text = text
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinCentral.State.PLAYING:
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
	var fuses := _column(_readings)
	fuses.position = Vector2(7, 5)
	fuses.add_theme_constant_override("separation", 2)
	var title := UiStyle.label("FUSES", 2, UiStyle.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fuses.add_child(title)
	_fuses = PipRow.new(FUSE, Exchange.FUSES, {"#": UiStyle.INK, "o": UiStyle.AMBER}, {"#": UiStyle.EDGE, "o": UiStyle.BEZEL})
	fuses.add_child(_fuses)
	_streak = UiStyle.label("", 2, UiStyle.AMBER)
	_streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_streak.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_streak.offset_right = -7.0
	_streak.offset_top = 5.0
	_readings.add_child(_streak)

	_hint = UiStyle.label("", 2, UiStyle.INK)
	_high(_hint)
	_readings.add_child(_hint)
	_popup = UiStyle.label("", 2, UiStyle.AMBER)
	_high(_popup)
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("CENTRAL", 4, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "DRAW A CORD FROM THE\nCALLER TO THE PICTURE"
	if not OS.has_feature("mobile"):
		hint = "JOIN CALLER AND PICTURE\nKEYS 1-4 AND Q-R"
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


# in the sky, everything below has to be seen
func _high(label: Label) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 31.0


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinCentral.State) -> void:
	match state:
		TinCentral.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinCentral.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "LINES DOWN"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d CALLS" % [
				_game.score(), _console.save.best_of(_game.id), _game.exchange.linked]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinCentral.State.PLAYING
	_panels[&"menu"].visible = state == TinCentral.State.MENU
	_panels[&"over"].visible = state == TinCentral.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinCentral.State.MENU else 0.72)
