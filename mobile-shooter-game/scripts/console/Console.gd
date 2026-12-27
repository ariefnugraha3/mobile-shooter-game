class_name Console
extends Node

# the handheld itself. owns the screen, the sound and the save, and runs one
# cartridge at a time. the shelf where games are picked is a cartridge too

signal pad_changed
signal cartridge_changed(id: StringName)
signal language_changed

const FADE_TIME := 0.20

var save: SaveData
var cartridge: Cartridge
var pad: ControlPad
var is_swapping := false
var shop := Shop.new()
var breaks := AdBreaks.new()

var _offer: Offer
var _guide: GameGuide
# an ad, the offer or the manual lies over the game
var _is_held := false

@onready var audio: AudioSynth = %AudioSynth
@onready var screen: PsxScreen = %SubViewportContainer
@onready var picture: SubViewport = %SubViewport
@onready var _deck: Control = %ControlDeck
@onready var _shutter: DeckShutter = %DeckShutter


func _ready() -> void:
	if save == null:
		save = SaveData.new()
	Loc.set_language(save.language)
	Engine.physics_ticks_per_second = tick_rate(DisplayServer.screen_get_refresh_rate())
	audio.build()
	audio.set_muted(save.muted)
	add_child(shop)
	shop.open(save, picture)
	save.recorded.connect(breaks.run_ended)
	_offer = Offer.new(shop)
	_offer.closed.connect(_hold.bind(false))
	_guide = GameGuide.new(self)
	_guide.closed.connect(_hold.bind(false))
	_plug_in(Cartridges.HOME)
	picture.add_child(_guide)
	picture.add_child(_offer)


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
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if OS.has_feature("mobile"):
				_suspend()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			audio.set_suspended(false)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()


func press_start() -> void:
	if _guide.visible:
		_guide.close()
		return
	if not is_swapping and not _is_held:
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


func may_play(id: StringName) -> bool:
	return shop.is_owned or not Cartridges.find(id).has("is_special")


func show_offer() -> void:
	if not is_swapping and not _is_held and not shop.is_owned:
		_hold(true)
		_offer.open()


func show_guide(game_id := cartridge.id) -> void:
	if not is_swapping and not _is_held and GameGuides.has(game_id):
		audio.play(&"move")
		_hold(true)
		_guide.open(game_id)


# one step back: out of the action, then to the shelf, then out of the app
func go_back() -> void:
	if _offer.visible:
		_offer.close()
		return
	if _guide.visible:
		_guide.close()
		return
	if is_swapping or _is_held or cartridge.go_back():
		return
	if cartridge.id == Cartridges.HOME:
		get_tree().quit()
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
	_hold(true)
	audio.stop_loops()
	await shop.ads.show_ad()
	audio.set_suspended(false)
	_hold(false)


# buttons under an overlay would still hear touches
func _hold(is_held: bool) -> void:
	_is_held = is_held
	pad.reset()
	var mode := Node.PROCESS_MODE_DISABLED if is_held else Node.PROCESS_MODE_INHERIT
	pad.process_mode = mode
	cartridge.process_mode = mode


func _suspend() -> void:
	cartridge.suspend()
	pad.reset()
	audio.set_suspended(true)
