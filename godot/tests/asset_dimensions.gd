extends SceneTree

const ASSETS := [
	"Wall_Plaster_Straight", "Wall_Plaster_Window_Wide_Round", "Wall_Plaster_Door_Round",
	"Wall_Arch", "Floor_Brick", "Roof_RoundTiles_6x10", "Roof_RoundTiles_8x12",
	"Roof_Tower_RoundTiles", "Roof_Front_Brick6", "DoorFrame_Round_Brick", "Door_2_Round", "Door_8_Round", "WindowShutters_Wide_Round_Open",
	"Stairs_Exterior_Straight", "Balcony_Simple_Straight", "Window_Wide_Round1",
	"CommonTree_1", "CommonTree_3", "CherryBlossom_3", "GiantPine_2", "Rock_Big_1"
]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for asset in ASSETS:
		var path := "res://assets/models/redesign/architecture/%s.gltf" % asset
		if not ResourceLoader.exists(path):
			path = "res://assets/models/redesign/nature/%s.gltf" % asset
		var packed := load(path) as PackedScene
		if packed == null:
			printerr("FAILED: ", path)
			continue
		var model := packed.instantiate() as Node3D
		root.add_child(model)
		await process_frame
		var bounds := AABB()
		var has_bounds := false
		for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = mesh_node.get_aabb()
			box = mesh_node.global_transform * box
			bounds = box if not has_bounds else bounds.merge(box)
			has_bounds = true
		print("ASSET %s bounds=%s center=%s" % [asset, bounds.size, bounds.get_center()])
		model.queue_free()
		await process_frame
	quit()
