class_name PlatoonHud
extends GameHud

# swallows taps already in flight when the cards appear
const DRAFT_GUARD_MS := 300
const LOW_HP := 3

var _pips: HpPips
var _score: Label
var _wave: Label
var _distance: Label
var _led: ColorRect
var _menu_best: Label
var _over_title: Label
var _over_stats: Label
var _draft_title: Label
var _draft_streak: Label
var _cards: Array[TapButton] = []
var _wave_bar: MeterBar
var _boss_box: VBoxContainer
var _boss_bar: MeterBar
var _hurt := 0.0
var _draft_opened_at := 0
var _last_score := -1
var _last_wave := -1
var _last_dist := -1
var _last_hurt := -1.0

@onready var _game: TinPlatoon = owner


func _ready() -> void:
	_build_strip()
	_build_overlay()
	_game.state_changed.connect(_on_state_changed)
	_game.pause_changed.connect(func(_paused: bool) -> void: _refresh_panels())
	_game.wave_started.connect(_announce_wave)
	(%WorldScroller as WorldScroller).arrived.connect(func() -> void: _show_banner(_game.scroller.place_name()))
	_game.player_hurt.connect(func() -> void: _hurt = 1.0)


func _process(delta: float) -> void:
	_pips.set_hp(_game.player.hp, _game.player.max_hp)
	var sc := _game.score()
	if sc != _last_score:
		_last_score = sc
		_score.text = "%06d" % sc
	# shorter once the score needs the room
	if _game.wave != _last_wave:
		_last_wave = _game.wave
		_wave.text = ("WAVE %d" if _game.wave < 100 else "W%d") % _game.wave
	var dist := int(_game.distance)
	if dist != _last_dist:
		_last_dist = dist
		_distance.text = "%d M" % dist
	_wave_bar.set_ratio(_game.wave_progress())

	var boss := _game.commander
	var boss_visible := boss != null and boss.alive and boss.kind == MeshFactory.Kind.COMMANDER \
			and boss.position.z >= _game.view.position.y - 0.4 \
			and boss.position.z <= _game.view.end.y + 0.6
	_boss_box.visible = _banner.visible and boss_visible
	if _boss_box.visible:
		_boss_bar.set_ratio(float(boss.hp) / boss.max_hp)

	_hurt = maxf(_hurt - delta * 2.8, 0.0)
	var danger := 0.0
	if _game.is_simulating() and _game.player.hp <= LOW_HP:
		danger = 0.4 + 0.2 * sin(Time.get_ticks_msec() * 0.008)
	var hurt_now := maxf(_hurt, danger)
	if not is_equal_approx(hurt_now, _last_hurt):
		_last_hurt = hurt_now
		_console.set_hurt(hurt_now)
	var led_col := Color("3ddc6a")
	if danger > 0.0:
		led_col = Color("ff3b30") if danger > 0.4 else Color("6a1512")
	if _led.color != led_col:
		_led.color = led_col


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.physical_keycode
	match _game.state:
		TinPlatoon.State.MAIN_MENU, TinPlatoon.State.GAME_OVER:
			if key == KEY_ENTER or key == KEY_SPACE:
				_console.press_start()
		TinPlatoon.State.PLAYING:
			if key == KEY_ESCAPE or key == KEY_P:
				_console.press_start()
		TinPlatoon.State.UPGRADE_SELECT:
			if key >= KEY_1 and key <= KEY_3:
				_choose(key - KEY_1)


func _build_strip() -> void:
	var strip := _make_strip()
	_led = ColorRect.new()
	_led.custom_minimum_size = Vector2(4, 4)
	_led.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	strip.add_child(_led)
	_pips = HpPips.new()
	_pips.custom_minimum_size = Vector2(80, 14)
	_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	strip.add_child(_pips)

	var middle := _column(strip)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave = UiStyle.label("", 2, UiStyle.INK_DIM)
	middle.add_child(_wave)
	_wave_bar = MeterBar.new()
	_wave_bar.custom_minimum_size = Vector2(0, 3)
	middle.add_child(_wave_bar)

	var right := _column(strip)
	_score = UiStyle.label("", 2)
	right.add_child(_score)
	_distance = UiStyle.label("", 1, UiStyle.INK_DIM)
	_distance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(_distance)


func _build_overlay() -> void:
	_make_overlay()
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_boss_box.offset_left = 50.0
	_boss_box.offset_right = -50.0
	_boss_box.offset_top = 5.0
	_boss_box.add_theme_constant_override("separation", 1)
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_child(UiStyle.label("COMMANDER", 2))
	_boss_bar = MeterBar.new()
	_boss_bar.fill = UiStyle.RED
	_boss_bar.custom_minimum_size = Vector2(0, 6)
	_boss_box.add_child(_boss_bar)
	_boss_box.visible = false
	_overlay.add_child(_boss_box)

	_make_dim()
	var menu := _add_panel(&"menu")
	menu.alignment = BoxContainer.ALIGNMENT_BEGIN
	menu.offset_top = 14.0
	menu.offset_bottom = -8.0
	menu.add_theme_constant_override("separation", 7)
	menu.add_child(UiStyle.label("PLATOON", 6, UiStyle.AMBER))
	menu.add_child(UiStyle.label("BOXX", 4))
	_menu_best = UiStyle.label("", 2, UiStyle.INK_DIM)
	menu.add_child(_menu_best)
	_add_action(menu, "START", _game.start_run)
	_add_guide_button(menu)
	var hint := "LEFT THUMB: MOVE\nRIGHT THUMB: AIM + FIRE"
	if not OS.has_feature("mobile"):
		hint = "WASD: MOVE\nMOUSE: AIM + FIRE"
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

	var draft := _add_panel(&"draft")
	_draft_title = UiStyle.label("", 3)
	draft.add_child(_draft_title)
	_draft_streak = UiStyle.label("", 2, UiStyle.AMBER)
	draft.add_child(_draft_streak)
	draft.add_child(UiStyle.label("PICK ONE UPGRADE", 2, UiStyle.INK_DIM))
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 5)
	draft.add_child(cards)
	for i in 3:
		var card := _make_card()
		card.tapped.connect(_choose.bind(i))
		cards.add_child(card)
		_cards.append(card)

	_make_banner()


func _make_card() -> TapButton:
	var card := UiStyle.button("", 2)
	card.custom_minimum_size = Vector2(84, 132)
	card.add_theme_stylebox_override("normal", UiStyle.block(UiStyle.BODY, UiStyle.AMBER, 2, 2))
	card.add_theme_stylebox_override("hover", UiStyle.block(UiStyle.EDGE, UiStyle.AMBER, 2, 2))
	card.add_theme_stylebox_override("pressed", UiStyle.block(UiStyle.RECESS, UiStyle.AMBER, 2))
	var rows := _column(card)
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rows.add_theme_constant_override("separation", 6)
	var icon := UpgradeIcon.new()
	icon.custom_minimum_size = Vector2(32, 34)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(icon)
	var title := UiStyle.label("", 2)
	title.custom_minimum_size.y = 36.0
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rows.add_child(title)
	rows.add_child(UiStyle.label("", 2, UiStyle.INK_DIM))
	rows.add_child(UiStyle.label("", 2, UiStyle.AMBER))
	return card


func _on_state_changed(state: TinPlatoon.State) -> void:
	match state:
		TinPlatoon.State.MAIN_MENU:
			_menu_best.text = "BEST %06d" % _console.save.best_of(_game.id)
		TinPlatoon.State.UPGRADE_SELECT:
			_fill_draft()
		TinPlatoon.State.GAME_OVER:
			_over_title.text = "NEW BEST" if _game.is_new_best else "GAME OVER"
			_over_stats.text = "SCORE %06d\nBEST %06d\n\nWAVE %d\n%d KILLS\n%d M" % [
				_game.score(), _console.save.best_of(_game.id), _game.wave, _game.kills, int(_game.distance)]
	_refresh_panels()


func _refresh_panels() -> void:
	var state := _game.state
	_panels[&"menu"].visible = state == TinPlatoon.State.MAIN_MENU
	_panels[&"draft"].visible = state == TinPlatoon.State.UPGRADE_SELECT
	_panels[&"over"].visible = state == TinPlatoon.State.GAME_OVER
	_panels[&"pause"].visible = _game.paused
	_banner.visible = state == TinPlatoon.State.PLAYING and not _game.paused
	_dim.visible = state != TinPlatoon.State.PLAYING or _game.paused
	_dim.color = Color(0.06, 0.07, 0.05, 0.35 if state == TinPlatoon.State.MAIN_MENU else 0.72)


func _fill_draft() -> void:
	_draft_opened_at = Time.get_ticks_msec()
	_draft_title.text = "WAVE %d CLEAR" % _game.wave
	_draft_streak.visible = _game.streak_bonus > 0
	_draft_streak.text = "NO HITS! +%d" % _game.streak_bonus
	for i in _cards.size():
		_cards[i].visible = i < _game.upgrade_options.size()
		if not _cards[i].visible:
			continue
		var id := _game.upgrade_options[i]
		var rows := _cards[i].get_child(0)
		rows.get_child(0).id = id
		rows.get_child(1).text = UpgradeSystem.TITLES[id]
		var change := UpgradeSystem.describe(id, _game.player).split(" > ")
		rows.get_child(2).text = change[0] + " >"
		rows.get_child(3).text = change[1]


func _choose(index: int) -> void:
	if Time.get_ticks_msec() - _draft_opened_at >= DRAFT_GUARD_MS:
		_game.choose_upgrade(index)


func _announce_wave(wave: int) -> void:
	var text := "WAVE %d" % wave
	if wave % EnemySpawner.COMMANDER_EVERY == 0:
		text += "\nCOMMANDER"
	elif wave == 1:
		text += "\n" + _game.scroller.place_name()
	_show_banner(text)
