class_name BakedRect
extends TextureRect

# renders a shader once per size and reuses the result, too costly to run every
# frame on a phone. identical small bakes share one SubViewport to keep FBO and
# VRAM count minimal on low-end mobile GPUs (Mali-400 / Adreno 308 / PowerVR).

const MAX_SHARED_DIM := 260.0
const MAX_IDLE_SHARED := 2

@export var shader: Shader
@export var opaque := false

var _uniforms: Dictionary = {}
var _target: SubViewport
var _source: ColorRect
var _shared_key := ""
var _dirty := true


class _CacheHost extends Node:
	# key -> { "vp": SubViewport, "refs": int, "used": int, "resumed": int }
	var entries: Dictionary = {}
	var stamp := 0

	func acquire(key: String, code: Shader, px_size: Vector2i, logical_size: Vector2, uniforms: Dictionary) -> SubViewport:
		stamp += 1
		if entries.has(key):
			var entry: Dictionary = entries[key]
			entry.refs = int(entry.refs) + 1
			entry.used = stamp
			return entry.vp as SubViewport
		var vp := SubViewport.new()
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.msaa_3d = Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		vp.size = px_size
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var src := ColorRect.new()
		src.size = Vector2(px_size)
		var params := uniforms.duplicate()
		params[&"size"] = logical_size
		src.material = MaterialFactory.shader(code, params)
		vp.add_child(src)
		add_child(vp)
		entries[key] = {"vp": vp, "refs": 1, "used": stamp, "resumed": -1}
		_evict_idle()
		return vp

	func release(key: String) -> void:
		if key == "" or not entries.has(key):
			return
		var entry: Dictionary = entries[key]
		entry.refs = maxi(int(entry.refs) - 1, 0)
		_evict_idle()

	func refresh_all_once() -> void:
		var frame := Engine.get_process_frames()
		for key: String in entries:
			var entry: Dictionary = entries[key]
			if int(entry.resumed) != frame:
				entry.resumed = frame
				var vp := entry.vp as SubViewport
				if is_instance_valid(vp):
					vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	func _evict_idle() -> void:
		var idle_keys: Array[String] = []
		for key: String in entries:
			if int(entries[key].refs) <= 0:
				idle_keys.append(key)
		while idle_keys.size() > MAX_IDLE_SHARED:
			var oldest_idx := 0
			var oldest_used: int = entries[idle_keys[0]].used
			for i in range(1, idle_keys.size()):
				var u: int = entries[idle_keys[i]].used
				if u < oldest_used:
					oldest_used = u
					oldest_idx = i
			var drop_key := idle_keys[oldest_idx]
			idle_keys.remove_at(oldest_idx)
			var vp := entries[drop_key].vp as SubViewport
			entries.erase(drop_key)
			if is_instance_valid(vp):
				vp.queue_free()


func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	if not opaque:
		# a transparent viewport already holds colour multiplied by alpha
		var blend := CanvasItemMaterial.new()
		blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		material = blend
	resized.connect(_request_bake)
	get_viewport().size_changed.connect(_request_bake)
	_request_bake()


func _exit_tree() -> void:
	_release_shared()


func set_uniforms(uniforms: Dictionary) -> void:
	_uniforms.merge(uniforms, true)
	if is_node_ready():
		if _target != null and _source != null:
			for key: StringName in uniforms:
				(_source.material as ShaderMaterial).set_shader_parameter(key, uniforms[key])
		_request_bake()


func rebake() -> void:
	if is_node_ready():
		_request_bake()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	if what == NOTIFICATION_VISIBILITY_CHANGED and _dirty and is_visible_in_tree():
		_bake()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		# the graphics context may have been dropped in the background
		var host := _get_cache_host(false)
		if host != null:
			host.refresh_all_once()
		if _target != null:
			_bake()


func _request_bake() -> void:
	_dirty = true
	if is_visible_in_tree():
		_bake()


func _bake() -> void:
	if size.x < 1.0 or size.y < 1.0 or shader == null:
		return
	_dirty = false
	var px_size := Vector2i((size * ConsoleLayout.render_scale(self)).ceil())
	px_size = Vector2i(maxi(px_size.x, 1), maxi(px_size.y, 1))

	if not opaque and size.x <= MAX_SHARED_DIM and size.y <= MAX_SHARED_DIM:
		var owner_root := _find_owner_root()
		if owner_root != null:
			if not owner_root.is_node_ready():
				_dirty = true
				call_deferred(&"_bake")
				return
			var host := _get_cache_host(true)
			if host != null:
				var key := _make_key(px_size)
				if key == _shared_key and texture != null:
					return
				var old_key := _shared_key
				_shared_key = key
				var vp := host.acquire(key, shader, px_size, size, _uniforms)
				texture = vp.get_texture()
				if old_key != "":
					host.release(old_key)
				if _target != null:
					_target.queue_free()
					_target = null
					_source = null
				return

	_release_shared()
	if _target == null:
		_target = SubViewport.new()
		_target.transparent_bg = not opaque
		_target.disable_3d = true
		_target.msaa_3d = Viewport.MSAA_DISABLED
		_target.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_target.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_source = ColorRect.new()
		_source.material = MaterialFactory.shader(shader, _uniforms)
		_target.add_child(_source)
		add_child(_target)
		texture = _target.get_texture()
	_target.size = px_size
	_source.size = Vector2(px_size)
	(_source.material as ShaderMaterial).set_shader_parameter(&"size", size)
	_target.render_target_update_mode = SubViewport.UPDATE_ONCE


func _release_shared() -> void:
	if _shared_key == "":
		return
	var host := _get_cache_host(false)
	if host != null:
		host.release(_shared_key)
	_shared_key = ""


func _find_owner_root() -> Node:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return null
	var owner_root: Node = self
	while owner_root.get_parent() != null and owner_root.get_parent() != tree.root:
		owner_root = owner_root.get_parent()
	return null if owner_root == self else owner_root


func _get_cache_host(create: bool) -> _CacheHost:
	var owner_root := _find_owner_root()
	if owner_root == null:
		return null
	var host := owner_root.get_node_or_null(^"__BakedCache") as _CacheHost
	if host == null and create and owner_root.is_node_ready():
		host = _CacheHost.new()
		host.name = &"__BakedCache"
		owner_root.add_child(host)
	return host


func _make_key(px_size: Vector2i) -> String:
	var parts: PackedStringArray = [
		shader.resource_path,
		"%dx%d" % [px_size.x, px_size.y],
		"%.1f,%.1f" % [size.x, size.y],
	]
	if not _uniforms.is_empty():
		var keys: Array = _uniforms.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		for k: Variant in keys:
			var v: Variant = _uniforms[k]
			var vs: String
			if v is Color:
				vs = (v as Color).to_html(true)
			elif v is float:
				vs = "%.4f" % float(v)
			elif v is Vector2:
				var vec := v as Vector2
				vs = "%.3f,%.3f" % [vec.x, vec.y]
			else:
				vs = str(v)
			parts.append("%s=%s" % [String(k), vs])
	return "|".join(parts)
