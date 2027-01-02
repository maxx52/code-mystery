extends RefCounted
## Classic rig: Boot is a sibling of Thigh. Toe ends at y=.60 in bind
## space, well above the ankle. Solve in model space, then transfer each
## segment's rigid transform through its original global rest matrix.

const SURFACE := 1 << 18
const WALK_STRIDE := 2.16
const RUN_STRIDE := 3.04
const ANKLE := Vector3(0, 0.105, 0.034)
const BALL := Vector3(0, 0.025, 0.19)
const SEGMENT := 0.46

var sk: Skeleton3D
var ids := {}
var rest := {}
var pads := [[], []]
var contacts := [{}, {}]
var phase := 0.0
var strength := 0.0
var run := 0.0
var pelvis := 0.0
var offsets := [0.0, 0.0]
var normals := [Vector3.UP, Vector3.UP]
var elapsed_us := 0
var skeleton_us := 0
var queries := 0
var ground := {}
var ray := PhysicsRayQueryParameters3D.new()
var lining: Array[MeshInstance3D] = []

# Walkable artwork has different heights from the continuous physics floor.
# These triangles only participate in foot/shadow rays, never capsule sweeps.
static func register_surface(mesh: MeshInstance3D) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = SURFACE
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var faces := mesh.mesh.create_trimesh_shape()
	faces.backface_collision = true
	shape.shape = faces
	body.add_child(shape)
	mesh.add_child(body)

func _init(body: CharacterBody3D, model: Node3D) -> void:
	ray.exclude = [body.get_rid()]
	ray.collision_mask = SURFACE | 1
	sk = model.find_child("Skeleton3D", true, false)
	for i in sk.get_bone_count():
		var key := str(sk.get_bone_name(i))
		ids[key] = i
		rest[key] = sk.get_bone_global_rest(i)
	var part := model.find_child("geometry_0", true, false) as MeshInstance3D
	_prepare_shoes(part)
	# The boot islands end at the cuffs. Continue the dark lining inside
	# the skirt so it also covers the knee when the front hem swings up.
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("492837")
	cloth.roughness = 0.94
	for i in 4:
		var tube := CylinderMesh.new()
		tube.radial_segments = 12
		tube.rings = 1
		tube.top_radius = 0.069
		tube.bottom_radius = 0.061
		tube.height = 1.0
		tube.material = cloth
		var piece := MeshInstance3D.new()
		piece.name = "BootLining"
		piece.mesh = tube
		sk.add_child(piece,true)
		lining.append(piece)

# The GLB has three disconnected components. Weld UV seams by position
# for the flood fill only. Some cuff vertices follow the opposite Toe and
# some dress faces follow the shoes. Keep the original buffers immutable.
func _prepare_shoes(part: MeshInstance3D) -> void:
	var arrays := part.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var binds := {}
	for b in part.skin.get_bind_count():
		binds[str(part.skin.get_bind_name(b))] = b
	var edges := {}
	var stack: Array[Vector3] = []
	for k in range(0,indices.size(),3):
		var a := points[indices[k]]
		if a.y > 0.55: continue
		var b := points[indices[k+1]]
		var c := points[indices[k+2]]
		for v in [a,b,c]:
			if not edges.has(v): edges[v] = []
			edges[v].append_array([a,b,c])
			if v.y < 0.2: stack.append(v)
	var shoe := {}
	while not stack.is_empty():
		var v: Vector3 = stack.pop_back()
		if shoe.has(v): continue
		shoe[v] = true
		stack.append_array(edges[v])
	var counts := [0,0]
	for i in points.size():
		var v := points[i]
		if v.y > 1.05: continue
		if not shoe.has(v):
			for j in range(4*i,4*i+4):
				var name := str(part.skin.get_bind_name(bones[j]))
				if name.ends_with("Boot") or name.ends_with("Toe") or name.ends_with("Shin") or name.ends_with("Thigh"):
					bones[j] = binds.Skirt
			continue
		var side := int(v.x > 0)
		var prefix := "Right" if side else "Left"
		counts[side] += 1
		var toe := smoothstep(0.17,0.25,v.z)
		var shin := smoothstep(0.15,0.35,v.y)
		var secondary := prefix + ("Shin" if shin > 0 else "Toe")
		var mix := shin if shin > 0 else toe
		bones[4*i] = binds[prefix+"Boot"]
		bones[4*i+1] = binds[secondary]
		weights[4*i] = 1.0-mix
		weights[4*i+1] = mix
		weights[4*i+2] = 0
		weights[4*i+3] = 0
		# Only the bottom rim can touch at the supported roll angles.
		if v.y < 0.035:
			pads[side].append([v,mix])
	assert(counts.min() > 200 and counts.max() < 1000 and not pads[0].is_empty() and not pads[1].is_empty())
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	fitted.surface_set_material(0,part.mesh.surface_get_material(0))
	part.mesh = fitted

func floor_at(origin: Vector3, depth := 1.0) -> Dictionary:
	ray.from = origin + Vector3.UP * 0.34
	ray.to = origin - Vector3.UP * depth
	queries += 1
	var hit := sk.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.normal.y < 0: hit.normal = -hit.normal
	return hit

func advance(speed: float, walk_speed: float, run_speed: float, delta: float) -> float:
	run = clampf(inverse_lerp(walk_speed,run_speed,speed),0,1)
	var stride := lerpf(WALK_STRIDE,RUN_STRIDE,run)
	var step := speed * delta / stride
	if speed > 0.18: phase = fposmod(phase+step,1.0)
	strength = move_toward(strength,clampf(speed/walk_speed,0,1),delta*9)
	return step if speed > 0.18 else delta

func solve(body: CharacterBody3D, delta: float, air_time: float, landing: float) -> void:
	var start := Time.get_ticks_usec()
	queries = 0
	skeleton_us = 0
	var grounded := body.is_on_floor()
	var blend := 1.0-exp(-35.0*delta)
	ground = floor_at(body.global_position,6)
	# Carry the launch surface's visual datum along the ballistic arc.
	# Never chase the ray downwards over a ledge or on the way up.
	if grounded and ground:
		var height: float = ground.position.y-body.global_position.y
		pelvis = move_toward(pelvis,clampf(height,-0.13,0.20),delta*1.6)
	var cycle := phase*TAU
	var hip: Vector3 = rest.Hips.origin
	hip.y += pelvis
	if grounded:
		hip.x -= 0.032*strength*sin(cycle)
		hip.y -= (0.018 + 0.064*pow(cos(cycle),2))*strength + 0.105*landing
	else:
		strength = move_toward(strength,0,delta*5)
	sk.set_bone_pose_position(ids.Hips,hip)
	for i in 2:
		_leg(i,body,air_time,blend,grounded,delta)
	elapsed_us = Time.get_ticks_usec()-start

func _leg(i: int, body: CharacterBody3D, air_time: float, blend: float, grounded: bool, delta: float) -> void:
	var side := "Left" if i == 0 else "Right"
	var t := fposmod(phase + 0.5*i,1.0)
	var stance := lerpf(0.50,0.29,run)
	var stride := lerpf(WALK_STRIDE,RUN_STRIDE,run)
	var swing := clampf((t-stance)/(1.0-stance),0,1)
	# Subtract distance travelled throughout stance. A cubic return matches
	# both position and velocity at toe-off and at the next heel strike.
	var forward := (stride*(stance*0.5-t+smoothstep(0,1,swing))-ANKLE.z)*strength
	var lift := sin(PI*swing)*sin(PI*swing)*lerpf(0.15,0.32,run)*strength
	var heel := 1.0-smoothstep(0,0.09,t)+smoothstep(0.7,1,swing)
	var push := smoothstep(stance*0.7,stance,t)*(1.0-smoothstep(0,0.45,swing))
	var pitch := (0.12*push-0.085*heel+0.32*sin(TAU*swing))*strength
	var flex := -0.10*push*strength
	if not grounded:
		var tuck := smoothstep(0,0.22,air_time)*(1.0-smoothstep(0,-5,body.velocity.y))
		forward += (0.19 if i else -0.17)*tuck
		lift += (0.22 if i else 0.14)*tuck
		pitch += 0.32*tuck
	var ankle := ANKLE + Vector3(rest[side+"Boot"].origin.x,0,0)
	var target := ankle + Vector3(0,lift,forward)
	var probe := sk.to_global(Vector3(target.x,0,target.z+0.08))
	var hit := floor_at(probe,6)
	var normal := Vector3.UP
	var height := 0.0
	if grounded and hit and hit.normal.y > 0.7:
		height = clampf(hit.position.y-probe.y,-0.16,0.25)
		normal = sk.global_basis.inverse()*hit.normal
	normals[i] = normals[i].lerp(normal,blend).normalized()
	if grounded:
		offsets[i] = move_toward(offsets[i],height,3.9*delta)
	var slope: Vector3 = normals[i] if grounded else Vector3.UP
	var basis := Basis(Quaternion(Vector3.UP,slope))*Basis(Vector3.RIGHT,pitch)
	var toe_basis := basis*Basis(Vector3.RIGHT,flex)
	var toe_origin := basis*(BALL-ankle)-toe_basis*BALL
	var boot_origin := -(basis*ankle)
	var low := INF
	var point := Vector3.ZERO
	for pad in pads[i]:
		var v: Vector3 = pad[0]
		var pos := (basis*v+boot_origin).lerp(toe_basis*v+toe_origin,pad[1])
		if slope.dot(pos) < low:
			low = slope.dot(pos)
			point = pos
	target.y = lift-low/slope.y + (offsets[i]+slope.z*0.08/slope.y if grounded else pelvis)
	# Limit reach on slopes and at full extension. Preserve vertical contact.
	var thigh := side+"Thigh"
	var start := sk.get_bone_global_pose(ids.Hips)*sk.get_bone_rest(ids[thigh]).origin
	var reach := 2.0*SEGMENT
	target.y = maxf(target.y,start.y-reach+0.002)
	var limit := sqrt(maxf(0,reach*reach-pow(target.x-start.x,2)-pow(target.y-start.y,2)))
	target.z = clampf(target.z,start.z-limit,start.z+limit)
	var contact := sk.to_global(target+point)
	contacts[i] = {"from":probe+Vector3.UP*0.34,"point":contact,"floor":hit.get("position",probe),
		"gap":(contact-hit.position).dot(hit.normal) if hit else INF,"stance":grounded and (strength < 0.01 or t<=stance)}
	var stamp := Time.get_ticks_usec()
	var axis := target-start
	var bend := Vector3.BACK.slide(axis.normalized()).normalized()
	var length := lerpf(0.43,SEGMENT,strength)
	var knee := (target+start)*0.5 + bend*sqrt(maxf(0,length*length-axis.length_squared()*0.25))
	var upper := Basis(Quaternion(Vector3.DOWN,(knee-start).normalized()))
	var lower := Basis(Quaternion(Vector3.DOWN,(target-knee).normalized()))
	_apply(thigh,upper,start-upper*rest[thigh].origin)
	_apply(side+"Shin",lower,target-lower*ankle)
	_apply(side+"Toe",toe_basis,target+toe_origin)
	_apply(side+"Boot",basis,target+boot_origin)
	_line(lining[i*2],target.lerp(knee,0.66),knee)
	_line(lining[i*2+1],knee,start)
	skeleton_us += Time.get_ticks_usec()-stamp

func _line(piece: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var axis := b-a
	piece.transform = Transform3D(Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis.from_scale(Vector3(1,axis.length()+0.055,1)),a.lerp(b,0.5))

func _apply(key: String, rotation: Basis, translation: Vector3) -> void:
	sk.set_bone_global_pose(ids[key],Transform3D(rotation,translation)*rest[key])
