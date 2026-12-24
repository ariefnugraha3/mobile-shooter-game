class_name UpgradeSystem
extends RefCounted

const TITLES := {
	&"fire_rate": "FIRE\nRATE",
	&"move_speed": "MOVE\nSPEED",
	&"bullet_speed": "BULLET\nSPEED",
	&"damage": "DAMAGE",
	&"repair": "REPAIR\nHP",
	&"max_hp": "MAX HP",
	&"barrel": "EXTRA\nBARREL",
}
const FIRE_INTERVAL_STEP := 0.92
const MIN_FIRE_INTERVAL := 0.07
const MAX_MOVE_SPEED := 10.0
const MAX_BULLET_SPEED := 39.0
const MAX_BARRELS := 5
# each further barrel is offered this many waves later than the last
const BARREL_EVERY := 6
const REPAIR_AMOUNT := 4
const MAX_HP_STEP := 2
const MAX_HP_FROM_WAVE := 4


static func draft(player: PlayerController, wave: int, count := 3) -> Array[StringName]:
	var options: Array[StringName] = []
	for id: StringName in TITLES:
		if _is_available(id, player, wave):
			options.append(id)
	options.shuffle()
	return options.slice(0, count)


static func describe(id: StringName, player: PlayerController) -> String:
	match id:
		&"fire_rate":
			return "%.1f > %.1f /s" % [1.0 / player.fire_interval, 1.0 / _next_interval(player)]
		&"move_speed":
			return "%.1f > %.1f" % [player.move_speed, minf(player.move_speed + 0.6, MAX_MOVE_SPEED)]
		&"bullet_speed":
			return "%d > %d" % [player.bullet_speed, minf(player.bullet_speed + 3.0, MAX_BULLET_SPEED)]
		&"damage":
			return "%d > %d" % [player.damage, player.damage + 1]
		&"repair":
			return "%d > %d HP" % [player.hp, mini(player.hp + REPAIR_AMOUNT, player.max_hp)]
		&"max_hp":
			return "%d > %d" % [player.max_hp, player.max_hp + MAX_HP_STEP]
		_:
			return "%d > %d" % [player.barrels, player.barrels + 1]


static func apply(id: StringName, player: PlayerController) -> void:
	match id:
		&"fire_rate":
			player.fire_interval = _next_interval(player)
		&"move_speed":
			player.move_speed = minf(player.move_speed + 0.6, MAX_MOVE_SPEED)
		&"bullet_speed":
			player.bullet_speed = minf(player.bullet_speed + 3.0, MAX_BULLET_SPEED)
		&"damage":
			player.damage += 1
		&"repair":
			player.hp = mini(player.hp + REPAIR_AMOUNT, player.max_hp)
		&"max_hp":
			player.max_hp += MAX_HP_STEP
			player.hp += MAX_HP_STEP
		&"barrel":
			player.barrels += 1


static func _next_interval(player: PlayerController) -> float:
	return maxf(player.fire_interval * FIRE_INTERVAL_STEP, MIN_FIRE_INTERVAL)


static func _is_available(id: StringName, player: PlayerController, wave: int) -> bool:
	match id:
		&"fire_rate":
			return player.fire_interval > MIN_FIRE_INTERVAL
		&"move_speed":
			return player.move_speed < MAX_MOVE_SPEED
		&"bullet_speed":
			return player.bullet_speed < MAX_BULLET_SPEED
		&"repair":
			return player.hp < player.max_hp
		&"max_hp":
			return wave >= MAX_HP_FROM_WAVE
		&"barrel":
			return player.barrels < MAX_BARRELS and wave >= player.barrels * BARREL_EVERY
		_:
			return true
