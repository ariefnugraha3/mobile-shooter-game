class_name TinSafari
extends Cartridge

# photographs wind-up animals from a jeep for a magazine. the picture is what the camera sees:
# point it, zoom in and wait until the key of the animal runs backwards

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String, is_good: bool)
signal printed(photo: Texture2D, stars: int)

enum State { MENU, PLAYING, OVER }
enum Phase { WATCHING, ROLLING, DONE }

const MAX_DELTA := 0.05
const CARDS_PER_PLACE := 6
const DONE_TIME := 2.2
const DEMO_CARDS := 14
# how much faster the camera turns than the thumb moves on the pane
const GEAR := 1.7
# how much of the picture the photo takes
const FRAME := Vector2(0.86, 0.7)
const PRAISE := ["", "OK", "GOOD", "PERFECT"]
const VOICES := {Safari.Act.HOP: &"boing", Safari.Act.SPIN: &"wind", Safari.Act.SING: &"toot", Safari.Act.NAP: &"creak"}

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.WATCHING
var paused := false
var safari := Safari.new()
var points := 0
var elapsed := 0.0
var is_new_best := false

var _done_left := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _rolled := 0.0
var _kick := 0.0
var _bot := SafariBot.new()
var _pack := 0
var _stops: Array[float] = [0.0, 0.0]
# the ones left behind, they stay where they are until the jeep has passed
var _others: Array[Safari.Animal] = []
var _views: Array[AnimalView] = []

@onready var audio: AudioSynth = console.audio
@onready var pad: CameraPad = console.pad
@onready var land: SafariLand = %Land
@onready var vfx: Vfx = %Vfx
@onready var lab: PhotoLab = %PhotoLab
@onready var _jeep: MeshInstance3D = %Jeep
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	land.build(randi() % SafariPlaces.ALL.size())
	vfx.build()
	_jeep.mesh = SafariFactory.bonnet()
	_jeep.material_override = MaterialFactory.lit()
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	for i in Safari.HERD * 2:
		var view := AnimalView.new()
		view.visible = false
		%Herd.add_child(view)
		_views.append(view)
	# shaped while the picture is still black
	for kind: Safari.Kind in Safari.Kind.values():
		SafariFactory.body(kind)
		SafariFactory.head(kind)
		SafariFactory.leg(kind)
	land.arrived.connect(func() -> void: announced.emit(land.place_name()))
	safari.asked.connect(func() -> void: _sound(&"link"))
	safari.missed.connect(_on_missed)
	safari.developed.connect(_on_developed)
	safari.finished.connect(_on_finished)
	safari.wound.connect(_on_wound)
	pad.shutter.tapped.connect(func() -> void: if is_simulating(): press_shutter())
	_begin()
	lab.warm_up(_camera.transform)
	_set_state(State.MENU)


func _process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	_trauma = maxf(_trauma - delta * 2.4, 0.0)
	var shake := _trauma * _trauma * 0.12
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(safari, delta)
		safari.turn(_bot.by)
		safari.zoom = _bot.zoom
		_run(delta)
		if _bot.presses:
			press_shutter()
		if phase == Phase.DONE or safari.cards > DEMO_CARDS:
			_begin()
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	safari.turn(pad.take() * GEAR)
	safari.zoom = pad.zoom
	_run(delta)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase != Phase.WATCHING or not safari.has_card() or safari.cards > Safari.ACTS_FROM + 2:
		return ""
	var view := framing()
	if view == 0:
		return "FIND THE " + Safari.Kind.keys()[safari.wish]
	if view == 1:
		return "ZOOM AND CENTRE"
	if safari.wish_act != Safari.Act.ANY and view == 2:
		return "WAIT FOR ITS KEY"
	return "SHOOT!"


# how the animal that is wanted looks in the photo: 0 not at all, 1 badly, 2 fine, 3 at the moment
# that counts
func framing() -> int:
	if not safari.has_card():
		return 0
	var best := 0
	for animal in safari.herd:
		if animal.kind != safari.wish:
			continue
		var off := safari.offset(animal)
		if absf(off.x) > 1.0 or absf(off.y) > 1.0:
			continue
		var size := Safari.shape(animal) * 0.3 / animal.at.length() / safari.half()
		var is_fine := safari.fill(animal) >= Safari.SMALL and absf(off.x) + size.x <= 1.0 and absf(off.y) + size.y <= 1.0
		var is_moment := safari.wish_act == Safari.Act.ANY or (animal.mood == Safari.Mood.ACT and animal.act == safari.wish_act)
		best = maxi(best, 1 if not is_fine else (3 if is_moment else 2))
	return best


# the side of the photo in picture pixels
func frame_side() -> float:
	var view := _camera.get_viewport().get_visible_rect().size
	return minf(view.x * FRAME.x, (view.y - GameHud.STRIP_HEIGHT) * FRAME.y)


func press_start() -> void:
	if state == State.PLAYING:
		set_paused(not paused)
	else:
		start_run()


func suspend() -> void:
	set_paused(true)


func go_back() -> bool:
	if is_simulating():
		set_paused(true)
		return true
	return false


# begins in the place of the picture
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	pad.zoom = 0.0
	audio.play(&"upgrade")
	vfx.reset()
	safari.apply_difficulty(difficulty)
	_begin()
	_set_state(State.PLAYING)


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	audio.stop_loops()
	vfx.set_frozen(value)
	land.set_frozen(value)
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


func press_shutter() -> void:
	if phase != Phase.WATCHING:
		return
	var photo := safari.shoot()
	if photo == null:
		return
	_kick = 1.0


func _begin() -> void:
	points = 0
	elapsed = 0.0
	is_new_best = false
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_bot.reset()
	lab.reset()
	_others.clear()
	# a run may begin while the jeep is still on its way
	phase = Phase.WATCHING if land.is_parked() else Phase.ROLLING
	var at := maxf(land.stop(), land.distance)
	_stops[_pack] = at
	safari.reset(SafariPlaces.ALL[land.mix_at(at)[1]].kinds)
	safari.is_calm = phase == Phase.ROLLING
	_show_all(0.0)


func _run(delta: float) -> void:
	safari.step(delta)
	land.step(delta)
	match phase:
		Phase.WATCHING:
			_rolled = maxf(_rolled - delta, 0.0)
			if safari.here >= CARDS_PER_PLACE and not safari.has_card():
				_roll_on()
		Phase.ROLLING:
			_rolled = minf(_rolled + delta, 1.0)
			if land.is_parked():
				phase = Phase.WATCHING
				safari.is_calm = false
				_others.clear()
		Phase.DONE:
			_done_left -= delta
			if _done_left <= 0.0:
				_finish()
	_kick = maxf(_kick - delta * 7.0, 0.0)
	_show_all(delta)
	_hurt = maxf(_hurt - delta * 2.0, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)


func _show_all(delta: float) -> void:
	for i in Safari.HERD:
		_show_one(_views[_pack * Safari.HERD + i], safari.herd[i], _stops[_pack], 0.0, delta)
		var view := _views[(1 - _pack) * Safari.HERD + i]
		if i < _others.size():
			_others[i].clock += delta
			_show_one(view, _others[i], _stops[1 - _pack], smoothstep(0.0, 1.0, _rolled) * 3.5, delta)
		else:
			view.visible = false
	_place_camera()


# those on the way step aside when the jeep starts
func _show_one(view: AnimalView, animal: Safari.Animal, stop: float, aside: float, delta: float) -> void:
	var ahead := animal.at.y + stop - land.distance
	view.visible = ahead > 1.0 and ahead < 62.0
	if not view.visible:
		return
	view.position = Vector3(animal.at.x + (1.0 if animal.at.x > 0.0 else -1.0) * aside, 0.0, -ahead)
	view.show_animal(animal, delta)


func _roll_on() -> void:
	phase = Phase.ROLLING
	safari.is_calm = true
	_others = safari.herd.duplicate()
	for one in _others:
		one.mood = Safari.Mood.STAND
	_pack = 1 - _pack
	land.travel()
	_stops[_pack] = land.stop()
	safari.settle(SafariPlaces.ALL[land.mix_at(land.stop())[1]].kinds)
	_sound(&"toot", 0.8)


func _on_wound(animal: Safari.Animal) -> void:
	if absf(safari.offset(animal).x) < 1.3:
		_sound(&"wind", 1.4)


func _on_developed(photo: Safari.Photo) -> void:
	points += photo.gain
	var texture := lab.develop(Transform3D(_camera.basis, _camera.position), safari.half(), photo.gain + photo.stars * 1000 if photo.is_wanted else photo.stars)
	_sound(&"shutter")
	if photo.is_wanted:
		_sound(&"ship", 1.0 + photo.stars * 0.08)
		noted.emit("%s +%d" % [PRAISE[photo.stars], photo.gain], true)
		if photo.act != Safari.Act.ANY:
			_sound(VOICES[photo.act], 1.2)
	else:
		_sound(&"release", 0.7)
		noted.emit(photo.text if photo.text != "" else "NOBODY ASKED", false)
	printed.emit(texture, photo.stars if photo.is_wanted else 0)


func _on_missed() -> void:
	_sound(&"clank", 0.8)
	_hurt = 0.6
	noted.emit("TOO LATE -%d FILM" % safari.late_cost, false)


func _on_finished() -> void:
	phase = Phase.DONE
	_done_left = DONE_TIME
	audio.stop_loops()
	_sound(&"game_over")
	announced.emit("OUT OF FILM")


# the photo in the middle of the picture is as wide as the lens says
func _place_camera() -> void:
	var view := _camera.get_viewport().get_visible_rect().size
	var scale_now := frame_side() * 0.5 / tan(safari.half() * (1.0 + _kick * 0.05))
	_camera.fov = rad_to_deg(atan(view.y * 0.5 / scale_now)) * 2.0
	var bump := sin(land.distance * 1.3) * 0.05 * minf(land.speed * 0.15, 1.0)
	_camera.position = Vector3(0, Safari.EYE + bump, 0)
	_camera.rotation = Vector3(safari.pitch, -safari.yaw, bump * 0.12)
	_jeep.position.y = bump * 0.6 - 0.2


func _finish() -> void:
	if state != State.PLAYING:
		return
	audio.stop_loops()
	is_new_best = console.save.record(id, score())
	_set_state(State.OVER)


# the demo behind the title is silent
func _sound(sound: StringName, pitch := 1.0) -> void:
	if state == State.PLAYING:
		audio.play(sound, pitch)


func _set_state(next: State) -> void:
	state = next
	state_changed.emit(next)
