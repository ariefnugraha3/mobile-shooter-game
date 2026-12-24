class_name AdBreaks
extends RefCounted

# when an ad may come: only after a run has ended and its score was seen, never while playing or
# when the app opens, and not often

# runs before the first one
const FIRST := 2
# seconds since the last one, or since the console was switched on
const GAP := 240.0

var _runs := 0
var _last := 0.0
var _is_between := false


func run_ended() -> void:
	_runs += 1
	_is_between = true


# asked whenever the player leaves a score behind. no matter the answer, the moment is over then
func take(now: float, is_ready: bool) -> bool:
	var is_due := is_ready and _is_between and _runs >= FIRST and now - _last >= GAP
	_is_between = false
	if is_due:
		_last = now
	return is_due
