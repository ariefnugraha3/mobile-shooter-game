class_name BeatHud
extends GameHud

const POPUP_TIME := 1.1
const GRADE_TIME := 0.55

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _receptors := HitReceptors.new()
var _countdown: Label
var _marchers: Label
var _health: MeterBar
var _streak: Label
var _grade: Label
var _grade_left := 0.0
var _sync_text: Label
var _sync_reading: Label
var _hint: Label
var _menu_hint: Label
var _popup: Label
var _popup_left := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1
var _last_marchers := -1
var _last_streak := -1
var _last_times := -1
var _last_count := 0

@onready var _game: TinBeat = owner
@onready var _camera: Camera3D = %Camera3D


# 2D PS1 strike-line receptor overlay pinned directly onto the 4 comb tips + live timing offset meter
class HitReceptors extends Control:
	const APPROACH := 0.44
	const FLASH_TIME := 0.24
	const GOLD := Color("fff2a6")

	var game: TinBeat
	var camera: Camera3D
	var flash_left: Array[float] = [0.0, 0.0, 0.0, 0.0]
	var flash_kind: Array[StringName] = [&"", &"", &"", &""]
	var last_off := NAN
	var meter_left := 0.0
	var _cached_tips: Array[Vector2] = []
	var _cached_size := Vector2.ZERO
	var _cached_cam_pos := Vector3.INF
	var _cached_cam_rot := Vector3.INF

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func trigger(column: int, kind: StringName, off: float) -> void:
		if column >= 0 and column < 4:
			flash_left[column] = FLASH_TIME
			flash_kind[column] = kind
		if is_finite(off):
			last_off = off
			meter_left = GRADE_TIME + 0.15
		queue_redraw()

	func clear() -> void:
		for i in 4:
			flash_left[i] = 0.0
			flash_kind[i] = &""
		last_off = NAN
		meter_left = 0.0
		queue_redraw()

	func step(delta: float) -> void:
		for i in 4:
			if flash_left[i] > 0.0:
				flash_left[i] = maxf(flash_left[i] - delta, 0.0)
		if meter_left > 0.0:
			meter_left = maxf(meter_left - delta, 0.0)
		queue_redraw()

	func _draw() -> void:
		if game == null or camera == null or game.state != TinBeat.State.PLAYING or game.phase != TinBeat.Phase.MARCHING:
			return
		var line := game.line
		if _cached_tips.size() != Drumline.COLUMNS or _cached_size != size or _cached_cam_pos != camera.position or _cached_cam_rot != camera.rotation:
			_cached_size = size
			_cached_cam_pos = camera.position
			_cached_cam_rot = camera.rotation
			_cached_tips.clear()
			for i in Drumline.COLUMNS:
				var p := camera.unproject_position(BarrelView.tip(i)) - Vector2(0.0, GameHud.STRIP_HEIGHT)
				_cached_tips.append(Vector2(roundf(p.x), roundf(clampf(p.y, 14.0, size.y - 36.0))))
		var tips := _cached_tips

		var lane_w := absf(tips[1].x - tips[0].x) if tips.size() >= 2 else 64.0
		var box_w := roundf(clampf(lane_w * 0.74, 34.0, 62.0))
		var box_h := 16.0
		var line_y := tips[0].y
		var left_x := maxf(tips[0].x - box_w * 0.56, 3.0)
		var right_x := minf(tips[3].x + box_w * 0.56, size.x - 3.0)

		# 1. Razor-sharp horizontal PERFECT strike line straight across the comb tips
		draw_rect(Rect2(left_x, line_y - 2.0, right_x - left_x, 5.0), Color(0.06, 0.06, 0.08, 0.75))
		draw_rect(Rect2(left_x, line_y - 1.0, right_x - left_x, 2.0), Color(UiStyle.AMBER, 0.85))

		# 2. Per-lane target sockets + converging approach brackets + PERFECT flash
		var deltas := line.lane_deltas(APPROACH + 0.05)
		for i in Drumline.COLUMNS:
			var c := tips[i]
			var rect := Rect2(c.x - box_w * 0.5, c.y - box_h * 0.5, box_w, box_h)
			var base: Color = BeatFactory.COLORS[i]
			var dt := deltas[i]
			var adt := absf(dt)
			var in_perfect := dt <= APPROACH and dt >= -line.good_at and adt <= line.perfect_at
			var in_good := dt <= APPROACH and dt >= -line.good_at and adt <= line.good_at

			# converging approach bracket collapsing flush onto the socket right at dt == 0
			if dt > 0.0 and dt <= APPROACH:
				var frac := clampf(dt / APPROACH, 0.0, 1.0)
				var grow_x := roundf(frac * 12.0)
				var grow_y := roundf(frac * 18.0)
				var outer := Rect2(rect.position - Vector2(grow_x, grow_y), rect.size + Vector2(grow_x * 2.0, grow_y * 2.0))
				var col := base.lerp(GOLD, (1.0 - frac) * 0.65)
				_draw_outline(outer, Color(col, lerpf(0.95, 0.35, frac)), 2.0)

			# socket backing & rim
			var rim := GOLD if in_perfect else (base.lightened(0.28) if in_good else base.darkened(0.1))
			var fill_alpha := 0.42 if in_perfect else (0.24 if in_good else 0.14)
			draw_rect(rect, Color(rim, fill_alpha))
			_draw_outline(rect.grow(1.0), Color(0.06, 0.06, 0.08, 0.85), 1.0)
			_draw_outline(rect, rim, 2.0 if in_perfect or in_good else 1.5)
			if in_perfect:
				# bright center strike ticks when inside exact PERFECT window!
				draw_rect(Rect2(rect.position.x + 2.0, c.y - 1.0, rect.size.x - 4.0, 3.0), GOLD)
				draw_rect(Rect2(rect.position.x - 4.0, c.y - 3.0, 4.0, 7.0), GOLD)
				draw_rect(Rect2(rect.end.x, c.y - 3.0, 4.0, 7.0), GOLD)

			# hit / miss burst right on the socket
			if flash_left[i] > 0.0:
				var t := 1.0 - flash_left[i] / FLASH_TIME
				var fcol := GOLD if flash_kind[i] == &"perfect" else (UiStyle.RED if flash_kind[i] in [&"miss", &"stray"] else base.lightened(0.3))
				var burst := rect.grow(roundf(t * 9.0))
				_draw_outline(burst, Color(fcol, (1.0 - t) * 0.95), 2.5)

		# 3. Compact live EARLY | PERFECT | LATE timing meter above the grade text
		if meter_left > 0.0 and is_finite(last_off):
			var mw := 96.0
			var mh := 6.0
			var mx := roundf((size.x - mw) * 0.5)
			var my := roundf(size.y - 35.0)
			var bar := Rect2(mx, my, mw, mh)
			draw_rect(bar.grow(1.0), UiStyle.BEZEL)
			draw_rect(bar, UiStyle.RECESS)
			var perf_frac := clampf(line.perfect_at / maxf(line.good_at, 0.001), 0.15, 0.6)
			var pw := roundf(mw * perf_frac)
			draw_rect(Rect2(mx + roundf((mw - pw) * 0.5), my, pw, mh), UiStyle.AMBER.darkened(0.25))
			# dead-center hairline
			draw_rect(Rect2(roundf(mx + mw * 0.5) - 1.0, my - 1.0, 2.0, mh + 2.0), GOLD)
			# player's hit pip (left = early, center = perfect, right = late)
			var norm := clampf(last_off / maxf(line.good_at, 0.001), -1.0, 1.0)
			var px := roundf(mx + mw * (0.5 + norm * 0.46))
			var pip_col := GOLD if absf(last_off) <= line.perfect_at else Color("a8d8ff")
			draw_rect(Rect2(px - 2.0, my - 2.0, 4.0, mh + 4.0), UiStyle.BEZEL)
			draw_rect(Rect2(px - 1.0, my - 1.0, 2.0, mh + 2.0), pip_col)

	func _draw_outline(r: Rect2, col: Color, thick: float) -> void:
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, thick), col)
		draw_rect(Rect2(r.position.x, r.end.y - thick, r.size.x, thick), col)
		draw_rect(Rect2(r.position.x, r.position.y, thick, r.size.y), col)
		draw_rect(Rect2(r.end.x - thick, r.position.y, thick, r.size.y), col)


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinBeat.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)
	_game.graded.connect(func(text: String, color: Color) -> void:
		_grade.text = text
		_grade.add_theme_color_override("font_color", color)
		_grade_left = GRADE_TIME)
	_game.lane_feedback.connect(_receptors.trigger)
	_console.language_changed.connect(_sync_menu_hint)
	_sync_menu_hint()


func _process(delta: float) -> void:
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.street.place_name())
	var line := _game.line
	var beat := line.beat_at(line.time)
	_progress.set_ratio(fposmod(beat, Drumline.BEATS) / Drumline.BEATS if beat > 0.0 else 0.0)
	var marchers := line.marchers()
	if marchers != _last_marchers:
		_last_marchers = marchers
		_marchers.text = "PARADE %d" % marchers
	set_label_color(_marchers, UiStyle.RED if line.parade <= 3.0 else UiStyle.INK)
	_health.set_ratio(line.parade / Drumline.MOST)
	_streak.visible = line.streak > 1
	var times := line.times()
	if line.streak != _last_streak or times != _last_times:
		_last_streak = line.streak
		_last_times = times
		_streak.text = "%d  X%d" % [line.streak, times]
	_grade_left -= delta
	_grade.visible = _grade_left > 0.0
	if _game.state == TinBeat.State.PLAYING and not _game.paused:
		_receptors.step(delta)
	var count_beat := line.count_in_beat(TinBeat.COUNT_IN) if _game.state == TinBeat.State.PLAYING and _game.phase == TinBeat.Phase.MARCHING else 0
	_countdown.visible = count_beat > 0 and not _game.paused
	if count_beat != _last_count:
		_last_count = count_beat
		if count_beat > 0:
			_countdown.text = str(count_beat)
	_show_sync()
	var text := _game.advice()
	_hint.visible = text != "" and _popup_left <= 0.0
	set_label(_hint, text)
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinBeat.State.PLAYING:
		if key == KEY_ESCAPE or key == KEY_P:
			_console.press_start()
	elif key == KEY_ENTER or key == KEY_SPACE:
		_console.press_start()


func _show_sync() -> void:
	if _game.state != TinBeat.State.SYNC:
		return
	var meter := _game.meter
	if _console.save.muted or _console.save.music_muted:
		_sync_text.text = "SOUND IS OFF"
	elif meter.is_done():
		_sync_text.text = "SET. DRUMS AND MUSIC\nMEET NOW"
	else:
		_sync_text.text = "LISTEN AND STRIKE ANY\nDRUM WITH EVERY TICK"
	_sync_reading.text = "%d MS" % roundi(_console.save.lag * 1000.0) if meter.is_done() \
			else "%d OF %d" % [meter.taps, LagMeter.COUNT + LagMeter.WARM_UP]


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
	_receptors.game = _game
	_receptors.camera = _camera
	_readings.add_child(_receptors)
	_countdown = UiStyle.label("", 6, UiStyle.AMBER)
	_countdown.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_countdown.offset_top = 54.0
	_countdown.visible = false
	_readings.add_child(_countdown)
	var band := _column(_readings)
	band.position = Vector2(7, 5)
	band.add_theme_constant_override("separation", 3)
	_marchers = UiStyle.label("", 2, UiStyle.INK)
	_marchers.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	band.add_child(_marchers)
	_health = MeterBar.new()
	_health.custom_minimum_size = Vector2(110, 5)
	band.add_child(_health)
	_streak = UiStyle.label("", 2, UiStyle.AMBER)
	_streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_streak.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_streak.offset_right = -7.0
	_streak.offset_top = 5.0
	_readings.add_child(_streak)
	_grade = UiStyle.label("", 3, UiStyle.INK)
	_grade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_grade.offset_top = -27.0
	_readings.add_child(_grade)

	_hint = UiStyle.label("", 2, UiStyle.INK)
	_high(_hint, 30.0)
	_readings.add_child(_hint)
	_popup = UiStyle.label("", 2, UiStyle.AMBER)
	_high(_popup, 30.0)
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 10.0
	menu.offset_bottom = -6.0
	menu.add_theme_constant_override("separation", 5)
	menu.add_child(UiStyle.label("BEAT", 4, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	_menu_hint = UiStyle.label("", 2)
	menu.add_child(_menu_hint)
	_add_spacer(menu)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	menu.add_child(row)
	_add_small_button(row, "SYNC", _game.start_sync).custom_minimum_size.x = 82.0
	_add_sound_button(row).custom_minimum_size.x = 126.0
	_add_eject_button(menu)

	var pause := _add_panel(&"pause")
	pause.add_child(UiStyle.label("PAUSED", 4))
	_add_action(pause, "RESUME", func() -> void: _game.set_paused(false))
	_add_guide_button(pause)
	_add_sound_button(pause)
	_add_eject_button(pause)

	var sync := _add_panel(&"sync")
	sync.add_child(UiStyle.label("SYNC", 4))
	_sync_text = UiStyle.label("", 2)
	sync.add_child(_sync_text)
	_sync_reading = UiStyle.label("", 4, UiStyle.AMBER)
	sync.add_child(_sync_reading)
	_add_action(sync, "DONE", _game.end_sync)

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


func _sync_menu_hint() -> void:
	if _menu_hint != null:
		_menu_hint.text = Loc.t(&"beat_menu_mobile" if OS.has_feature("mobile") else &"beat_menu_desktop")


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinBeat.State) -> void:
	_receptors.clear()
	_last_count = 0
	match state:
		TinBeat.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinBeat.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "PARADE OVER"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d VERSES\nLONGEST ROW %d" % [
				_game.score(), _console.save.best_of(_game.id), _game.line.number() + 1, _game.line.longest]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinBeat.State.PLAYING
	_panels[&"menu"].visible = state == TinBeat.State.MENU
	_panels[&"over"].visible = state == TinBeat.State.OVER
	_panels[&"pause"].visible = _game.paused
	_panels[&"sync"].visible = state == TinBeat.State.SYNC
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinBeat.State.MENU else 0.72)
