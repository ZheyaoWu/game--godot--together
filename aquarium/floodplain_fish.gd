extends "res://tetra.gd"
# Field fish share the fin rig, but not their silhouette or pigments.
func attach(st,part,parent):
	super.attach(st,part,parent)
	skins.back().shader=preload("res://floodplain.gdshader")
	skins.back().set_shader_parameter("species",kind)
	skins.back().set_shader_parameter("male",not female and not subadult)
	skins.back().set_shader_parameter("section",part)
	skins.back().set_shader_parameter("base",Color(palette[4]))
