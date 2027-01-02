extends Node3D
## Optional ground-contact overlay (G). All points are in world coordinates.
var lines := ImmediateMesh.new()
var text := Label.new()
var ink := StandardMaterial3D.new()

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.no_depth_test = true
	ink.render_priority = 100
	var wire := MeshInstance3D.new()
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wire.mesh = lines
	add_child(wire)
	var layer := CanvasLayer.new()
	add_child(layer)
	text.position = Vector2(18,115)
	text.add_theme_constant_override("outline_size",6)
	text.add_theme_font_size_override("font_size",19)
	layer.add_child(text)

func line(a: Vector3,b: Vector3,color: Color) -> void:
	lines.surface_set_color(color)
	lines.surface_add_vertex(a)
	lines.surface_add_vertex(b)

func update_view(player: CharacterBody3D, solver, state: String) -> void:
	lines.clear_surfaces()
	lines.surface_begin(Mesh.PRIMITIVE_LINES,ink)
	var collider: CollisionShape3D = player.get_node("CollisionShape3D")
	var capsule := collider.shape as CapsuleShape3D
	var r := capsule.radius
	var center := collider.global_position
	var axis := Vector3.UP*(capsule.height*0.5-r)
	for direction in [Vector3.RIGHT,Vector3.BACK]:
		for sign in [-1,1]:
			var edge: Vector3 = center+direction*r*sign
			line(edge-axis,edge+axis,Color.CYAN)
			for j in 24:
				var cap: Vector3 = center+axis*sign
				var a := PI*j/24.0
				var b := PI*(j+1)/24.0
				line(cap+r*(direction*cos(a)+Vector3.UP*sin(a)*sign),cap+r*(direction*cos(b)+Vector3.UP*sin(b)*sign),Color.CYAN)
	var v := player.get_real_velocity()
	text.text = "%s  %.2f м/с  grounded=%s\nY %.3f  Vy %.2f  уклон %.1f°\n" % [state,Vector2(v.x,v.z).length(),player.is_on_floor(),player.global_position.y,player.velocity.y,rad_to_deg(player.get_floor_angle()) if player.is_on_floor() else 0.0]
	if solver:
		for i in 2:
			var c: Dictionary = solver.contacts[i]
			var color := Color.YELLOW if i == 0 else Color.GREEN
			line(c.from,c.floor,color)
			for d in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
				line(c.point-d*0.04,c.point+d*0.04,color)
			text.text += "%s  %+.1f мм  %s\n" % ["L" if i == 0 else "R",1000*c.gap,"опора" if c.stance else ""]
		text.text += "IK %d мкс   скелет %d мкс   лучи %d" % [solver.elapsed_us,solver.skeleton_us,solver.queries]
	lines.surface_end()
