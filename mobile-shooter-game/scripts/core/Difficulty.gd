class_name Difficulty
extends RefCounted

# three shared difficulty tiers available across every cartridge

enum Level { EASY = 0, MEDIUM = 1, HARD = 2 }

const ALL: Array[Level] = [Level.EASY, Level.MEDIUM, Level.HARD]
const DEFAULT := Level.MEDIUM


static func clamp_level(value: int) -> Level:
	match value:
		Level.EASY:
			return Level.EASY
		Level.HARD:
			return Level.HARD
		_:
			return Level.MEDIUM


static func label(level: Level) -> String:
	match level:
		Level.EASY:
			return Loc.t(&"diff_easy")
		Level.HARD:
			return Loc.t(&"diff_hard")
		_:
			return Loc.t(&"diff_medium")


static func desc(level: Level) -> String:
	match level:
		Level.EASY:
			return Loc.t(&"diff_easy_desc")
		Level.HARD:
			return Loc.t(&"diff_hard_desc")
		_:
			return Loc.t(&"diff_medium_desc")


static func color(level: Level) -> Color:
	match level:
		Level.EASY:
			return Color("58a85e")
		Level.HARD:
			return UiStyle.RED
		_:
			return UiStyle.AMBER


static func ink(level: Level) -> Color:
	return UiStyle.INK if level == Level.HARD else UiStyle.BEZEL


static func pick(level: Level, easy: Variant, medium: Variant, hard: Variant) -> Variant:
	match level:
		Level.EASY:
			return easy
		Level.HARD:
			return hard
		_:
			return medium
