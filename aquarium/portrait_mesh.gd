extends RefCounted

# Flattened Blender portrait. UV.x identifies skin, hair or ink, UV.y is lid weight.
const HEAD=preload("res://mio_head.res")
const SKIN=preload("res://portrait_skin.gdshader")

func build(body):
	var model=MeshInstance3D.new()
	model.name="Mio"
	model.mesh=HEAD
	model.material_override=ShaderMaterial.new()
	model.material_override.shader=SKIN
	model.set_meta("eyelids",true)
	body.add_child(model)
