class_name RallyHud
extends GameHud

const POPUP_TIME := 0.9
const CAR_PIP := [
	"..##..",
	".####.",
	"######",
	"#o##o#",
]

var _score: Label
var _gate_bar: MeterBar
var _place: Label
var _time: Label
var _hp_pips: PipRow
var _hp_label: Label
var _speed: Label
var _speed_bar: MeterBar
var _popup: Label
var _popup_left := 0.0
var _readouts: Array[Control] = []
var _best: Label
var _over_title: Label
var _over_stats: Label
var _hurt := 0.0
var _last_score := -1
var _last_time := -1
var _last_kmh := -1
var _last_hurt := -1.0

@onready var _game: TinRally = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.counted.connect(func(number: int) -> void: _show_banner(str(number) if number > 0 else "GO!"))
	_game.gate_passed.connect(func(seconds: int, repaired: bool) -> void:
		_show_banner("CHECKPOINT\n+%d SEC%s" % [seconds, "\n+1 HP" if repaired else ""]))
	_game.near_missed.connect(func(points: int) -> void: _pop("CLOSE! +%d" % points))
	_game.crashed.connect(func() -> void: _hurt = 1.0)
	(%RallyRoad as RallyRoad).arrived.connect(func() -> void: _pop(_game.road.place_name()))


func _process(delta: float) -> void:
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.road.place_name())
	_gate_bar.set_ratio(_game.gate_progress())
	var secs := ceili(_game.time_left)
	if secs != _last_time:
		_last_time = secs
		_time.text = "%d" % secs
	var is_late := _game.time_left < TinRally.TICK_FROM
	set_label_color(_time, UiStyle.RED if is_late else UiStyle.AMBER)
	var kmh := int(_game.speed * TinRally.KMH)
	if kmh != _last_kmh:
		_last_kmh = kmh
		_speed.text = "%d" % kmh
	_speed_bar.set_ratio(_game.speed / TinRally.TOP_SPEED)
	var is_low_hp := _game.hp <= 1
	var pip_color := UiStyle.RED if is_low_hp else UiStyle.AMBER
	if _hp_pips._inks["#"] != pip_color:
		_hp_pips._inks["#"] = pip_color
		_hp_pips.queue_redraw()
	_hp_pips.show_lit(_game.hp, _game.max_hp())
	set_label_color(_hp_label, UiStyle.RED if is_low_hp else UiStyle.INK_DIM)
	_hurt = maxf(_hurt - delta * 2.8, 0.0)
	if not is_equal_approx(_hurt, _last_hurt):
		_last_hurt = _hurt
		_console.set_hurt(_hurt)
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.is_simulating() or _game.paused:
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
	_gate_bar = MeterBar.new()
	_gate_bar.custom_minimum_size = Vector2(0, 3)
	left.add_child(_gate_bar)
	_score = UiStyle.label("", 2)
	strip.add_child(_score)


func _build_overlay() -> void:
	_make_overlay()
	var clock := _column(_overlay)
	clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	clock.offset_top = 6.0
	clock.add_child(UiStyle.label("TIME", 1))
	_time = UiStyle.label("", 4, UiStyle.AMBER)
	clock.add_child(_time)

	var gauge := _column(_overlay)
	gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	gauge.offset_left = -82.0
	gauge.offset_top = -52.0
	gauge.offset_right = -8.0
	gauge.offset_bottom = -8.0
	_speed = UiStyle.label("", 4)
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gauge.add_child(_speed)
	_speed_bar = MeterBar.new()
	_speed_bar.custom_minimum_size = Vector2(0, 5)
	gauge.add_child(_speed_bar)
	var unit := UiStyle.label("KM/H", 1, UiStyle.INK_DIM)
	unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gauge.add_child(unit)

	var hull := _column(_overlay)
	hull.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hull.offset_left = 8.0
	hull.offset_top = -32.0
	hull.offset_right = 112.0
	hull.offset_bottom = -8.0
	hull.add_theme_constant_override("separation", 3)
	_hp_pips = PipRow.new(CAR_PIP, TinRally.MAX_HP, {"#": UiStyle.AMBER, "o": UiStyle.INK}, {"#": UiStyle.RECESS, "o": UiStyle.BEZEL})
	hull.add_child(_hp_pips)
	_hp_label = UiStyle.label("CAR HP", 1, UiStyle.INK_DIM)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hull.add_child(_hp_label)
	_readouts = [clock, gauge, hull]

	_popup = UiStyle.label("", 2, UiStyle.INK)
	_popup.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_popup.offset_left = -130.0
	_popup.offset_right = 130.0
	_popup.offset_top = -92.0
	_popup.offset_bottom = -72.0
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("RALLY", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "LEFT THUMB: TURN WHEEL\nRIGHT THUMB: PEDALS"
	if not OS.has_feature("mobile"):
		hint = "A D: STEER\nW: GAS  S: BRAKE"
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
	_banner.offset_top = 92.0


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinRally.State) -> void:
	match state:
		TinRally.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinRally.State.COASTING:
			_show_banner("TIME UP")
		TinRally.State.WRECKED:
			_show_banner("WRECKED!")
		TinRally.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else ("WRECKED" if _game.is_wrecked else "TIME UP")
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d CHECKPOINTS\n%d CLOSE CALLS\nTOP %d KM/H" % [
				_game.score(), _console.save.best_of(_game.id), _game.gates, _game.misses, int(_game.top_speed * TinRally.KMH)]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_driving := state != TinRally.State.MENU and state != TinRally.State.OVER
	_panels[&"menu"].visible = state == TinRally.State.MENU
	_panels[&"over"].visible = state == TinRally.State.OVER
	_panels[&"pause"].visible = _game.paused
	for readout in _readouts:
		readout.visible = is_driving
	_banner.visible = is_driving and not _game.paused
	_dim.visible = not is_driving or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.3 if state == TinRally.State.MENU else 0.72)
