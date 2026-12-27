class_name CopterHud
extends GameHud

const POPUP_TIME := 1.2
const CAN := ["..####...", "..#..##..", "#######..", "#.###.##.", "##.#.###.", "###.####.", "##.#.###.", "########."]

var _score: Label
var _place: Label
var _progress: MeterBar
var _curtain: ColorRect
var _readings: Control
var _gauge := LiftGauge.new()
var _sign := BargeSign.new()
var _can: PipRow
var _fuel := MeterBar.new()
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _time := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1

@onready var _game: TinCopter = owner
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinCopter.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	_curtain.visible = _game.phase == TinCopter.Phase.LAYING
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.water.place_name())
	var lift := _game.lift
	var barge := lift.town.next_barge(lift.s)
	_progress.set_ratio(1.0 - _game.barge_away() / RoofTown.LEG_MOST)
	_time += 0.0 if _game.paused else delta
	_gauge.show_power(lift.notch, lift.hover())
	_point_at(barge)
	_fuel.set_ratio(lift.fuel_ratio())
	var is_low := lift.fuel < TinCopter.LOW
	_fuel.fill = UiStyle.RED if is_low else UiStyle.AMBER
	_can.show_lit(0 if is_low and fmod(_time, 0.5) < 0.2 else 1)
	var text := _game.advice()
	_hint.visible = text != "" and _banner.modulate.a < 0.1
	set_label(_hint, text)
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0 and _banner.modulate.a < 0.1


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinCopter.State.PLAYING:
		if key == KEY_ESCAPE or key == KEY_P:
			_console.press_start()
	elif key == KEY_ENTER or key == KEY_SPACE:
		_console.press_start()


# amber as soon as somebody hangs on the ladder
func _point_at(barge: RoofTown.Block) -> void:
	var at := _camera.unproject_position(Vector3(barge.x, barge.top, _game.lift.s - barge.s))
	_sign.visible = at.y < STRIP_HEIGHT + 20.0
	var next_pos := Vector2(roundf(clampf(at.x - 12.0, 44.0, _overlay.size.x - 30.0)), 4.0)
	if _sign.position != next_pos:
		_sign.position = next_pos
	_sign.paint(UiStyle.INK if _game.lift.riders.is_empty() else UiStyle.AMBER)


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
	_curtain = ColorRect.new()
	_curtain.color = UiStyle.BEZEL
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_curtain)
	_readings = Control.new()
	_readings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_readings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_readings)
	_readings.add_child(_sign)
	_readings.add_child(_gauge)
	_gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE)
	_gauge.offset_left += 2.0
	_gauge.offset_right += 2.0
	_gauge.offset_top -= 28.0
	_gauge.offset_bottom -= 28.0
	_can = PipRow.new(CAN, 1, {"#": UiStyle.AMBER}, {"#": UiStyle.RED})
	_readings.add_child(_can)
	_can.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	_readings.add_child(_fuel)
	_fuel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_fuel.offset_left = 32.0
	_fuel.offset_right = -8.0
	_fuel.offset_top = -18.0
	_fuel.offset_bottom = -9.0

	_hint = UiStyle.label("", 2, UiStyle.INK)
	_low(_hint, -40.0)
	_readings.add_child(_hint)
	_popup = UiStyle.label("", 2, UiStyle.AMBER)
	_low(_popup, -60.0)
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("COPTER", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "ONE CLICK OF POWER\nFOR EVERY PASSENGER"
	if not OS.has_feature("mobile"):
		hint = "W AND S POWER\nARROW KEYS LEAN"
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


func _low(label: Label, up: float) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = up


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinCopter.State) -> void:
	match state:
		TinCopter.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinCopter.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "OUT OF FUEL"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d PEOPLE SAVED\n%d IN ONE GO" % [
				_game.score(), _console.save.best_of(_game.id), _game.lift.saved, _game.most]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinCopter.State.PLAYING
	_panels[&"menu"].visible = state == TinCopter.State.MENU
	_panels[&"over"].visible = state == TinCopter.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinCopter.State.MENU else 0.72)
