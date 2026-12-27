class_name Console
extends Node

# the handheld itself. owns the screen, the sound and the save, and runs one
# cartridge at a time. the shelf where games are picked is a cartridge too

signal pad_changed
signal cartridge_changed(id: StringName)
signal language_changed
signal quality_changed(preset: GraphicsQuality.Preset)

const FADE_TIME := 0.20
# explicit CanvasLayer ordering inside picture: Cartridge/Splash (0) < Modals (20) < Confirm (25)
const MODAL_LAYER := 20
const CONFIRM_LAYER := 25

var save: SaveData
var cartridge: Cartridge
var pad: ControlPad
var is_swapping := false
var shop := Shop.new()
var breaks := AdBreaks.new()

var _modal_layer: CanvasLayer
var _confirm_layer: CanvasLayer
var _offer: Offer
var _guide: GameGuide
var _picker: DifficultyPicker
var _exit_dialog: ExitDialog
var _pending_start: Callable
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
	Engine.physics_ticks_per_second = tick_rate(DisplayServer.screen_get_refresh_rate())
	audio.build()
	audio.set_muted(save.muted)
	add_child(shop)
	shop.open(save, picture)
	save.recorded.connect(breaks.run_ended)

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
	_exit_dialog = ExitDialog.new(self)
	_exit_dialog.confirmed.connect(_on_exit_confirmed)
	_exit_dialog.cancelled.connect(_pop_hold.bind(&"exit"))

	_modal_layer.add_child(_guide)
	_modal_layer.add_child(_picker)
	_modal_layer.add_child(_offer)
	_confirm_layer.add_child(_exit_dialog)

	apply_quality(save.quality, false)
	_plug_in(Cartridges.HOME)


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
			audio.set_suspended(false)
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save_before_exit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()


func is_held() -> bool:
	return _is_held


func press_start() -> void:
	if _exit_dialog.visible:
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


# every start and restart comes through here. a special game that was not paid for shows the offer
# instead, and after a run there may be an ad first
func begin(action: Callable) -> void:
	if is_swapping or _is_held:
		return
	if not may_play(cartridge.id):
		show_offer()
		return
	await _take_break()
	action.call()


# opens the Easy / Medium / Hard selector before starting a cartridge run
func begin_with_difficulty(action: Callable) -> void:
	if is_swapping or _is_held:
		return
	if not may_play(cartridge.id):
		show_offer()
		return
	audio.play(&"move")
	_pending_start = action
	_push_hold(&"picker")
	_picker.open(cartridge.id, save.difficulty_of(cartridge.id))


func may_play(id: StringName) -> bool:
	return shop.is_owned or not Cartridges.find(id).has("is_special")


func show_offer() -> void:
	if not is_swapping and not _is_held and not shop.is_owned:
		_push_hold(&"offer")
		_offer.open()


func show_guide(game_id := cartridge.id) -> void:
	if not is_swapping and not _is_held and GameGuides.has(game_id):
		audio.play(&"move")
		_push_hold(&"guide")
		_guide.open(game_id)


func confirm_exit() -> void:
	if is_swapping or _exit_dialog.visible:
		return
	audio.play(&"move")
	_push_hold(&"exit")
	_exit_dialog.open(Loc.current)


# one step back: ignore during swap -> close topmost modal -> cartridge back -> exit confirm / eject
func go_back() -> void:
	if is_swapping:
		return
	if _exit_dialog.visible:
		_exit_dialog.close()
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
	await _take_break()
	if id != Cartridges.HOME:
		save.last_played = id
		save.write()
	audio.stop_loops()
	audio.play(&"insert")
	cartridge.process_mode = Node.PROCESS_MODE_DISABLED
	_deck.clip_contents = true
	pad.leave()
	_fade(0.0, 1.0)
	await _shutter.close(audio)
	_shutter.shift(audio)
	_plug_in(id)
	pad.prepare_enter()
	await _warm_up()
	await get_tree().create_timer(0.05).timeout
	_fade(1.0, 0.0)
	_shutter.open(audio)
	await get_tree().create_timer(0.03).timeout
	await pad.enter()
	if _shutter.visible:
		await _shutter.opened
	audio.play(&"latch", 0.96)
	_deck.clip_contents = false
	is_swapping = false


func toggle_mute() -> void:
	save.muted = not save.muted
	save.write()
	audio.set_muted(save.muted)


func set_language(code: StringName) -> void:
	Loc.set_language(code)
	if save.language == Loc.current:
		return
	save.language = Loc.current
	save.write()
	if pad != null:
		pad.relabel()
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
	quality_changed.emit(clean)


# red frame around the playfield
func set_hurt(amount: float) -> void:
	(screen.material as ShaderMaterial).set_shader_parameter(&"hurt", amount)


# an even multiple of the display rate avoids judder on 90 and 144 Hz screens
static func tick_rate(refresh_rate: float) -> int:
	if refresh_rate < 50.0:
		return 60
	while refresh_rate > 100.0:
		refresh_rate *= 0.5
	return roundi(refresh_rate)


func _plug_in(id: StringName) -> void:
	for old: Node in [cartridge, pad]:
		if old != null:
			old.get_parent().remove_child(old)
			old.queue_free()
	set_hurt(0.0)
	var info := Cartridges.find(id)
	pad = info.pad.new()
	pad.pills.assign([%StartPill])
	_deck.add_child(pad)
	_deck.move_child(pad, 0)
	pad.corners_changed.connect(_sync_speakers)
	_sync_speakers()
	pad_changed.emit()
	cartridge = (load(info.scene) as PackedScene).instantiate()
	cartridge.console = self
	cartridge.id = id
	cartridge.difficulty = save.difficulty_of(id)
	picture.add_child(cartridge)
	picture.move_child(cartridge, 0)
	cartridge_changed.emit(id)


func _sync_speakers() -> void:
	if pad == null:
		return
	(_deck.get_node(^"SpeakerL") as Control).visible = not pad.takes_corner
	(_deck.get_node(^"SpeakerR") as Control).visible = not pad.takes_right_corner


# a shader compiles when it is first drawn, which would freeze the first shot of a
# game. so everything is drawn once in its light while the picture is still black
func _warm_up() -> void:
	var camera := picture.get_camera_3d()
	if camera == null:
		return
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


func _take_break() -> void:
	if not breaks.take(Time.get_ticks_msec() / 1000.0, shop.ads.is_ready() and not shop.is_owned):
		return
	_push_hold(&"ad")
	audio.stop_loops()
	await shop.ads.show_ad()
	audio.set_suspended(false)
	_pop_hold(&"ad")


func _on_difficulty_picked(level: Difficulty.Level) -> void:
	save.set_difficulty(cartridge.id, level)
	cartridge.difficulty = level
	var action := _pending_start
	_pending_start = Callable()
	_pop_hold(&"picker")
	if action.is_valid():
		await _take_break()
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


func _suspend() -> void:
	if cartridge != null:
		cartridge.suspend()
	if pad != null:
		pad.reset()
	audio.set_suspended(true)
	if save != null:
		save.write()


func _save_before_exit() -> void:
	audio.stop_loops()
	if save != null:
		save.write()
