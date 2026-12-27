class_name Home
extends Cartridge

# the shelf shown when no game is running. built from Cartridges.GAMES

signal picked(index: int)
signal booting
signal booted
signal settings_changed

enum SettingsPage { NONE, LIST, REMOVE_ADS, PRIVACY, CREDITS }

const SETTINGS_COUNT := 7
const CREDITS_PAGES := 4
const BOOT_TIME := 1.7
const LAUNCH_TIME := 0.42
const FOV := 20.0
const TILT := 0.16
# boards that are at least in view, so that the next one can be seen
const MIN_ROWS := 1.25
const GLIDE := 10.0
const BRICKS := 1.9
# a cross that is held moves on by itself
const REPEAT_AFTER := 0.4
const REPEAT_EVERY := 0.14
# picture pixels a finger may slip and still tap, and how far a flick goes
const SLIP := 9.0
const FLICK := 26.0
const NOBODY := -1
const MOUSE := 1000

static var _was_booted := false
# the tests put more on the shelf
static var games: Array[Dictionary] = Cartridges.GAMES

var index := 0
var is_booting := false
var settings_page := SettingsPage.NONE
var settings_index := 0
var credits_page := 0
var is_settings_open: bool:
	get:
		return settings_page != SettingsPage.NONE

var _column := 0
var _is_launching := false
var _held := Vector2i.ZERO
var _held_time := 0.0
# height the camera looks at, and picture pixels per unit
var _height := 0.0
var _zoom := 1.0
var _view := 1.0
var _shift := 0.0
var _finger := NOBODY
var _from := Vector2.ZERO
var _from_height := 0.0
var _from_row := 0
var _from_index := 0
var _is_dragging := false
var _last_aim_height := NAN
var _last_aim_zoom := -1.0
var _last_aim_shift := NAN
var _last_aim_width := -1

@onready var pad: ButtonPad = console.pad
@onready var _camera: Camera3D = %Camera3D
@onready var _shelf: Shelf = %Shelf
@onready var _hud: HomeHud = %HomeHud


func _ready() -> void:
	for i in games.size():
		if games[i].id == console.save.last_played:
			index = i
	_column = index % Shelf.COLUMNS
	_shelf.build(games)
	_lock()
	console.shop.changed.connect(_on_shop_changed)
	_shelf.chosen = index
	_shelf.settle()
	pad.start.tapped.connect(_on_start_button)
	pad.ok.tapped.connect(settings_ok)
	pad.back.tapped.connect(settings_back)
	pad.cross.tapped.connect(_on_cross)
	console.picture.size_changed.connect(_fit_camera)
	_hud.resized.connect(_fit_camera)
	_fit_camera()
	picked.emit(index)
	if not _was_booted:
		_boot()


func _process(delta: float) -> void:
	var to := pad.cross.direction
	_held_time = _held_time + delta if to == _held and to != Vector2i.ZERO else 0.0
	_held = to
	if _held_time > REPEAT_AFTER:
		_held_time -= REPEAT_EVERY
		_on_cross(to)
	_shelf.step(delta)
	if not _is_dragging:
		var target := _rest_height()
		if absf(_height - target) < 0.0005:
			_height = target
		else:
			_height = lerpf(_height, target, 1.0 - exp(-delta * GLIDE))
	_aim()


# touches on the picture. a tap picks, another one plays, a drag moves the shelf
func _unhandled_input(event: InputEvent) -> void:
	if console.is_held():
		return
	if event is InputEventKey:
		var code := (event as InputEventKey).physical_keycode
		if code == KEY_ESCAPE or code == KEY_BACK:
			return
	if event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseMotion:
			_drag(MOUSE, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_touch(MOUSE, event.position, event.pressed)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			move(Vector2i.UP if event.button_index == MOUSE_BUTTON_WHEEL_UP else Vector2i.DOWN)


func is_launching() -> bool:
	return _is_launching


# top shell pill on the main menu is SETTINGS (or skips boot splash)
func press_start() -> void:
	if is_booting:
		_finish_boot()
	elif is_settings_open:
		close_settings()
	else:
		open_settings()


func go_back() -> bool:
	if is_settings_open:
		settings_back()
		return true
	return false


func open_settings() -> void:
	if is_booting or _is_launching or is_settings_open:
		return
	_finger = NOBODY
	_is_dragging = false
	settings_page = SettingsPage.LIST
	settings_index = 0
	console.audio.play(&"latch", 1.15)
	pad.set_mode(ButtonPad.Mode.SETTINGS)
	settings_changed.emit()


func close_settings() -> void:
	if not is_settings_open:
		return
	settings_page = SettingsPage.NONE
	console.audio.play(&"latch", 0.9)
	pad.set_mode(ButtonPad.Mode.SHELF)
	settings_changed.emit()


func select_setting(row: int) -> void:
	if settings_page != SettingsPage.LIST:
		return
	settings_index = clampi(row, 0, SETTINGS_COUNT - 1)
	settings_ok()


func settings_ok() -> void:
	match settings_page:
		SettingsPage.LIST:
			match settings_index:
				0:
					_hud.toggle_sound()
					console.audio.play(&"move")
					settings_changed.emit()
				1:
					(console.owner as ConsoleLayout).next_skin()
					settings_changed.emit()
				2:
					console.next_language()
					console.audio.play(&"move")
					settings_changed.emit()
				3:
					if console.shop.is_owned:
						console.audio.play(&"move")
						return
					settings_page = SettingsPage.REMOVE_ADS
					console.audio.play(&"move")
					settings_changed.emit()
				4:
					settings_page = SettingsPage.PRIVACY
					console.audio.play(&"move")
					settings_changed.emit()
				5:
					credits_page = 0
					settings_page = SettingsPage.CREDITS
					console.audio.play(&"move")
					settings_changed.emit()
				6:
					console.next_quality()
					console.audio.play(&"move")
					settings_changed.emit()
		SettingsPage.REMOVE_ADS:
			if not console.shop.is_owned:
				console.shop.buy()
		SettingsPage.PRIVACY:
			if ShopConfig.PRIVACY_URL != "":
				open_privacy_url()
			else:
				settings_page = SettingsPage.LIST
				console.audio.play(&"move")
				settings_changed.emit()
		SettingsPage.CREDITS:
			if credits_page < CREDITS_PAGES - 1:
				step_credits(1)
			else:
				settings_page = SettingsPage.LIST
				console.audio.play(&"move")
				settings_changed.emit()


func settings_back() -> void:
	match settings_page:
		SettingsPage.REMOVE_ADS, SettingsPage.PRIVACY, SettingsPage.CREDITS:
			settings_page = SettingsPage.LIST
			console.audio.play(&"move")
			settings_changed.emit()
		SettingsPage.LIST:
			close_settings()


func step_credits(by: int) -> void:
	if settings_page != SettingsPage.CREDITS:
		return
	var next := clampi(credits_page + by, 0, CREDITS_PAGES - 1)
	if next == credits_page:
		return
	credits_page = next
	console.audio.play(&"move")
	settings_changed.emit()


func open_privacy_url() -> void:
	if ShopConfig.PRIVACY_URL == "":
		return
	console.audio.play(&"move")
	OS.shell_open(ShopConfig.PRIVACY_URL)


func suspend() -> void:
	_finger = NOBODY
	_is_dragging = false


func move(by: Vector2i) -> void:
	choose(Shelf.next(index, _column, by, games.size()), by.x != 0)


func choose(to: int, sets_column := true) -> void:
	if is_booting or _is_launching or is_settings_open or to == index:
		return
	index = to
	if sets_column:
		_column = index % Shelf.COLUMNS
	_shelf.chosen = index
	console.audio.play(&"move")
	picked.emit(index)


# the cartridge drops into the console, then the console switches to it
func launch() -> void:
	if is_booting or _is_launching or is_settings_open or console.is_swapping:
		return
	_is_launching = true
	_shelf.take_out(LAUNCH_TIME).finished.connect(console.insert.bind(games[index].id))


# a special game nobody has paid for yet
func is_locked(game: Dictionary) -> bool:
	return game.has("is_special") and not console.shop.is_owned


# boards that are not all in view at once
func can_scroll() -> bool:
	return _highest() - _lowest() > 0.3


func _touch(finger: int, at: Vector2, is_down: bool) -> void:
	if is_settings_open:
		return
	if is_down:
		var free := _hud.free_space()
		if _finger != NOBODY or is_booting or _is_launching or at.y < free.x or at.y > free.y:
			return
		_finger = finger
		_from = at
		_from_height = _height
		_from_row = _nearest_row()
		_from_index = index
	elif finger == _finger:
		_finger = NOBODY
		if _is_dragging:
			_is_dragging = false
			var pulled := at.y - _from.y
			if index == _from_index and absf(pulled) > FLICK:
				_move_rows(-signi(roundi(pulled)))
		elif at.distance_to(_from) < SLIP:
			var found := _shelf.pick(_camera, _from)
			if found == index:
				launch()
			elif found >= 0:
				choose(found)


func _drag(finger: int, at: Vector2) -> void:
	if finger != _finger or not can_scroll():
		return
	if not _is_dragging and absf(at.y - _from.y) < SLIP:
		return
	_is_dragging = true
	_height = clampf(_from_height + (at.y - _from.y) / _zoom, _lowest(), _highest())
	var row := _nearest_row()
	if row != _from_row:
		_move_rows(row - _from_row)
		_from_row = row


# without going around at the ends
func _move_rows(by: int) -> void:
	var row := clampi(index / Shelf.COLUMNS + by, 0, Shelf.rows(games.size()) - 1)
	choose(mini(row * Shelf.COLUMNS + _column, games.size() - 1), false)


func _on_start_button() -> void:
	if is_booting:
		_finish_boot()
	elif not is_settings_open:
		launch()


func _on_cross(by: Vector2i) -> void:
	if not is_settings_open:
		move(by)
		return
	if settings_page == SettingsPage.CREDITS:
		if by.x != 0:
			step_credits(by.x)
		return
	if settings_page != SettingsPage.LIST:
		return
	if by.y != 0:
		settings_index = posmod(settings_index + by.y, SETTINGS_COUNT)
		console.audio.play(&"move")
		settings_changed.emit()
	elif by.x != 0 and settings_index in [0, 1, 2, 6]:
		settings_ok()


func _on_shop_changed() -> void:
	_lock()
	if settings_page == SettingsPage.REMOVE_ADS and console.shop.is_owned:
		settings_page = SettingsPage.LIST
	if is_settings_open:
		settings_changed.emit()


func _lock() -> void:
	for i in games.size():
		_shelf.set_locked(i, is_locked(games[i]))


func _boot() -> void:
	is_booting = true
	# the very first frame compiles shaders and would swallow the logo
	for i in 2:
		await get_tree().process_frame
	if not is_booting:
		return
	booting.emit()
	console.audio.play(&"boot")
	await get_tree().create_timer(BOOT_TIME).timeout
	_finish_boot()


func _finish_boot() -> void:
	if not is_booting:
		return
	is_booting = false
	_was_booted = true
	booted.emit()


# the cabinet fills the width, or less of it when the picture is low
func _fit_camera() -> void:
	var picture := Vector2(console.picture.size)
	var free := _hud.free_space()
	_zoom = minf(picture.x / Shelf.WIDTH, (free.y - free.x) / (Shelf.PITCH.y * MIN_ROWS))
	_view = (free.y - free.x) / _zoom
	_shift = (picture.y - free.x - free.y) * 0.5 / _zoom
	_camera.fov = FOV
	_height = _rest_height()
	_aim()


func _aim() -> void:
	var width := console.picture.size.x
	if width == _last_aim_width and _height == _last_aim_height and _zoom == _last_aim_zoom and _shift == _last_aim_shift:
		return
	_last_aim_width = width
	_last_aim_height = _height
	_last_aim_zoom = _zoom
	_last_aim_shift = _shift
	var distance := width * 0.5 / _zoom / tan(deg_to_rad(FOV * 0.5))
	_camera.basis = Basis(Vector3.RIGHT, -TILT)
	_camera.position = Vector3(0, _height, 0) + _camera.basis.z * distance - _camera.basis.y * _shift


func _rest_height() -> float:
	return clampf(_row_height(index / Shelf.COLUMNS), _lowest(), _highest())


func _row_height(row: int) -> float:
	return (Shelf.PITCH.y - Shelf.BOARD) * 0.5 - row * Shelf.PITCH.y


func _lowest() -> float:
	var rows := Shelf.rows(games.size())
	var spare := _view - rows * Shelf.PITCH.y - Shelf.BOARD
	# drawers below, and the bricks on top as soon as there is room for them
	var below := maxf(spare, 0.0) if spare < BRICKS else minf(spare - BRICKS + 0.4, 1.65)
	return -(rows - 1) * Shelf.PITCH.y - Shelf.BOARD - below + _view * 0.5


func _highest() -> float:
	return maxf(Shelf.PITCH.y - _view * 0.5, _lowest())


func _nearest_row() -> int:
	return clampi(roundi((_row_height(0) - _height) / Shelf.PITCH.y), 0, Shelf.rows(games.size()) - 1)
