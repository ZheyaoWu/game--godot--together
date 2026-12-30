extends RefCounted
static var finishes={}
static func coat(mesh,key):
	if not finishes.has(key):
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://tank_lining.gdshader")
		mat.set_shader_parameter("kind",key)
		finishes[key]=mat
	mesh.material_override=finishes[key]
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func back(mesh,nursery): coat(mesh,1 if nursery else 0)
static func top(mesh): coat(mesh,2)
