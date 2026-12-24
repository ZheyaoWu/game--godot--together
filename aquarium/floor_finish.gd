extends RefCounted

static func finish(mesh,width=1.,tint="b88051"):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://joinery.gdshader")
	mat.set_shader_parameter("board_width",width)
	mat.set_shader_parameter("honey",Color(tint))
	mesh.material_override=mat
	return mesh
