extends MeshInstance3D
## Continuous rings outside the terrain. Each layer has its own skyline and haze.
const SECTORS := 512
var material := StandardMaterial3D.new()

func build() -> void:
	name = "Distant Violet Peaks"
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = 713
	noise.frequency = 0.025
	noise.fractal_octaves = 5
	var forest := RandomNumberGenerator.new()
	forest.seed = 941
	for layer in 3:
		var radius := 215.0 - 49.0*layer
		var mist: Color = [Color("c49cc8"),Color("9788bc"),Color("575885")][layer]
		var shadow: Color = [Color("8068a4"),Color("554f8b"),Color("33305c")][layer]
		var previous := Vector3.ZERO
		var prior_edge := Vector3.ZERO
		for i in SECTORS+1:
			var a := TAU*float(i%SECTORS)/SECTORS
			var radial := Vector3(sin(a),0,cos(a))
			var peak := radial*radius
			var n := noise.get_noise_2d(peak.x,peak.z)
			var elevation := 0.122+0.044*sin(7*a+layer*2.7)+0.155*n
			peak.y = radius*maxf(0.015,elevation*(1.0-layer*0.28))
			var foot := radial*(radius-21.0) - Vector3.UP*7.0
			var edge := peak.lerp(foot,clampf((peak.y-25.0)*.013+absf(n)*.21,.02,.36))
			if i:
				var prior_foot := previous*Vector3(1,0,1)*((radius-21.0)/radius)-Vector3.UP*7.0
				var slope := clampf(.43+(peak.y-previous.y)*.092,.08,.92)
				var tint := shadow.lerp(mist,slope*.77)
				var snow := Color("ffe1cb").lerp(Color("ac94c4"),slope) if layer==0 and peak.y>23 else tint
				_triangle(surface,previous,peak,edge,snow,snow,tint)
				_triangle(surface,previous,edge,prior_edge,snow,tint,tint)
				_triangle(surface,prior_foot,prior_edge,edge,mist,tint,tint)
				_triangle(surface,prior_foot,edge,foot,mist,tint,mist)
				if layer == 2:
					for k in 3:
						var origin := previous.lerp(peak,k/3.0)-Vector3.UP*.27
						var height := forest.randf_range(.85,3.8)
						var half_width := Vector3(radial.z,0,-radial.x)*height*.21
						_triangle(surface,origin-half_width,origin+half_width,origin+Vector3.UP*height,tint,tint,shadow)
			previous = peak
			prior_edge = edge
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
