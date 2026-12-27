class_name ExpressHud
extends GameHud

const POPUP_TIME := 1.3

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _time: Label
var _distance: Label
var _hats: HatRow
var _calm: MeterBar
var _speed: Label
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _curtain: ColorRect
var _best: Label
var _over_title: Label
var _over_stats: Label

@onready var _game: TinExpress = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinExpress.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	_score.text = "%06d" % _game.score()
	_place.text = _game.railway.place_name()
	var to_stop := maxf(_game.to_stop(), 0.0)
	_progress.set_ratio(1.0 - to_stop / TinExpress.LEG.y)
	_time.text = "%d" % ceili(_game.time_left)
	_time.add_theme_color_override("font_color", UiStyle.RED if _game.time_left < TinExpress.TICK_FROM else UiStyle.AMBER)
	_distance.text = "%d M" % roundi(to_stop) if _game.phase == TinExpress.Phase.RUNNING else ""
	_hats.show_hats(_game.crowd.hats_on(), _game.crowd.aboard().size())
	_calm.fill = UiStyle.RED if _game.unease > 0.5 else UiStyle.AMBER
	_calm.set_ratio(_game.unease)
	_calm.visible = _game.unease > 0.02
	_speed.text = "%d" % roundi(_game.speed * 5.0)
	_show_hint()
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0
	_curtain.visible = _game.phase == TinExpress.Phase.LAYING


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinExpress.State.PLAYING:
		if key == KEY_ESCAPE or key == KEY_P:
			_console.press_start()
	elif key == KEY_ENTER or key == KEY_SPACE:
		_console.press_start()


# what to do right now, until it should be known. an animal is always pointed out
func _show_hint() -> void:
	var text := ""
	var color := UiStyle.INK
	if _game.phase == TinExpress.Phase.RUNNING:
		var beast := _game.next_beast()
		if beast != null and beast.s - _game.s < TinExpress.WHISTLE_REACH and not _game.is_whistling:
			text = "WHISTLE!"
			color = UiStyle.AMBER
		elif not _game.is_teaching():
			pass
		elif _game.shown_stop() > _game.next_stop() + 2.0 and _game.speed > 2.0:
			text = "BRAKE!"
			color = UiStyle.RED
		elif _game.is_too_fast_ahead():
			text = "SLOW FOR THE BEND"
			color = UiStyle.RED
		elif _game.brake > 0.08 and _game.to_stop() < 90.0:
			text = "BAR INTO THE BOX"
		elif _game.speed < 1.0 and _game.notch == 0:
			text = "PUSH THE THROTTLE UP" if _game.to_stop() > 20.0 else "A BIT FURTHER"
		elif _game.to_stop() < 90.0:
			text = "BRAKE WHEN THE BAR\nREACHES THE BOX"
	_hint.visible = text != ""
	if _hint.text != text:
		_hint.text = text
	_hint.add_theme_color_override("font_color", color)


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

	_time = UiStyle.label("", 4, UiStyle.AMBER)
	for entry: Array in [[UiStyle.label("TIME", 1), 4.0], [_time, 14.0]]:
		_readings.add_child(entry[0])
		entry[0].set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		entry[0].offset_top = entry[1]

	var map := LineMap.new(_game)
	map.position = Vector2(8, 28)
	_readings.add_child(map)
	_distance = UiStyle.label("", 2)
	_distance.position = Vector2(8, 8)
	_readings.add_child(_distance)

	_hats = HatRow.new()
	_readings.add_child(_hats)
	_hats.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	_calm = MeterBar.new()
	_calm.custom_minimum_size = Vector2(_hats.custom_minimum_size.x, 5)
	_readings.add_child(_calm)
	_calm.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 6)
	_calm.offset_top += 25.0
	_calm.offset_bottom += 25.0

	var gauge := _column(_readings)
	gauge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	gauge.offset_left = 8.0
	gauge.offset_top = -42.0
	gauge.offset_right = 82.0
	gauge.offset_bottom = -6.0
	_speed = UiStyle.label("", 3)
	gauge.add_child(_speed)
	var unit := UiStyle.label("KM/H", 1, UiStyle.INK_DIM)
	gauge.add_child(unit)
	for label: Label in [_speed, unit]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	_hint = UiStyle.label("", 2)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 56.0
	_readings.add_child(_hint)

	_popup = UiStyle.label("", 2, UiStyle.INK)
	_popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_popup.offset_top = 122.0
	_overlay.add_child(_popup)

	_curtain = ColorRect.new()
	_curtain.color = UiStyle.BEZEL
	_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_curtain)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("EXPRESS", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "STOP IN THE BOX\nMIND THE HATS"
	if not OS.has_feature("mobile"):
		hint = "W S: STEAM  H: WHISTLE\nSPACE: BRAKE"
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
	_banner.offset_top = 86.0


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinExpress.State) -> void:
	match state:
		TinExpress.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinExpress.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "OUT OF TIME"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d STOPS, %d PERFECT\n%d RIDERS\n%d HATS LOST" % [
				_game.score(), _console.save.best_of(_game.id), _game.stops, _game.perfect, _game.carried, _game.lost_hats]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinExpress.State.PLAYING
	_panels[&"menu"].visible = state == TinExpress.State.MENU
	_panels[&"over"].visible = state == TinExpress.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinExpress.State.MENU else 0.72)
