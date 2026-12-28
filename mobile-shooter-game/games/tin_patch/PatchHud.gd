class_name PatchHud
extends GameHud

const POPUP_TIME := 1.15
const STAR := ["....#....", "....#....", "...###...", "#########", ".#######.", "..#####..", ".###.###.", ".#.....#."]
const GREEN := Color("63d672")
const BLUE := Color("4aa8e0")

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _patience_bars: Array[MeterBar] = []
var _stage_label: Label
var _gauge := StageGauge.new()
var _stars: PipRow
var _worth: Label
var _hint_box: PanelContainer
var _hint: Label
var _hint_tone := &""
var _menu_hint: Label
var _popup: Label
var _popup_left := 0.0
var _time := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label
var _last_score := -1
var _last_streak := -1

@onready var _game: TinPatch = owner
@onready var _camera: Camera3D = %Camera3D


# live PS1 instrument bar for regular 3-stage tire fixes AND all 7 special visitor mechanics
class StageGauge extends Control:
	const BAR_SIZE := Vector2(216.0, 22.0)

	var shop: TireShop

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = BAR_SIZE

	func _draw() -> void:
		if shop == null or shop.stage == TireShop.Stage.NONE:
			return
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, UiStyle.BEZEL)
		var inner := rect.grow(-2.0)
		draw_rect(inner, UiStyle.RECESS)
		match shop.stage:
			TireShop.Stage.BOLTS:
				_draw_segments(inner, shop.bolts_done, shop.bolts_total, shop.lock_left > 0.0)
			TireShop.Stage.PATCH:
				_draw_timing(rect, inner)
			TireShop.Stage.PUMP:
				_draw_zone_fill(inner, shop.psi_ratio(), shop.zone_min / TireShop.MAX_PSI,
						shop.zone_max / TireShop.MAX_PSI, shop.psi >= shop.zone_min and shop.psi <= shop.zone_max + TireShop.OVERPRESSURE_TOL,
						shop.overpressure_left > 0.0 or shop.psi > shop.zone_max)
			TireShop.Stage.SPECIAL_1, TireShop.Stage.SPECIAL_2:
				_draw_special(rect, inner)

	func _draw_segments(inner: Rect2, done_count: int, total_count: int, is_locked: bool) -> void:
		var total := maxi(total_count, 1)
		var gap := 4.0
		var cell_w := floorf((inner.size.x - gap * (total + 1)) / total)
		for i in total:
			var done := i < done_count
			var is_next := i == done_count
			var col := GREEN if done else (UiStyle.RED if is_locked else (UiStyle.AMBER if is_next else UiStyle.INK_DIM))
			var bx := inner.position.x + gap + i * (cell_w + gap)
			draw_rect(Rect2(bx, inner.position.y + 3.0, cell_w, inner.size.y - 6.0), col)

	func _draw_timing(rect: Rect2, inner: Rect2) -> void:
		draw_rect(inner, UiStyle.RED.darkened(0.35))
		var gx := inner.position.x + (0.5 - shop.green_half) * inner.size.x
		var gw := shop.green_half * 2.0 * inner.size.x
		draw_rect(Rect2(gx, inner.position.y, gw, inner.size.y), GREEN)
		var ax := inner.position.x + (0.5 - shop.gold_half) * inner.size.x
		var aw := maxf(shop.gold_half * 2.0 * inner.size.x, 4.0)
		draw_rect(Rect2(ax, inner.position.y, aw, inner.size.y), UiStyle.AMBER)
		var cx := inner.position.x + clampf(shop.cursor, 0.0, 1.0) * inner.size.x
		var needle_col := UiStyle.RED if shop.freeze_left > 0.0 else UiStyle.INK
		draw_rect(Rect2(roundf(cx) - 3.0, rect.position.y - 1.0, 6.0, rect.size.y + 2.0), UiStyle.BEZEL)
		draw_rect(Rect2(roundf(cx) - 2.0, rect.position.y, 4.0, rect.size.y), needle_col)

	func _draw_zone_fill(inner: Rect2, ratio: float, z0: float, z1: float, in_green: bool, is_danger: bool) -> void:
		draw_rect(Rect2(inner.position.x + z0 * inner.size.x, inner.position.y, (z1 - z0) * inner.size.x, inner.size.y), GREEN.darkened(0.45))
		draw_rect(Rect2(inner.position.x + z1 * inner.size.x, inner.position.y, (1.0 - z1) * inner.size.x, inner.size.y), UiStyle.RED.darkened(0.45))
		var fill_w := clampf(ratio, 0.0, 1.0) * inner.size.x
		var fill_col := UiStyle.RED if is_danger else (GREEN if in_green else UiStyle.AMBER)
		if fill_w > 1.0:
			draw_rect(Rect2(inner.position.x, inner.position.y + 3.0, fill_w, inner.size.y - 6.0), fill_col)
		draw_rect(Rect2(roundf(inner.position.x + z0 * inner.size.x) - 1.0, inner.position.y, 2.0, inner.size.y), UiStyle.INK)
		draw_rect(Rect2(roundf(inner.position.x + z1 * inner.size.x) - 1.0, inner.position.y, 2.0, inner.size.y), UiStyle.INK)

	func _draw_special(rect: Rect2, inner: Rect2) -> void:
		match shop.special_action:
			Vehicles.Action.TAP_LEFT, Vehicles.Action.TAP_MID:
				_draw_segments(inner, shop.special_done, shop.special_target, shop.lock_left > 0.0)
			Vehicles.Action.TIMING:
				_draw_timing(rect, inner)
			Vehicles.Action.ALTERNATE:
				# left indicator block, center progress cells, right indicator block
				var side_w := 26.0
				var left_col := UiStyle.AMBER if shop.special_expect == 0 else UiStyle.INK_DIM.darkened(0.4)
				var right_col := UiStyle.AMBER if shop.special_expect == 2 else UiStyle.INK_DIM.darkened(0.4)
				if shop.lock_left > 0.0:
					left_col = UiStyle.RED
					right_col = UiStyle.RED
				draw_rect(Rect2(inner.position.x + 2.0, inner.position.y + 2.0, side_w, inner.size.y - 4.0), left_col)
				draw_rect(Rect2(inner.end.x - side_w - 2.0, inner.position.y + 2.0, side_w, inner.size.y - 4.0), right_col)
				# bold directional chevrons inside the left/right blocks so players see L <-> R immediately
				var cy := inner.get_center().y
				var lx := inner.position.x + 2.0 + side_w * 0.5
				var rx := inner.end.x - 2.0 - side_w * 0.5
				draw_colored_polygon(PackedVector2Array([
					Vector2(lx - 5.0, cy), Vector2(lx + 4.0, cy - 5.0), Vector2(lx + 4.0, cy + 5.0),
				]), UiStyle.BEZEL if shop.special_expect == 0 else UiStyle.INK_DIM)
				draw_colored_polygon(PackedVector2Array([
					Vector2(rx + 5.0, cy), Vector2(rx - 4.0, cy - 5.0), Vector2(rx - 4.0, cy + 5.0),
				]), UiStyle.BEZEL if shop.special_expect == 2 else UiStyle.INK_DIM)
				var mid := Rect2(inner.position.x + side_w + 4.0, inner.position.y, inner.size.x - (side_w + 4.0) * 2.0, inner.size.y)
				_draw_segments(mid, shop.special_done, shop.special_target, shop.lock_left > 0.0)
			Vehicles.Action.HOLD_ZONE:
				var in_g := shop.special_fill >= shop.special_zone_min and shop.special_fill <= shop.special_zone_max + TireShop.HOLD_ZONE_TOL
				var danger := shop.overpressure_left > 0.0 or shop.special_fill > shop.special_zone_max
				_draw_zone_fill(inner, shop.special_fill, shop.special_zone_min, shop.special_zone_max, in_g, danger)
			Vehicles.Action.FILL:
				var fill_w := clampf(shop.special_fill, 0.0, 1.0) * inner.size.x
				var col := GREEN if shop.special_fill > 0.72 else UiStyle.AMBER
				if fill_w > 1.0:
					draw_rect(Rect2(inner.position.x, inner.position.y + 3.0, fill_w, inner.size.y - 6.0), col)
			Vehicles.Action.SIMON:
				# three alien signal lamps matching WRENCH (red) / PATCH (green) / PUMP (blue)
				var palette := [UiStyle.RED, GREEN, BLUE]
				var gap := 6.0
				var lamp_w := floorf((inner.size.x - gap * 4.0) / 3.0)
				for i in 3:
					var lx := inner.position.x + gap + i * (lamp_w + gap)
					var cell := Rect2(lx, inner.position.y + 2.0, lamp_w, inner.size.y - 4.0)
					var lit := shop.simon_show == i
					var base_col: Color = palette[i]
					draw_rect(cell, base_col.lightened(0.28) if lit else base_col.darkened(0.42 if shop.simon_demo_left <= 0.0 else 0.62))
					if lit or shop.simon_demo_left <= 0.0:
						var rim := UiStyle.INK if lit else base_col.lightened(0.15)
						draw_rect(Rect2(cell.position.x, cell.position.y, cell.size.x, 2.0), rim)
						draw_rect(Rect2(cell.position.x, cell.end.y - 2.0, cell.size.x, 2.0), rim)


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinPatch.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)
	_console.language_changed.connect(_sync_menu_hint)
	_sync_menu_hint()


func _process(delta: float) -> void:
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.street.place_name())
	_progress.set_ratio(float(_game.here) / TinPatch.VEHICLES_PER_PLACE)

	var shop := _game.shop
	_time += 0.0 if _game.paused else delta
	_stars.show_lit(shop.stars, shop.max_stars)
	if shop.streak != _last_streak:
		_last_streak = shop.streak
		set_label(_worth, "X%s" % String.num(shop.worth(), 1) if shop.streak > 1 else "")

	# floating patience bars above queued vehicles
	for i in TireShop.SLOTS:
		var bar := _patience_bars[i]
		var c := shop.customers[i]
		bar.visible = c != null
		if c == null:
			continue
		bar.set_ratio(c.patience)
		var urgent := c.patience < 0.30
		var blink := urgent and c.kind == Vehicles.Kind.ANGKOT and fmod(_time, 0.36) < 0.18
		bar.fill = UiStyle.INK if blink else (UiStyle.RED if urgent else (UiStyle.AMBER if c.patience < 0.60 else GREEN))
		var head := _camera.unproject_position(_game.vehicles.world_head(c))
		var bw := bar.size.x
		var px := roundf(clampf(head.x - bw * 0.5, 4.0, _overlay.size.x - bw - 4.0))
		var py := roundf(clampf(head.y - STRIP_HEIGHT - 10.0, 4.0, _overlay.size.y - 122.0))
		var next_pos := Vector2(px, py)
		if bar.position != next_pos:
			bar.position = next_pos

	var has_stage := shop.stage != TireShop.Stage.NONE and shop.active() != null
	_gauge.visible = has_stage
	_stage_label.visible = has_stage
	if has_stage:
		_gauge.queue_redraw()
		var vname: String = Vehicles.SPECS[shop.active().kind].name
		var stage_txt := ""
		match shop.stage:
			TireShop.Stage.BOLTS:
				stage_txt = "%s  1.BOLTS %d/%d" % [vname, shop.bolts_done, shop.bolts_total]
			TireShop.Stage.PATCH:
				stage_txt = "%s  2.PATCH" % vname
			TireShop.Stage.PUMP:
				stage_txt = "%s  3.PUMP %d PSI" % [vname, roundi(shop.psi)]
			TireShop.Stage.SPECIAL_1, TireShop.Stage.SPECIAL_2:
				var num := 1 if shop.stage == TireShop.Stage.SPECIAL_1 else 2
				stage_txt = "%s  %d/2 %s" % [vname, num, shop.special_label]
		set_label(_stage_label, stage_txt)

	var text := _game.advice()
	var show_hint := text != "" and _banner.modulate.a < 0.1
	_hint_box.visible = show_hint
	if show_hint:
		set_label(_hint, text)
		_apply_hint_tone(_game.advice_tone())
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0 and _banner.modulate.a < 0.1


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinPatch.State.PLAYING:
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

	for i in TireShop.SLOTS:
		var bar := MeterBar.new()
		bar.size = Vector2(48.0, 6.0)
		bar.custom_minimum_size = Vector2(48.0, 6.0)
		bar.visible = false
		_readings.add_child(bar)
		_patience_bars.append(bar)

	_gauge.shop = _game.shop
	_readings.add_child(_gauge)
	GameHud.pin(_gauge, Control.PRESET_CENTER_BOTTOM, 28)

	_stage_label = UiStyle.label("", 2, UiStyle.INK)
	_low(_stage_label, -68.0)
	_readings.add_child(_stage_label)

	_stars = PipRow.new(STAR, TireShop.MAX_STARS, {"#": UiStyle.AMBER}, {"#": Color("5a4a34")})
	_readings.add_child(_stars)
	GameHud.pin(_stars, Control.PRESET_BOTTOM_LEFT, 6)

	_worth = UiStyle.label("", 2, UiStyle.AMBER)
	_worth.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_low(_worth, -20.0)
	_worth.offset_right = -8.0
	_readings.add_child(_worth)

	_hint_box = PanelContainer.new()
	_hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_box.offset_left = 8.0
	_hint_box.offset_right = -8.0
	_hint_box.offset_top = -94.0
	_hint_box.offset_bottom = -70.0
	_hint_box.visible = false
	_readings.add_child(_hint_box)

	_hint = UiStyle.label("", 2, UiStyle.AMBER)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_box.add_child(_hint)

	_popup = UiStyle.label("", 2, UiStyle.AMBER)
	_low(_popup, -116.0)
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("PATCH", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	_menu_hint = UiStyle.label("", 2)
	menu.add_child(_menu_hint)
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


func _sync_menu_hint() -> void:
	if _menu_hint != null:
		_menu_hint.text = Loc.t(&"patch_menu_mobile" if OS.has_feature("mobile") else &"patch_menu_desktop")


func _apply_hint_tone(tone: StringName) -> void:
	if _hint_tone == tone:
		return
	_hint_tone = tone
	var border := UiStyle.AMBER
	var face := UiStyle.BEZEL
	var ink := UiStyle.AMBER
	match tone:
		&"green":
			border = GREEN
			face = GREEN.darkened(0.72)
			ink = Color("b8ffbe")
		&"red":
			border = UiStyle.RED
			face = UiStyle.RED.darkened(0.72)
			ink = UiStyle.INK
		&"cyan":
			border = BLUE
			face = BLUE.darkened(0.72)
			ink = Color("b4e4ff")
	_hint_box.add_theme_stylebox_override("panel", UiStyle.padded(UiStyle.block(face, border, 2, 1), 6, 3))
	_hint.add_theme_color_override("font_color", ink)


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinPatch.State) -> void:
	match state:
		TinPatch.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinPatch.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "SHOP CLOSED"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d FIXED\nBEST STREAK %d" % [
				_game.score(), _console.save.best_of(_game.id), _game.shop.fixed, _game.shop.best_streak]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinPatch.State.PLAYING
	_panels[&"menu"].visible = state == TinPatch.State.MENU
	_panels[&"over"].visible = state == TinPatch.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinPatch.State.MENU else 0.72)
