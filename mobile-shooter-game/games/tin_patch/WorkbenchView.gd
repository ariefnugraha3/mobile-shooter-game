class_name WorkbenchView
extends Node3D

# interactive foreground repair bench: regular wheel + bolts + clamp + pump, PLUS dynamic
# special repair rigs for all 10 absurd visitors (zero allocations mid-run)

const BENCH_POS := Vector3(0.0, -1.18, 1.05)
const WHEEL_POS := Vector3(-0.10, 0.02, 0.05)
const BOLT_RADIUS := 0.36
const MAX_BOLTS := 6

var _bench := MeshInstance3D.new()
var _wheel := Node3D.new()
var _tire := MeshInstance3D.new()
var _rim := MeshInstance3D.new()
var _bolts: Array[MeshInstance3D] = []
var _wrench := MeshInstance3D.new()
var _clamp := MeshInstance3D.new()
var _patch_spot := MeshInstance3D.new()
var _pump_body := MeshInstance3D.new()
var _pump_handle := MeshInstance3D.new()

# foreground special prop holder + 3 glowing UFO SIMON pad blocks
var _special_rig := Node3D.new()
var _special_mesh := MeshInstance3D.new()
var _simon_pads: Array[MeshInstance3D] = []
var _special_kind: int = -1

var _wrench_spin := 0.0
var _clamp_stamp := 0.0
var _pump_push := 0.0
var _special_pop := 0.0
var _shake := 0.0
var _time := 0.0


func _init() -> void:
	position = BENCH_POS
	_bench.mesh = PatchFactory.workbench()
	_bench.material_override = MaterialFactory.lit()
	add_child(_bench)

	_wheel.position = WHEEL_POS
	add_child(_wheel)

	_tire.mesh = PatchFactory.tire()
	_tire.material_override = MaterialFactory.lit()
	_wheel.add_child(_tire)

	_rim.mesh = PatchFactory.rim()
	_rim.material_override = MaterialFactory.lit()
	_wheel.add_child(_rim)

	for i in MAX_BOLTS:
		var nut := MeshInstance3D.new()
		nut.mesh = PatchFactory.bolt()
		nut.material_override = MaterialFactory.lit()
		nut.visible = false
		_wheel.add_child(nut)
		_bolts.append(nut)

	_wrench.mesh = PatchFactory.wrench()
	_wrench.material_override = MaterialFactory.lit()
	_wrench.visible = false
	_wheel.add_child(_wrench)

	_patch_spot.mesh = PatchFactory.patch_spot()
	_patch_spot.material_override = MaterialFactory.lit()
	_patch_spot.position = Vector3(0.0, 0.33, 0.35)
	_patch_spot.visible = false
	_wheel.add_child(_patch_spot)

	_clamp.mesh = PatchFactory.patch_clamp()
	_clamp.material_override = MaterialFactory.lit()
	_clamp.visible = false
	_wheel.add_child(_clamp)

	_special_rig.position = WHEEL_POS
	_special_rig.visible = false
	add_child(_special_rig)

	_special_mesh.material_override = MaterialFactory.lit()
	_special_rig.add_child(_special_mesh)

	var pad_colors := [Color("e25842"), Color("63d672"), Color("4aa8e0")]
	for i in 3:
		var pad_mi := MeshInstance3D.new()
		pad_mi.mesh = PatchFactory.simon_pad(pad_colors[i], "pad_%d" % i)
		pad_mi.material_override = MaterialFactory.unshaded_vertex()
		pad_mi.position = Vector3((i - 1) * 0.42, 0.33, 0.0)
		pad_mi.visible = false
		_special_rig.add_child(pad_mi)
		_simon_pads.append(pad_mi)

	_pump_body.mesh = PatchFactory.pump_body()
	_pump_body.material_override = MaterialFactory.lit()
	_pump_body.position = Vector3(1.55, 0.0, -0.05)
	add_child(_pump_body)

	_pump_handle.mesh = PatchFactory.pump_handle()
	_pump_handle.material_override = MaterialFactory.lit()
	_pump_handle.position = Vector3(1.55, 0.52, -0.05)
	add_child(_pump_handle)


func kick_wrench() -> void:
	_wrench_spin = 1.0


func kick_clamp() -> void:
	_clamp_stamp = 1.0


func kick_pump() -> void:
	_pump_push = 1.0


func kick_special() -> void:
	_special_pop = 1.0


func kick_error() -> void:
	_shake = 1.0


func show_shop(shop: TireShop, delta: float) -> void:
	_time += delta
	_wrench_spin = maxf(_wrench_spin - delta * 4.5, 0.0)
	_clamp_stamp = maxf(_clamp_stamp - delta * 4.0, 0.0)
	_pump_push = maxf(_pump_push - delta * 5.0, 0.0)
	_special_pop = maxf(_special_pop - delta * 5.2, 0.0)
	_shake = maxf(_shake - delta * 5.5, 0.0)

	var c := shop.active()
	var has_car := c != null and shop.stage != TireShop.Stage.NONE
	var is_special := has_car and shop.is_special_stage()
	_wheel.visible = has_car and not is_special
	_special_rig.visible = is_special
	var jitter := sin(_time * 55.0) * _shake * 0.08
	_wheel.position = WHEEL_POS + Vector3(jitter, 0.0, 0.0)
	_special_rig.position = WHEEL_POS + Vector3(jitter, 0.0, 0.0)

	if not has_car:
		_wrench.visible = false
		_clamp.visible = false
		_patch_spot.visible = false
		_pump_handle.position.y = lerpf(_pump_handle.position.y, 0.58, 1.0 - exp(-delta * 10.0))
		return

	if is_special:
		_show_special(shop, c.kind, delta)
		return

	# regular 3-stage wheel display
	var is_bolts := shop.stage == TireShop.Stage.BOLTS
	for i in MAX_BOLTS:
		var nut := _bolts[i]
		var remaining := is_bolts and i >= shop.bolts_done and i < shop.bolts_total
		nut.visible = remaining
		if remaining:
			var angle := -PI * 0.5 + TAU * float(i) / float(maxi(shop.bolts_total, 1))
			nut.position = Vector3(cos(angle) * BOLT_RADIUS, 0.27, sin(angle) * BOLT_RADIUS)
			nut.scale = Vector3.ONE * (1.25 if i == shop.bolts_done else 1.0)

	_wrench.visible = is_bolts and shop.bolts_done < shop.bolts_total
	if _wrench.visible:
		var angle := -PI * 0.5 + TAU * float(shop.bolts_done) / float(maxi(shop.bolts_total, 1))
		_wrench.position = Vector3(cos(angle) * BOLT_RADIUS, 0.36 + _wrench_spin * 0.14, sin(angle) * BOLT_RADIUS)
		_wrench.rotation.y = _time * 1.4 + _wrench_spin * TAU

	var is_patch := shop.stage == TireShop.Stage.PATCH
	_patch_spot.visible = is_patch or shop.stage == TireShop.Stage.PUMP
	_clamp.visible = is_patch
	if is_patch:
		var sweep_x := (shop.cursor - 0.5) * 1.45
		var drop := 0.34 if _clamp_stamp > 0.1 else (0.50 + sin(_time * 8.0) * 0.03)
		_clamp.position = Vector3(sweep_x, drop, 0.35)

	var inflate := 0.62
	if is_bolts:
		inflate = 0.72
	elif is_patch:
		inflate = 0.64
	elif shop.stage == TireShop.Stage.PUMP:
		var ratio := shop.psi_ratio()
		inflate = lerpf(0.60, 1.12, ratio)
		if shop.overpressure_left > 0.0:
			inflate = 0.54
	var width_scale := lerpf(1.06, 0.96, clampf((inflate - 0.60) / 0.52, 0.0, 1.0))
	_tire.scale = _tire.scale.lerp(Vector3(width_scale, inflate, width_scale), 1.0 - exp(-delta * 14.0))

	var handle_y := 0.34 if (shop.stage == TireShop.Stage.PUMP and (shop.is_pumping or _pump_push > 0.1)) else 0.60
	if shop.stage == TireShop.Stage.PUMP and shop.is_pumping:
		handle_y = 0.42 + sin(_time * 24.0) * 0.14
	_pump_handle.position.y = lerpf(_pump_handle.position.y, handle_y, 1.0 - exp(-delta * 18.0))


func _show_special(shop: TireShop, kind: Vehicles.Kind, delta: float) -> void:
	if _special_kind != int(kind):
		_special_kind = int(kind)
		_special_mesh.mesh = PatchFactory.special_bench(kind)
		_special_mesh.rotation = Vector3.ZERO
		_special_mesh.scale = Vector3.ONE

	# playful squash-and-stretch pop on every tap / action
	var pop := 1.0 + _special_pop * 0.16
	var target_scale := Vector3(pop, 1.0 / sqrt(pop), pop)
	if shop.special_action == Vehicles.Action.FILL or shop.special_action == Vehicles.Action.HOLD_ZONE:
		var lift := 1.0 + shop.special_fill * 0.20
		target_scale = Vector3(pop, lift, pop)
	_special_mesh.scale = _special_mesh.scale.lerp(target_scale, 1.0 - exp(-delta * 18.0))

	# spin rotor/propeller rigs or rock alternate rigs left-right!
	if kind == Vehicles.Kind.HELI or kind == Vehicles.Kind.PLANE:
		_special_mesh.rotation.y += delta * (6.0 + shop.special_fill * 18.0 + _special_pop * 12.0)
	elif shop.special_action == Vehicles.Action.ALTERNATE:
		var lean := -0.14 if shop.special_expect == 0 else 0.14
		_special_mesh.rotation.z = lerpf(_special_mesh.rotation.z, lean, 1.0 - exp(-delta * 14.0))
		_special_mesh.rotation.y = lerpf(_special_mesh.rotation.y, 0.0, 1.0 - exp(-delta * 10.0))
	else:
		_special_mesh.rotation.z = lerpf(_special_mesh.rotation.z, 0.0, 1.0 - exp(-delta * 12.0))
		_special_mesh.rotation.y = lerpf(_special_mesh.rotation.y, sin(_time * 2.4) * 0.12, 1.0 - exp(-delta * 8.0))

	# glowing 3-pad UFO SIMON console
	var show_pads := kind == Vehicles.Kind.UFO and shop.special_action == Vehicles.Action.SIMON
	for i in 3:
		var pad_mi := _simon_pads[i]
		pad_mi.visible = show_pads
		if show_pads:
			var lit := shop.simon_show == i
			pad_mi.position.y = 0.44 if lit else 0.33
			pad_mi.scale = Vector3.ONE * (1.28 if lit else 0.92)

	# air pump also pumps visually for FILL / HOLD_ZONE stages!
	var pumping_special := shop.special_action in [Vehicles.Action.FILL, Vehicles.Action.HOLD_ZONE] and (shop.is_pumping or _pump_push > 0.1)
	var handle_y := 0.42 + sin(_time * 24.0) * 0.14 if pumping_special else 0.60
	_pump_handle.position.y = lerpf(_pump_handle.position.y, handle_y, 1.0 - exp(-delta * 18.0))
