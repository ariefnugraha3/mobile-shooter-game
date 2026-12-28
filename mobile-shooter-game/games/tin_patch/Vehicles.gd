class_name Vehicles
extends RefCounted

# 17 roadside customers: 7 everyday Indonesian vehicles (3-stage tire repair) +
# 10 absurd special visitors (2-stage quirky fixes driven by TirePad's 3 buttons)

enum Kind {
	ONTHEL, MATIC, OJOL, SEDAN, ANGKOT, TRUCK, VIP,
	TRAIN, HELI, DRONE, PLANE, SHIP, TANK, DOZER, FORKLIFT, BARROW, UFO,
}

enum Action {
	NONE,
	TAP_LEFT,   # tap WRENCH N times (spikes, tracks, rocks, nails)
	TAP_MID,    # tap PATCH N times (duct tape, hull leaks)
	TIMING,     # bouncing bar, tap PATCH in green/gold band
	ALTERNATE,  # alternate WRENCH <-> PUMP N times (tail, crank, mud scrub, alien wires)
	HOLD_ZONE,  # hold PUMP into green zone and release (plane takeoff throttle)
	FILL,       # tap or hold PUMP to 100% (bail ship, yank tank cork, hoist forklift)
	SIMON,      # repeat 3-button code across WRENCH/PATCH/PUMP (UFO signal)
}

const REGULAR: Array[Kind] = [
	Kind.ONTHEL, Kind.MATIC, Kind.OJOL, Kind.SEDAN, Kind.ANGKOT, Kind.TRUCK, Kind.VIP,
]

const SPECIAL: Array[Kind] = [
	Kind.TRAIN, Kind.HELI, Kind.DRONE, Kind.PLANE, Kind.SHIP,
	Kind.TANK, Kind.DOZER, Kind.FORKLIFT, Kind.BARROW, Kind.UFO,
]

const SPECS := {
	# --- 7 regular tire-repair vehicles ---
	Kind.ONTHEL: {
		"name": "BIKE", "banner": "", "is_special": false,
		"bolts": 0, "sweep": 0.78, "patience": 20.0, "points": 60,
		"unlock": 0, "weight": 20.0, "pump_scale": 1.05, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"click", "depart_sfx": &"ding",
		"body": Color("3d7a66"), "trim": Color("2a2c32"), "accent": Color("d8a642"),
	},
	Kind.MATIC: {
		"name": "SCOOTER", "banner": "", "is_special": false,
		"bolts": 2, "sweep": 0.92, "patience": 17.5, "points": 90,
		"unlock": 0, "weight": 30.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"click", "depart_sfx": &"ding",
		"body": Color("c45440"), "trim": Color("32363e"), "accent": Color("e5d8b8"),
	},
	Kind.OJOL: {
		"name": "COURIER", "banner": "", "is_special": false,
		"bolts": 2, "sweep": 1.06, "patience": 13.5, "points": 110,
		"unlock": 2, "weight": 22.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": true,
		"hover_y": 0.0, "arrive_sfx": &"click", "depart_sfx": &"ding",
		"body": Color("389852"), "trim": Color("262a2e"), "accent": Color("f0c43a"),
	},
	Kind.SEDAN: {
		"name": "SEDAN", "banner": "", "is_special": false,
		"bolts": 4, "sweep": 1.12, "patience": 16.5, "points": 130,
		"unlock": 4, "weight": 18.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"click", "depart_sfx": &"ding",
		"body": Color("4872a8"), "trim": Color("30343c"), "accent": Color("d8e0e6"),
	},
	Kind.ANGKOT: {
		"name": "MINIBUS", "banner": "", "is_special": false,
		"bolts": 4, "sweep": 1.22, "patience": 14.5, "points": 150,
		"unlock": 7, "weight": 16.0, "pump_scale": 0.95, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"click", "depart_sfx": &"ding",
		"body": Color("3895a8"), "trim": Color("2d3840"), "accent": Color("e8c448"),
	},
	Kind.TRUCK: {
		"name": "TRUCK", "banner": "", "is_special": false,
		"bolts": 6, "sweep": 1.28, "patience": 19.5, "points": 190,
		"unlock": 11, "weight": 14.0, "pump_scale": 0.85, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"click", "depart_sfx": &"ding",
		"body": Color("cc8c2c"), "trim": Color("5a4430"), "accent": Color("d8d0be"),
	},
	Kind.VIP: {
		"name": "VIP CAR", "banner": "", "is_special": false,
		"bolts": 4, "sweep": 1.40, "patience": 12.5, "points": 250,
		"unlock": 15, "weight": 12.0, "pump_scale": 0.90, "vip_penalty": 2.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"click", "depart_sfx": &"ding",
		"body": Color("2a2d36"), "trim": Color("1a1c22"), "accent": Color("e8b83a"),
	},

	# --- 10 absurd special visitors (2-stage quirky fixes) ---
	Kind.BARROW: {
		"name": "CART", "banner": "WHEELBARROW!", "is_special": true,
		"bolts": 0, "sweep": 0.95, "patience": 17.5, "points": 135,
		"unlock": 3, "weight": 7.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"tock", "depart_sfx": &"plop",
		"body": Color("c96b35"), "trim": Color("5e432e"), "accent": Color("b8bcc2"),
		"stage_a": {"action": Action.TAP_LEFT, "target": 3, "label": "NAILS", "verb": "PULLED!"},
		"stage_b": {"action": Action.TIMING, "target": 1, "label": "CEMENT", "verb": "TOSSED!"},
	},
	Kind.DRONE: {
		"name": "DRONE", "banner": "COD DRONE!", "is_special": true,
		"bolts": 0, "sweep": 1.00, "patience": 16.5, "points": 145,
		"unlock": 5, "weight": 7.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 1.05, "arrive_sfx": &"servo", "depart_sfx": &"pass",
		"body": Color("4f8c68"), "trim": Color("2d3238"), "accent": Color("d6a45c"),
		"stage_a": {"action": Action.TAP_MID, "target": 3, "label": "TAPE", "verb": "TAPED!"},
		"stage_b": {"action": Action.TIMING, "target": 1, "label": "PARCEL", "verb": "LOCKED!"},
	},
	Kind.TRAIN: {
		"name": "TRAIN", "banner": "STRAY TRAIN!", "is_special": true,
		"bolts": 0, "sweep": 1.06, "patience": 17.5, "points": 175,
		"unlock": 6, "weight": 6.5, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"chuff", "depart_sfx": &"toot",
		"body": Color("c44c38"), "trim": Color("282c34"), "accent": Color("e6b840"),
		"stage_a": {"action": Action.TAP_LEFT, "target": 3, "label": "SPIKES", "verb": "CLANG!"},
		"stage_b": {"action": Action.TIMING, "target": 1, "label": "STEAM", "verb": "TOOT!"},
	},
	Kind.HELI: {
		"name": "HELI", "banner": "BOSS HELI!", "is_special": true,
		"bolts": 0, "sweep": 1.12, "patience": 17.0, "points": 200,
		"unlock": 8, "weight": 6.5, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 1.32, "arrive_sfx": &"bop", "depart_sfx": &"wind",
		"body": Color("d89638"), "trim": Color("2e343c"), "accent": Color("e8e2d0"),
		"stage_a": {"action": Action.TIMING, "target": 1, "label": "ROTOR", "verb": "TIGHT!"},
		"stage_b": {"action": Action.ALTERNATE, "target": 4, "label": "TAIL", "verb": "STEADY!"},
	},
	Kind.SHIP: {
		"name": "SHIP", "banner": "STRAY SHIP!", "is_special": true,
		"bolts": 0, "sweep": 1.08, "patience": 18.0, "points": 210,
		"unlock": 9, "weight": 6.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.12, "arrive_sfx": &"gong", "depart_sfx": &"splash",
		"body": Color("3a7ea8"), "trim": Color("c84838"), "accent": Color("e8e2d4"),
		"stage_a": {"action": Action.TAP_MID, "target": 3, "label": "LEAKS", "verb": "PLUGGED!"},
		"stage_b": {"action": Action.FILL, "target": 1, "label": "BAIL", "verb": "DRY!"},
	},
	Kind.FORKLIFT: {
		"name": "FORKLIFT", "banner": "FORKLIFT!", "is_special": true,
		"bolts": 0, "sweep": 1.08, "patience": 17.5, "points": 180,
		"unlock": 10, "weight": 6.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"clack", "depart_sfx": &"latch",
		"body": Color("d8642c"), "trim": Color("2c3036"), "accent": Color("d4b072"),
		"stage_a": {"action": Action.TIMING, "target": 1, "label": "CRATES", "verb": "STACKED!"},
		"stage_b": {"action": Action.FILL, "target": 1, "label": "HOIST", "verb": "LIFTED!"},
	},
	Kind.PLANE: {
		"name": "PLANE", "banner": "STUCK PLANE!", "is_special": true,
		"bolts": 0, "sweep": 1.16, "patience": 18.0, "points": 220,
		"unlock": 12, "weight": 6.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 1.24, "arrive_sfx": &"pass", "depart_sfx": &"cast",
		"body": Color("d46b50"), "trim": Color("e2dcd0"), "accent": Color("3b5e82"),
		"stage_a": {"action": Action.ALTERNATE, "target": 4, "label": "CRANK", "verb": "VROOM!"},
		"stage_b": {"action": Action.HOLD_ZONE, "target": 1, "label": "TAKEOFF", "verb": "FLYING!"},
	},
	Kind.TANK: {
		"name": "TANK", "banner": "STRAY TANK!", "is_special": true,
		"bolts": 0, "sweep": 1.14, "patience": 18.5, "points": 240,
		"unlock": 13, "weight": 6.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"ram", "depart_sfx": &"thud",
		"body": Color("587246"), "trim": Color("32382c"), "accent": Color("cc3c30"),
		"stage_a": {"action": Action.TAP_LEFT, "target": 4, "label": "TRACKS", "verb": "LINKED!"},
		"stage_b": {"action": Action.FILL, "target": 1, "label": "CORK", "verb": "POP!"},
	},
	Kind.DOZER: {
		"name": "DOZER", "banner": "WILD DOZER!", "is_special": true,
		"bolts": 0, "sweep": 1.12, "patience": 18.0, "points": 225,
		"unlock": 14, "weight": 6.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 0.0, "arrive_sfx": &"thud", "depart_sfx": &"clank",
		"body": Color("d89e28"), "trim": Color("36322c"), "accent": Color("8e6844"),
		"stage_a": {"action": Action.ALTERNATE, "target": 4, "label": "MUD", "verb": "CLEAN!"},
		"stage_b": {"action": Action.TAP_LEFT, "target": 3, "label": "ROCKS", "verb": "SMASH!"},
	},
	Kind.UFO: {
		"name": "UFO", "banner": "STRAY UFO!", "is_special": true,
		"bolts": 0, "sweep": 1.18, "patience": 19.0, "points": 265,
		"unlock": 16, "weight": 5.5, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"hover_y": 1.18, "arrive_sfx": &"boing", "depart_sfx": &"ring",
		"body": Color("6858be"), "trim": Color("9aa6b4"), "accent": Color("5ed87a"),
		"stage_a": {"action": Action.ALTERNATE, "target": 4, "label": "WIRES", "verb": "WIRED!"},
		"stage_b": {"action": Action.SIMON, "target": 3, "label": "SIGNAL", "verb": "BEAMED!"},
	},
}


static func is_special(kind: Kind) -> bool:
	return bool(SPECS[kind].is_special)


static func pick(seen: int) -> Kind:
	# give every vehicle class (regular & absurd special!) a guaranteed debut on its milestone
	for k: Kind in Kind.values():
		var unlock := int(SPECS[k].unlock)
		if unlock > 0 and seen == unlock:
			return k
	var total := 0.0
	var choices: Array[Kind] = []
	for k: Kind in Kind.values():
		if seen >= int(SPECS[k].unlock):
			choices.append(k)
			total += float(SPECS[k].weight)
	var roll := randf() * total
	for k in choices:
		roll -= float(SPECS[k].weight)
		if roll <= 0.0:
			return k
	return Kind.MATIC
