extends Node3D

var book: Node3D
var lid: Node3D
var seals: Array[Label3D] = []
var active := -1
var elapsed := 0.0

func configure(artifact: Node3D) -> void:
	name = "Hall of Ancient Spells"
	add_child(preload("res://assets/models/lesson_artifacts/spell_hall.glb").instantiate())
	var solid := StaticBody3D.new()
	add_child(solid)
	get_parent()._add_box_collider(solid, Vector3(0,0.5,0), Vector3(2.4,1.05,1.48))
	for side in [-1,1]:
		for z in [-1.65,1.25]:
			get_parent()._add_box_collider(solid, Vector3(side*2.7,1.8,z), Vector3(.85,3.8,.85))
		get_parent()._add_box_collider(solid, Vector3(side*1.52,.32,-.42), Vector3(.65,.65,.52))
	book = artifact.model
	book.rotation.x = deg_to_rad(48)
	lid = book.find_child("HingedCover",true,false)
	for i in 5:
		var seal := Label3D.new()
		seal.text = ["✦","◇","☽","△","☆"][i]
		seal.font_size = 100
		seal.pixel_size = .006
		seal.outline_size = 3
		seal.outline_modulate = Color("33204f")
		seal.position = Vector3((i-2)*.82, 2.94-.12*(i-2)*(i-2), -.55)
		seal.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		add_child(seal)
		seals.append(seal)

func sync(count: int, animate: bool) -> void:
	if active == count: return
	active = count
	for i in 5:
		seals[i].modulate = Color(["ffd36b","7ef0ff","ff9be6","9dff9a","c9a2ff"][i]) if i < active else Color("53496b")
	var angle := -2.94 if count == 5 else 0.0
	if animate and count == 5:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(lid, "rotation:z", angle, 1.1)
	else:
		lid.rotation.z = angle

func _process(delta: float) -> void:
	elapsed += delta
	book.position.y = .085 * sin(elapsed*1.7)
	book.rotation.y = .20 * sin(elapsed*.85)
