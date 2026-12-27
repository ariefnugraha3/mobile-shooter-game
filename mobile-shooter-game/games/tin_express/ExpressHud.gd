class_name ExpressHud
extends GameHud

const POPUP_TIME := 1.3
const GOOD_GREEN := Color("6cf06a")

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _time: Label
var _distance: Label
var _hats: HatRow
var _calm: MeterBar
var _speed: Label
var _limit: Label
var _gas_tag: Label
var _brake_tag: Label
var _brake_bar: BrakeGauge
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _curtain: ColorRect
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1
var _last_time := -1
var _last_dist := -1
var _last_speed := -1
var _last_limit := -1

@onready var _game: TinExpress = owner


# compact brake pressure bar with a clear safe-limit tick (green = safe, red = hats fly off)
class BrakeGauge extends Control:
	var ratio := 0.0
	var safe := 0.55

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(78, 9)

	func update_values(r: float, s: float) -> void:
		var nr := clampf(r, 0.0, 1.0)
		var ns := clampf(s, 0.0, 1.0)
		if not is_equal_approx(nr, ratio) or not is_equal_approx(ns, safe):
			ratio = nr
			safe = ns
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiStyle.BEZEL)
		draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), UiStyle.RECESS)
		var inner_w := size.x - 2.0
		var fill_w := inner_w * ratio
		if fill_w > 0.5:
			var col := UiStyle.RED if ratio > safe * 1.05 else (UiStyle.AMBER if ratio > safe * 0.85 else GOOD_GREEN)
			draw_rect(Rect2(1, 1, fill_w, size.y - 2), col)
		var sx := 1.0 + inner_w * safe
		draw_rect(Rect2(sx - 1.0, 0.0, 2.0, size.y), UiStyle.INK)


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinExpress.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.railway.place_name())
	var to_stop := maxf(_game.to_stop(), 0.0)
	_progress.set_ratio(1.0 - to_stop / TinExpress.LEG.y)
	var secs := ceili(_game.time_left)
	if secs != _last_time:
		_last_time = secs
		_time.text = "%d" % secs
	set_label_color(_time, UiStyle.RED if _game.time_left < TinExpress.TICK_FROM else UiStyle.AMBER)
	if _game.phase == TinExpress.Phase.RUNNING:
		var dist := roundi(to_stop)
		if dist != _last_dist:
			_last_dist = dist
			_distance.text = "%d M" % dist
	elif _last_dist != -1:
		_last_dist = -1
		_distance.text = ""
	_hats.show_hats(_game.crowd.hats_on(), _game.crowd.aboard().size())
	_calm.fill = UiStyle.RED if _game.unease > 0.5 else UiStyle.AMBER
	_calm.set_ratio(_game.unease)
	_calm.visible = _game.unease > 0.02
	var kmh := roundi(_game.speed * 5.0)
	if kmh != _last_speed:
		_last_speed = kmh
		_speed.text = "%d" % kmh
	_show_controls_status()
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


# live throttle & brake status right above their controls on the deck
func _show_controls_status() -> void:
	var is_running := _game.phase == TinExpress.Phase.RUNNING
	var limit_now := _game.limit_ahead()
	var gas := _game.throttle_advice()
	var brk := _game.brake_advice()

	var spd_col := UiStyle.INK
	if is_running:
		if _game.is_too_fast_ahead() or gas < 0:
			spd_col = UiStyle.RED
		elif _game.speed > limit_now * 0.85:
			spd_col = UiStyle.AMBER
		elif _game.speed > 1.0:
			spd_col = GOOD_GREEN
	set_label_color(_speed, spd_col)

	var show_limit := is_running and limit_now < TinExpress.TOP[-1] - 0.5
	_limit.visible = show_limit
	if show_limit:
		var lim_kmh := roundi(limit_now * 5.0)
		if lim_kmh != _last_limit:
			_last_limit = lim_kmh
			_limit.text = "MAX %d" % lim_kmh
		set_label_color(_limit, UiStyle.RED if _game.speed > limit_now else UiStyle.AMBER)

	_gas_tag.visible = is_running
	if is_running:
		if gas > 0:
			set_label(_gas_tag, Loc.t(&"exp_gas_up"))
			set_label_color(_gas_tag, UiStyle.AMBER)
		elif gas < 0:
			set_label(_gas_tag, Loc.t(&"exp_gas_down"))
			set_label_color(_gas_tag, UiStyle.RED)
		else:
			set_label(_gas_tag, Loc.t(&"exp_gas_ok"))
			set_label_color(_gas_tag, GOOD_GREEN)

	var show_brake := is_running and (_game.brake > 0.02 or brk != 99)
	_brake_bar.visible = show_brake
	_brake_tag.visible = show_brake and brk != 99
	if show_brake:
		_brake_bar.update_values(_game.brake, _game.soft_lever())
	if _brake_tag.visible:
		match brk:
			-2:
				set_label(_brake_tag, Loc.t(&"exp_brake_hard"))
				set_label_color(_brake_tag, UiStyle.RED)
			-1:
				set_label(_brake_tag, Loc.t(&"exp_brake_less"))
				set_label_color(_brake_tag, UiStyle.AMBER)
			0:
				set_label(_brake_tag, Loc.t(&"exp_brake_ok"))
				set_label_color(_brake_tag, GOOD_GREEN)
			_:
				set_label(_brake_tag, Loc.t(&"exp_brake_more"))
				set_label_color(_brake_tag, UiStyle.RED)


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
			text = "TAP UP FOR GAS" if _game.to_stop() > 20.0 else "A BIT FURTHER"
		elif _game.to_stop() < 90.0:
			text = "BRAKE WHEN THE BAR\nREACHES THE BOX"
	_hint.visible = text != ""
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
	gauge.offset_top = -62.0
	gauge.offset_right = 132.0
	gauge.offset_bottom = -6.0
	gauge.alignment = BoxContainer.ALIGNMENT_END
	gauge.add_theme_constant_override("separation", 2)
	var spd_row := HBoxContainer.new()
	spd_row.add_theme_constant_override("separation", 5)
	spd_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.add_child(spd_row)
	_speed = UiStyle.label("", 3)
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	spd_row.add_child(_speed)
	var spd_meta := _column(spd_row)
	spd_meta.alignment = BoxContainer.ALIGNMENT_END
	spd_meta.add_theme_constant_override("separation", 1)
	_limit = UiStyle.label("", 1, UiStyle.AMBER)
	_limit.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	spd_meta.add_child(_limit)
	var unit := UiStyle.label("KM/H", 1, UiStyle.INK_DIM)
	unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	spd_meta.add_child(unit)
	_gas_tag = UiStyle.label("", 2, GOOD_GREEN)
	_gas_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gauge.add_child(_gas_tag)

	var brk_col := _column(_readings)
	brk_col.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	brk_col.offset_left = -132.0
	brk_col.offset_top = -42.0
	brk_col.offset_right = -8.0
	brk_col.offset_bottom = -6.0
	brk_col.alignment = BoxContainer.ALIGNMENT_END
	brk_col.add_theme_constant_override("separation", 4)
	_brake_bar = BrakeGauge.new()
	_brake_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	brk_col.add_child(_brake_bar)
	_brake_tag = UiStyle.label("", 2, UiStyle.RED)
	_brake_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	brk_col.add_child(_brake_tag)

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
