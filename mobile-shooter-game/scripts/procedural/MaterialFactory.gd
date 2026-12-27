class_name MaterialFactory
extends RefCounted

const GRAIN_SIZE := 64
const SurfaceShader := preload("res://shaders/psx_surface.gdshader")

static var _cache: Dictionary = {}


static func lit() -> ShaderMaterial:
	if not _cache.has("lit"):
		_cache["lit"] = shader(SurfaceShader, {&"grain": _grain()})
	return _cache["lit"]


# 64x64 texels in five tones, stored so that 2/3 leaves the vertex colour unchanged
static func _grain() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 1994
	noise.frequency = 0.09
	var patches := noise.get_seamless_image(GRAIN_SIZE, GRAIN_SIZE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1994
	var image := Image.create(GRAIN_SIZE, GRAIN_SIZE, false, Image.FORMAT_RGB8)
	for y in GRAIN_SIZE:
		for x in GRAIN_SIZE:
			var mixed := patches.get_pixel(x, y).r * 0.55 + rng.randf() * 0.45
			var tone := 0.53 + roundf(mixed * 4.0) / 4.0 * 0.27
			image.set_pixel(x, y, Color(tone, tone, tone))
	return ImageTexture.create_from_image(image)


static func unshaded_vertex() -> StandardMaterial3D:
	if not _cache.has("unshaded_vertex"):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		_cache["unshaded_vertex"] = mat
	return _cache["unshaded_vertex"]


static func unshaded(color: Color) -> StandardMaterial3D:
	var key := "unshaded_%s" % color.to_html()
	if not _cache.has(key):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		if color.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cache[key] = mat
	return _cache[key]


static func unshaded_backdrop() -> StandardMaterial3D:
	if not _cache.has("unshaded_backdrop"):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.disable_fog = true
		_cache["unshaded_backdrop"] = mat
	return _cache["unshaded_backdrop"]


# one of each shader a mesh can need, for drawing them ahead of time
static func all_kinds() -> Array[Material]:
	return [lit(), unshaded_vertex(), unshaded_backdrop(), unshaded(Color.WHITE), unshaded(Color(1, 1, 1, 0.5))]


# one instance per control, the uniforms differ
static func shader(code: Shader, uniforms: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = code
	for key: StringName in uniforms:
		mat.set_shader_parameter(key, uniforms[key])
	return mat


static func clear() -> void:
	_cache.clear()
