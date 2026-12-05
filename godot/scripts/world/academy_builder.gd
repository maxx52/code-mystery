extends RefCounted
## Procedural architectural kit: custom extruded meshes, arches, roof courses and tower rings.
## The Academy silhouette is authored as meshes; no stock cube/cylinder architecture is used.

const Stone = preload("res://materials/stone.tres")
const Roof = preload("res://materials/roof.tres")
const Gold = preload("res://materials/gold.tres")
const Glass = preload("res://materials/stained_glass.tres")
const Grass = preload("res://materials/grass.tres")
const Water = preload("res://materials/waterfall.tres")
const TreeModel = preload("res://assets/models/tree.glb")
const OakModel = preload("res://assets/models/oak.glb")
const RockModel = preload("res://assets/models/rock.glb")
const FlowerModel = preload("res://assets/models/flower.glb")

var root: Node3D
var rng := RandomNumberGenerator.new()
var quest_areas: Array[Area3D] = []
var material_cache: Dictionary = {}
var quest_nodes: Dictionary = {}
var effect_nodes: Dictionary = {}
var tree_index := 0

func build(parent: Node3D) -> Array[Area3D]:
	root = Node3D.new()
	root.name = "AcademyModularWorld"
	parent.add_child(root)
	rng.seed = 726_193
	_build_terrain()
	_build_main_academy()
	_build_courtyard()
	_build_nature()
	_build_mountains_and_water()
	_build_portals()
	_build_quest_sites()
	_combine_static_meshes()
	return quest_areas

func _material(color: Color, roughness := 0.84) -> StandardMaterial3D:
	var key := "%s|%.3f" % [color.to_html(true), roughness]
	if material_cache.has(key):
		return material_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_cache[key] = m
	return m

func _combine_static_meshes() -> void:
	var batches: Dictionary = {}
	for instance in root.find_children("*", "MeshInstance3D", true, false):
		if instance.mesh == null or instance.material_override == null or instance.get_meta("dynamic_world", false):
			continue
		var material: Material = instance.material_override
		var key: int = material.get_instance_id()
		if not batches.has(key):
			var surface_tool := SurfaceTool.new()
			surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			batches[key] = {"tool":surface_tool, "material":material}
		var transform: Transform3D = root.global_transform.affine_inverse() * instance.global_transform
		for surface in instance.mesh.get_surface_count():
			batches[key]["tool"].append_from(instance.mesh, surface, transform)
		instance.queue_free()
	for key in batches:
		var batch: Dictionary = batches[key]
		var combined: ArrayMesh = batch["tool"].commit()
		if combined and combined.get_surface_count() > 0:
			_mesh_node("StaticBatch_%d" % key, combined, batch["material"])

func _mesh_node(node_name: String, mesh: Mesh, material: Material, position := Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(instance)
	return instance

func _surface_mesh(vertices: PackedVector3Array, indices: PackedInt32Array, color := Color.WHITE) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	for i in range(0, indices.size(), 3):
		var a := indices[i]; var b := indices[i + 1]; var c := indices[i + 2]
		var normal := (vertices[b] - vertices[a]).cross(vertices[c] - vertices[a]).normalized()
		normals[a] += normal; normals[b] += normal; normals[c] += normal
	for i in normals.size(): normals[i] = normals[i].normalized()
	arrays[Mesh.ARRAY_NORMAL] = normals
	var colors := PackedColorArray()
	colors.resize(vertices.size())
	colors.fill(color)
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _quad(v: PackedVector3Array, ix: PackedInt32Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var start := v.size()
	v.append_array(PackedVector3Array([a, b, c, a, c, d]))
	ix.append_array(PackedInt32Array([start, start + 1, start + 2, start + 3, start + 4, start + 5]))

func _box_surface(size: Vector3) -> ArrayMesh:
	var h := size * 0.5
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	_quad(v, ix, Vector3(-h.x,-h.y,h.z), Vector3(h.x,-h.y,h.z), Vector3(h.x,h.y,h.z), Vector3(-h.x,h.y,h.z))
	_quad(v, ix, Vector3(h.x,-h.y,-h.z), Vector3(-h.x,-h.y,-h.z), Vector3(-h.x,h.y,-h.z), Vector3(h.x,h.y,-h.z))
	_quad(v, ix, Vector3(-h.x,-h.y,-h.z), Vector3(-h.x,-h.y,h.z), Vector3(-h.x,h.y,h.z), Vector3(-h.x,h.y,-h.z))
	_quad(v, ix, Vector3(h.x,-h.y,h.z), Vector3(h.x,-h.y,-h.z), Vector3(h.x,h.y,-h.z), Vector3(h.x,h.y,h.z))
	_quad(v, ix, Vector3(-h.x,h.y,h.z), Vector3(h.x,h.y,h.z), Vector3(h.x,h.y,-h.z), Vector3(-h.x,h.y,-h.z))
	_quad(v, ix, Vector3(-h.x,-h.y,-h.z), Vector3(h.x,-h.y,-h.z), Vector3(h.x,-h.y,h.z), Vector3(-h.x,-h.y,h.z))
	return _surface_mesh(v, ix)

func _gable_mesh(width: float, depth: float, wall_height: float, ridge_height: float) -> ArrayMesh:
	var x := width * 0.5
	var z := depth * 0.5
	var profile := [Vector2(-x,0), Vector2(x,0), Vector2(x,wall_height), Vector2(0,ridge_height), Vector2(-x,wall_height)]
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for side in [-z, z]:
		var base := v.size()
		for p in profile: v.append(Vector3(p.x, p.y, side))
		if side > 0:
			for i in range(1, profile.size() - 1): ix.append_array(PackedInt32Array([base, base + i, base + i + 1]))
		else:
			for i in range(1, profile.size() - 1): ix.append_array(PackedInt32Array([base, base + i + 1, base + i]))
	for i in profile.size():
		var j := (i + 1) % profile.size()
		_quad(v, ix, Vector3(profile[i].x,profile[i].y,-z), Vector3(profile[j].x,profile[j].y,-z), Vector3(profile[j].x,profile[j].y,z), Vector3(profile[i].x,profile[i].y,z))
	return _surface_mesh(v, ix)

func _build_main_academy() -> void:
	_mesh_node("GreatHallGabledMasonry", _gable_mesh(21.0, 11.0, 6.4, 10.1), Stone, Vector3(0,0,-13))
	_mesh_node("NorthWingMasonry", _gable_mesh(8.5, 9.0, 4.9, 7.3), Stone, Vector3(-14.6,0,-12))
	_mesh_node("SouthWingMasonry", _gable_mesh(8.5, 9.0, 4.9, 7.3), Stone, Vector3(14.6,0,-12))
	_roof_gable(21.8, 11.8, 6.45, 10.25, Vector3(0,0.12,-13))
	_roof_gable(9.2, 9.7, 4.95, 7.45, Vector3(-14.6,0.12,-12))
	_roof_gable(9.2, 9.7, 4.95, 7.45, Vector3(14.6,0.12,-12))
	for i in range(5):
		_arch_window(Vector3(-7.4 + i * 3.7, 1.1, -7.42), 1.55, 3.2, 0.22, i)
	for side in [-1, 1]:
		for i in range(2):
			_arch_window(Vector3(side * 14.6 + (i - 0.5) * 4.0, 0.8, -7.35), 1.35, 2.6, 0.18, i + 2)
		_tower(Vector3(side * 13.5, 0, -17.3), 2.15, 11.7, 12)
		_balcony(Vector3(side * 9.5, 2.3, -7.4))
	_arch_door(Vector3(0, 0, -7.38), 2.8, 4.6)
	for y in [0.35, 0.62, 5.9, 6.25]:
		_gold_band(Vector3(0,y,-13), 21.15, 0.12, 11.1)
	_add_collision(Vector3(0,3.2,-13), Vector3(21,6.4,11))
	_add_collision(Vector3(-14.6,2.45,-12), Vector3(8.5,4.9,9))
	_add_collision(Vector3(14.6,2.45,-12), Vector3(8.5,4.9,9))

func _roof_gable(width: float, depth: float, eave: float, ridge: float, origin: Vector3) -> void:
	var half_w := width * 0.5
	var half_d := depth * 0.5
	for side in [-1, 1]:
		var v := PackedVector3Array()
		var ix := PackedInt32Array()
		var edge_x: float = float(side) * half_w
		_quad(v,ix,Vector3(edge_x,eave,-half_d),Vector3(edge_x,eave,half_d),Vector3(0,ridge,half_d),Vector3(0,ridge,-half_d))
		_mesh_node("PurpleEnamelRoof",_surface_mesh(v,ix),Roof,origin)
		# Raised seams and gilded edging articulate roof planes and retain scale at game distance.
		for t in range(1, 9):
			var f: float = float(t) / 9.0
			var x: float = lerpf(-half_w, half_w, f)
			var roof_y: float = lerpf(eave, ridge, 1.0 - abs(x) / half_w) + 0.025
			_line_mesh("RoofStandingSeam",Vector3(x,roof_y,-half_d),Vector3(x*0.52,roof_y+0.12,0),0.045,Gold,origin)
		_line_mesh("GildedEave",Vector3(-half_w,eave+0.08,side*half_d),Vector3(half_w,eave+0.08,side*half_d),0.12,Gold,origin)

func _arch_window(pos: Vector3, width: float, height: float, depth: float, variant: int) -> void:
	var frame := _material(Color("d9c6a9"),0.63)
	var pane_colors := [Color("74d8d1"),Color("a582e4"),Color("f1b878"),Color("dc83b7")]
	var pane := _material(pane_colors[variant % pane_colors.size()],0.24)
	pane.emission_enabled = true
	pane.emission = pane_colors[variant % pane_colors.size()]
	pane.emission_energy_multiplier = 0.27
	var arch := _arch_shape(width,height,depth,0.2)
	_mesh_node("ArchedStainedGlass",arch,pane,pos+Vector3(0,0,depth*0.52))
	# Stone voussoirs follow the arch rather than using a rectangular window cutout.
	var segments := 13
	for i in range(segments):
		var a0 := PI * float(i) / segments
		var a1 := PI * float(i+1) / segments
		var r := width*0.5+0.16
		var p0 := Vector3(cos(a0)*r,height-width*0.5+sin(a0)*r,0)
		var p1 := Vector3(cos(a1)*r,height-width*0.5+sin(a1)*r,0)
		_line_mesh("CarvedArchStone",p0,p1,0.15,frame,pos)
	_line_mesh("WindowMullion",Vector3(0,0.2,0),Vector3(0,height-width*0.5,0),0.07,Gold,pos)
	_line_mesh("WindowTransom",Vector3(-width*0.42,height*0.55,0),Vector3(width*0.42,height*0.55,0),0.06,Gold,pos)

func _arch_shape(width: float,height: float,depth: float,curve_ratio: float) -> ArrayMesh:
	var v:=PackedVector3Array(); var ix:=PackedInt32Array()
	var radius:=width*0.5; var spring_y:=height-radius
	var outline:=PackedVector2Array([Vector2(-radius,0),Vector2(radius,0),Vector2(radius,spring_y)])
	for i in range(9):
		var a:=PI*float(i)/8.0
		outline.append(Vector2(cos(a)*radius,spring_y+sin(a)*radius))
	outline.append(Vector2(-radius,spring_y))
	var front:=v.size()
	for p in outline:v.append(Vector3(p.x,p.y,depth*0.5))
	v.append(Vector3(0,height*0.47,depth*0.5))
	var center:=v.size()-1
	for i in outline.size():ix.append_array(PackedInt32Array([center,front+i,front+(i+1)%outline.size()]))
	return _surface_mesh(v,ix)

func _arch_door(pos: Vector3,width: float,height: float) -> void:
	var door_material:=_material(Color("4c385f"),0.54)
	_mesh_node("GrandArchedEntry",_arch_shape(width,height,0.18,0),door_material,pos+Vector3(0,0,0.1))
	for i in range(15):
		var a0:=PI*float(i)/14.0;var a1:=PI*float(i+1)/14.0;var r:=width*0.5+0.24;var sy:=height-width*0.5
		_line_mesh("EntryCarvedStone",Vector3(cos(a0)*r,sy+sin(a0)*r,0),Vector3(cos(a1)*r,sy+sin(a1)*r,0),0.22,Gold,pos)
	_line_mesh("DoorThreshold",Vector3(-width*0.62,0,0),Vector3(width*0.62,0,0),0.32,Gold,pos)

func _tower(pos: Vector3,radius: float,height: float,segments: int) -> void:
	var v:=PackedVector3Array();var ix:=PackedInt32Array()
	var rings:=PackedFloat32Array([0.0,0.35,height*0.72,height*0.8])
	var radii:=PackedFloat32Array([radius*1.12,radius,height*0.92,radius*1.05])
	for ri in rings.size():
		for s in segments:
			var a:=TAU*float(s)/segments
			v.append(Vector3(cos(a)*radii[ri],rings[ri],sin(a)*radii[ri]))
	for ri in range(rings.size()-1):
		for s in segments:
			var n:=(s+1)%segments;var a:=ri*segments+s;var b:=ri*segments+n;var c:=(ri+1)*segments+n;var d:=(ri+1)*segments+s
			ix.append_array(PackedInt32Array([a,b,c,a,c,d]))
	_mesh_node("OctagonalCarvedTower",_surface_mesh(v,ix),Stone,pos)
	for ring_y in [0.4,height*0.25,height*0.5,height*0.72,height*0.8]:
		var rr:float=radius*(1.12-0.18*float(ring_y)/height)
		for s in segments:
			var a:=TAU*float(s)/segments;var b:=TAU*float(s+1)/segments
			_line_mesh("TowerGildedCourse",Vector3(cos(a)*rr,ring_y,sin(a)*rr),Vector3(cos(b)*rr,ring_y,sin(b)*rr),0.1,Gold,pos)
	var roof_v:=PackedVector3Array();var roof_ix:=PackedInt32Array()
	for s in segments:
		var a:=TAU*float(s)/segments;var b:=TAU*float(s+1)/segments
		var base:=roof_v.size();roof_v.append_array(PackedVector3Array([Vector3(cos(a)*radius*1.28,height*0.8,sin(a)*radius*1.28),Vector3(cos(b)*radius*1.28,height*0.8,sin(b)*radius*1.28),Vector3(0,height*1.28,0)]));roof_ix.append_array(PackedInt32Array([base,base+1,base+2]))
	_mesh_node("VioletSpireRoof",_surface_mesh(roof_v,roof_ix),Roof,pos)
	for row in range(5):
		var y:=height*0.81+float(row)*height*0.087
		_line_mesh("SpireGoldFillet",Vector3(-radius*0.24,y,0),Vector3(radius*0.24,y,0),0.045,Gold,pos)

func _balcony(pos: Vector3) -> void:
	var stone_color:=_material(Color("c9b8a7"))
	for y in [0.0,0.95]:
		var rail_material: Material = Stone if y == 0.0 else Gold
		_line_mesh("BalconyRail",Vector3(-2.0,y,0),Vector3(2.0,y,0),0.12,rail_material,pos)
	for i in range(9):_line_mesh("Baluster",Vector3(-1.85+i*0.4625,0.08,0),Vector3(-1.85+i*0.4625,0.9,0),0.065,stone_color,pos)
	for x in [-1.8,1.8]:
		var bracket:=_surface_mesh(PackedVector3Array([Vector3(x,0,0),Vector3(x,0.65,0),Vector3(x*0.72,0,0.55)]),PackedInt32Array([0,1,2]))
		_mesh_node("CarvedBalconyBracket",bracket,Gold,pos)

func _gold_band(pos:Vector3,width:float,thickness:float,depth:float)->void:
	var v:=PackedVector3Array();var ix:=PackedInt32Array()
	_quad(v,ix,Vector3(-width*0.5,0,-depth*0.5),Vector3(width*0.5,0,-depth*0.5),Vector3(width*0.5,thickness,-depth*0.5),Vector3(-width*0.5,thickness,-depth*0.5))
	_quad(v,ix,Vector3(width*0.5,0,depth*0.5),Vector3(-width*0.5,0,depth*0.5),Vector3(-width*0.5,thickness,depth*0.5),Vector3(width*0.5,thickness,depth*0.5))
	_mesh_node("GildedFacadeCornice",_surface_mesh(v,ix),Gold,pos)

func _line_mesh(node_name:String,a:Vector3,b:Vector3,width:float,material:Material,origin:Vector3)->void:
	var direction:=b-a
	if direction.length()<0.001:return
	var side:=direction.cross(Vector3.UP)
	if side.length()<0.001:side=direction.cross(Vector3.RIGHT)
	side=side.normalized()*width*0.5
	var up:=direction.normalized().cross(side).normalized()*width*0.5
	var v:=PackedVector3Array();var ix:=PackedInt32Array()
	_quad(v,ix,a-side-up,b-side-up,b+side-up,a+side-up)
	_quad(v,ix,a-side+up,a+side+up,b+side+up,b-side+up)
	_mesh_node(node_name,_surface_mesh(v,ix),material,origin)

func _build_terrain()->void:
	var v:=PackedVector3Array();var ix:=PackedInt32Array();var colors:=PackedColorArray()
	var extent:=70.0;var cells:=64
	for z in range(cells+1):
		for x in range(cells+1):
			var px:=-extent*0.5+extent*float(x)/cells;var pz:=-extent*0.5+extent*float(z)/cells
			var h:=0.08*sin(px*0.22)*cos(pz*0.18)+0.04*sin(pz*0.51+px*0.12)
			v.append(Vector3(px,h,pz));colors.append(Color(0.72+0.08*sin(px*0.3),0.83+0.08*cos(pz*0.22),0.65,1))
	for z in cells:
		for x in cells:
			var a:=z*(cells+1)+x;var b:=a+1;var c:=a+cells+2;var d:=a+cells+1
			ix.append_array(PackedInt32Array([a,d,c,a,c,b]))
	var mesh:=_surface_mesh(v,ix);var arrays:=mesh.surface_get_arrays(0);arrays[Mesh.ARRAY_COLOR]=colors;var colored:=ArrayMesh.new();colored.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	_mesh_node("RollingMeadowTerrain",colored,Grass,Vector3(0,-0.16,0))
	var body:=StaticBody3D.new();body.name="TerrainCollision";var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(70,0.7,70);shape.shape=box;shape.position.y=-0.2;body.add_child(shape);root.add_child(body)

func _build_courtyard()->void:
	for i in range(16):
		var t:=float(i)/15.0;var z:=17.0-t*31.0;var x:=sin(t*PI)*2.8
		var p:=_box_surface(Vector3(3.2,0.18,1.9));_mesh_node("HandCutCourtyardPaving",p,_material(Color(0.73+0.06*sin(i*2),0.67+0.04*cos(i),0.65)),Vector3(x,0.01,z))
		var collider:=StaticBody3D.new();var cs:=CollisionShape3D.new();var bs:=BoxShape3D.new();bs.size=Vector3(3.2,0.2,1.9);cs.shape=bs;cs.position=Vector3(x,0.0,z);collider.add_child(cs);root.add_child(collider)
	for side in [-1,1]:
		for i in range(6):
			var p:=Vector3(side*(7.5+float(i%2)*2.0),0.0,10.0-float(i)*4.0)
			if i%3==0:_flower_cluster(p)
			else:_shrub(p,1.4+0.3*(i%2))

func _build_nature()->void:
	for i in range(20):
		var angle:=TAU*float(i)/20.0;var radius:=21.0+float(i%4)*2.8
		var pos:=Vector3(cos(angle)*radius,0,sin(angle)*radius+1.0)
		if abs(pos.x)<12 and pos.z<4:continue
		_tree(pos,1.0+0.25*(i%4))
	for pos in [Vector3(-13,0,5),Vector3(-17,0,13),Vector3(13,0,5),Vector3(17,0,13)]:
		_tree(pos,0.82)
	for i in range(42):
		var x:=rng.randf_range(-32,32);var z:=rng.randf_range(-27,25)
		if abs(x)<11 and z<3:continue
		if i%4==0:_flower_cluster(Vector3(x,0,z))
		else:_shrub(Vector3(x,0,z),rng.randf_range(0.65,1.5))
	for i in range(12):
		var angle:=TAU*float(i)/12.0+0.19
		var rock:Node3D=RockModel.instantiate()
		rock.name="KenneyCC0Rocks"
		rock.position=Vector3(cos(angle)*30.0,0.0,sin(angle)*30.0)
		rock.scale=Vector3.ONE*rng.randf_range(1.0,2.4)
		root.add_child(rock)

func _tree(pos:Vector3,scale:float)->void:
	var packed:PackedScene=OakModel if tree_index%3==0 else TreeModel
	var tree:Node3D=packed.instantiate()
	tree.name="KenneyCC0Oak" if tree_index%3==0 else "KenneyCC0Tree"
	tree.position=pos
	tree.scale=Vector3.ONE*scale*4.6
	tree.rotation.y=rng.randf_range(0.0,TAU)
	root.add_child(tree)
	tree_index+=1

func _foliage_cluster(pos:Vector3,scale:float)->void:
	var mat:=_material([Color("3f876f"),Color("4e9a73"),Color("70a86d"),Color("569b8e")][rng.randi_range(0,3)],0.94)
	for i in range(3):
		var mesh:=SphereMesh.new();mesh.radial_segments=9;mesh.rings=5;mesh.radius=1.0
		var node:=_mesh_node("FacetedLeafCanopy",mesh,mat,pos+Vector3(rng.randf_range(-0.65,0.65),rng.randf_range(-0.35,0.5),rng.randf_range(-0.6,0.6)))
		node.scale=Vector3(scale*0.78,scale*0.62,scale*0.75)

func _shrub(pos:Vector3,scale:float)->void:
	_foliage_cluster(pos+Vector3(0,0.48*scale,0),scale*0.42)

func _flower_cluster(pos:Vector3)->void:
	for i in range(7):
		var flower:Node3D=FlowerModel.instantiate()
		flower.name="KenneyCC0PurpleFlower"
		var angle:=TAU*float(i)/7.0
		flower.position=pos+Vector3(cos(angle)*rng.randf_range(0.12,0.52),0,sin(angle)*rng.randf_range(0.12,0.52))
		flower.rotation.y=rng.randf_range(0.0,TAU)
		flower.scale=Vector3.ONE*rng.randf_range(1.5,2.05)
		root.add_child(flower)

func _build_mountains_and_water()->void:
	for i in range(13):
		var angle:=TAU*float(i)/13.0;var p:=Vector3(cos(angle)*48.0,0,sin(angle)*48.0)
		var peak:=rng.randf_range(13.0,22.0);_mountain(p,peak,rng.randf_range(7.5,13.0),i)
	_waterfall(Vector3(-24,0,-19),9.0,12.0)
	_waterfall(Vector3(25,0,-23),7.0,9.0)

func _mountain(pos:Vector3,height:float,radius:float,index:int)->void:
	var v:=PackedVector3Array();var ix:=PackedInt32Array();var segments:=9;var rings:=4
	for r in range(rings):
		var f:=float(r)/rings;var y:=height*f;var rr:=radius*(1.0-f)*rng.randf_range(0.78,1.14)
		for s in range(segments):
			var a:=TAU*float(s)/segments;v.append(Vector3(cos(a)*rr,y,sin(a)*rr))
	for r in range(rings-1):
		for s in range(segments):
			var n:=(s+1)%segments;var a:=r*segments+s;var b:=r*segments+n;var c:=(r+1)*segments+n;var d:=(r+1)*segments+s;ix.append_array(PackedInt32Array([a,b,c,a,c,d]))
	var center:=v.size();v.append(Vector3(0,height,0));for s in range(segments):ix.append_array(PackedInt32Array([(rings-1)*segments+s,(rings-1)*segments+(s+1)%segments,center]))
	_mesh_node("DistantSculptedMountain",_surface_mesh(v,ix),_material(Color("788b9b") if index%3 else Color("8995aa")),pos)

func _waterfall(pos:Vector3,width:float,height:float)->void:
	var v:=PackedVector3Array();var ix:=PackedInt32Array();_quad(v,ix,Vector3(-width/2,height,0),Vector3(width/2,height,0),Vector3(width/2,0,0),Vector3(-width/2,0,0))
	var water:=_mesh_node("AnimatedWaterfall",_surface_mesh(v,ix),Water,pos)
	water.set_meta("dynamic_world",true)
	var particles:=GPUParticles3D.new();particles.name="WaterfallMist";particles.amount=64;particles.lifetime=2.2;particles.position=pos+Vector3(0,0.25,0.8);particles.emitting=true
	var process:=ParticleProcessMaterial.new();process.direction=Vector3(0,-1,0);process.initial_velocity_min=0.4;process.initial_velocity_max=1.8;process.gravity=Vector3(0,-1.2,0);process.scale_min=0.04;process.scale_max=0.12;process.color=Color(0.72,0.9,1,0.5);particles.process_material=process
	var draw:=SphereMesh.new();draw.radius=0.07;draw.height=0.14;draw.radial_segments=6;particles.draw_pass_1=draw;root.add_child(particles)
	water.set_meta("waterfall_height",height)

func _build_portals()->void:
	_portal(Vector3(-25,0,5),Color("65e9ef"),"forest")
	_portal(Vector3(25,0,4),Color("c183ff"),"library")
	_portal(Vector3(0,0,-31),Color("ffd67b"),"portal")

func _portal(pos:Vector3,color:Color,quest_id:String)->void:
	var material:=_material(color,0.2);material.emission_enabled=true;material.emission=color;material.emission_energy_multiplier=1.45
	var v:=PackedVector3Array();var ix:=PackedInt32Array();var sides:=32;var inner:=1.0;var outer:=1.32
	for s in sides:
		var a:=TAU*float(s)/sides;var b:=TAU*float(s+1)/sides;_quad(v,ix,Vector3(cos(a)*inner,1.9+sin(a)*inner,0),Vector3(cos(a)*outer,1.9+sin(a)*outer,0),Vector3(cos(b)*outer,1.9+sin(b)*outer,0),Vector3(cos(b)*inner,1.9+sin(b)*inner,0))
	_mesh_node("AncientPortalFrame",_surface_mesh(v,ix),Gold,pos)
	var corev:=PackedVector3Array([Vector3(-0.97,1.9,0),Vector3(0.97,1.9,0),Vector3(0.82,3.2,0),Vector3(-0.82,3.2,0)]);var coreix:=PackedInt32Array([0,1,2,0,2,3]);var portal_core:=_mesh_node("PortalShimmer",_surface_mesh(corev,coreix),material,pos+Vector3(0,0.08,0));portal_core.set_meta("dynamic_world",true);effect_nodes[quest_id]=portal_core
	var area:=Area3D.new();area.name="PortalInteraction:"+quest_id;area.position=pos+Vector3(0,0,0.6);var collision:=CollisionShape3D.new();var shape:=SphereShape3D.new();shape.radius=2.4;collision.shape=shape;area.add_child(collision);area.set_meta("quest_id",quest_id);area.set_meta("title","Портал Академии");root.add_child(area);quest_areas.append(area)

func _build_quest_sites()->void:
	for data in [["portal",Vector3(0,0.35,8),Color("ce8aff"),"Кристалл переменных"],["library",Vector3(-8,0.35,-4),Color("ffd477"),"Архив строк"],["robot",Vector3(8,0.35,-4),Color("8ae8ff"),"Мастерская чисел"],["forest",Vector3(-13,0.35,8),Color("9bffae"),"Лесной источник"],["loops",Vector3(12,0.35,10),Color("ffe589"),"Звёздный мост"],["while",Vector3(0,0.35,21),Color("a8f4ff"),"Сад светлячков"]]:
		var id:String=data[0];var pos:Vector3=data[1];var color:Color=data[2];var title:String=data[3]
		var glow:=_material(color,0.25);glow.emission_enabled=true;glow.emission=color;glow.emission_energy_multiplier=1.0
		var crystal:=_octahedron(0.68);var node:=_mesh_node("FloatingLessonCrystal:"+id,crystal,glow,pos);node.set_meta("quest_id",id);node.set_meta("dynamic_world",true);quest_nodes[id]=node
		var area:=Area3D.new();area.name="LessonArea:"+id;area.position=pos;var cs:=CollisionShape3D.new();var sphere:=SphereShape3D.new();sphere.radius=3.0;cs.shape=sphere;area.add_child(cs);area.set_meta("quest_id",id);area.set_meta("title",title);root.add_child(area);quest_areas.append(area)

func _octahedron(radius:float)->ArrayMesh:
	var v:=PackedVector3Array([Vector3(0,radius,0),Vector3(radius,0,0),Vector3(0,0,radius),Vector3(-radius,0,0),Vector3(0,0,-radius),Vector3(0,-radius,0)])
	var ix:=PackedInt32Array([0,1,2,0,2,3,0,3,4,0,4,1,5,2,1,5,3,2,5,4,3,5,1,4])
	return _surface_mesh(v,ix)

func _add_collision(pos:Vector3,size:Vector3)->void:
	var body:=StaticBody3D.new();body.name="AcademyCollision";var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=size;shape.shape=box;shape.position=pos;body.add_child(shape);root.add_child(body)

