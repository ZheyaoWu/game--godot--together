extends RefCounted

static func finish(mesh,width=1.,tint="b88051"):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://joinery.gdshader")
	mat.set_shader_parameter("board_width",width)
	mat.set_shader_parameter("honey",Color(tint))
	if mesh.mesh is BoxMesh and mesh.mesh.size.z>8.:
		mat.set_shader_parameter("floor_half",Vector2(mesh.mesh.size.x,mesh.mesh.size.z)*.5)
	mesh.material_override=mat
	return mesh
