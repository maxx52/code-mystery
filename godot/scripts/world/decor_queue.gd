extends RefCounted
## Only opt-in scenery. Never write Node3D.visible: lessons, profiles and
## ancestor visibility keep their own state even while a draw is pending.
var _pending: Array[GeometryInstance3D] = []
var _layers: Array[int] = []

func defer_draw(item: GeometryInstance3D) -> void:
	if not (item is MeshInstance3D or item is MultiMeshInstance3D):
		return
	if not item.is_visible_in_tree() or item.layers == 0:
		return
	_pending.append(item)
	_layers.append(item.layers)
	item.layers = 0

func advance(budget := 4) -> bool:
	for i in mini(budget, _pending.size()):
		var item = _pending.pop_back()
		var original: int = _layers.pop_back()
		if is_instance_valid(item) and item.layers == 0:
			item.layers = original
	return _pending.is_empty()
