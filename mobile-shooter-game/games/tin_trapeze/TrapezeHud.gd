class_name TrapezeHud
extends GameHud

const POPUP_TIME := 0.9
const LIFE_PIP := [
	".#.#.",
	"#####",
	"#####",
	".###.",
	"..#..",
]

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _cheer: Label
var _health: MeterBar
var _lives: PipRow
var _timer_box: VBoxContainer
var _timer_label: Label
var _timer_bar: MeterBar
var _streak: Label
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1
var _last_streak := -1
var _last_times := -1
var _last_tenths := -1

@onready var _game: TinTrapeze = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinTrapeze.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.street.place_name())
	var ratio := _game.act.cheer
	_health.set_ratio(ratio)
	set_label_color(_cheer, UiStyle.RED if ratio < 0.3 else UiStyle.INK)
	_lives.show_lit(_game.act.lives, _game.act.max_lives)
	var show_timer := _game.phase == TinTrapeze.Phase.SWINGING and _game.act.mode == TrapezeAct.Mode.HANG
	_timer_box.visible = show_timer
	if show_timer:
		var left := _game.act.hang_left
		var tenths := ceili(left * 10.0)
		if tenths != _last_tenths:
			_last_tenths = tenths
			_timer_label.text = "JUMP %d.%d" % [tenths / 10, tenths % 10]
		var urgent := left <= 2.2
		var timer_col := UiStyle.RED if urgent else (UiStyle.AMBER if left <= 3.5 else Color("7dff7a"))
		set_label_color(_timer_label, timer_col)
		_timer_bar.fill = timer_col
		_timer_bar.set_ratio(_game.act.hang_ratio())
	_progress.set_ratio(float(_game.act.catches % TinTrapeze.CATCHES_PER_PLACE) / TinTrapeze.CATCHES_PER_PLACE)
	_streak.visible = _game.act.streak > 0
	var times := _game.act.times()
	if _game.act.streak != _last_streak or times != _last_times:
		_last_streak = _game.act.streak
		_last_times = times
		_streak.text = "%d  X%d" % [_game.act.streak, times]
	var text := _game.advice()
	_hint.visible = text != "" and _popup_left <= 0.0
	set_label(_hint, text)
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinTrapeze.State.PLAYING:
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
	var cheer := _column(_readings)
	cheer.position = Vector2(7, 5)
	cheer.add_theme_constant_override("separation", 3)
	_cheer = UiStyle.label("CHEER", 2, UiStyle.INK)
	_cheer.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cheer.add_child(_cheer)
	_health = MeterBar.new()
	_health.fill = UiStyle.RED
	_health.custom_minimum_size = Vector2(92, 5)
	cheer.add_child(_health)
	_lives = PipRow.new(LIFE_PIP, TrapezeAct.MAX_LIVES, {"#": UiStyle.AMBER}, {"#": UiStyle.RECESS})
	cheer.add_child(_lives)

	_timer_box = _column(_readings)
	_timer_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_timer_box.offset_left = -46.0
	_timer_box.offset_right = 46.0
	_timer_box.offset_top = 5.0
	_timer_box.offset_bottom = 30.0
	_timer_box.add_theme_constant_override("separation", 2)
	_timer_label = UiStyle.label("", 2, UiStyle.AMBER)
	_timer_box.add_child(_timer_label)
	_timer_bar = MeterBar.new()
	_timer_bar.fill = UiStyle.AMBER
	_timer_bar.custom_minimum_size = Vector2(76, 5)
	_timer_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_timer_box.add_child(_timer_bar)

	_streak = UiStyle.label("", 2, UiStyle.AMBER)
	_streak.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_streak.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_streak.offset_right = -7.0
	_streak.offset_top = 5.0
	_readings.add_child(_streak)

	_hint = UiStyle.label("", 2, UiStyle.INK)
	_low(_hint)
	_readings.add_child(_hint)
	_popup = UiStyle.label("", 2, UiStyle.AMBER)
	_low(_popup)
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("TRAPEZE", 4, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "TAP JUMP ON GREEN ARC\nTAP GRAB TO CATCH"
	if not OS.has_feature("mobile"):
		hint = "SPACE ON GREEN: JUMP\nSPACE IN AIR: GRAB"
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


# above the crowd, further up it would hide the next bar
func _low(label: Label) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.anchor_top = 0.72
	label.anchor_bottom = 0.72


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinTrapeze.State) -> void:
	match state:
		TinTrapeze.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinTrapeze.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else ("NO CHANCES" if _game.act.out_of_lives else "CURTAIN")
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d BARS CAUGHT" % [
				_game.score(), _console.save.best_of(_game.id), _game.act.catches]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinTrapeze.State.PLAYING
	_panels[&"menu"].visible = state == TinTrapeze.State.MENU
	_panels[&"over"].visible = state == TinTrapeze.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinTrapeze.State.MENU else 0.72)
