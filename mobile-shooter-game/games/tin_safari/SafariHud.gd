class_name SafariHud
extends GameHud

const POPUP_TIME := 1.0
const PHOTO_TIME := 1.7
const ACTS := {
	Safari.Act.ANY: "ANY POSE", Safari.Act.HOP: "HOPPING", Safari.Act.SPIN: "SPINNING", Safari.Act.SING: "SINGING", Safari.Act.NAP: "ASLEEP",
}

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _card: Control
var _card_view := CardView.new()
var _wish: Label
var _wish_act: Label
var _time: MeterBar
var _film: Label
var _streak: Label
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _marks: Marks
var _flash: ColorRect
var _print: Print
var _print_left := 0.0
var _warm := 4
var _best: Label
var _over_title: Label
var _over_stats: Label
var _over_print: Print
var _last_score := -1
var _last_film := -1
var _last_streak := -1
var _last_times := -1
var _last_wish := -1
var _last_wish_act := -1
var _card_tick := 0

@onready var _game: TinSafari = owner


# corners of the photo, green once the animal would look good in it
class Marks extends Control:
	const INKS := [Color("efe6ce"), Color("efb53a"), Color("7be36a"), Color("d4ffb0")]
	var side := 100.0
	var level := 0

	func show_at(new_side: float, new_level: int) -> void:
		if new_side != side or new_level != level:
			side = new_side
			level = new_level
			queue_redraw()

	func _draw() -> void:
		var middle := size * 0.5
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var at := (middle + corner * side * 0.5).round()
			var long := 22.0
			for piece: Vector2 in [Vector2(long, 3), Vector2(3, long)]:
				var area := Rect2(at, Vector2(-corner.x * piece.x, -corner.y * piece.y)).abs()
				draw_rect(area.grow(1.0), UiStyle.BEZEL)
			for piece: Vector2 in [Vector2(long, 3), Vector2(3, long)]:
				draw_rect(Rect2(at, Vector2(-corner.x * piece.x, -corner.y * piece.y)).abs(), INKS[level])


# a photo in its white frame
class Print extends Control:
	const STAR := ["..#..", ".###.", "#####", ".###.", ".#.#."]
	var photo: Texture2D
	var stars := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(PhotoLab.SIZE + 10, PhotoLab.SIZE + 24)
		size = custom_minimum_size

	func show_photo(what: Texture2D, how_good: int) -> void:
		photo = what
		stars = how_good
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2(3, 3), size), Color(UiStyle.BEZEL, 0.6))
		draw_rect(Rect2(Vector2.ZERO, size), Color("e6dfcb"))
		if photo != null:
			draw_texture_rect(photo, Rect2(5, 5, PhotoLab.SIZE, PhotoLab.SIZE), false)
		for i in 3:
			PipRow.stamp(self, STAR, Vector2(size.x * 0.5 + (i - 1) * 16.0 - 5.0, PhotoLab.SIZE + 9.0), 2.0, {"#": Color("d98a1f") if i < stars else Color("bdb5a0")})


func _ready() -> void:
	add_child(_card_view)
	_card_view.show_wish(Safari.Kind.LION, Safari.Act.SING, 0.0)
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinSafari.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)
	_game.printed.connect(_on_printed)


func _process(delta: float) -> void:
	var safari := _game.safari
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	set_label(_place, _game.land.place_name())
	_progress.set_ratio(minf(float(safari.here) / TinSafari.CARDS_PER_PLACE, 1.0))
	if safari.film != _last_film:
		_last_film = safari.film
		_film.text = "FILM %d" % safari.film
		set_label_color(_film, UiStyle.RED if safari.film <= 3 else UiStyle.INK)
	_streak.visible = safari.streak > 0
	var times := safari.times()
	if safari.streak != _last_streak or times != _last_times:
		_last_streak = safari.streak
		_last_times = times
		_streak.text = "%d  X%d" % [safari.streak, times]
	_card.visible = safari.has_card()
	# nothing is drawn for a card nobody sees, except at first: its light needs shaders of its own
	if _warm > 0:
		_warm -= 1
	var card_shown := _card.is_visible_in_tree()
	if _warm > 0:
		_card_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	elif not card_shown:
		if _card_view.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			_card_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _card.visible:
		var wish_changed := _last_wish != safari.wish or _last_wish_act != safari.wish_act
		_last_wish = safari.wish
		_last_wish_act = safari.wish_act
		if not _game.paused:
			_card_view.show_wish(safari.wish, safari.wish_act, delta)
		# throttle secondary 3D preview SubViewport to ~20 Hz on mobile/low-end (still instant on new card)
		_card_tick += 1
		var stride := 3 if GraphicsQuality.is_mobile_platform() or GraphicsQuality.current == GraphicsQuality.Preset.LOW else 2
		if card_shown and (wish_changed or _card_tick % stride == 0):
			_card_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		set_label(_wish, Safari.Kind.keys()[safari.wish])
		set_label(_wish_act, ACTS[safari.wish_act])
		_time.set_ratio(safari.time_left)
		var next_mod := Color.WHITE if safari.time_left > 0.3 else Color(1.0, 0.5, 0.4)
		if _time.modulate != next_mod:
			_time.modulate = next_mod
	_marks.show_at(_game.frame_side(), _game.framing())
	_flash.color.a = move_toward(_flash.color.a, 0.0, delta * 5.0)
	var text := _game.advice()
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0
	_hint.visible = text != "" and not _popup.visible
	set_label(_hint, text)
	_print_left -= delta
	_print.visible = _print_left > 0.0
	if _print.visible:
		var view := _overlay.size
		var t := 1.0 - _print_left / PHOTO_TIME
		var up := smoothstep(0.0, 0.18, t) - smoothstep(0.84, 1.0, t)
		var next_pos := Vector2(view.x - _print.size.x - 8.0, lerpf(view.y + 6.0, view.y - _print.size.y - 8.0, up)).round()
		if _print.position != next_pos:
			_print.position = next_pos


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinSafari.State.PLAYING:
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
	_marks = Marks.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# the photo is in the middle of the picture, the strip included
	_marks.offset_top = -STRIP_HEIGHT
	_readings.add_child(_marks)
	_build_card()
	_film = UiStyle.label("", 2, UiStyle.INK)
	_streak = UiStyle.label("", 2, UiStyle.AMBER)
	for i in 2:
		var label: Label = [_film, _streak][i]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		label.offset_right = -7.0
		label.offset_top = 5.0 + i * 20.0
		_readings.add_child(label)
	_hint = UiStyle.label("", 2, UiStyle.INK)
	_low(_hint)
	_readings.add_child(_hint)
	_popup = UiStyle.label("", 2, UiStyle.AMBER)
	_low(_popup)
	_overlay.add_child(_popup)
	_print = Print.new()
	_print.visible = false
	_overlay.add_child(_print)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 0.94, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(_flash)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("SAFARI", 4, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "PHOTOGRAPH THE ANIMAL\nON THE CARD"
	if not OS.has_feature("mobile"):
		hint = "WASD POINT, Q E ZOOM\nSPACE SHUTTER"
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
	over.add_theme_constant_override("separation", 7)
	_over_title = UiStyle.label("", 3, UiStyle.RED)
	over.add_child(_over_title)
	_over_print = Print.new()
	_over_print.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	over.add_child(_over_print)
	_over_stats = UiStyle.label("", 2)
	over.add_child(_over_stats)
	_add_action(over, "RESTART", _game.start_run)
	_add_eject_button(over)
	_make_banner()
	_banner.offset_top = 84.0


func _build_card() -> void:
	_card = Control.new()
	_card.position = Vector2(6, 5)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_readings.add_child(_card)
	var frame := ColorRect.new()
	frame.color = UiStyle.INK
	frame.size = Vector2.ONE * (CardView.SIZE + 4)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(frame)
	var picture := TextureRect.new()
	picture.texture = _card_view.get_texture()
	picture.position = Vector2(2, 2)
	picture.size = Vector2.ONE * CardView.SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(picture)
	var words := _column(_card)
	words.position = Vector2(CardView.SIZE + 11, 1)
	words.add_theme_constant_override("separation", 3)
	_wish = UiStyle.label("", 2, UiStyle.INK)
	_wish_act = UiStyle.label("", 2, UiStyle.AMBER)
	for label: Label in [_wish, _wish_act]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(label)
	_time = MeterBar.new()
	_time.custom_minimum_size = Vector2(92, 5)
	words.add_child(_time)


func _low(label: Label) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -26.0
	label.offset_bottom = -8.0


func _pop(text: String, is_good: bool) -> void:
	_popup.text = text
	_popup.add_theme_color_override("font_color", UiStyle.AMBER if is_good else UiStyle.INK)
	_popup_left = POPUP_TIME


func _on_printed(photo: Texture2D, stars: int) -> void:
	if _game.state != TinSafari.State.PLAYING:
		return
	_flash.color.a = 0.85
	_print.show_photo(photo, stars)
	_print_left = PHOTO_TIME


func _on_state_changed(state: TinSafari.State) -> void:
	match state:
		TinSafari.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinSafari.State.PLAYING:
			_print_left = 0.0
		TinSafari.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "OUT OF FILM"
			_over_stats.text = "SCORE %06d\nBEST %06d\n%d PHOTOS PRINTED" % [
				_game.score(), _console.save.best_of(_game.id), _game.safari.printed]
			_over_print.visible = _game.lab.best_photo() != null
			_over_print.show_photo(_game.lab.best_photo(), 3)
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinSafari.State.PLAYING
	_panels[&"menu"].visible = state == TinSafari.State.MENU
	_panels[&"over"].visible = state == TinSafari.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_print.modulate.a = _popup.modulate.a
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinSafari.State.MENU else 0.72)
