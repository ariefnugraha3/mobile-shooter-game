class_name PsxScreen
extends SubViewportContainer

# the low resolution picture. fills its parent with whole pixels and passes
# touches and clicks to the buttons inside. needs one SubViewport as its child

const MIN_PICTURE_WIDTH := 300.0
# smallest picture every menu fits in, checked by the smoke test
const HUD_SIZE := Vector2(276, 324)

const ScreenShader := preload("res://shaders/psx_screen.gdshader")

# mouse in picture pixels, INF while it is elsewhere
var pointer := Vector2.INF
var pointer_down := false

# touches that began on the picture are followed when they leave it
var _fingers: Dictionary = {}
var _has_mouse := false


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	material = MaterialFactory.shader(ScreenShader, {})
	var picture: SubViewport = get_child(0)
	picture.msaa_3d = Viewport.MSAA_DISABLED
	picture.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	picture.handle_input_locally = false
	picture.snap_2d_transforms_to_pixel = true
	picture.snap_2d_vertices_to_pixel = true
	picture.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	get_parent_control().resized.connect(fit)
	get_viewport().size_changed.connect(fit)
	fit()


# buttons inside the picture live in its own pixel coordinates
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_child(0).push_input(event, true)
		return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		return
	var to_picture := get_global_transform().affine_inverse()
	var is_inside := get_global_rect().has_point(event.position)
	if event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		pointer = to_picture * event.position if is_inside else Vector2.INF
		pointer_down = event.button_mask & MOUSE_BUTTON_MASK_LEFT != 0
	var is_followed := _follows(event, is_inside)
	if is_followed or is_inside and not event is InputEventScreenDrag:
		get_child(0).push_input(event.xformed_by(to_picture), true)


# by itself the container hands every key on twice, which would pause and resume at once
func _propagate_input_event(event: InputEvent) -> bool:
	return not event is InputEventKey


func _follows(event: InputEvent, is_inside: bool) -> bool:
	if event is InputEventMouse:
		var had_mouse := _has_mouse
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_has_mouse = event.pressed and is_inside
		return had_mouse
	var had_finger: bool = event.index in _fingers
	if event is InputEventScreenTouch:
		if event.pressed and is_inside:
			_fingers[event.index] = true
		else:
			_fingers.erase(event.index)
	return had_finger


func fit() -> void:
	var ratio := window_ratio(self)
	var device := get_parent_control().size * ratio
	var pixel := pixel_size(device)
	size = (device / pixel).ceil()
	scale = Vector2.ONE * pixel / ratio


# device pixels per picture pixel. whole, except in windows too small for the menus
static func pixel_size(device: Vector2) -> float:
	var room := minf(device.x / HUD_SIZE.x, device.y / HUD_SIZE.y)
	if room < 1.0:
		return maxf(room, 0.1)
	return maxf(floorf(minf(room, device.x / MIN_PICTURE_WIDTH)), minf(floorf(room), 2.0))


# device pixels per canvas pixel
static func window_ratio(item: CanvasItem) -> float:
	# the headless window is a stub, tests get one device pixel per canvas pixel
	if DisplayServer.get_name() == "headless":
		return 1.0
	return maxf(DisplayServer.window_get_size().x / item.get_viewport_rect().size.x, 0.1)
