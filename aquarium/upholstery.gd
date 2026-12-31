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
	var steps=18 if cloth else 8
	var roll=5 if cloth else 3
	var thin=half.min_axis_index()
	for axis in 3:
		var u=(axis+1)%3
		var v=(axis+2)%3
		for signum in [-1.,1.]:
			for i in steps:
				for j in steps:
					for k in ([0,2,3,0,3,1] if signum>0. else [0,1,3,0,3,2]):
						var p=half
						p[axis]*=signum
						for dim in [u,v]:
							var n=i+(k&1) if dim==u else j+(k>>1)
							if n<roll: p[dim]=-half[dim]+r*n/roll
							elif n>steps-roll: p[dim]=half[dim]-r*(steps-n)/roll
							else: p[dim]=core[dim]*(2.*(n-roll)/(steps-2.*roll)-1.)
						var q=p.clamp(-core,core)
						var normal=(p-q).normalized()
						var pos=q+normal*r
						if cloth:
							var a=(thin+1)%3
							var b=(thin+2)%3
							var x=pos[a]/half[a]
							var y=pos[b]/half[b]
							var t=pos[thin]/half[thin]
							var uprise=minf(.155,r*.37)
							var fullness=(1.-x*x)*(1.-y*y)
							var seam=absf(t)-.78
							var tuck=exp(-seam*seam*210.)*.043
							var pleat=sin(x*21.+sin(y*8.))*pow(absf(y),4.)+cos(y*19.-x*4.)*pow(absf(x),5.)
							pos+=normal*(uprise*fullness*t*t-r*(tuck+.036*pleat))
							normal[a]+=uprise*2.*x*(1.-y*y)*absf(t)/half[a]
							normal[b]+=uprise*2.*y*(1.-x*x)*absf(t)/half[b]
							st.set_color(Color(t*.5+.5,.5+.44*fullness,.5+.24*pleat))
						st.set_normal(normal.normalized())
						st.set_uv(Vector2(p[u],p[v]))
						st.add_vertex(pos)
	st.index()
	m.mesh=st.commit()
	if cloth:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://weave81.gdshader")
		mat.set_shader_parameter("dye",m.material_override.albedo_color)
		mat.next_pass=m.material_override.next_pass
		m.material_override=mat
	return m
