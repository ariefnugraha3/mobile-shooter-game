class_name RocketHud
extends GameHud

const POPUP_TIME := 0.9
# the dashboard along the lower edge
const GAUGES := 46.0
const ICONS := {
	Cockpit.System.THRUST: ["...#...", "..##...", "..###..", ".##o##.", ".#ooo#.", ".#ooo#.", "..###.."],
	Cockpit.System.HEAT: ["..###..", "..#.#..", "..#.#..", "..#o#..", ".#ooo#.", ".#ooo#.", "..###.."],
	Cockpit.System.TILT: ["....##.", "...###.", "..o##..", "..oo#..", ".oo....", "#.o.#..", "#####.."],
	Cockpit.System.AIR: [".###...", "#..o#..", "#...#..", ".###.#.", "....#.#", ".#...#.", "......."],
	Cockpit.System.STEAM: [".#..#..", "#..#...", ".#..#..", "..#..#.", "#######", ".#ooo#.", ".#####."],
}

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _hull: MeterBar
var _streak: Label
var _dials := Dials.new()
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1
var _last_times := -1

@onready var _game: TinRocket = owner


# five half dials, each right above its control on the deck
class Dials extends Control:
	const RED := Color("b04030")
	const YELLOW := Color("c89a3a")
	const GREEN := Color("5aa858")
	const ASLEEP := Color("34363e")
	const ZONES := [
		[0.0, 1.0, RED],
		[0.5 - Cockpit.RED, 0.5 + Cockpit.RED, YELLOW],
		[0.5 - Cockpit.GREEN, 0.5 + Cockpit.GREEN, GREEN],
	]
	const INKS_AWAKE := {"#": UiStyle.INK, "o": UiStyle.AMBER}
	const INKS_ASLEEP := {"#": UiStyle.EDGE, "o": UiStyle.EDGE}

	var cockpit: Cockpit
	var is_live := false
	var _blink_on := false
	var _was_live := false
	var _last_q: Array[int] = [-1, -1, -1, -1, -1]
	var _needle_bg := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
	var _needle_fg := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])

	func sync(paused: bool) -> void:
		if not is_visible_in_tree() or cockpit == null:
			return
		var dirty := is_live != _was_live
		var has_bad := false
		for i in Cockpit.COUNT:
			var one := cockpit.gauges[i]
			var awake := one.is_awake and is_live
			var bad := awake and (cockpit.is_red(i) or one.knock >= 0.0)
			if bad:
				has_bad = true
			var q := (int(awake) << 12) | (int(bad) << 11) | roundi(clampf(one.value, 0.0, 1.0) * 100.0)
			if q != _last_q[i]:
				_last_q[i] = q
				dirty = true
		if has_bad and not paused:
			var next_blink := fmod(Time.get_ticks_msec() * 0.001, 0.3) < 0.17
			if next_blink != _blink_on:
				_blink_on = next_blink
				dirty = true
		elif _blink_on:
			_blink_on = false
			dirty = true
		if dirty:
			_was_live = is_live
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiStyle.BEZEL)
		var is_on := _blink_on
		for i in Cockpit.COUNT:
			var one := cockpit.gauges[i]
			var wide := size.x / Cockpit.COUNT
			var tile := Rect2(Vector2(roundf(wide * i) + 1.0, 1.0), Vector2(roundf(wide) - 2.0, size.y - 2.0))
			var is_awake := one.is_awake and is_live
			var is_bad := is_awake and (cockpit.is_red(i) or one.knock >= 0.0)
			draw_rect(tile, RED.darkened(0.35) if is_bad and is_on else UiStyle.RECESS)
			var radius := minf(tile.size.x * 0.5 - 2.0, size.y - 9.0)
			var center := Vector2(roundf(tile.get_center().x), size.y - 5.0)
			for zone: Array in ZONES:
				draw_arc(center, radius - 3.0, PI + PI * zone[0], PI + PI * zone[1], 20, zone[2] if is_awake else ASLEEP, 6.0)
			PipRow.stamp(self, ICONS[i], center + Vector2(-7.0, -13.0), 2.0, INKS_AWAKE if is_awake else INKS_ASLEEP)
			if is_awake:
				var way := Vector2.from_angle(PI + PI * one.value)
				_needle_bg[0] = center + way * (radius * 0.5)
				_needle_bg[1] = center + way * (radius + 1.0)
				_needle_fg[0] = center + way * (radius * 0.52)
				_needle_fg[1] = center + way * radius
				draw_polyline(_needle_bg, UiStyle.BEZEL, 5.0)
				draw_polyline(_needle_fg, UiStyle.INK, 2.0)


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinRocket.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.heavens.place_name())
	_progress.set_ratio(_game.progress())
	_hull.fill = UiStyle.AMBER if _game.cockpit.hull > 0.35 else UiStyle.RED
	_hull.set_ratio(_game.cockpit.hull)
	var times := _game.cockpit.times()
	_streak.visible = times > 1
	if times != _last_times:
		_last_times = times
		_streak.text = "X%d" % times
	_dials.is_live = _game.phase == TinRocket.Phase.CLIMBING
	_dials.sync(_game.paused)
	var text := _game.advice()
	_hint.visible = text != "" and _popup_left <= 0.0
	set_label(_hint, text)
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinRocket.State.PLAYING:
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
	_dials.cockpit = _game.cockpit
	_dials.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dials.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_dials.offset_top = -GAUGES
	_overlay.add_child(_dials)
	_readings = Control.new()
	_readings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_readings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_readings)
	var hull := _column(_readings)
	hull.position = Vector2(7, 5)
	hull.add_theme_constant_override("separation", 2)
	var title := UiStyle.label("HULL", 2, UiStyle.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hull.add_child(title)
	_hull = MeterBar.new()
	_hull.custom_minimum_size = Vector2(72, 8)
	hull.add_child(_hull)
	_streak = UiStyle.label("", 3, UiStyle.AMBER)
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
	menu.add_child(UiStyle.label("ROCKET", 4, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "KEEP EVERY NEEDLE\nIN THE GREEN"
	if not OS.has_feature("mobile"):
		hint = "W-S A-D F SPACE H\nKEEP IT ALL GREEN"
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


# right above the dials, where one looks anyway
func _low(label: Label) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -GAUGES - 20.0
	label.offset_bottom = -GAUGES - 4.0


func _pop(text: String) -> void:
	if _game.state != TinRocket.State.PLAYING:
		return
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinRocket.State) -> void:
	match state:
		TinRocket.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinRocket.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "ALL OUT"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d KM UP" % [
				_game.score(), _console.save.best_of(_game.id), int(_game.climbed)]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinRocket.State.PLAYING
	_panels[&"menu"].visible = state == TinRocket.State.MENU
	_panels[&"over"].visible = state == TinRocket.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_dials.visible = state != TinRocket.State.MENU
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinRocket.State.MENU else 0.72)
