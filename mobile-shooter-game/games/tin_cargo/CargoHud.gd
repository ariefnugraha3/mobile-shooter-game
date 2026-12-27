class_name CargoHud
extends GameHud

const POPUP_TIME := 0.9
const TIMER_SIZE := Vector2(30, 4)

var _score: Label
var _progress: MeterBar
var _place: Label
var _left: Label
var _next: StampIcon
var _gauge: TiltGauge
var _buoys: BuoyPips
var _timer: MeterBar
var _readings: Control
var _popup: Label
var _popup_left := 0.0
var _blink := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label

@onready var _game: TinCargo = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinCargo.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	_score.text = "%06d" % _game.score()
	_place.text = _game.coast.place_name()
	_progress.set_ratio(_game.progress())
	_next.stamp = _game.next_stop()
	match _game.phase:
		TinCargo.Phase.LOADING:
			_left.text = "%d LEFT" % _game.crates_left()
		TinCargo.Phase.SAILING:
			_left.text = "AT SEA"
		TinCargo.Phase.UNLOADING:
			_left.text = "IN PORT"
			_next.stamp = _game.port
		TinCargo.Phase.LOST:
			_left.text = ""
	_buoys.total = _game.max_buoys()
	_buoys.count = _game.buoys
	_blink = fposmod(_blink + delta * 4.0, 1.0)
	_gauge.show_tilt(_game.tilt, _game.danger() > 0.0 and _blink < 0.6)
	_timer.visible = _game.crate != null
	if _game.crate:
		var ratio := _game.patience()
		_timer.fill = UiStyle.RED if ratio < 0.3 else UiStyle.AMBER
		_timer.set_ratio(ratio)
		var at := _game.on_picture(_game.ship.place(Vector2(_game.trolley, CargoShip.BEAM_Y)))
		_timer.position = (at + Vector2(-TIMER_SIZE.x * 0.5, -14.0 - STRIP_HEIGHT)).round()
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinCargo.State.PLAYING:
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

	var next := _column(_readings)
	next.add_theme_constant_override("separation", 3)
	next.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE)
	next.position = Vector2(4, 5)
	next.add_child(UiStyle.label("NEXT", 1))
	_next = StampIcon.new()
	next.add_child(_next)

	_gauge = TiltGauge.new()
	_readings.add_child(_gauge)
	_gauge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 6)

	var right := _column(_readings)
	right.add_theme_constant_override("separation", 4)
	_buoys = BuoyPips.new()
	right.add_child(_buoys)
	_left = UiStyle.label("", 1)
	right.add_child(_left)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 5)

	_timer = MeterBar.new()
	_timer.size = TIMER_SIZE
	_readings.add_child(_timer)

	_popup = UiStyle.label("", 2, UiStyle.INK)
	_popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_popup.offset_top = 104.0
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("CARGO", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "KEEP THE SHIP LEVEL\nSAME STAMPS TOGETHER"
	if not OS.has_feature("mobile"):
		hint = "SAME STAMPS TOGETHER\nA D: MOVE SPACE: DROP"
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
	_banner.offset_top = 68.0


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinCargo.State) -> void:
	match state:
		TinCargo.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinCargo.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else _game.verdict
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d CRATES ASHORE\n%d PORTS REACHED\nBIGGEST BATCH %d" % [
				_game.score(), _console.save.best_of(_game.id), _game.ashore, _game.level - 1, _game.best_group]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinCargo.State.PLAYING
	_panels[&"menu"].visible = state == TinCargo.State.MENU
	_panels[&"over"].visible = state == TinCargo.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.45 if state == TinCargo.State.MENU else 0.72)
