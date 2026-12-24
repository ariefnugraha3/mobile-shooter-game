class_name Fans
extends Node3D

# onlookers behind the ropes. they stay behind when the wagon drives on, new ones wait further along

const COUNT := 9
const GAP := 0.95
const AWAY := 9.0

var _all: Array[MeshInstance3D] = []
var _stop := 0.0
var _joy := 0.0
var _time := 0.0


func build() -> void:
	for i in COUNT:
		var one := MeshInstance3D.new()
		one.mesh = BoxerFactory.fan(i * 3 % 4)
		one.material_override = MaterialFactory.lit()
		add_child(one)
		_all.append(one)


func cheer(much: float) -> void:
	_joy = maxf(_joy, much)


func step(delta: float, street: Street) -> void:
	_time += delta
	_joy = maxf(_joy - delta * 1.3, 0.0)
	if street.distance > _stop + AWAY:
		_stop = street.stop()
	for i in COUNT:
		var hop := absf(sin(_time * (7.0 + i % 3) + i * 1.7)) * (0.05 + _joy * 0.5)
		_all[i].position = Vector3((i - (COUNT - 1) * 0.5) * GAP + _stop - street.distance, -0.75 + hop, -3.3 - (i % 2) * 0.5)
