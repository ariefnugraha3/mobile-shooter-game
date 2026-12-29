class_name Console
extends Node

# the handheld itself. owns the screen, the sound and the save, and runs one
# cartridge at a time. the shelf where games are picked is a cartridge too

signal pad_changed
signal menu_pad_changed(active: bool)
signal cartridge_changed(id: StringName)
signal language_changed
signal quality_changed(preset: GraphicsQuality.Preset)
signal sound_changed

const FADE_TIME := 0.20
# explicit CanvasLayer ordering inside picture: Cartridge/Splash (0) < Modals (20) < Confirm (25)
const MODAL_LAYER := 20
const CONFIRM_LAYER := 25

var save: SaveData
var cartridge: Cartridge
var pad: ControlPad
var menu_pad: MenuPad
var is_swapping := false
var shop := Shop.new()
var breaks := AdBreaks.new()
var reminder := ReminderScheduler.new()
var bgm := ConsoleBgm.new()

var _modal_layer: CanvasLayer
var _confirm_layer: CanvasLayer
var _offer: Offer
var _guide: GameGuide
var _picker: DifficultyPicker
var _settings: ConsoleSettings
var _exit_dialog: ExitDialog
var _pending_start: Callable
var _game_bay: Control
var _menu_bay: Control
var _active_hud: GameHud
var _menu_pad_active := false
var _menu_pad_visual := false
var _menu_sync_queued := false
var _bay_tween: Tween
var _bay_part_tweens: Array[Tween] = []
var _last_hurt := -1.0
var _shaders_warmed := false
# reference-counted hold reasons so overlapping modals/ads never release hold prematurely
var _hold_reasons: Dictionary = {}
var _is_held: bool:
	get:
		return not _hold_reasons.is_empty()

@onready var audio: AudioSynth = %AudioSynth
@onready var screen: PsxScreen = %SubViewportContainer
@onready var picture: SubViewport = %SubViewport
@onready var _deck: Control = %ControlDeck
@onready var _shutter: DeckShutter = %DeckShutter


func _ready() -> void:
	ProjectSettings.set_setting("application/config/quit_on_go_back", false)
	get_tree().set_quit_on_go_back(false)
	if save == null:
		save = SaveData.new()
	Loc.set_language(save.language)
	reminder.enabled = save.notifications_enabled
	reminder.permission_asked = save.notification_prompted
	reminder.on_app_active()
	Engine.physics_ticks_per_second = tick_rate(DisplayServer.screen_get_refresh_rate())
	audio.build()
	audio.set_muted(save.muted)
	audio.set_music_muted(save.music_muted)
	add_child(bgm)
	add_child(shop)
	shop.open(save, picture)
	save.recorded.connect(_on_game_over_recorded)

	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = MODAL_LAYER
	picture.add_child(_modal_layer)

	_confirm_layer = CanvasLayer.new()
	_confirm_layer.layer = CONFIRM_LAYER
	picture.add_child(_confirm_layer)

	_offer = Offer.new(shop)
	_offer.closed.connect(_pop_hold.bind(&"offer"))
	_guide = GameGuide.new(self)
	_guide.closed.connect(_pop_hold.bind(&"guide"))
	_picker = DifficultyPicker.new(self)
	_picker.picked.connect(_on_difficulty_picked)
	_picker.cancelled.connect(_on_difficulty_cancelled)
	_settings = ConsoleSettings.new(self)
	_settings.closed.connect(_pop_hold.bind(&"settings"))
	_exit_dialog = ExitDialog.new(self)
	_exit_dialog.confirmed.connect(_on_exit_confirmed)
	_exit_dialog.cancelled.connect(_pop_hold.bind(&"exit"))

	_modal_layer.add_child(_guide)
	_modal_layer.add_child(_picker)
	_modal_layer.add_child(_offer)
	_modal_layer.add_child(_settings)
	_confirm_layer.add_child(_exit_dialog)

	_game_bay = Control.new()
	_game_bay.name = &"GameBay"
	_game_bay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_bay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_deck.add_child(_game_bay)
	_deck.move_child(_game_bay, 0)

	_menu_bay = Control.new()
	_menu_bay.name = &"MenuBay"
	_menu_bay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_bay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_bay.visible = false
	_deck.add_child(_menu_bay)
	_deck.move_child(_menu_bay, 1)

	menu_pad = MenuPad.new()
	menu_pad.pills.assign([%StartPill])
	menu_pad.set_process_input(false)
	menu_pad.moved.connect(_on_menu_move)
	menu_pad.ok.tapped.connect(_on_menu_ok)
	menu_pad.cancel.tapped.connect(_on_menu_cancel)
	_menu_bay.add_child(menu_pad)

	apply_quality(save.quality, false)
	_plug_in(Cartridges.HOME)
	_apply_menu_pad_immediate(false)


func _process(delta: float) -> void:
	if is_swapping or _is_held or cartridge == null or cartridge.id == Cartridges.HOME:
		return
	if cartridge.has_method(&"is_simulating") and bool(cartridge.call(&"is_simulating")):
		breaks.add_play_time(delta)


func _exit_tree() -> void:
	PixelFont.clear()
	MeshFactory.clear()
	MaterialFactory.clear()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_suspend()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if GraphicsQuality.is_mobile_platform():
				_suspend()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			_shaders_warmed = false
			audio.set_suspended(false)
			bgm.set_paused(false)
			reminder.on_app_active()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save_before_exit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()


func is_held() -> bool:
	return _is_held


func is_menu_pad_active() -> bool:
	return _menu_pad_active


func register_hud(hud: GameHud) -> void:
	_active_hud = hud


func sync_menu_pad() -> void:
	if is_swapping or menu_pad == null:
		return
	var want := _wants_menu_pad()
	var was_active := _menu_pad_active
	_menu_pad_active = want
	var bay_animating := _bay_tween != null and _bay_tween.is_running()
	# disable outgoing pad immediately; newly entered MenuPad waits until its rise animation seats
	menu_pad.set_process_input(want and was_active and _menu_pad_visual and not bay_animating)
	if pad != null:
		pad.set_process_input(not want and not _is_held)
	_sync_speakers_for(want)
	if not _menu_sync_queued:
		_menu_sync_queued = true
		call_deferred(&"_flush_menu_pad")


func _input(event: InputEvent) -> void:
	if is_swapping or _hold_reasons.has(&"ad") or not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	# ExitDialog, ConsoleSettings, GameGuide and DifficultyPicker handle their own keys on SubViewport first
	if _exit_dialog.visible or _settings.visible or _guide.visible or _picker.visible:
		return
	if not _offer.visible and (cartridge == null or cartridge.id == Cartridges.HOME
			or _active_hud == null or not is_instance_valid(_active_hud) or not _active_hud.has_active_menu()):
		return
	match key_event.physical_keycode:
		KEY_UP, KEY_W:
			_on_menu_move(Vector2i.UP)
			get_viewport().set_input_as_handled()
		KEY_DOWN, KEY_S:
			_on_menu_move(Vector2i.DOWN)
			get_viewport().set_input_as_handled()
		KEY_LEFT, KEY_A:
			_on_menu_move(Vector2i.LEFT)
			get_viewport().set_input_as_handled()
		KEY_RIGHT, KEY_D:
			_on_menu_move(Vector2i.RIGHT)
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_SPACE:
			_on_menu_ok()
			get_viewport().set_input_as_handled()
		KEY_ESCAPE, KEY_BACKSPACE:
			_on_menu_cancel()
			get_viewport().set_input_as_handled()


# top shell pill ALWAYS opens/closes global ConsoleSettings (or skips Home boot splash)
func press_settings() -> void:
	if is_swapping or _exit_dialog.visible or _hold_reasons.has(&"ad"):
		return
	if _settings.visible:
		_settings.close()
		return
	if cartridge != null and cartridge.id == Cartridges.HOME:
		var home := cartridge as Home
		if home != null and home.is_booting:
			home._finish_boot()
			return
		if home != null and home.is_launching():
			return
	open_settings()


func open_settings() -> void:
	if is_swapping or _exit_dialog.visible or _hold_reasons.has(&"ad") or _settings.visible:
		return
	var in_game := cartridge != null and cartridge.id != Cartridges.HOME
	if in_game:
		audio.stop_loops()
	_push_hold(&"settings")
	_settings.open(in_game)
	sync_menu_pad()


func close_settings() -> void:
	if _settings != null and _settings.visible:
		_settings.close()


func eject_from_settings() -> void:
	if _offer.visible:
		_offer.close()
	if _guide.visible:
		_guide.close()
	if _picker.visible:
		_picker.close()
	if _settings.visible:
		_settings.close()
	eject()


func press_start() -> void:
	if _exit_dialog.visible or _settings.visible:
		return
	if _guide.visible:
		_guide.close()
		return
	if _picker.visible:
		_picker.confirm()
		return
	if not is_swapping and not _is_held:
		if cartridge.id != Cartridges.HOME and cartridge.is_on_menu():
			begin_with_difficulty(cartridge.press_start)
		else:
			begin(cartridge.press_start)


# every start and restart comes through here (all minigames are free to play)
func begin(action: Callable) -> void:
	if is_swapping or _is_held:
		return
	action.call()


# opens the Easy / Medium / Hard selector before starting a cartridge run
func begin_with_difficulty(action: Callable) -> void:
	if is_swapping or _is_held:
		return
	audio.play(&"move")
	_pending_start = action
	_push_hold(&"picker")
	_picker.open(cartridge.id, save.difficulty_of(cartridge.id))
	sync_menu_pad()


func may_play(_id: StringName) -> bool:
	return true


func show_offer() -> void:
	if not is_swapping and not _is_held and not shop.is_owned:
		_push_hold(&"offer")
		_offer.open()
		sync_menu_pad()


func show_guide(game_id := cartridge.id) -> void:
	if not is_swapping and not _is_held and GameGuides.has(game_id):
		audio.play(&"move")
		_push_hold(&"guide")
		_guide.open(game_id)
		sync_menu_pad()


func confirm_exit() -> void:
	if is_swapping or _exit_dialog.visible:
		return
	audio.play(&"move")
	_push_hold(&"exit")
	_exit_dialog.open(Loc.current)
	sync_menu_pad()


# one step back: ignore during swap -> close topmost modal -> cartridge back -> exit confirm / eject
func go_back() -> void:
	if is_swapping:
		return
	if _exit_dialog.visible:
		_exit_dialog.close()
		return
	if _settings.visible:
		_settings.back()
		return
	if _offer.visible:
		_offer.close()
		return
	if _guide.visible:
		_guide.close()
		return
	if _picker.visible:
		_picker.close()
		return
	if _is_held:
		return
	if cartridge.go_back():
		return
	if cartridge.id == Cartridges.HOME:
		var home := cartridge as Home
		if home != null and home.is_launching():
			return
		if OS.has_feature("web"):
			if home != null and not home.is_booting and not home.is_settings_open:
				home.open_settings()
			return
		confirm_exit()
	else:
		eject()


func eject() -> void:
	insert(Cartridges.HOME)


func insert(id: StringName) -> void:
	if is_swapping or _is_held:
		return
	is_swapping = true
	if id != Cartridges.HOME:
		save.last_played = id
		save.write()
	audio.stop_loops()
	bgm.stop_theme(false)
	var leaving_game := cartridge != null and cartridge.id != Cartridges.HOME and id == Cartridges.HOME
	if leaving_game:
		await _take_eject_break()
	audio.play(&"insert")
	cartridge.process_mode = Node.PROCESS_MODE_DISABLED
	_kill_bay_tweens()
	_deck.clip_contents = true
	var leaving_pad: ControlPad = menu_pad if _menu_pad_active else pad
	leaving_pad.leave()
	_fade(0.0, 1.0)
	await _shutter.close(audio)
	_shutter.shift(audio)
	_plug_in(id)
	var show_menu := _wants_menu_pad()
	_apply_menu_pad_immediate(show_menu)
	var entering_pad: ControlPad = menu_pad if show_menu else pad
	entering_pad.prepare_enter()
	await _warm_up()
	await get_tree().create_timer(0.05).timeout
	_fade(1.0, 0.0)
	_shutter.open(audio)
	await get_tree().create_timer(0.03).timeout
	await entering_pad.enter()
	if _shutter.visible:
		await _shutter.opened
	audio.play(&"latch", 0.96)
	_deck.clip_contents = false
	is_swapping = false
	sync_menu_pad()


func toggle_mute() -> void:
	save.muted = not save.muted
	save.write()
	audio.set_muted(save.muted)
	sound_changed.emit()


func toggle_music() -> void:
	save.music_muted = not save.music_muted
	save.write()
	audio.set_music_muted(save.music_muted)


func toggle_notifications() -> void:
	save.notifications_enabled = not save.notifications_enabled
	reminder.set_enabled(save.notifications_enabled)
	save.notification_prompted = reminder.permission_asked
	save.write()


func set_language(code: StringName) -> void:
	Loc.set_language(code)
	if save.language == Loc.current:
		return
	save.language = Loc.current
	save.write()
	if pad != null:
		pad.relabel()
	if menu_pad != null:
		menu_pad.relabel()
	language_changed.emit()


func next_language() -> void:
	set_language(Loc.next_language())


func set_quality(preset: GraphicsQuality.Preset) -> void:
	apply_quality(preset, true)


func next_quality() -> void:
	set_quality(GraphicsQuality.next_preset(save.quality))


func apply_quality(preset: GraphicsQuality.Preset, persist := true) -> void:
	var clean := GraphicsQuality.clamp_preset(int(preset))
	GraphicsQuality.current = clean
	if save != null and (save.quality != clean or persist):
		save.quality = clean
		if persist:
			save.write()
	if picture != null:
		# MSAA 3D is permanently locked off on mobile to prevent the GLES3 FBO memory leak
		picture.msaa_3d = GraphicsQuality.effective_msaa_3d(0)
		picture.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		picture.scaling_3d_scale = GraphicsQuality.effective_resolution_scale(clean)
	Engine.max_physics_steps_per_frame = GraphicsQuality.max_physics_steps(clean)
	quality_changed.emit(clean)


# red frame around the playfield
func set_hurt(amount: float) -> void:
	if amount == _last_hurt:
		return
	_last_hurt = amount
	(screen.material as ShaderMaterial).set_shader_parameter(&"hurt", amount)


# an even multiple of the display rate avoids judder on 90 and 144 Hz screens
static func tick_rate(refresh_rate: float) -> int:
	if refresh_rate < 50.0:
		return 60
	while refresh_rate > 100.0:
		refresh_rate *= 0.5
	return roundi(refresh_rate)


func _plug_in(id: StringName) -> void:
	_active_hud = null
	for old: Node in [cartridge, pad]:
		if old != null:
			old.get_parent().remove_child(old)
			old.queue_free()
	MeshFactory.trim_for_cartridge()
	breaks.reset_play_time()
	set_hurt(0.0)
	var info := Cartridges.find(id)
	pad = info.pad.new()
	pad.pills.assign([%StartPill])
	_game_bay.add_child(pad)
	pad.corners_changed.connect(_sync_speakers)
	_sync_speakers()
	pad_changed.emit()
	cartridge = (load(info.scene) as PackedScene).instantiate()
	cartridge.console = self
	cartridge.id = id
	cartridge.difficulty = save.difficulty_of(id)
	if id == Cartridges.HOME and cartridge is Home:
		(cartridge as Home).booted.connect(_on_home_booted, CONNECT_ONE_SHOT)
	picture.add_child(cartridge)
	picture.move_child(cartridge, 0)
	if id == Cartridges.HOME and cartridge is Home and (cartridge as Home).is_booting:
		bgm.stop_theme(true)
	elif ConsoleBgm.has_theme(id):
		bgm.play_theme(id)
	else:
		bgm.stop_theme(true)
	cartridge_changed.emit(id)


func _sync_speakers() -> void:
	_sync_speakers_for(_menu_pad_active)


func _sync_speakers_for(show_menu: bool) -> void:
	var active_pad: ControlPad = menu_pad if show_menu else pad
	if active_pad == null:
		return
	(_deck.get_node(^"SpeakerL") as Control).visible = not active_pad.takes_corner
	(_deck.get_node(^"SpeakerR") as Control).visible = not active_pad.takes_right_corner


func _wants_menu_pad() -> bool:
	if _hold_reasons.has(&"ad"):
		return false
	if _exit_dialog.visible or _settings.visible or _offer.visible or _guide.visible or _picker.visible:
		return true
	if cartridge == null or cartridge.id == Cartridges.HOME:
		return false
	return _active_hud != null and is_instance_valid(_active_hud) and _active_hud.has_active_menu()


func _flush_menu_pad() -> void:
	_menu_sync_queued = false
	if is_swapping or menu_pad == null:
		return
	if _try_start_game_over_ad():
		return
	var want := _wants_menu_pad()
	_menu_pad_active = want
	var bay_animating := _bay_tween != null and _bay_tween.is_running()
	if pad != null:
		pad.set_process_input(not want and not _is_held)
	_sync_speakers_for(want)
	if want == _menu_pad_visual:
		menu_pad.set_process_input(want and not bay_animating)
		return
	_animate_menu_pad(want)


func _apply_menu_pad_immediate(show_menu: bool) -> void:
	_kill_bay_tweens()
	var changed := _menu_pad_active != show_menu or _menu_pad_visual != show_menu
	_menu_pad_active = show_menu
	_menu_pad_visual = show_menu
	_game_bay.position = Vector2.ZERO
	_game_bay.modulate = Color.WHITE
	_game_bay.visible = not show_menu
	_menu_bay.position = Vector2.ZERO
	_menu_bay.modulate = Color.WHITE
	_menu_bay.visible = show_menu
	menu_pad.position = Vector2.ZERO
	menu_pad.modulate = Color.WHITE
	for part in menu_pad.parts:
		part.scale = Vector2.ONE
	menu_pad.reset()
	menu_pad.set_process_input(show_menu)
	if pad != null:
		pad.position = Vector2.ZERO
		pad.modulate = Color.WHITE
		for part in pad.parts:
			part.scale = Vector2.ONE
		pad.reset()
		pad.set_process_input(not show_menu and not _is_held)
	_sync_speakers_for(show_menu)
	if changed:
		menu_pad_changed.emit(show_menu)


func _animate_menu_pad(show_menu: bool) -> void:
	_kill_bay_tweens()
	_menu_pad_active = show_menu
	_menu_pad_visual = show_menu
	_deck.clip_contents = true
	menu_pad_changed.emit(show_menu)
	if show_menu:
		if pad != null:
			pad.reset()
		menu_pad.reset()
		menu_pad.set_process_input(false)
		audio.play(&"latch", 1.15)
		_menu_bay.visible = true
		_menu_bay.position = Vector2(0.0, 20.0)
		_menu_bay.modulate = Color(1.0, 1.0, 1.0, 0.0)
		for part in menu_pad.parts:
			if part.size != Vector2.ZERO:
				part.pivot_offset = part.size * 0.5
			part.scale = Vector2(0.74, 0.74)

		_bay_tween = create_tween()
		_bay_tween.tween_property(_game_bay, "position:y", 22.0, 0.10) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_bay_tween.parallel().tween_property(_game_bay, "modulate", Color(0.52, 0.52, 0.56, 0.0), 0.09)
		_bay_tween.tween_callback(func() -> void:
			_game_bay.visible = false
			_game_bay.position = Vector2.ZERO
			_game_bay.modulate = Color.WHITE)
		_bay_tween.tween_property(_menu_bay, "position:y", -2.0, 0.13) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_bay_tween.parallel().tween_property(_menu_bay, "modulate:a", 1.0, 0.10)
		_bay_tween.tween_property(_menu_bay, "position:y", 0.0, 0.05) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_bay_tween.tween_callback(func() -> void:
			_menu_bay.position = Vector2.ZERO
			_menu_bay.modulate = Color.WHITE
			if not is_swapping:
				_deck.clip_contents = false
				menu_pad.set_process_input(_menu_pad_active and _wants_menu_pad()))

		for i in menu_pad.parts.size():
			var part := menu_pad.parts[i]
			var pt := create_tween()
			pt.tween_interval(0.08 + i * 0.025)
			pt.tween_property(part, "scale", Vector2(1.05, 1.05), 0.11) \
					.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			pt.tween_property(part, "scale", Vector2.ONE, 0.05) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_bay_part_tweens.append(pt)
	else:
		menu_pad.reset()
		if pad != null:
			pad.reset()
		audio.play(&"latch", 0.92)
		_game_bay.visible = true
		_game_bay.position = Vector2(0.0, 18.0)
		_game_bay.modulate = Color(0.55, 0.55, 0.60, 0.0)

		for part in menu_pad.parts:
			if part.size != Vector2.ZERO:
				part.pivot_offset = part.size * 0.5
			var pt := create_tween()
			pt.tween_property(part, "scale", Vector2(0.74, 0.74), 0.09) \
					.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_bay_part_tweens.append(pt)

		_bay_tween = create_tween()
		_bay_tween.tween_property(_menu_bay, "position:y", 22.0, 0.09) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_bay_tween.parallel().tween_property(_menu_bay, "modulate:a", 0.0, 0.08)
		_bay_tween.tween_callback(func() -> void:
			_menu_bay.visible = false
			_menu_bay.position = Vector2.ZERO
			_menu_bay.modulate = Color.WHITE
			for part in menu_pad.parts:
				part.scale = Vector2.ONE)
		_bay_tween.tween_property(_game_bay, "position:y", -2.0, 0.13) \
				.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_bay_tween.parallel().tween_property(_game_bay, "modulate", Color.WHITE, 0.11)
		_bay_tween.tween_property(_game_bay, "position:y", 0.0, 0.05) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_bay_tween.tween_callback(func() -> void:
			_game_bay.position = Vector2.ZERO
			_game_bay.modulate = Color.WHITE
			if not is_swapping:
				_deck.clip_contents = false)


func _kill_bay_tweens() -> void:
	if _bay_tween:
		_bay_tween.kill()
		_bay_tween = null
	for pt in _bay_part_tweens:
		if pt:
			pt.kill()
	_bay_part_tweens.clear()


func _on_menu_move(dir: Vector2i) -> void:
	if is_swapping or _hold_reasons.has(&"ad") or dir == Vector2i.ZERO:
		return
	var step := dir.y if dir.y != 0 else dir.x
	if _exit_dialog.visible:
		if dir.x != 0:
			_exit_dialog.select_side(dir.x)
		else:
			_exit_dialog.move(dir.y)
	elif _settings.visible:
		_settings.move(dir)
	elif _offer.visible:
		_offer.move(step)
		audio.play(&"move")
	elif _guide.visible:
		_guide.step_page(dir.x if dir.x != 0 else dir.y)
	elif _picker.visible:
		_picker.move(step)
	elif _active_hud != null and is_instance_valid(_active_hud) and _active_hud.has_active_menu():
		_active_hud.menu_step(step)


func _on_menu_ok() -> void:
	if is_swapping or _hold_reasons.has(&"ad"):
		return
	if _exit_dialog.visible:
		_exit_dialog.activate()
	elif _settings.visible:
		_settings.confirm()
	elif _offer.visible:
		_offer.confirm()
	elif _guide.visible:
		_guide.confirm()
	elif _picker.visible:
		_picker.confirm()
	elif _active_hud != null and is_instance_valid(_active_hud) and _active_hud.has_active_menu():
		_active_hud.menu_confirm()


func _on_menu_cancel() -> void:
	if is_swapping or _hold_reasons.has(&"ad"):
		return
	if _exit_dialog.visible:
		_exit_dialog.close()
	elif _settings.visible:
		_settings.back()
	elif _offer.visible:
		_offer.close()
	elif _guide.visible:
		_guide.close()
	elif _picker.visible:
		_picker.close()
	elif _active_hud != null and is_instance_valid(_active_hud) and _active_hud.has_active_menu():
		_active_hud.menu_cancel()


# a shader compiles when it is first drawn, which would freeze the first shot of a
# game. so everything is drawn once in its light while the picture is still black
func _warm_up() -> void:
	if _shaders_warmed:
		return
	var camera := picture.get_camera_3d()
	if camera == null:
		return
	_shaders_warmed = true
	var probe := Node3D.new()
	probe.position.z = -(camera.near + 5.0)
	probe.scale = Vector3.ONE * 0.1
	var cube := MeshFactory.cube(1.0)
	for material: Material in MaterialFactory.all_kinds():
		var single := MeshInstance3D.new()
		single.mesh = cube
		single.material_override = material
		probe.add_child(single)
		# particles are drawn as instances, which is another shader
		var many := MultiMeshInstance3D.new()
		many.multimesh = MultiMesh.new()
		many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		many.multimesh.use_colors = true
		many.multimesh.mesh = cube
		many.multimesh.instance_count = 1
		many.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
		many.multimesh.set_instance_color(0, Color.WHITE)
		many.material_override = material
		probe.add_child(many)
	camera.add_child(probe)
	for i in 3:
		await get_tree().process_frame
	probe.queue_free()


func _fade(from: float, to: float) -> void:
	var material: ShaderMaterial = screen.material
	var tween := create_tween()
	tween.tween_method(func(amount: float) -> void: material.set_shader_parameter(&"fade", amount), from, to, FADE_TIME)
	await tween.finished


func _on_game_over_recorded() -> void:
	if cartridge == null or cartridge.id == Cartridges.HOME:
		return
	breaks.record_game_over()


func _try_start_game_over_ad() -> bool:
	if _is_held or is_swapping or not breaks.is_game_over_ad_pending():
		return false
	if _active_hud == null or not is_instance_valid(_active_hud) or _active_hud.active_menu() != &"over":
		return false
	if not breaks.take_game_over(shop.ads.is_ready_for(&"game_over") and not shop.is_owned):
		return false
	_show_ad_hold(&"game_over")
	return true


func _take_eject_break() -> void:
	if not breaks.take_eject(shop.ads.is_ready_for(&"eject") and not shop.is_owned):
		return
	await _show_ad_hold(&"eject")


func _show_ad_hold(placement := &"eject") -> void:
	_push_hold(&"ad")
	audio.stop_loops()
	bgm.set_paused(true)
	await shop.ads.show_ad_for(placement)
	audio.set_suspended(false)
	bgm.set_paused(false)
	_pop_hold(&"ad")


func _on_difficulty_picked(level: Difficulty.Level) -> void:
	save.set_difficulty(cartridge.id, level)
	cartridge.difficulty = level
	var action := _pending_start
	_pending_start = Callable()
	_pop_hold(&"picker")
	if action.is_valid():
		action.call()


func _on_difficulty_cancelled() -> void:
	_pending_start = Callable()
	_pop_hold(&"picker")


func _on_exit_confirmed() -> void:
	_pop_hold(&"exit")
	_save_before_exit()
	get_tree().quit()


func _push_hold(reason: StringName) -> void:
	_hold_reasons[reason] = true
	_sync_hold()


func _pop_hold(reason: StringName) -> void:
	_hold_reasons.erase(reason)
	_sync_hold()


# buttons under an overlay would still hear touches
func _sync_hold() -> void:
	var held := _is_held
	if held and pad != null:
		pad.reset()
	var mode := Node.PROCESS_MODE_DISABLED if held else Node.PROCESS_MODE_INHERIT
	if pad != null:
		pad.process_mode = mode
	if cartridge != null:
		cartridge.process_mode = mode
	bgm.set_ducked(held and not _hold_reasons.has(&"ad"))
	sync_menu_pad()


func _suspend() -> void:
	if cartridge != null:
		cartridge.suspend()
	if pad != null:
		pad.reset()
	if menu_pad != null:
		menu_pad.reset()
	audio.set_suspended(true)
	bgm.set_paused(true)
	if save != null:
		save.write()
		reminder.on_app_background(save.language, _last_game_title())


func _save_before_exit() -> void:
	audio.stop_loops()
	bgm.stop_theme(true)
	if save != null:
		save.write()
		reminder.on_app_background(save.language, _last_game_title())


func _on_home_booted() -> void:
	if cartridge != null and cartridge.id == Cartridges.HOME:
		bgm.play_theme(Cartridges.HOME)
	if reminder.maybe_request_permission():
		save.notification_prompted = true
		save.write()


func _last_game_title() -> String:
	if save == null or save.last_played == &"":
		return ""
	var info := Cartridges.find(save.last_played)
	return String(info.title) if info.id != Cartridges.HOME else ""
