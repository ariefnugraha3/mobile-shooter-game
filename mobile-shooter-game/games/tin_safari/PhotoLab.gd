class_name PhotoLab
extends Node

# takes real pictures: a small viewport looks at the same world through its own camera and draws
# it once. the best one of a run is kept, all others share the second one

const SIZE := 88

var best := -1

var _rolls: Array[SubViewport] = []
var _lenses: Array[Camera3D] = []
var _worth := -1


func _init() -> void:
	for i in 2:
		var roll := SubViewport.new()
		roll.size = Vector2i(SIZE, SIZE)
		roll.render_target_update_mode = SubViewport.UPDATE_DISABLED
		roll.msaa_3d = Viewport.MSAA_DISABLED
		var lens := Camera3D.new()
		lens.near = 0.6
		lens.far = 130.0
		roll.add_child(lens)
		add_child(roll)
		_rolls.append(roll)
		_lenses.append(lens)


# once ahead of time, the first photo would freeze the game otherwise
func warm_up(from: Transform3D) -> void:
	for i in 2:
		_lenses[i].transform = from
		_rolls[i].render_target_update_mode = SubViewport.UPDATE_ONCE


func reset() -> void:
	best = -1
	_worth = -1


# half is the angle from the middle of the photo to its edge
func develop(from: Transform3D, half: float, worth: int) -> Texture2D:
	var slot := 1 - best if best >= 0 else 0
	if worth > _worth and worth > 0:
		_worth = worth
		best = slot
	_lenses[slot].transform = from
	_lenses[slot].fov = rad_to_deg(half * 2.0)
	_rolls[slot].render_target_update_mode = SubViewport.UPDATE_ONCE
	return _rolls[slot].get_texture()


func best_photo() -> Texture2D:
	return _rolls[best].get_texture() if best >= 0 else null
