class_name PatchBot
extends RefCounted

# plays behind the title screen and drives the marathon smoke test across regular + special vehicles

var bolt_pace := 0.22
var aim_error := 0.04
var pump_margin := 0.25
var slip := 0.0

var wrench_tap := false
var patch_tap := false
var pump_tap := false
var pump_hold := false

var _wait := 0.25
var _target_psi := 33.0
var _target_fill := 0.72
var _last_stage := TireShop.Stage.NONE


func reset() -> void:
	wrench_tap = false
	patch_tap = false
	pump_tap = false
	pump_hold = false
	_wait = 0.25
	_last_stage = TireShop.Stage.NONE


func think(shop: TireShop, delta: float) -> void:
	wrench_tap = false
	patch_tap = false
	pump_tap = false
	if shop.stage != _last_stage:
		_last_stage = shop.stage
		pump_hold = false
		_wait = randf_range(0.08, 0.16)
		if shop.stage == TireShop.Stage.PUMP:
			var span := shop.zone_max - shop.zone_min
			_target_psi = shop.zone_min + span * clampf(0.5 + randf_range(-pump_margin, pump_margin), 0.18, 0.82)
		elif shop.is_special_stage() and shop.special_action == Vehicles.Action.HOLD_ZONE:
			var span := shop.special_zone_max - shop.special_zone_min
			_target_fill = shop.special_zone_min + span * clampf(0.5 + randf_range(-pump_margin, pump_margin), 0.20, 0.80)

	match shop.stage:
		TireShop.Stage.NONE:
			pump_hold = false
		TireShop.Stage.BOLTS:
			pump_hold = false
			if shop.lock_left > 0.0:
				return
			_wait -= delta
			if _wait <= 0.0:
				wrench_tap = true
				_wait = bolt_pace * randf_range(0.75, 1.25)
		TireShop.Stage.PATCH:
			pump_hold = false
			_aim_timing(shop)
		TireShop.Stage.PUMP:
			if shop.overpressure_left > 0.0:
				pump_hold = false
				return
			if not pump_hold:
				if shop.psi < _target_psi:
					pump_hold = true
			elif shop.psi >= _target_psi or shop.psi >= shop.zone_max - 0.6:
				pump_hold = false
		TireShop.Stage.SPECIAL_1, TireShop.Stage.SPECIAL_2:
			_think_special(shop, delta)


func _aim_timing(shop: TireShop) -> void:
	if shop.freeze_left > 0.0:
		return
	var target := 0.5 + randf_range(-aim_error, aim_error)
	if absf(shop.cursor - target) <= maxf(shop.green_half * 0.65, 0.045):
		if randf() < slip:
			return
		patch_tap = true


func _think_special(shop: TireShop, delta: float) -> void:
	if shop.lock_left > 0.0:
		pump_hold = false
		return
	match shop.special_action:
		Vehicles.Action.TAP_LEFT:
			pump_hold = false
			_wait -= delta
			if _wait <= 0.0:
				wrench_tap = true
				_wait = bolt_pace * randf_range(0.75, 1.2)
		Vehicles.Action.TAP_MID:
			pump_hold = false
			_wait -= delta
			if _wait <= 0.0:
				patch_tap = true
				_wait = bolt_pace * randf_range(0.75, 1.2)
		Vehicles.Action.TIMING:
			pump_hold = false
			_aim_timing(shop)
		Vehicles.Action.ALTERNATE:
			pump_hold = false
			_wait -= delta
			if _wait <= 0.0:
				if shop.special_expect == 0:
					wrench_tap = true
				else:
					pump_tap = true
				_wait = bolt_pace * randf_range(0.70, 1.15)
		Vehicles.Action.HOLD_ZONE:
			if shop.overpressure_left > 0.0:
				pump_hold = false
				return
			if not pump_hold:
				if shop.special_fill < _target_fill:
					pump_hold = true
			elif shop.special_fill >= _target_fill or shop.special_fill >= shop.special_zone_max - 0.02:
				pump_hold = false
		Vehicles.Action.FILL:
			pump_hold = true
		Vehicles.Action.SIMON:
			pump_hold = false
			if shop.simon_demo_left > 0.0:
				return
			_wait -= delta
			if _wait <= 0.0 and shop.special_done < shop.simon_seq.size():
				var btn: int = shop.simon_seq[shop.special_done]
				if btn == 0:
					wrench_tap = true
				elif btn == 1:
					patch_tap = true
				else:
					pump_tap = true
				_wait = bolt_pace * randf_range(0.85, 1.25)
