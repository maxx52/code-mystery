extends Node3D

var p: AcademyPlayer
var sk: Skeleton3D
var part: MeshInstance3D
var arrays: Array
var soles := [[], []]
var failures := 0
var landings := 0
var ticks := 0
var physics_ok := true

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(p): return
	ticks += 1
	var capsule: CollisionShape3D = p.get_node("CollisionShape3D")
	var bottom: float = capsule.global_position.y-capsule.shape.height*0.5
	physics_ok = physics_ok and absf(bottom-p.global_position.y)<0.001 and is_finite(p.velocity.y) and p.get_real_velocity().is_finite()
	physics_ok = physics_ok and p.floor_snap_length>0 and p.safe_margin>0 and p.motion_mode==CharacterBody3D.MOTION_MODE_GROUNDED
	if p.is_on_floor():
		physics_ok = physics_ok and p.get_floor_normal().is_normalized() and p.get_floor_angle()<=p.floor_max_angle+0.001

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
	check(soles[0].size()>100 and soles[1].size()>100,"both boot meshes found")
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var normalized := true
	for v in vertices.size():
		var k := v*4
		normalized = normalized and absf(weights[k]+weights[k+1]+weights[k+2]+weights[k+3]-1.0)<0.001
	check(normalized,"runtime skin weights normalized")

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
		var ray := PhysicsRayQueryParameters3D.create(low + Vector3.UP*0.4, low + Vector3.DOWN*6, 1|AcademyPlayer.Feet.SURFACE, [p.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		feet.append({"height":low.y - hit.position.y if hit else INF,"center":center / indices.size()})
	return feet

func measure(label: String, n: int) -> void:
	var lo := INF
	var hi := -INF
	var travel := 0.0
	var planted := 0
	var slip := 0.0
	var last_stance := [false,false]
	var swaps := 0
	var last := -1
	var deepest := INF
	var highest := -INF
	var previous := sample()
	var changes := {}
	var initial := {}
	for side in ["Left","Right"]:
		for suffix in ["Boot","Toe","Shin","Thigh"]:
			var b := sk.find_bone(side+suffix)
			initial[b] = sk.get_bone_global_pose(b).basis.get_rotation_quaternion()
	var expected := true
	var max_slip := 0.0
	var anchor := [Vector3.ZERO,Vector3.ZERO]
	var max_lift := [0.0,0.0]
	var cycles: Array[Vector3] = []
	var strikes: Array[int] = []
	var limit: float = {"Walk":0.03,"Run":0.04,"Idle":0.02}[label]
	for i in n:
		await frames(1)
		var feet := sample()
		expected = expected and p.is_on_floor() and p.current_motion_state_name == label and p.motion_pose.transform.is_equal_approx(Transform3D.IDENTITY)
		for b in initial:
			if sk.get_bone_global_pose(b).basis.get_rotation_quaternion().angle_to(initial[b]) > 0.05: changes[b] = true
		for j in 2:
			max_lift[j] = maxf(max_lift[j],feet[j].height)
			var on_floor: bool = label == "Idle" or p.feet.contacts[j].stance
			if on_floor:
				highest = maxf(highest,feet[j].height)
				if last != j and label!="Idle": swaps += 1
				last = j
				if last_stance[j]:
					var shift: Vector3 = feet[j].center-previous[j].center
					slip += Vector2(shift.x,shift.z).length()
					planted += 1
					var drift: Vector3 = feet[j].center-anchor[j]
					max_slip = maxf(max_slip,Vector2(drift.x,drift.z).length())
				else:
					anchor[j] = feet[j].center
					if j == 0 and i>0:
						cycles.append(p.global_position)
						strikes.append(i)
			deepest = minf(deepest,feet[j].height)
			last_stance[j] = on_floor
		var support := int(feet[1].height < feet[0].height)
		var h: float = feet[support].height
		lo = minf(lo,h)
		hi = maxf(hi,h)
		var d: Vector3 = feet[support].center - previous[support].center
		travel += Vector2(d.x,d.z).length()
		previous = feet
	print("%s n=%d support=[%.5f,%.5f] mean horizontal travel=%.5f m/s" % [label,n,lo,hi,travel*60/n])
	print("stance n=",planted," contact=[",deepest,",",highest,"] slip=",slip*60/maxi(1,planted)," swaps=",swaps)
	print("max drift ",max_slip," lift ",max_lift)
	check(expected and highest <= limit and deepest >= -0.02 and planted>n*0.42,label+" contact, penetration, pose and duration")
	check(max_slip<0.03 and slip*60/maxi(1,planted)<0.10,label+" planted shoe world slip")
	if label!="Idle":
		check(cycles.size()>=30,label+" repeated left strikes")
		if cycles.size()>=2:
			var duration := (strikes[-1]-strikes[0])/60.0/(cycles.size()-1)
			var stride := cycles[0].distance_to(cycles[-1])/(cycles.size()-1)
			print(label," measured stride=",stride," step=",stride*0.5," cycle seconds=",duration)
			check(absf(stride-(2.16 if label=="Walk" else 3.04))<0.015,label+" measured stride")
		check(changes.size()==8 and swaps>=60 and max_lift.min()>0.10,label+" alternating stance and eight moving joints")
		if label=="Walk": check(hi<=limit,"Walk uninterrupted support")

func both_down() -> bool:
	var feet := sample()
	return absf(feet[0].height)<0.02 and absf(feet[1].height)<0.02

func place(at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	await frames(40)

func moving_jump(running: bool) -> void:
	await place(Vector3(-12,0.01,0))
	Input.action_press("move_forward")
	if running: Input.action_press("run")
	await frames(40)
	var label := "Run" if running else "Walk"
	var states := [p.active_animation]
	var count := landings
	Input.action_press("jump")
	for i in 100:
		await frames(1)
		if i == 1: Input.action_release("jump")
		if states.back()!=p.active_animation: states.append(p.active_animation)
	Input.action_release("move_forward")
	Input.action_release("run")
	await frames(30)
	check(states==[label,"JumpStart","JumpLoop","Fall","Land",label] and landings==count+1 and both_down(),"moving jump "+str(states))

func trials() -> void:
	Input.action_release("run")
	await frames(20)
	check(p.active_animation=="Walk","Run to Walk")
	Input.action_release("move_back")
	await frames(25)
	check(both_down(),"Walk to Idle")
	Input.action_press("run")
	Input.action_press("move_back")
	await frames(36)
	var ran_back := p.active_animation=="Run" and p.get_real_velocity().z>7
	Input.action_release("move_back")
	Input.action_release("run")
	await frames(34)
	check(ran_back and p.active_animation=="Idle" and both_down(),"backwards Run to Idle")
	await place(Vector3(0,0.03,0))
	for key in ["move_back","move_forward"]:
		for lateral in ["move_left","move_right"]:
			var before := p.global_position
			Input.action_press(key)
			Input.action_press(lateral)
			await frames(36)
			var d := p.global_position-before
			check(d.x*(1 if lateral=="move_right" else -1)>0.7 and d.z*(1 if key=="move_back" else -1)>0.7 and sample().any(func(f):return absf(f.height)<=0.03),key+" "+lateral)
			Input.action_release(lateral)
			Input.action_release(key)
	Input.action_press("move_forward")
	await frames(36)
	var facing := p.visual_root.basis.z
	Input.action_release("move_forward")
	Input.action_press("move_back")
	await frames(36)
	check(facing.dot(p.visual_root.basis.z)<-0.98 and p.get_real_velocity().z>4,"180 degree reversal")
	box(p.position+Vector3(0,1,2),Vector3(5,2,0.3))
	Input.action_press("run")
	await frames(55)
	check(p.get_real_velocity().length()<0.1 and p.active_animation=="Idle" and both_down(),"wall stops running cycle")
	Input.action_release("run")
	Input.action_release("move_back")
	await place(Vector3(10,0.03,0))
	var states := []
	var apex := 0.0
	var last_v := 5.0
	var ballistic := true
	var shadow_ok := true
	Input.action_press("jump")
	for i in 95:
		await frames(1)
		if i == 1: Input.action_release("jump")
		if i == 16: Input.action_press("jump")
		if i == 18: Input.action_release("jump")
		if states.is_empty() or states.back()!=p.active_animation: states.append(p.active_animation)
		if not p.is_on_floor():
			ballistic = ballistic and p.velocity.y<last_v
			last_v = p.velocity.y
			apex = maxf(apex,p.position.y)
			shadow_ok = shadow_ok and p.contact_shadow.visible and absf(p.contact_shadow.global_position.y-0.008)<0.002
	check(states==["Idle","JumpStart","JumpLoop","Fall","Land","Idle"] and ballistic and apex>1 and landings==1 and both_down(),"jump/no double jump/land once "+str(states))
	check(shadow_ok,"shadow remains on floor while airborne")
	await moving_jump(false)
	await moving_jump(true)
	box(Vector3(18,1.5,0),Vector3(4,1,4))
	await place(Vector3(18,2.01,0))
	var before_land := landings
	Input.action_press("move_forward")
	await frames(42)
	check(p.active_animation=="Fall" and not p.is_on_floor(),"ledge fall")
	Input.action_release("move_forward")
	await frames(65)
	check(landings==before_land+1 and both_down() and p.motion_pose.position.is_zero_approx(),"ledge recovery")
	box(Vector3(26,2,0),Vector3(4,1,18),0.18)
	await place(Vector3(26,2.6,0))
	check(both_down() and p.contact_shadow.global_basis.y.normalized().dot(p.get_floor_normal())>0.999,"slope adaptation and shadow")
	Input.action_press("move_forward")
	await frames(65)
	Input.action_release("move_forward")
	await frames(30)
	check(p.position.y>3 and both_down(),"walk uphill")
	p.set_beta_character(true,false)
	await frames(5)
	check(p.feet==null,"alternate rig isolated")
	p.set_beta_character(false,false)
	await frames(20)
	bind()
	GodotVueBridge.modal_changed.emit(true)
	await frames(12)
	GodotVueBridge.modal_changed.emit(false)
	await frames(20)
	check(both_down(),"restore classic and close lesson")
	for side in ["Left","Right"]:
		var wrist := sk.get_bone_global_pose(sk.find_bone(side+"Hand")).origin
		check(absf(wrist.x)>0.43 and absf(wrist.x)<0.59 and wrist.y<1.12,side+" wrist still relaxed")

func academy() -> void:
	for child in get_children(): child.queue_free()
	await frames(3)
	var world = preload("res://scenes/world/academy_redesign.tscn").instantiate()
	add_child(world)
	p = world.player
	p.set_beta_character(false,false)
	p.camera_pivot.rotation = Vector3.ZERO
	bind()
	await frames(30)
	check(both_down(),"spawn")
	for site in [Vector2(0,11),Vector2(4,16),Vector2(3,3),Vector2(-5,5),Vector2(-6.5,13.4),Vector2(0,-11.2)]:
		await place(Vector3(site.x,world._terrain_height(site.x,site.y)+0.1,site.y))
		print("site ",site," ",sample())
		check(both_down(),"academy "+str(site))
		var before := p.global_position
		Input.action_press("move_right")
		await frames(12)
		Input.action_release("move_right")
		var shoes := sample()
		check(p.position.x-before.x>0.45 and p.is_on_floor() and absf(minf(shoes[0].height,shoes[1].height))<0.03,"walk at "+str(site))
		await frames(22)
	await place(Vector3(0,0.1,11))
	Input.action_press("move_forward")
	await frames(65)
	Input.action_release("move_forward")
	await frames(22)
	check(p.position.z<8 and both_down(),"path to plaza")
	var penetration := 0.0
	Input.action_press("jump")
	for i in 90:
		await frames(1)
		if i==1: Input.action_release("jump")
		var shoes := sample()
		penetration = minf(penetration,minf(shoes[0].height,shoes[1].height))
	check(penetration>=-0.02 and both_down(),"raised plaza takeoff and return: "+str(penetration))
	var saved := ProgressStore.done.duplicate()
	ProgressStore.done.assign(ProgressStore.LESSON_ORDER.slice(0,4))
	world._refresh_unlocks()
	await place(Vector3(19,world._terrain_height(19,22)+0.1,22))
	Input.action_press("move_right")
	var crossing := true
	var peak := 0.0
	for i in 355:
		await frames(1)
		crossing = crossing and p.is_on_floor()
		var shoes := sample()
		peak = maxf(peak,absf(minf(shoes[0].height,shoes[1].height)))
	Input.action_release("move_right")
	print("bridge max gap ",peak)
	check(crossing and p.position.x>44 and peak<0.03,"bridge traversal and contact")
	ProgressStore.done.assign(saved)
	world._refresh_unlocks()

func _ready() -> void:
	box(Vector3(0,-0.5,0), Vector3(80,1,700))
	p = preload("res://scenes/characters/player.tscn").instantiate()
	add_child(p)
	p.set_beta_character(false,false)
	p.state_anim_player.animation_started.connect(func(clip):
		if clip==&"Land": landings+=1)
	await frames(20)
	bind()
	print("physics ", p.global_position, " ", p.get_floor_normal(), " ", p.floor_snap_length, " ", p.floor_max_angle, " ", p.safe_margin, " ", p.motion_mode)
	print("Idle ",sample())
	await measure("Idle",3600)
	check(both_down(),"both feet after 60 seconds")
	Input.action_press("move_back")
	await frames(60)
	await measure("Walk",1200)
	Input.action_press("run")
	await frames(60)
	await measure("Run",1200)
	await trials()
	await academy()
	check(physics_ok and ticks>6000,"capsule, velocities and floor parameters every physics tick")
	print("GROUND failures=",failures)
	get_tree().quit(1 if failures else 0)
