class_name RallyDriver
extends RefCounted

# holds a line through bends and around traffic. drives behind the title screen and in tests


# look: how far ahead it reacts to traffic
static func steer(game: TinRally, look := 70.0) -> float:
	var target := best_lane(game, look) * TrafficCar.LANE_WIDTH
	var hold := game.track.curve(game.distance + game.speed * 0.1) * game.speed * TinRally.PUSH / TinRally.MAX_YAW
	return clampf((target - game.x) * 0.3 + hold, -1.0, 1.0)


# the lane that stays open longest at the present speed, looking one car further
# than the next so it does not dive into a dead end
static func best_lane(game: TinRally, look: float) -> int:
	var here := clampi(roundi(game.x / TrafficCar.LANE_WIDTH), -1, 1)
	var best := here
	var top := -INF
	for lane in range(-1, 2):
		var room := look
		for other: TrafficCar in game.traffic():
			var ahead := other.s - game.distance
			var is_there := absf(other.x - lane * TrafficCar.LANE_WIDTH) < other.half().x + 1.6
			if not is_there or other.is_knocked or ahead < -other.half().y - 3.0:
				continue
			# a gap to slip into counts for more the slower it closes
			var closing := maxf(game.speed - other.speed, 1.0)
			room = minf(room, maxf(ahead - other.half().y - 3.0, 0.0) * minf(24.0 / closing, 3.0))
		var worth := room - absf(lane - here) * 5.0
		if worth > top:
			top = worth
			best = lane
	return best


# something slower fills the road ahead and there is only just room to stop behind it
static func must_brake(game: TinRally) -> bool:
	for other: TrafficCar in game.traffic():
		var gap := other.s - game.distance - CarFactory.PLAYER_HALF.y - other.half().y
		var closing := game.speed - other.speed
		if gap > 0.0 and closing > 0.0 and not other.is_knocked \
				and absf(other.x - game.x) < other.half().x + CarFactory.PLAYER_HALF.x + 0.2 \
				and gap < closing * closing / (2.0 * TinRally.BRAKING) + closing * 0.12 + 1.0:
			return true
	return false
