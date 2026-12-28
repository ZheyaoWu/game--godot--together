extends Node3D

# Rounded walnut board with a routed rim and raised brass inlay.
func panel(w,h,r,z,depth,honey):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline=[]
	for corner in 4:
		var axis=Vector2.from_angle((corner+.5)*PI*.5)
		var center=Vector2(signf(axis.x)*(w*.5-r),signf(axis.y)*(h*.5-r))
		for j in 9:
			outline.append(center+Vector2.from_angle((corner+j/8.)*PI*.5)*r)
	for i in outline.size():
		var a=Vector3(outline[i].x,outline[i].y,z)
		var b=Vector3(outline[i-1].x,outline[i-1].y,z)
		var t=Vector3.BACK*depth
		for p in [a,b,Vector3(0,0,z),a,a-t,b,b,a-t,b-t]: st.add_vertex(p)
	st.generate_normals()
	var n=MeshInstance3D.new()
	n.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://wood.gdshader")
	mat.set_shader_parameter("honey",Color(honey))
	n.material_override=mat
	add_child(n)

func jewel(x,y,z,w,h,c):
	var n=MeshInstance3D.new()
	n.mesh=SphereMesh.new()
	n.mesh.radial_segments=16
	n.mesh.rings=8
	n.scale=Vector3(w,h,.084)
	n.position=Vector3(x,y,z)
	var metal=StandardMaterial3D.new()
	metal.albedo_color=Color(c)
	metal.metallic=.33
	metal.roughness=.29
	n.material_override=metal
	add_child(n)
	return n

func fish(x,y,k):
	jewel(x,y,.382,.74*k,.41*k,"ffcd72")
	for side in [-1,1]:
		jewel(x-.39*k,y+.067*side*k,.378,.3*k,.14*k,"e99a43").rotation.z=-side*.69
	jewel(x+.185*k,y+.04*k,.426,.082*k,.082*k,"53321e")

func build(title):
	panel(5.16,2.29,.42,.23,.23,"583522")
	panel(5.07,2.2,.39,.27,.04,"bd7b46")
	panel(4.89,2.02,.32,.295,.025,"edba74")
	panel(4.8,1.93,.29,.34,.045,"804324")
	for side in [-1,1]:
		for end in [-1,1]: jewel(side*2.17,end*.726,.35,.14,.14,"e5ad56")
	if title=="育苗室":
		fish(-1.5,.23,.91)
		fish(-1.69,-.25,.66)
		fish(-1.08,-.19,.48)
	else:
		fish(-1.5,.0,1.21)
		for i in 2: jewel(-1.+.11*i,.24+i*.19,.37,.113+i*.04,.113+i*.04,"ffdc86")
	var words=Label3D.new()
	add_child(words)
	words.position=Vector3(.57,.0,.36)
	words.text=tr(title)
	words.font_size=72
	words.pixel_size=minf(.012,2.95/maxf(1.,ThemeDB.fallback_font.get_string_size(words.text,HORIZONTAL_ALIGNMENT_LEFT,-1,72).x))
	words.modulate=Color("fff0c7")
	words.outline_size=5
	words.outline_modulate=Color("462316")
	words.double_sided=false
