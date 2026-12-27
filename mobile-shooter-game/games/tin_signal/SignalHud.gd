class_name SignalHud
extends GameHud

const POPUP_TIME := 1.3
# share of the height at which the sidings begin
const LOW := 0.62

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _next: GoodsIcon
var _next_label: Label
var _lamps: LampPips
var _worth: Label
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label

@onready var _game: TinSignal = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinSignal.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	_score.text = "%06d" % _game.score()
	_place.text = _game.ground.place_name()
	_progress.set_ratio(float(_game.trains_here) / _game.trains_needed())
	_next.show_cut(_game.traffic.coming)
	_next_label.visible = _game.traffic.coming != null
	_lamps.show_lamps(_game.lamps, _game.max_lamps())
	_worth.text = "X%s" % String.num(_game.worth(), 2) if _game.streak > 0 else ""
	_show_hint()
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinSignal.State.PLAYING:
		if key == KEY_ESCAPE or key == KEY_P:
			_console.press_start()
	elif key == KEY_ENTER or key == KEY_SPACE:
		_console.press_start()


# what to do about the wagon in front, until it should be known
func _show_hint() -> void:
	var text := ""
	if _game.is_teaching() and _game.phase == TinSignal.Phase.SORTING:
		var flip := _game.switch_to_flip()
		text = "FLIP %d" % (flip + 1) if flip >= 0 else "MATCH WAGON AND SIGN"
	# they share a place, and what went wrong comes first
	_hint.visible = text != "" and _banner.modulate.a < 0.1
	if _hint.text != text:
		_hint.text = text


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

	_next_label = UiStyle.label("NEXT", 1)
	_next_label.position = Vector2(8, 6)
	_readings.add_child(_next_label)
	_next = GoodsIcon.new()
	_next.position = Vector2(8, 17)
	_readings.add_child(_next)

	_lamps = LampPips.new()
	_readings.add_child(_lamps)
	_lamps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	_worth = UiStyle.label("", 2, UiStyle.AMBER)
	_worth.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_readings.add_child(_worth)
	_worth.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_worth.offset_right = -8.0
	_worth.offset_top = 28.0

	_hint = UiStyle.label("", 2, UiStyle.INK)
	_low(_hint, 0.0)
	_readings.add_child(_hint)

	_popup = UiStyle.label("", 2, UiStyle.INK)
	_low(_popup, 44.0)
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("SIGNAL", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "FLIP THE SWITCHES\nMATCH THE SIGNS"
	if not OS.has_feature("mobile"):
		hint = "KEYS 1 2 3 4\nFLIP THE SWITCHES"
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
	_low(_banner, 0.0)


# over the sidings, above them every wagon and switch has to be seen
func _low(label: Label, down: float) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.anchor_top = LOW
	label.offset_top = down


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinSignal.State) -> void:
	match state:
		TinSignal.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinSignal.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "LAMPS OUT"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d TRAINS\n%d WAGONS\n%d DEPOTS CLEARED" % [
				_game.score(), _console.save.best_of(_game.id), _game.trains, _game.home, _game.yards]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinSignal.State.PLAYING
	_panels[&"menu"].visible = state == TinSignal.State.MENU
	_panels[&"over"].visible = state == TinSignal.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinSignal.State.MENU else 0.72)
