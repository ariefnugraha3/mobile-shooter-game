class_name ObjectPool
extends RefCounted

# oldest first
var active: Array[Node] = []

var _free: Array[Node] = []
var _reuse_oldest: bool


func _init(factory: Callable, parent: Node, capacity: int, reuse_oldest: bool) -> void:
	_reuse_oldest = reuse_oldest
	for i in capacity:
		var node: Node = factory.call()
		parent.add_child(node)
		_deactivate(node)
		_free.append(node)


func acquire() -> Node:
	var node: Node
	if not _free.is_empty():
		node = _free.pop_back()
	elif _reuse_oldest and not active.is_empty():
		node = active.pop_front()
		_deactivate(node)
	else:
		return null
	active.append(node)
	return node


func release(node: Node) -> void:
	var index := active.find(node)
	if index < 0:
		return
	active.remove_at(index)
	_deactivate(node)
	_free.append(node)


func release_all() -> void:
	while not active.is_empty():
		release(active.back())


func capacity() -> int:
	return active.size() + _free.size()


func _deactivate(node: Node) -> void:
	if node.has_method("deactivate"):
		node.call("deactivate")
