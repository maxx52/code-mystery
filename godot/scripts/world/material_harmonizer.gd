class_name MaterialHarmonizer
extends RefCounted
## Collapses the number of WebGL shader variants compiled on the first frame.
## Every StandardMaterial3D in the playable world shares one culling, lighting,
## normal-map, vertex-colour and alpha-cutout profile. Meshes get the vertex
## attributes those defines require so the look stays the same.

const OPAQUE_ALPHA_SCISSOR := 0.01

static var _flat_normal_texture: ImageTexture

static func harmonize_tree(root: Node) -> void:
	if root == null:
		return
	var seen_materials := {}
	var mesh_cache := {}
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D:
			var inst := node as MeshInstance3D
			if inst.mesh == null:
				continue
			var preserve_vertex_color := inst.material_override is ShaderMaterial
			for surface in inst.get_surface_override_material_count():
				preserve_vertex_color = preserve_vertex_color or inst.get_surface_override_material(surface) is ShaderMaterial
			inst.mesh = _prepare_mesh(inst.mesh, mesh_cache, seen_materials, preserve_vertex_color)
			_harmonize_material(inst.material_override, seen_materials)
			for surface in inst.get_surface_override_material_count():
				_harmonize_material(inst.get_surface_override_material(surface), seen_materials)
		elif node is MultiMeshInstance3D:
			var multi := node as MultiMeshInstance3D
			if multi.multimesh == null or multi.multimesh.mesh == null:
				continue
			multi.multimesh.mesh = _prepare_mesh(multi.multimesh.mesh, mesh_cache, seen_materials, multi.material_override is ShaderMaterial)
			_harmonize_material(multi.material_override, seen_materials)
		elif node is CPUParticles3D:
			_harmonize_material((node as CPUParticles3D).material_override, seen_materials)

static func _prepare_mesh(mesh: Mesh, mesh_cache: Dictionary, seen_materials: Dictionary, preserve_vertex_color := false) -> Mesh:
	# ShaderMaterial overrides can consume COLOR for semantic data (for example,
	# Kira's bind-space eye mask). Keep variants separate and never whiten it.
	var cache_key := "%d:%s" % [mesh.get_instance_id(), "preserve-color" if preserve_vertex_color else "harmonized"]
	if not mesh_cache.has(cache_key):
		var source: Mesh = mesh
		var rebuilt: ArrayMesh = null
		if source is ArrayMesh:
			var am := source as ArrayMesh
			var arrays_by_surface: Array = []
			var needs_rebuild := false
			for surface in am.get_surface_count():
				var fmt := am.surface_get_format(surface)
				var arrays := am.surface_get_arrays(surface)
				var surface_material := am.surface_get_material(surface)
				var faces_harmonized: bool = surface_material is StandardMaterial3D \
					and (surface_material as StandardMaterial3D).vertex_color_use_as_albedo
				var force_white_color: bool = not preserve_vertex_color and not faces_harmonized
				var changed := false
				if not (fmt & Mesh.ARRAY_FORMAT_TEX_UV):
					var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var uvs := PackedVector2Array()
					uvs.resize(vertices.size())
					arrays[Mesh.ARRAY_TEX_UV] = uvs
					changed = true
				if force_white_color or not (fmt & Mesh.ARRAY_FORMAT_COLOR):
					var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var colors := PackedColorArray()
					colors.resize(vertices.size())
					colors.fill(Color.WHITE)
					arrays[Mesh.ARRAY_COLOR] = colors
					changed = true
				if changed:
					needs_rebuild = true
				arrays_by_surface.append(arrays)
			if needs_rebuild:
				rebuilt = ArrayMesh.new()
				rebuilt.resource_name = source.resource_name
				for surface in am.get_surface_count():
					rebuilt.add_surface_from_arrays(am.surface_get_primitive_type(surface), arrays_by_surface[surface])
					rebuilt.surface_set_material(surface, am.surface_get_material(surface))
				mesh_cache[cache_key] = rebuilt
			else:
				mesh_cache[cache_key] = source
		elif source is PrimitiveMesh:
			var primitive := source as PrimitiveMesh
			var arrays: Array = primitive.get_mesh_arrays()
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if not (arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array) or (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() != vertices.size():
				var uvs := PackedVector2Array()
				uvs.resize(vertices.size())
				arrays[Mesh.ARRAY_TEX_UV] = uvs
			var colors := PackedColorArray()
			colors.resize(vertices.size())
			colors.fill(Color.WHITE)
			arrays[Mesh.ARRAY_COLOR] = colors
			rebuilt = ArrayMesh.new()
			rebuilt.resource_name = source.resource_name
			rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			rebuilt.surface_set_material(0, primitive.surface_get_material(0))
			mesh_cache[cache_key] = rebuilt
		else:
			mesh_cache[cache_key] = source
	var prepared: Mesh = mesh_cache[cache_key]
	for surface in prepared.get_surface_count():
		_harmonize_material(prepared.surface_get_material(surface), seen_materials)
	return prepared

static func _flat_normal() -> ImageTexture:
	if _flat_normal_texture == null:
		var image := Image.create(2, 2, false, Image.FORMAT_RGB8)
		image.fill(Color(0.5, 0.5, 1.0))
		_flat_normal_texture = ImageTexture.create_from_image(image)
	return _flat_normal_texture

static func _harmonize_material(material: Material, seen_materials: Dictionary) -> void:
	if not material is StandardMaterial3D:
		return
	var id := material.get_instance_id()
	if seen_materials.has(id):
		return
	seen_materials[id] = true
	var standard := material as StandardMaterial3D
	standard.set_meta("harmonized", true)
	# One double-sided profile removes the DO_SIDE_CHECK shader variant split.
	standard.cull_mode = BaseMaterial3D.CULL_DISABLED
	standard.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	standard.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	# A neutral normal map gives every material the same NORMAL_MAP_USED
	# profile; materials that had no normal map are shaded identically.
	if not standard.normal_enabled or standard.normal_texture == null:
		standard.normal_texture = _flat_normal()
		standard.normal_enabled = true
	# Vertex colours are enabled on every material; meshes that did not use
	# them get a white colour attribute, so their shading is unchanged.
	standard.vertex_color_use_as_albedo = true
	match standard.transparency:
		BaseMaterial3D.TRANSPARENCY_DISABLED:
			# Opaque textures keep every pixel: the tiny threshold only clips
			# fully transparent texels and unifies opaque/scissor shaders.
			standard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			standard.alpha_scissor_threshold = OPAQUE_ALPHA_SCISSOR
		BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
			# Depth pre-pass creates a separate USE_OPAQUE_PREPASS pipeline.
			standard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
