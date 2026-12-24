class_name FishBook
extends RefCounted

# what swims in the waters of Tin Angler

enum Kind { MINNOW, PERCH, TROUT, CARP, PIKE, EEL, CATFISH, SWORDFISH }

# length: on the picture, kilos: lightest and heaviest, pull: on the line while it runs,
# heft: while it rests, rush: how fast it takes line, run and rest: seconds, spring: seconds of
# running until it has unwound, leaps: how often a run starts with one
const SPECS := {
	Kind.MINNOW: {"title": "MINNOW", "length": 1.6, "kilos": Vector2(0.2, 0.6), "points": 80,
		"pull": 0.38, "heft": 0.2, "rush": 1.2, "run": 0.9, "rest": 2.6, "spring": 1.2, "leaps": 0.0},
	Kind.PERCH: {"title": "PERCH", "length": 2.0, "kilos": Vector2(0.5, 1.6), "points": 120,
		"pull": 0.46, "heft": 0.26, "rush": 1.6, "run": 1.1, "rest": 2.3, "spring": 2.2, "leaps": 0.1},
	Kind.TROUT: {"title": "TROUT", "length": 2.3, "kilos": Vector2(1.0, 3.2), "points": 180,
		"pull": 0.5, "heft": 0.26, "rush": 2.2, "run": 1.0, "rest": 1.9, "spring": 2.8, "leaps": 0.6},
	Kind.CARP: {"title": "CARP", "length": 2.6, "kilos": Vector2(3.0, 9.0), "points": 240,
		"pull": 0.6, "heft": 0.4, "rush": 1.4, "run": 1.8, "rest": 2.6, "spring": 4.2, "leaps": 0.0},
	Kind.PIKE: {"title": "PIKE", "length": 3.5, "kilos": Vector2(3.0, 11.0), "points": 280,
		"pull": 0.58, "heft": 0.3, "rush": 3.0, "run": 1.0, "rest": 1.9, "spring": 3.8, "leaps": 0.25},
	Kind.EEL: {"title": "EEL", "length": 3.4, "kilos": Vector2(0.8, 4.0), "points": 260,
		"pull": 0.54, "heft": 0.28, "rush": 2.2, "run": 0.6, "rest": 1.1, "spring": 3.4, "leaps": 0.0},
	Kind.CATFISH: {"title": "CATFISH", "length": 3.8, "kilos": Vector2(8.0, 26.0), "points": 400,
		"pull": 0.7, "heft": 0.46, "rush": 1.2, "run": 2.3, "rest": 2.4, "spring": 5.4, "leaps": 0.0},
	Kind.SWORDFISH: {"title": "SWORDFISH", "length": 4.7, "kilos": Vector2(20.0, 65.0), "points": 600,
		"pull": 0.63, "heft": 0.4, "rush": 2.5, "run": 1.4, "rest": 2.0, "spring": 6.0, "leaps": 0.8},
}
