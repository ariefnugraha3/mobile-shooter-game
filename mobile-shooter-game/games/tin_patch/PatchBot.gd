class_name PatchBot
extends RefCounted

# plays behind the title screen and drives the marathon smoke test

var bolt_pace := 0.22
var aim_error := 0.04
var pump_margin := 0.25
var slip := 0.0

var wrench_tap := false
var patch_tap := false
var pump_hold := false

var _wait := 0.25
var _target_psi := 33.0
var _last_stage := TireShop.Stage.NONE


func reset() -> void:
	wrench_tap = false
	patch_tap = false
	pump_hold = false
	_wait = 0.25
	_last_stage = TireShop.Stage.NONE


func think(shop: TireShop, delta: float) -> void:
	wrench_tap = false
	patch_tap = false
	if shop.stage != _last_stage:
		_last_stage = shop.stage
		pump_hold = false
		_wait = randf_range(0.08, 0.18)
		if shop.stage == TireShop.Stage.PUMP:
			var span := shop.zone_max - shop.zone_min
			_target_psi = shop.zone_min + span * clampf(0.5 + randf_range(-pump_margin, pump_margin), 0.18, 0.82)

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
			if shop.freeze_left > 0.0:
				return
			var target := 0.5 + randf_range(-aim_error, aim_error)
			if absf(shop.cursor - target) <= maxf(shop.green_half * 0.65, 0.045):
				if randf() < slip:
					return
				patch_tap = true
		TireShop.Stage.PUMP:
			if shop.overpressure_left > 0.0:
				pump_hold = false
				return
			if not pump_hold:
				if shop.psi < _target_psi:
					pump_hold = true
			elif shop.psi >= _target_psi or shop.psi >= shop.zone_max - 0.6:
				pump_hold = false
