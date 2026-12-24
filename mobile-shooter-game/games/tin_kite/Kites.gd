class_name Kites
extends Node3D

# everything that hangs in the sky: our kite, those of the others, and sparks where lines rub

const PLANE := -4.5
const RIVALS := 6

var _mine := KiteView.new()
var _rivals: Array[KiteView] = []


func build() -> void:
	position.z = PLANE
	add_child(_mine)
	_mine.build(true)
	for i in RIVALS:
		var view := KiteView.new()
		add_child(view)
		view.build(false)
		_rivals.append(view)


func show_duel(duel: KiteDuel, delta: float) -> void:
	_mine.show_kite(duel.mine, delta)
	for view in _rivals:
		if view.shown != null and not view.shown in duel.rivals:
			view.shown = null
			view.visible = false
	for rival in duel.rivals:
		var view := _view_of(rival)
		if view != null:
			view.show_kite(rival, delta)


static func place(at: Vector2, ahead := 0.3) -> Vector3:
	return Vector3(at.x, at.y, PLANE + ahead)


func _view_of(rival: KiteDuel.Kite) -> KiteView:
	var free: KiteView = null
	for view in _rivals:
		if view.shown == rival:
			return view
		if view.shown == null:
			free = view
	return free
