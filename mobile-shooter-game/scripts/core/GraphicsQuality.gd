class_name GraphicsQuality
extends RefCounted

# runtime graphics quality presets and hard mobile stability locks (GLES3 MSAA FBO guard)

enum Preset { AUTO, LOW, MEDIUM, HIGH }

const ALL: Array[Preset] = [Preset.AUTO, Preset.LOW, Preset.MEDIUM, Preset.HIGH]
const DEFAULT := Preset.AUTO

static var current: Preset = DEFAULT


static func is_mobile_platform() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")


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
	match clamp_preset(int(preset)):
		Preset.LOW:
			preset_scale = 0.75
		Preset.MEDIUM:
			preset_scale = 0.85
		Preset.HIGH:
			preset_scale = 1.0
		_:
			preset_scale = 0.85 if is_mobile else 1.0
	var scaled := (float(user_pct) / 100.0) * preset_scale
	if clamp_preset(int(preset)) == Preset.AUTO and is_mobile:
		scaled = minf(scaled, 0.85)
	return clampf(scaled, 0.5, 1.0)


static func particle_scale(preset := current, is_mobile := is_mobile_platform()) -> float:
	match clamp_preset(int(preset)):
		Preset.LOW:
			return 0.35
		Preset.MEDIUM:
			return 0.70
		Preset.HIGH:
			return 1.0
		_:
			return 0.75 if is_mobile else 1.0


static func active_particle_scale() -> float:
	return particle_scale(current)


static func shadows_enabled(preset := current, is_mobile := is_mobile_platform()) -> bool:
	return clamp_preset(int(preset)) == Preset.HIGH and not is_mobile


static func baked_scale_cap(preset := current, is_mobile := is_mobile_platform()) -> float:
	match clamp_preset(int(preset)):
		Preset.LOW:
			return 1.0
		Preset.MEDIUM:
			return 1.25
		Preset.HIGH:
			return 1.5
		_:
			return 1.25 if is_mobile else 1.5


static func active_baked_scale_cap() -> float:
	return baked_scale_cap(current)
