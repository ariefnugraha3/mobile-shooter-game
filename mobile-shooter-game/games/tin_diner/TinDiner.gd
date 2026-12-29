class_name TinDiner
extends Cartridge

# a food truck for tin people, who eat nuts, gears and batteries. every guest hangs up a ticket,
# the pile on the plate has to match it from the bottom up, the bell serves it

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { SERVING, PACKING, DRIVING, LOST }

const MAX_DELTA := 0.05
const STARS := 3
const GUESTS_PER_PLACE := 8
const PART_POINTS := 20
const VIP_FACTOR := 2.0
const STREAK_BONUS := 0.1
const STREAK_MAX := 20
# served one after the other for a star to come back
const COMEBACK := 15
const LOST_TIME := 1.6
const TEACH := 3
# the demo behind the title never gets busier than this
const DEMO_SEEN := 24

# where the guests stand
const SPOTS := [-3.05, 0.0, 3.05]
const TILT := 0.5
const HALF_WIDTH := 4.6
const LOOK_Z := -6.0
# the lower edge of the picture lies on the front of the counter: at least this deep, and how much
# deeper it may get in a tall one
const FRONT := Vector3(0, -0.72, 0.13)
const FRONT_MORE := 0.7

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.SERVING
var paused := false
var kitchen := Kitchen.new()
var stars := STARS
var points := 0
var streak := 0
var served := 0
var binned := 0
var places := 0
# let in at the present place
var here := 0
var elapsed := 0.0
var is_new_best := false

var _guests: Array[GuestView] = []
var _plates: Array[Plate] = []
var _plate: Plate
var _bell := MeshInstance3D.new()
var _bell_push := 0.0
var _munch := 0.0
var _lost_left := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _bot := DinerBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: KitchenPad = console.pad
@onready var street: Street = %Street
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D
@onready var _entities: Node3D = %Entities


func _ready() -> void:
	street.build(randi() % DinerPlaces.ALL.size())
	vfx.build()
	street.arrived.connect(func() -> void: announced.emit(street.place_name()))
	for mesh: ArrayMesh in [DinerFactory.counter(), DinerFactory.bin()]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = MaterialFactory.lit()
		_entities.add_child(node)
		if mesh == DinerFactory.bin():
			node.position = Plate.BIN - Vector3(0, 0.9, 0)
	_bell.mesh = DinerFactory.bell()
	_bell.material_override = MaterialFactory.lit()
	_bell.position = Vector3(2.75, 0, -1.7)
	_entities.add_child(_bell)
	for i in Kitchen.SLOTS:
		var guest := GuestView.new()
		_entities.add_child(guest)
		_guests.append(guest)
	for i in 4:
		var plate := Plate.new()
		_entities.add_child(plate)
		_plates.append(plate)
	# drawn once now instead of in the middle of a run
	for look in Kitchen.LOOKS:
		for is_vip: bool in [false, true]:
			DinerFactory.body(look, is_vip)
			DinerFactory.head(look, is_vip)
	pad.chosen.connect(add_part)
	pad.bell.tapped.connect(ring)
	_camera.get_viewport().size_changed.connect(_frame)
	_frame()
	_begin()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 2.6, 0.0)
	var shake := _trauma * _trauma * 0.3
	_camera.h_offset = randf_range(-shake, shake)
	# the truck bobs along
	var bob := sin(street.distance * 1.1) * 0.05 * minf(street.speed / 8.0, 1.0)
	_camera.v_offset = randf_range(-shake, shake) + bob


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_demo(delta)
		_run(delta)
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_run(delta)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


func worth() -> float:
	return 1.0 + STREAK_BONUS * mini(streak, STREAK_MAX)


func is_teaching() -> bool:
	return state == State.PLAYING and served < TEACH


# a part key was pressed
func add_part(part: Parts.Kind) -> void:
	if is_simulating() and phase != Phase.LOST:
		_add(part)


func ring() -> void:
	if is_simulating() and phase != Phase.LOST:
		_ring()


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


func max_stars() -> int:
	return int(diff(4, STARS, 2))


# goes on at the place in the picture, or on the way to the next one
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
	kitchen.apply_difficulty(difficulty)
	_begin()
	_set_state(State.PLAYING)


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	audio.stop_loops()
	vfx.set_frozen(value)
	street.set_frozen(value)
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


func _begin() -> void:
	stars = max_stars()
	points = 0
	streak = 0
	served = 0
	binned = 0
	places = 0
	here = 0
	elapsed = 0.0
	is_new_best = false
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	kitchen.reset()
	phase = Phase.SERVING if street.is_parked() else Phase.DRIVING
	kitchen.is_open = phase == Phase.SERVING
	for plate in _plates:
		plate.way = Plate.Way.IDLE
	_lay_plate()


func _demo(delta: float) -> void:
	stars = STARS
	kitchen.seen = mini(kitchen.seen, DEMO_SEEN)
	var act := _bot.think(kitchen, delta)
	if act == DinerBot.BELL:
		_ring()
	elif act != DinerBot.NOTHING:
		_add(act)


func _add(part: Parts.Kind) -> void:
	if not kitchen.add(part):
		_sound(&"click")
		return
	_plate.put(part)


func _ring() -> void:
	_bell_push = 1.0
	var guest := kitchen.taker()
	var count := kitchen.pile.size()
	match kitchen.ring():
		Kitchen.Ring.NOTHING:
			_sound(&"click")
			return
		Kitchen.Ring.SERVED:
			_serve(guest, count)
		Kitchen.Ring.BINNED:
			binned += 1
			streak = 0
			_plate.throw_away()
			_sound(&"clatter")
			noted.emit("WASTED")
	_lay_plate()


func _serve(guest: Kitchen.Guest, count: int) -> void:
	served += 1
	var won := count * PART_POINTS * worth() * (1.0 + guest.patience * 0.5) * (VIP_FACTOR if guest.is_vip else 1.0)
	points += roundi(won / 5.0) * 5
	streak += 1
	_plate.serve(Vector3(SPOTS[guest.slot], 0, -3.75))
	_sound(&"ding", 1.0 + mini(streak, 10) * 0.02)
	noted.emit("%s+%d" % ["GOLD " if guest.is_vip else "", roundi(won / 5.0) * 5])
	if streak % int(diff(10, COMEBACK, 20)) == 0 and stars < max_stars():
		stars += 1
		announced.emit("STAR BACK")
		_sound(&"upgrade")


func _lay_plate() -> void:
	for plate in _plates:
		if plate.way == Plate.Way.IDLE:
			_plate = plate
			break
	_plate.lay()


func _run(delta: float) -> void:
	kitchen.step(delta)
	for guest in kitchen.came:
		here += 1
		_sound(&"link", 0.9 if guest.is_vip else 1.0)
		if here >= GUESTS_PER_PLACE:
			kitchen.is_open = false
	for guest in kitchen.stormed:
		_lose(guest)
	match phase:
		Phase.SERVING:
			if not kitchen.is_open:
				phase = Phase.PACKING
		Phase.PACKING:
			if kitchen.is_empty():
				phase = Phase.DRIVING
				places += 1
				street.travel()
				_sound(&"wind")
		Phase.DRIVING:
			if street.is_parked():
				phase = Phase.SERVING
				here = 0
				kitchen.reset(kitchen.seen)
				if not _plate.pile.is_empty():
					_plate.lay()
				_sound(&"bell")
		Phase.LOST:
			_lost_left -= delta
			if _lost_left <= 0.0:
				_finish()
	_move_world(delta)


func _lose(guest: Kitchen.Guest) -> void:
	streak = 0
	if state != State.PLAYING or phase == Phase.LOST:
		return
	stars -= 1
	_hurt = 1.0
	_trauma = 0.8
	vfx.burst(Vector3(SPOTS[guest.slot], 1.2, LOOK_Z), Color("e8e4d8"), 1.2)
	_sound(&"hurt")
	announced.emit("TOO SLOW!")
	if stars <= 0:
		phase = Phase.LOST
		kitchen.is_open = false
		_lost_left = LOST_TIME
		_sound(&"game_over")


func _move_world(delta: float) -> void:
	street.step(delta)
	for plate in _plates:
		if plate.step(delta):
			_sound(&"stack", 0.8 + 0.09 * plate.pile.back())
			vfx.spark(plate.position + Vector3.UP * (plate.pile.size() * DinerFactory.LAYER), Parts.COLORS[plate.pile.back()], 0.8)
	var is_eating := false
	for i in _guests.size():
		var guest := kitchen.guests[i]
		_guests[i].show_guest(guest, SPOTS[i], delta)
		is_eating = is_eating or (guest != null and guest.mood == Kitchen.Mood.EATING and guest.clock > Plate.SLIDE_TIME)
	_munch -= delta
	if is_eating and _munch <= 0.0:
		_munch = 0.16
		_sound(&"munch", randf_range(0.85, 1.15))
	_bell_push = maxf(_bell_push - delta * 6.0, 0.0)
	_bell.scale = Vector3(1.0 + _bell_push * 0.1, 1.0 - _bell_push * 0.25, 1.0 + _bell_push * 0.1)
	if state == State.PLAYING:
		audio.sustain(&"engine", 0.8 + street.speed * 0.03, clampf(street.speed / 10.0, 0.0, 0.7))
	_hurt = maxf(_hurt - delta * 2.4, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)


func _finish() -> void:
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


# where the heads of the guests end in the picture
func heads_at() -> float:
	return _camera.unproject_position(Vector3(0, 3.6, LOOK_Z)).y


# all three guests fit side by side, the front of the counter ends at the lower edge, and what is
# left of a tall picture is above the guests for the tickets to hang in
func _frame() -> void:
	var size := _camera.get_viewport().get_visible_rect().size
	if size.x < 1.0 or size.y < 1.0:
		return
	var slope := tan(deg_to_rad(_camera.fov) * 0.5)
	var up := atan(slope * size.y / size.x)
	var away := HALF_WIDTH / slope
	var z := LOOK_Z + away * cos(TILT)
	var low := FRONT.y - FRONT_MORE * clampf((size.y / size.x - 1.25) * 3.0, 0.0, 1.0)
	_camera.position = Vector3(0, low + tan(TILT + up) * (z - FRONT.z), z)
	_camera.rotation = Vector3(-TILT, 0, 0)
