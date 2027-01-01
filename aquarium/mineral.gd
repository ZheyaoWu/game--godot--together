extends RefCounted

static func apply(m,stone):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://mineral.gdshader")
	mat.set_shader_parameter("stone",stone)
	if m.material_override: mat.next_pass=m.material_override.next_pass
	m.material_override=mat
	return mat
