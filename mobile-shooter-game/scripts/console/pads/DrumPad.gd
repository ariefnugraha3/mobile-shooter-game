class_name DrumPad
extends ControlPad

# four drums side by side, each right below its lane in the picture, with live
# contracting timing rings and white-gold PERFECT rim flashes synced to the comb

signal struck(column: int)

const COLORS := [Color("dc4a38"), Color("3f86d8"), Color("f0bc34"), Color("46ab5c")]
const KEYS := [KEY_D, KEY_F, KEY_J, KEY_K]
const HEIGHT := 0.535
const APPROACH := 0.38
const FLASH_TIME := 0.24
const PERFECT_GOLD := Color("fff2a6")
const MISS_RED := Color("ff4438")

var drums: Array[DrumHead] = []

var _cues := CueOverlay.new()
var _deltas: Array[float] = [INF, INF, INF, INF]
var _perfect_at := Drumline.PERFECT_AT
var _good_at := Drumline.GOOD_AT
var _active := false
var _hit_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _hit_perfect: Array[bool] = [false, false, false, false]
var _miss_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]


class CueOverlay extends Control:
	var owner_pad: DrumPad

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if owner_pad == null:
			return
		var hoop_r := DrumHead.SIZE * 0.5 - 8.0
		var outer_r := DrumHead.SIZE * 0.5 - 1.0
		for i in owner_pad.drums.size():
			var drum := owner_pad.drums[i]
			var center := drum.get_rect().get_center()
			var base: Color = COLORS[i]
			# 1. Contracting approach ring & PERFECT bullseye glow
			if owner_pad._active:
				var dt := owner_pad._deltas[i]
				if dt <= APPROACH and dt >= -owner_pad._good_at:
					var adt := absf(dt)
					var in_perfect := adt <= owner_pad._perfect_at
					var in_good := adt <= owner_pad._good_at
					if dt > 0.0:
						var frac := clampf(dt / APPROACH, 0.0, 1.0)
						var ring_r := lerpf(hoop_r, outer_r + 12.0, frac)
						var ring_col := base.lerp(PERFECT_GOLD, (1.0 - frac) * 0.65)
						var ring_alpha := lerpf(0.95, 0.35, frac)
						draw_arc(center, ring_r, 0.0, TAU, 24, Color(ring_col, ring_alpha), lerpf(4.5, 2.5, frac), true)
					if in_perfect:
						# unmistakable bright white-gold bullseye flash right on the PERFECT beat
						draw_arc(center, hoop_r + 3.0, 0.0, TAU, 24, Color(PERFECT_GOLD, 0.45), 11.0, true)
						draw_arc(center, hoop_r, 0.0, TAU, 24, Color(PERFECT_GOLD, 0.98), 5.5, true)
						draw_circle(center, hoop_r - 16.0, Color(PERFECT_GOLD, 0.24), true, -1.0, false)
					elif in_good:
						draw_arc(center, hoop_r + 1.0, 0.0, TAU, 24, Color(base.lightened(0.28), 0.82), 4.5, true)
			# 2. Hit & miss burst feedback
			if owner_pad._hit_flash[i] > 0.0:
				var t := 1.0 - owner_pad._hit_flash[i] / FLASH_TIME
				var col := PERFECT_GOLD if owner_pad._hit_perfect[i] else base.lightened(0.25)
				var burst_r := lerpf(hoop_r, outer_r + 14.0, t)
				draw_arc(center, burst_r, 0.0, TAU, 24, Color(col, (1.0 - t) * 0.92), lerpf(6.0, 2.0, t), true)
			if owner_pad._miss_flash[i] > 0.0:
				var m := owner_pad._miss_flash[i] / FLASH_TIME
				draw_arc(center, hoop_r, 0.0, TAU, 24, Color(MISS_RED, m * 0.85), 5.0, true)


func _init() -> void:
	super()
	for i in KEYS.size():
		var drum := DrumHead.new(i, COLORS[i], KEYS[i])
		drum.struck.connect(func() -> void: struck.emit(i))
		drums.append(drum)
		parts.append(drum)
		add_child(drum)
	_cues.owner_pad = self
	add_child(_cues)
	resized.connect(_arrange)


func _process(delta: float) -> void:
	var dirty := false
	for i in drums.size():
		if _hit_flash[i] > 0.0:
			_hit_flash[i] = maxf(_hit_flash[i] - delta, 0.0)
			dirty = true
		if _miss_flash[i] > 0.0:
			_miss_flash[i] = maxf(_miss_flash[i] - delta, 0.0)
			dirty = true
	if dirty:
		_cues.queue_redraw()


func set_cues(deltas: Array[float], perfect_at: float, good_at: float) -> void:
	_active = true
	_perfect_at = perfect_at
	_good_at = good_at
	var any_near := false
	for i in mini(deltas.size(), 4):
		var d := deltas[i]
		if d <= APPROACH and d >= -good_at:
			any_near = true
		elif _deltas[i] <= APPROACH and _deltas[i] >= -good_at:
			any_near = true
		_deltas[i] = d
	if any_near:
		_cues.queue_redraw()


func clear_cues() -> void:
	var was := _active
	_active = false
	_deltas = [INF, INF, INF, INF]
	for i in 4:
		_hit_flash[i] = 0.0
		_miss_flash[i] = 0.0
	if was:
		_cues.queue_redraw()


func flash_hit(column: int, is_perfect: bool) -> void:
	if column < 0 or column >= 4:
		return
	_hit_flash[column] = FLASH_TIME
	_hit_perfect[column] = is_perfect
	_cues.queue_redraw()


func flash_miss(column: int) -> void:
	if column < 0 or column >= 4:
		return
	_miss_flash[column] = FLASH_TIME
	_cues.queue_redraw()


func paint(skin: Dictionary) -> void:
	drums[0].paint(skin.left)
	drums[1].paint(skin.left)
	drums[2].paint(skin.right)
	drums[3].paint(skin.right)


# a quarter of the deck belongs to each, nobody aims while looking up
func press(_index: int, at: Vector2) -> void:
	drums[clampi(int(at.x / size.x * drums.size()), 0, drums.size() - 1)].strike()


func _arrange() -> void:
	for i in drums.size():
		drums[i].position = Vector2(size.x * (i + 0.5) / drums.size(), size.y * HEIGHT) - drums[i].size * 0.5
	_cues.queue_redraw()
