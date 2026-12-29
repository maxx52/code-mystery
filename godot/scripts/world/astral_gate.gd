extends "res://scripts/world/facade_relief.gd"
## Two mirrored lancet arches, built in gate-local metres.
const GOLD := Color("ffc65d")
const LIGHT := Color("fff0b0")
const INK := Color("35215b")
const MARBLE := Color("f6dcbd")
const JADE := Color("4cffe5")

func _ready() -> void:
	relief.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sign_x: float in [-1,1]:
		var x := 1.59 * sign_x
		_block(Vector3(x,1.14,0),Vector3(.46,2.28,.55),MARBLE)
		_block(Vector3(x,1.19,.286),Vector3(.28,2.31,.04),INK)
		for y: float in [.22,.53,2.12,2.33]:
			_block(Vector3(x,y,0),Vector3(.65,.12,.68),GOLD)
		for y: float in [.83,1.33,1.83]:
			_jewel(Vector3(x,y,.36),.145)
		for i in 22:
			var a := _arch(sign_x,i/22.0)
			var b := _arch(sign_x,(i+1)/22.0)
			var axis := b-a
			var turn := atan2(axis.y,axis.x)
			var mid := (a+b)*.5
			var width := axis.length()+.017
			_block(mid,Vector3(width,.46,.54),MARBLE if i%2 else Color("dfbd97"),turn)
			_block(mid+Vector3.BACK*.28,Vector3(width,.31,.05),INK,turn)
			for offset: float in [-.18,.18]:
				_block(mid+Vector3.BACK*.31+Vector3(-axis.y,axis.x,0).normalized()*offset,Vector3(width,.052,.08),GOLD,turn)
			if i%4==1:
				_jewel(mid+Vector3.BACK*.36,.096)
		_block(Vector3(x*1.16,2.42,0),Vector3(.12,1.18,.14),GOLD)
		_jewel(Vector3(x*1.16,3.04,0),.145)
	_jewel(Vector3(0,4.52,.38),.32)
	_block(Vector3(0,4.94,0),Vector3(.055,.54,.055),LIGHT)
	_jewel(Vector3(0,5.21,0),.11)
	_finish()
	var mat := mesh.surface_get_material(0) as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Color("ffc472")
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_energy_multiplier = .38

func _arch(side: float, t: float) -> Vector3:
	return Vector3(side*1.59*(1.0-t*t),2.33+2.2*t,0)

func _jewel(at: Vector3, r: float) -> void:
	_block(at,Vector3(r,r,.095),GOLD,PI*.25)
	_block(at+Vector3.BACK*.052,Vector3(r*.61,r*.61,.046),JADE,PI*.25)
