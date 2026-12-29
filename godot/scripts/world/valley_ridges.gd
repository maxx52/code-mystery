extends MeshInstance3D
## Layered, snow-lit silhouettes beyond the walkable terrain.
var material := StandardMaterial3D.new()

func build() -> void:
	name = "Distant Violet Peaks"
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = 713
	noise.frequency = 0.064
	noise.fractal_octaves = 5
	for layer in 2:
		var radius := 164.0 - 31.0*layer
		var crest := Color("d396b5") if layer == 0 else Color("897dba")
		var base := Color("6d6299") if layer == 0 else Color("453976")
		var previous := Vector3.ZERO
		var foot := Vector3.ZERO
		for i in 513:
			var radial := Vector3.FORWARD.rotated(Vector3.UP,TAU*float(i%512)/512.0)
			var p := radial*radius
			var ridge := absf(noise.get_noise_2d(p.x,p.z))
			p.y = 25.0 - 11.0*layer + 7.0*sin(radial.x*14.0) + 18.0*ridge
			if i:
				var low := p*Vector3(0.78,0,0.78) - Vector3.UP*5.0
				var left := previous*Vector3(0.78,0,0.78) - Vector3.UP*5.0
				var slope := clampf(0.43+(p.y-previous.y)*0.07,0.08,0.78)
				var tint := crest.lerp(base,slope)
				var mid := p.lerp(low,0.32+0.22*ridge)
				# Sloping facets and a thin rose-lit cap above the valley haze.
				var snow := crest.lightened(0.24) if p.y>27 else crest
				_triangle(surface,previous,p,mid,snow,snow,tint)
				_triangle(surface,previous,mid,foot,crest,tint,base)
				_triangle(surface,left,foot,mid,base,base,tint)
				_triangle(surface,left,mid,low,base,tint,base)
			foot = p.lerp(p*Vector3(0.78,0,0.78)-Vector3.UP*5.0,0.32+0.22*ridge)
			previous = p
	material.vertex_color_use_as_albedo = true
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(material)
	mesh = surface.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color) -> void:
	surface.set_color(ca)
	surface.add_vertex(a)
	surface.set_color(cb)
	surface.add_vertex(b)
	surface.set_color(cc)
	surface.add_vertex(c)
