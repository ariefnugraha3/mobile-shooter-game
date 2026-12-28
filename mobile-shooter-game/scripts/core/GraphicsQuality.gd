class_name GraphicsQuality
extends RefCounted

# runtime graphics quality presets, low-end potato-phone auto-detection, and hard mobile
# stability locks (GLES3 MSAA FBO guard)

enum Preset { AUTO, LOW, MEDIUM, HIGH }

const ALL: Array[Preset] = [Preset.AUTO, Preset.LOW, Preset.MEDIUM, Preset.HIGH]
const DEFAULT := Preset.AUTO

# legacy & ultra-budget mobile GPU substrings (Mali-400/T-series/G31/G52, PowerVR, Adreno 3xx-5xx/610)
const LOW_END_GPU_TOKENS: PackedStringArray = [
	"mali-400", "mali-450", "mali-t6", "mali-t7", "mali-t8", "mali-g31", "mali-g51", "mali-g52",
	"powervr", "img ", "rogue", "adreno (tm) 3", "adreno (tm) 4", "adreno (tm) 50", "adreno (tm) 51",
	"adreno 3", "adreno 4", "adreno 50", "adreno 51", "adreno (tm) 610", "adreno 610",
	"vivante", "tegra 3", "tegra 4", "swiftshader", "llvmpipe",
]

static var current: Preset = DEFAULT
static var _low_end_checked := false
static var _low_end_cached := false


static func is_mobile_platform() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")


static func is_low_end_gpu_name(adapter_name: String) -> bool:
	var lower := adapter_name.to_lower()
	if lower.is_empty():
		return false
	for token in LOW_END_GPU_TOKENS:
		if lower.contains(token):
			return true
	return false


# detects budget / entry-level Android phones (<= 4 cores or entry-level Mali/PowerVR/Adreno GPUs)
static func is_low_end_device(is_mobile := is_mobile_platform()) -> bool:
	if not is_mobile:
		return false
	if not _low_end_checked:
		_low_end_checked = true
		var cores := OS.get_processor_count()
		var gpu := ""
		if DisplayServer.get_name() != "headless":
			gpu = RenderingServer.get_video_adapter_name()
		_low_end_cached = (cores > 0 and cores <= 4) or is_low_end_gpu_name(gpu)
	return _low_end_cached


static func clamp_preset(value: int) -> Preset:
	return clampi(value, int(Preset.AUTO), int(Preset.HIGH)) as Preset


static func next_preset(preset := current) -> Preset:
	return clamp_preset((int(preset) + 1) % ALL.size())


static func label_key(preset := current) -> StringName:
	match clamp_preset(int(preset)):
		Preset.LOW:
			return &"quality_low"
		Preset.MEDIUM:
			return &"quality_medium"
		Preset.HIGH:
			return &"quality_high"
		_:
			return &"quality_auto"


# mobile platforms MUST always stay MSAA_DISABLED to avoid the GLES3 glGenFramebuffers FBO leak
static func effective_msaa_3d(preset_msaa: int, is_mobile := is_mobile_platform()) -> Viewport.MSAA:
	if is_mobile or OS.has_feature("web"):
		return Viewport.MSAA_DISABLED
	match clampi(preset_msaa, 0, 2):
		1:
			return Viewport.MSAA_2X
		2:
			return Viewport.MSAA_4X
		_:
			return Viewport.MSAA_DISABLED


# lowers 3D fragment cost on low-end mobile GPUs while keeping 2D HUD/UI at full native sharpness
static func effective_resolution_scale(preset := current, is_mobile := is_mobile_platform(), user_pct := 100) -> float:
	var preset_scale := 1.0
	var low_end := is_low_end_device(is_mobile)
	match clamp_preset(int(preset)):
		Preset.LOW:
			preset_scale = 0.70 if is_mobile else 0.75
		Preset.MEDIUM:
			preset_scale = 0.85
		Preset.HIGH:
			preset_scale = 1.0
		_:
			preset_scale = (0.75 if low_end else 0.85) if is_mobile else 1.0
	var scaled := (float(user_pct) / 100.0) * preset_scale
	if clamp_preset(int(preset)) == Preset.AUTO and is_mobile:
		scaled = minf(scaled, 0.75 if low_end else 0.85)
	return clampf(scaled, 0.5, 1.0)


static func particle_scale(preset := current, is_mobile := is_mobile_platform()) -> float:
	match clamp_preset(int(preset)):
		Preset.LOW:
			return 0.25 if is_mobile else 0.35
		Preset.MEDIUM:
			return 0.65
		Preset.HIGH:
			return 1.0
		_:
			if not is_mobile:
				return 1.0
			return 0.35 if is_low_end_device(true) else 0.55


static func active_particle_scale() -> float:
	return particle_scale(current)


static func shadows_enabled(preset := current, is_mobile := is_mobile_platform()) -> bool:
	return clamp_preset(int(preset)) == Preset.HIGH and not is_mobile


static func baked_scale_cap(preset := current, is_mobile := is_mobile_platform()) -> float:
	match clamp_preset(int(preset)):
		Preset.LOW:
			return 0.75 if is_mobile else 1.0
		Preset.MEDIUM:
			return 1.0 if is_mobile else 1.25
		Preset.HIGH:
			return 1.25 if is_mobile else 1.5
		_:
			if not is_mobile:
				return 1.5
			return 0.75 if is_low_end_device(true) else 1.0


static func active_baked_scale_cap() -> float:
	return baked_scale_cap(current)


# prevents physics spiral-of-death when a potato phone dips momentarily
static func max_physics_steps(preset := current, is_mobile := is_mobile_platform()) -> int:
	if clamp_preset(int(preset)) == Preset.LOW or is_low_end_device(is_mobile):
		return 2
	return 3 if is_mobile else 4
