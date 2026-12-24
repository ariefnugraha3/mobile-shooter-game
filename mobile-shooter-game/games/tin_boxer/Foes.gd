class_name Foes
extends RefCounted

# who steps into the ring, in turn. after the last one the first comes back, faster

enum Look { KETTLE, TOASTER, ALARM, LANTERN, HORN, IRON }

# punches: shortest and longest series. tell: how long it draws back, times the usual. middle: share
# of blows down the middle, feint: how often it changes sides, tough: hits it takes, times the usual
const ALL: Array[Dictionary] = [
	{"look": Look.KETTLE, "name": "KETTLE", "punches": Vector2i(1, 2), "tell": 1.15, "middle": 0.0, "feint": 0.0, "tough": 0.8},
	{"look": Look.TOASTER, "name": "TOASTER", "punches": Vector2i(1, 2), "tell": 1.05, "middle": 0.5, "feint": 0.0, "tough": 0.95},
	{"look": Look.ALARM, "name": "ALARM", "punches": Vector2i(3, 4), "tell": 0.95, "middle": 0.2, "feint": 0.0, "tough": 1.0},
	{"look": Look.LANTERN, "name": "LANTERN", "punches": Vector2i(1, 3), "tell": 1.05, "middle": 0.25, "feint": 0.45, "tough": 1.0},
	{"look": Look.HORN, "name": "HORN", "punches": Vector2i(4, 5), "tell": 1.0, "middle": 0.33, "feint": 0.1, "tough": 1.05},
	{"look": Look.IRON, "name": "FLAT IRON", "punches": Vector2i(2, 3), "tell": 0.9, "middle": 0.4, "feint": 0.25, "tough": 1.4},
]


static func at(number: int) -> Dictionary:
	return ALL[posmod(number, ALL.size())]


# how often this one has been round before
static func lap(number: int) -> int:
	return number / ALL.size()


static func title(number: int) -> String:
	var again := lap(number)
	return at(number).name + (" %d" % (again + 1) if again > 0 else "")
