class_name PartKey
extends Control

# a big key with the picture of a part on its cap. only its place changes when it goes down

signal tapped

const DEPTH := 7.0
const TRAVEL_SPEED := 12.0
const RIM := 7.0
const CREAM := Color("efe8d6")
const OUTLINE := Color("26282d")

const TileShader := preload("res://shaders/tile.gdshader")

var part: Parts.Kind
var key: Key

var _holders: Dictionary = {}
var _push := 0.0
var _was_down := false
var _well := BakedRect.new()
var _cap := BakedRect.new()
var _art := Art.new()


class Art extends Control:
	var part: Parts.Kind

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# shared with order tickets so buttons and orders always match 1:1
	func _draw() -> void:
		Parts.draw_icon(self, part, size * 0.5, size)


func _init(kind := Parts.Kind.NUT, shortcut := KEY_NONE) -> void:
	part = kind
	key = shortcut
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer: BakedRect in [_well, _cap]:
		layer.shader = TileShader
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_well.set_uniforms({&"is_well": true})
	_cap.set_uniforms({&"corner": 14.0})
	_art.part = kind
	_cap.add_child(_art)


func _process(delta: float) -> void:
	var is_down := Input.is_physical_key_pressed(key)
	if is_down != _was_down:
		_was_down = is_down
		hold(PadButton.KEYBOARD, is_down)
	var target := float(not _holders.is_empty())
	if _push != target:
		_push = move_toward(_push, target, delta * TRAVEL_SPEED)
		_sink()


func paint(shell: Color) -> void:
	_well.set_uniforms({&"color": shell})
	_cap.set_uniforms({&"color": shell.lerp(CREAM, 0.88)})


# goes down at once, so that a quick tap can be seen
func hold(index: int, held: bool) -> void:
	if held and not _holders.has(index):
		_holders[index] = true
		_push = 1.0
		_sink()
		tapped.emit()
	elif not held:
		_holders.erase(index)


func release() -> void:
	_holders.clear()


func _sink() -> void:
	_cap.position = Vector2(RIM, RIM - DEPTH * (1.0 - _push))
	_cap.self_modulate = Color.WHITE.darkened(0.16 * _push)


# children don't hear of a new size before they are in the tree, so it is told directly
func fit(area: Vector2) -> void:
	size = area
	pivot_offset = size * 0.5
	_well.size = size
	_cap.size = size - Vector2.ONE * RIM * 2.0
	_sink()
	_art.queue_redraw()
