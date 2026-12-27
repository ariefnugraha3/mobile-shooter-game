class_name Vehicles
extends RefCounted

# seven roadside customers for the tire shop, each with its own silhouette and quirks

enum Kind { ONTHEL, MATIC, OJOL, SEDAN, ANGKOT, TRUCK, VIP }

const SPECS := {
	Kind.ONTHEL: {
		"name": "BIKE", "bolts": 0, "sweep": 0.78, "patience": 20.0, "points": 60,
		"unlock": 0, "weight": 22.0, "pump_scale": 1.05, "vip_penalty": 0.0, "ojol_tip": false,
		"body": Color("3d7a66"), "trim": Color("2a2c32"), "accent": Color("d8a642"),
	},
	Kind.MATIC: {
		"name": "SCOOTER", "bolts": 2, "sweep": 0.92, "patience": 17.5, "points": 90,
		"unlock": 0, "weight": 34.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"body": Color("c45440"), "trim": Color("32363e"), "accent": Color("e5d8b8"),
	},
	Kind.OJOL: {
		"name": "COURIER", "bolts": 2, "sweep": 1.06, "patience": 13.5, "points": 110,
		"unlock": 2, "weight": 24.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": true,
		"body": Color("389852"), "trim": Color("262a2e"), "accent": Color("f0c43a"),
	},
	Kind.SEDAN: {
		"name": "SEDAN", "bolts": 4, "sweep": 1.12, "patience": 16.5, "points": 130,
		"unlock": 4, "weight": 20.0, "pump_scale": 1.0, "vip_penalty": 0.0, "ojol_tip": false,
		"body": Color("4872a8"), "trim": Color("30343c"), "accent": Color("d8e0e6"),
	},
	Kind.ANGKOT: {
		"name": "MINIBUS", "bolts": 4, "sweep": 1.22, "patience": 14.5, "points": 150,
		"unlock": 6, "weight": 18.0, "pump_scale": 0.95, "vip_penalty": 0.0, "ojol_tip": false,
		"body": Color("3895a8"), "trim": Color("2d3840"), "accent": Color("e8c448"),
	},
	Kind.TRUCK: {
		"name": "TRUCK", "bolts": 6, "sweep": 1.28, "patience": 19.5, "points": 190,
		"unlock": 9, "weight": 16.0, "pump_scale": 0.85, "vip_penalty": 0.0, "ojol_tip": false,
		"body": Color("cc8c2c"), "trim": Color("5a4430"), "accent": Color("d8d0be"),
	},
	Kind.VIP: {
		"name": "VIP CAR", "bolts": 4, "sweep": 1.40, "patience": 12.5, "points": 250,
		"unlock": 12, "weight": 14.0, "pump_scale": 0.90, "vip_penalty": 2.0, "ojol_tip": false,
		"body": Color("2a2d36"), "trim": Color("1a1c22"), "accent": Color("e8b83a"),
	},
}


static func pick(seen: int) -> Kind:
	# give each newly unlocked vehicle class a guaranteed debut on its milestone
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
