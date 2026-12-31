extends RefCounted
# A continuous rounded edge with flat seat faces, rolled corners and smooth seams.
static func soften(m,r,cloth=false):
	var size=m.scale
	if m.mesh is BoxMesh: size*=m.mesh.size
	m.scale=Vector3.ONE
	var half=size*.5
	r=minf(r,half[half.min_axis_index()]*.94)
	var core=half-Vector3.ONE*r
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		var u=(axis+1)%3
		var v=(axis+2)%3
		for signum in [-1.,1.]:
			for i in 5:
				for j in 5:
					for k in ([0,2,3,0,3,1] if signum>0. else [0,1,3,0,3,2]):
						var p=half
						p[axis]*=signum
						for dim in [u,v]:
							var n=i+(k&1) if dim==u else j+(k>>1)
							p[dim]=(-1. if n<3 else 1.)*(core[dim]+absf(n-2.5)*r*.5-r*.25)
						var q=p.clamp(-core,core)
						var normal=(p-q).normalized()
						st.set_normal(normal)
						st.set_uv(Vector2(p[u],p[v]))
						st.add_vertex(q+normal*r)
	st.index()
	m.mesh=st.commit()
	if cloth:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://weave81.gdshader")
		mat.set_shader_parameter("dye",m.material_override.albedo_color)
		mat.next_pass=m.material_override.next_pass
		m.material_override=mat
	return m
