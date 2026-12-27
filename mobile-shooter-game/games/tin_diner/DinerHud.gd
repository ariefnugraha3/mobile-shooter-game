class_name DinerHud
extends GameHud

const POPUP_TIME := 1.1
const STAR := ["....#....", "....#....", "...###...", "#########", ".#######.", "..#####..", ".###.###.", ".#.....#."]

var _score: Label
var _place: Label
var _progress: MeterBar
var _readings: Control
var _hook := Control.new()
var _awning := Awning.new()
var _tickets: Array[Ticket] = []
var _stars: PipRow
var _worth: Label
var _hint: Label
var _popup: Label
var _popup_left := 0.0
var _best: Label
var _over_title: Label
var _over_stats: Label

@onready var _game: TinDiner = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.announced.connect(func(text: String) -> void: if _game.state == TinDiner.State.PLAYING: _show_banner(text))
	_game.noted.connect(_pop)


func _process(delta: float) -> void:
	_score.text = "%06d" % _game.score()
	_place.text = _game.street.place_name()
	_progress.set_ratio(float(_game.here) / TinDiner.GUESTS_PER_PLACE)
	_stars.show_lit(_game.stars, _game.max_stars())
	_worth.text = "X%s" % String.num(_game.worth(), 1) if _game.streak > 0 else ""
	# the tickets hang as low as the guests allow, the awning fills what is left above
	var tall := maxf(_game.heads_at() - GameHud.STRIP_HEIGHT - Ticket.LONGEST, 0.0)
	_awning.size.y = floorf(minf(tall, _overlay.size.y * 0.2)) + Awning.RAIL
	_hook.position.y = _awning.size.y + 2.0
	for i in _tickets.size():
		var guest := _game.kitchen.guests[i]
		_tickets[i].rest_at(roundf(_overlay.size.x * (i + 0.5) / _tickets.size() - Ticket.WIDE * 0.5))
		_tickets[i].show_order(guest, _game.kitchen.matched(guest) if guest else 0, delta if not _game.paused else 0.0)
	_show_hint()
	_popup_left -= delta
	_popup.visible = _popup_left > 0.0


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	if _game.state == TinDiner.State.PLAYING:
		if key == KEY_ESCAPE or key == KEY_P:
			_console.press_start()
	elif key == KEY_ENTER or key == KEY_SPACE:
		_console.press_start()


# what to press next, until it should be known. later only that a pile is ready
func _show_hint() -> void:
	var text := ""
	if _game.phase == TinDiner.Phase.SERVING or _game.phase == TinDiner.Phase.PACKING:
		var guest := _game.kitchen.taker()
		if guest:
			text = "RING!"
		elif _game.is_teaching() and not _game.kitchen.waiting().is_empty():
			guest = _game.kitchen.waiting()[0]
			var done := _game.kitchen.matched(guest)
			text = "BIN IT" if done < 0 else Parts.NAMES[guest.order[done]]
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

	_hook.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_readings.add_child(_hook)
	_awning.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_overlay.add_child(_awning)
	for i in Kitchen.SLOTS:
		var ticket := Ticket.new()
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hook.add_child(holder)
		holder.add_child(ticket)
		_tickets.append(ticket)

	_stars = PipRow.new(STAR, TinDiner.STARS, {"#": UiStyle.AMBER}, {"#": Color("5a4a34")})
	_readings.add_child(_stars)
	_stars.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 6)
	_worth = UiStyle.label("", 2, UiStyle.AMBER)
	_worth.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_readings.add_child(_worth)
	_front(_worth, -20.0)
	_worth.offset_right = -8.0

	_hint = UiStyle.label("", 2, UiStyle.INK)
	_front(_hint, -20.0)
	_readings.add_child(_hint)
	_popup = UiStyle.label("", 2, UiStyle.AMBER)
	_front(_popup, -40.0)
	_overlay.add_child(_popup)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("DINER", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "BUILD IT BOTTOM UP\nTHEN RING THE BELL"
	if not OS.has_feature("mobile"):
		hint = "KEYS QWE ASD\nSPACE RINGS THE BELL"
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
	_front(_banner, -112.0)


# on the front of the counter or on top of it, further up it would hide the guests
func _front(label: Label, up: float) -> void:
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = up


func _pop(text: String) -> void:
	_popup.text = text
	_popup_left = POPUP_TIME


func _on_state_changed(state: TinDiner.State) -> void:
	match state:
		TinDiner.State.MENU:
			_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinDiner.State.OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "CLOSED"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\n%d GUESTS FED\n%d PLATES WASTED\n%d PLACES" % [
				_game.score(), _console.save.best_of(_game.id), _game.served, _game.binned, _game.places]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	var is_playing := state == TinDiner.State.PLAYING
	_panels[&"menu"].visible = state == TinDiner.State.MENU
	_panels[&"over"].visible = state == TinDiner.State.OVER
	_panels[&"pause"].visible = _game.paused
	_readings.visible = is_playing
	_banner.visible = is_playing and not _game.paused
	_popup.modulate.a = float(is_playing and not _game.paused)
	_dim.visible = not is_playing or _game.paused
	_dim.color = Color(0.06, 0.07, 0.09, 0.4 if state == TinDiner.State.MENU else 0.72)
