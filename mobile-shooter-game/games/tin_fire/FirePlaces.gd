class_name FirePlaces
extends RefCounted

# where it burns, in travelling order. an entry has what Street needs, and the kind of house

const P := MeshFactory.Prop

const ALL: Array[Dictionary] = [
	{
		"name": "VILLAGE", "style": FireFactory.Style.COTTAGE, "sky": Color("a3b3ae"), "ridge": Color("7b8d7c"), "sun": Color(1, 0.93, 0.8), "ambient": Color(0.75, 0.79, 0.81),
		"road": Color("82725c"), "ground": Color("67713f"), "rise": 3.0,
		"near": {P.OAK: 3, P.HAY: 1, P.FENCE: 1}, "near_fill": 0.5, "far": {P.COTTAGE: 5, P.OAK: 4, P.WINDMILL: 1}, "far_fill": 0.8,
	},
	{
		"name": "OLD TOWN", "style": FireFactory.Style.SHOPHOUSE, "sky": Color("b9a58c"), "ridge": Color("86766a"), "sun": Color(1, 0.9, 0.74), "ambient": Color(0.78, 0.75, 0.76),
		"road": Color("776d62"), "ground": Color("80725f"), "rise": 0.0,
		"near": {P.LAMP: 3, P.PALM: 2}, "near_fill": 0.5, "far": {P.SHOP: 6, P.TOWER: 2, P.PALM: 1}, "far_fill": 0.9,
	},
	{
		"name": "FACTORY", "style": FireFactory.Style.MILL, "sky": Color("a09a94"), "ridge": Color("6f6a68"), "sun": Color(1, 0.92, 0.82), "ambient": Color(0.75, 0.75, 0.79),
		"road": Color("68645f"), "ground": Color("6a675a"), "rise": 0.0,
		"near": {P.CONTAINERS: 3, P.RUBBLE: 1}, "near_fill": 0.5, "far": {P.TOWER: 3, P.HARBOR_CRANE: 2, P.CONTAINERS: 2}, "far_fill": 0.8,
	},
	{
		"name": "HARBOUR", "style": FireFactory.Style.STORE, "sky": Color("93b2ba"), "ridge": Color("7096a2"), "sun": Color(1, 0.95, 0.84), "ambient": Color(0.74, 0.8, 0.86),
		"road": Color("85807a"), "ground": Color("8a8478"), "rise": 0.0, "sea": true,
		"near": {P.CONTAINERS: 2, P.LAMP: 2}, "near_fill": 0.5, "far": {P.TRAWLER: 4, P.BUOY: 2, P.LIGHTHOUSE: 1}, "far_fill": 0.55,
	},
	{
		"name": "CITY NIGHT", "style": FireFactory.Style.TOWER, "sky": Color("2a3048"), "ridge": Color("1e2236"), "sun": Color(0.86, 0.88, 1.0), "ambient": Color(0.7, 0.73, 0.86),
		"road": Color("454752"), "ground": Color("3c3e48"), "rise": 0.0,
		"near": {P.LAMP: 3}, "near_fill": 0.5, "far": {P.TOWER: 6, P.SHOP: 1}, "far_fill": 0.95,
	},
]
