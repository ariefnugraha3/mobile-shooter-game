class_name BeatHud
extends GameHud

const POPUP_TIME := 1.1
const GRADE_TIME := 0.45

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _marchers: Label
var _health: MeterBar
var _streak: Label
var _grade: Label
var _grade_left := 0.0
var _sync_text: Label
var _sync_reading: Label
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1
var _last_marchers := -1
var _last_streak := -1
var _last_times := -1

@onready var _game: TinBeat = owner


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
	if _console.save.muted:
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
	var hint := "STRIKE THE DRUMS\nAS THE PINS ARRIVE"
	if not OS.has_feature("mobile"):
		hint = "D F J K STRIKE\nTHE FOUR DRUMS"
	menu.add_child(UiStyle.label(hint, 2))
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


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinBeat.State) -> void:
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
