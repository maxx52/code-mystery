extends Node3D

var p: AcademyPlayer
var sk: Skeleton3D
var part: MeshInstance3D
var arrays: Array
var soles := [[], []]
var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func box(at: Vector3, size: Vector3, slope := 0.0) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.position = at
	body.rotation.x = slope
	body.add_child(shape)
	add_child(body)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func bind() -> void:
	var model := p._current_character_model()
	sk = model.find_child("Skeleton3D", true, false)
	part = model.find_child("geometry_0", true, false)
	arrays = part.mesh.surface_get_arrays(0)
	soles = [[], []]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		if vertices[i].y < 0.2:
			soles[int(vertices[i].x > 0)].append(i)
	print("MODEL ", model.scene_file_path, " ", model.transform, " skeleton ", sk.transform, " mesh ", part.transform)
	for id in ["Hips","LeftBoot","LeftToe","LeftThigh","LeftShin","Skirt"]:
		var b := sk.find_bone(id)
		print(id, " rest ", sk.get_bone_global_rest(b), " pose ", sk.get_bone_global_pose(b))

# Independent reference: all lower shoe vertices, all four influences.
func sample() -> Array:
	var matrices: Array[Transform3D] = []
	for b in part.skin.get_bind_count():
		var bone := sk.find_bone(part.skin.get_bind_name(b))
		matrices.append(sk.global_transform * sk.get_bone_global_pose(bone) * part.skin.get_bind_pose(b))
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var feet := []
	for indices in soles:
		var low := Vector3.INF
		var center := Vector3.ZERO
		for i: int in indices:
			var point := Vector3.ZERO
			for j in range(4*i,4*i+4):
				point += (matrices[joints[j]] * vertices[i]) * weights[j]
			center += point
			if point.y < low.y: low = point
		var ray := PhysicsRayQueryParameters3D.create(low + Vector3.UP*0.4, low + Vector3.DOWN*6, 1, [p.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		feet.append({"height":low.y - hit.position.y if hit else INF,"center":center / indices.size()})
	return feet

func measure(label: String, n: int) -> void:
	var lo := INF
	var hi := -INF
	var travel := 0.0
	var previous := sample()
	for i in n:
		await frames(1)
		var feet := sample()
		var support := int(feet[1].height < feet[0].height)
		var h: float = feet[support].height
		lo = minf(lo,h)
		hi = maxf(hi,h)
		var d: Vector3 = feet[support].center - previous[support].center
		travel += Vector2(d.x,d.z).length()
		previous = feet
	print("%s n=%d support=[%.5f,%.5f] mean horizontal travel=%.5f m/s" % [label,n,lo,hi,travel*60/n])

func _ready() -> void:
	box(Vector3(0,-0.5,0), Vector3(80,1,700))
	p = preload("res://scenes/characters/player.tscn").instantiate()
	add_child(p)
	p.set_beta_character(false,false)
	await frames(20)
	bind()
	print("physics ", p.global_position, " ", p.get_floor_normal(), " ", p.floor_snap_length, " ", p.floor_max_angle, " ", p.safe_margin, " ", p.motion_mode)
	print("Idle ",sample())
	await measure("Idle",180)
	Input.action_press("move_back")
	await frames(60)
	await measure("Walk",180)
	Input.action_press("run")
	await frames(60)
	await measure("Run",180)
	get_tree().quit(1 if failures else 0)
