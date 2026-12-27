class_name BakedRect
extends TextureRect

# renders a shader once per size and reuses the result, too costly to run every
# frame on a phone. the shader needs a vec2 `size` uniform

@export var shader: Shader

var _uniforms: Dictionary = {}
var _target := SubViewport.new()
var _source := ColorRect.new()


func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	# a transparent viewport already holds colour multiplied by alpha
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material = blend

	_target.transparent_bg = true
	_target.disable_3d = true
	_target.msaa_3d = Viewport.MSAA_DISABLED
	_target.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_target.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_source.material = MaterialFactory.shader(shader, _uniforms)
	_target.add_child(_source)
	add_child(_target)
	texture = _target.get_texture()
	resized.connect(_bake)
	get_viewport().size_changed.connect(_bake)
	_bake()


func set_uniforms(uniforms: Dictionary) -> void:
	_uniforms.merge(uniforms, true)
	if is_node_ready():
		for key: StringName in uniforms:
			(_source.material as ShaderMaterial).set_shader_parameter(key, uniforms[key])
		_bake()


func rebake() -> void:
	if is_node_ready():
		_bake()


func _notification(what: int) -> void:
	# the graphics context may have been dropped in the background
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_bake()


func _bake() -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	_target.size = Vector2i((size * ConsoleLayout.render_scale(self)).ceil())
	_source.size = _target.size
	(_source.material as ShaderMaterial).set_shader_parameter(&"size", size)
	_target.render_target_update_mode = SubViewport.UPDATE_ONCE
