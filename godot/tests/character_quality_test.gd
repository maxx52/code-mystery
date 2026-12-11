extends SceneTree

const MODELS := {
	"Kira": ["res://assets/models/character_candidates/kira_candidate.glb", ["Idle", "Walk", "Run", "Jump", "Fall", "Land", "Interact", "Cast", "Celebrate"], 15_000, 30_000],
	"Pixel": ["res://assets/models/character_candidates/pixel_candidate.glb", ["Fly", "Hover", "Land", "Idle", "Talk", "Surprise", "Joy", "Think", "Support", "Blink"], 8_000, 20_000]
}
const MOTION_CLIPS := {"Kira": ["Walk", "Run", "Jump", "Fall", "Interact", "Cast"], "Pixel": ["Fly", "Hover", "Talk", "Surprise", "Joy", "Think", "Support", "Blink"]}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failures: Array[String] = []
	for character_name in MODELS:
		var spec: Array = MODELS[character_name]
		var packed := load(spec[0]) as PackedScene
		if packed == null:
			failures.append(character_name + " GLB did not import as a scene")
			continue
		var root := packed.instantiate()
		get_root().add_child(root)
		var skeleton := _find_type(root, "Skeleton3D") as Skeleton3D
		var player := _find_type(root, "AnimationPlayer") as AnimationPlayer
		if skeleton == null or skeleton.get_bone_count() < 12:
			failures.append(character_name + " skeleton is missing or incomplete")
		if player == null:
			failures.append(character_name + " AnimationPlayer is missing")
		else:
			for animation_name in spec[1]:
				if not player.has_animation(animation_name):
					failures.append(character_name + " animation missing: " + animation_name)
			for animation_name in MOTION_CLIPS[character_name]:
				if player.has_animation(animation_name) and skeleton != null and not _animation_moves_skeleton(player, skeleton, animation_name):
					failures.append(character_name + " animation does not change skeleton pose: " + animation_name)
		var triangle_count := 0
		var uv_surface_count := 0
		var skinned_surface_count := 0
		for node in _all_nodes(root):
			if node is MeshInstance3D and node.mesh:
				for surface in node.mesh.get_surface_count():
					var arrays: Array = node.mesh.surface_get_arrays(surface)
					var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
					triangle_count += (indices.size() if not indices.is_empty() else vertices.size()) / 3
					if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array and not arrays[Mesh.ARRAY_TEX_UV].is_empty(): uv_surface_count += 1
					if node.skin != null: skinned_surface_count += 1
		if triangle_count < spec[2] or triangle_count > spec[3]:
			failures.append("%s triangle budget out of range: %d" % [character_name, triangle_count])
		if uv_surface_count == 0:
			failures.append(character_name + " GLB has no UV-mapped surface")
		if skinned_surface_count == 0:
			failures.append(character_name + " has no skinned mesh surface")
		print("CHARACTER_QC name=%s tris=%d uv_surfaces=%d skinned_surfaces=%d bones=%d clips=%d bytes=%d" % [character_name, triangle_count, uv_surface_count, skinned_surface_count, skeleton.get_bone_count() if skeleton else 0, player.get_animation_list().size() if player else 0, FileAccess.get_file_as_bytes(spec[0]).size()])
		root.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: candidate characters import with UVs, skins, budgets, and requested animation clips.")
		quit(0)
	else:
		for failure in failures: push_error("FAIL: " + failure)
		quit(1)

func _find_type(node: Node, type_name: String) -> Node:
	if node.get_class() == type_name: return node
	for child in node.get_children():
		var found := _find_type(child, type_name)
		if found: return found
	return null

func _all_nodes(node: Node) -> Array[Node]:
	var result: Array[Node] = [node]
	for child in node.get_children(): result.append_array(_all_nodes(child))
	return result

func _animation_moves_skeleton(player: AnimationPlayer, skeleton: Skeleton3D, animation_name: String) -> bool:
	var animation := player.get_animation(animation_name)
	if animation == null or animation.length <= 0.0:
		return false
	player.play(animation_name)
	player.seek(0.0, true)
	var start: Array[Transform3D] = []
	for bone_index in skeleton.get_bone_count():
		start.append(skeleton.get_bone_pose(bone_index))
	for sample in [0.12, 0.2, 0.28, 0.43, 0.62, 0.82]:
		player.seek(animation.length * sample, true)
		for bone_index in skeleton.get_bone_count():
			if not start[bone_index].is_equal_approx(skeleton.get_bone_pose(bone_index)):
				return true
	return false
