class_name Tussle
extends RefCounted

# rod against fish, without any nodes. the fish runs until its spring needs a rest: reeling
# against a run snaps the line, and leaving it slack during a rest lets the hook slip out

enum Mood { RESTING, WINDING, RUNNING, LEAPING }
enum Result { NONE, LANDED, SNAPPED, SLIPPED, SPOOLED }

# units of line per turn of the crank, and what is left of that against a run
const REEL := 0.85
const REEL_AGAINST := 0.25
const NEAR := 2.8
const MAX_LINE := 24.0
const SLACK := 0.12
const SLACK_TIME := 1.35
const SNAP_TIME := 0.14
# the first fish forgive a lot more
const SNAP_MERCY := 0.22
# seconds the line needs to follow the pull
const GIVE := 0.28
const LEAP_TIME := 0.8
# the key turns back before every run. shorter with each fish, never below what one can react to
const WIND_TIME := 0.4
const WIND_SHRINK := 0.94
const MIN_WIND := 0.18
const YANK_TIME := 1.0
const SPREAD := 0.5

var mood := Mood.RESTING
# 0 is slack, 1 is as much as the line holds
var tension := 0.3
var line := 10.0
# where the fish is, 0 is straight ahead, to the right is positive
var bearing := 0.0
var spring := 1.0
var last_yank_hit := false

var pull_scale := 1.0
var rush_scale := 1.0
var wind_scale := 1.0
var mercy_scale := 1.0
var rest_scale := 1.0

var _spec: Dictionary
var _met := 0
var _full := 1.0
var _mood_left := 0.0
var _over := 0.0
var _slack := 0.0
var _yank_left := 0.0
var _swerve := 0.0


func _init(kind: FishBook.Kind, met: int, from: float, at: float) -> void:
	_spec = FishBook.SPECS[kind]
	_met = met
	line = from
	bearing = at
	_full = _spec.spring
	spring = _full
	_mood_left = 0.7


func apply_difficulty(level: Difficulty.Level) -> void:
	pull_scale = float(Difficulty.pick(level, 0.9, 1.05, 1.22))
	rush_scale = float(Difficulty.pick(level, 0.9, 1.06, 1.25))
	wind_scale = float(Difficulty.pick(level, 1.2, 1.0, 0.82))
	mercy_scale = float(Difficulty.pick(level, 1.2, 0.9, 0.68))
	rest_scale = float(Difficulty.pick(level, 1.15, 0.95, 0.8))
	_full = _spec.spring * float(Difficulty.pick(level, 0.8, 1.0, 1.2))
	spring = _full


# every fish pulls harder than the one before, without end
static func power(met: int) -> float:
	return 1.12 + met * 0.04


static func wind_time(met: int) -> float:
	return maxf(WIND_TIME * pow(WIND_SHRINK, met), MIN_WIND)


static func snap_time(met: int) -> float:
	return SNAP_TIME + maxf(SNAP_MERCY - met * 0.12, 0.0)


func vigor() -> float:
	return clampf(spring / _full, 0.0, 1.0)


# how much of the patience with a slack or a tight line is used up
func slack() -> float:
	return clampf(_slack / (SLACK_TIME * mercy_scale), 0.0, 1.0)


func is_airborne() -> bool:
	return mood == Mood.LEAPING


# 0 to 1 within a leap
func leap() -> float:
	return 1.0 - clampf(_mood_left / LEAP_TIME, 0.0, 1.0) if mood == Mood.LEAPING else 0.0


# speed is turns of the crank per second, backwards gives line
func step(delta: float, speed: float) -> Result:
	_mood_left -= delta
	_yank_left -= delta
	if _mood_left <= 0.0:
		_change_mood()
	var pull: float = _spec.heft * 0.25
	var gain: float = (0.12 + _spec.heft * 0.34) * (1.0 + _met * 0.012)
	match mood:
		Mood.RUNNING:
			spring = maxf(spring - delta * (0.8 + tension * 0.4), 0.0)
			pull = _spec.pull * power(_met) * pull_scale * (0.8 + 0.2 * vigor())
			gain = 0.52
			line += _spec.rush * rush_scale * (1.0 + _met * 0.015) * delta
			bearing = clampf(bearing + _swerve * delta, -SPREAD, SPREAD)
			if absf(bearing) == SPREAD:
				_swerve = -_swerve
		Mood.LEAPING:
			pull = 0.3
			gain = 0.2
	var target := pull + maxf(speed, 0.0) * gain + minf(speed, 0.0) * 0.3
	tension = maxf(tension + (target - tension) * (1.0 - exp(-delta / GIVE)), 0.0)
	line -= speed * REEL * (REEL_AGAINST if mood == Mood.RUNNING and speed > 0.0 else 1.0) * delta

	_over = _over + delta if tension > 1.0 else 0.0
	_slack = _slack + delta if tension < SLACK else maxf(_slack - delta * 3.0, 0.0)
	if _over > snap_time(_met) * mercy_scale:
		return Result.SNAPPED
	if _slack > SLACK_TIME * mercy_scale:
		return Result.SLIPPED
	if line > MAX_LINE:
		return Result.SPOOLED
	return Result.LANDED if line < NEAR else Result.NONE


# a jerk at the rod. best while the fish is in the air, worst while it runs
func yank() -> bool:
	if _yank_left > 0.0:
		return false
	_yank_left = YANK_TIME
	last_yank_hit = mood == Mood.LEAPING
	match mood:
		Mood.LEAPING:
			line = maxf(line - 3.0, NEAR)
			spring = maxf(spring - 1.2, 0.0)
		Mood.RUNNING:
			tension += 0.45
		_:
			line = maxf(line - 1.3, NEAR)
			tension += 0.25 + _spec.heft * 0.3
	return true


func _change_mood() -> void:
	match mood:
		Mood.RESTING:
			if spring <= 0.0:
				_mood_left = 1.0
				return
			mood = Mood.WINDING
			_mood_left = wind_time(_met) * wind_scale
		Mood.WINDING:
			_swerve = randf_range(0.08, 0.3) * (1.0 if randf() < 0.5 else -1.0)
			if randf() < _spec.leaps:
				mood = Mood.LEAPING
				_mood_left = LEAP_TIME
			else:
				_run()
		Mood.LEAPING:
			_run()
		Mood.RUNNING:
			mood = Mood.RESTING
			_mood_left = _spec.rest * rest_scale * randf_range(0.8, 1.25) / (1.0 + _met * 0.012)


func _run() -> void:
	mood = Mood.RUNNING
	_mood_left = _spec.run * randf_range(0.75, 1.3)
