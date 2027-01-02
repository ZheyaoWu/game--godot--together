extends RefCounted
# A continuous rounded edge with flat seat faces, rolled corners and smooth seams.
static func soften(m,r,cloth=false,pillow=false):
	var size=m.scale
	if m.mesh is BoxMesh: size*=m.mesh.size
	m.scale=Vector3.ONE
	var half=size*.5
	r=minf(r,half[half.min_axis_index()]*.94)
	var core=half-Vector3.ONE*r
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps=28 if pillow else (18 if cloth else 8)
	var roll=5 if cloth else 3
	var thin=half.min_axis_index()
	var start=0
	var stride=steps+1
	for axis in 3:
		var u=(axis+1)%3
		var v=(axis+2)%3
		for signum in [-1.,1.]:
			# Evaluate each cushion point just once. Retain separate face UVs at seams.
			for i in stride:
				for j in stride:
					var p=half
					p[axis]*=signum
					for dim in [u,v]:
						var n=i if dim==u else j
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
						var uprise=.226 if pillow else minf(.155,r*.37)
						var fullness=(1.-x*x)*(1.-y*y)
						var seam=absf(t)-.78
						var tuck=exp(-seam*seam*210.)*.043
						var pleat=sin(x*21.+sin(y*8.))*pow(absf(y),4.)+cos(y*19.-x*4.)*pow(absf(x),5.)
						if pillow:
							pos[a]*=.92+.09*y*y
							pos[b]*=.91+.1*x*x
							pleat+=.59*sin(13.*x+y)*absf(y)+.35*sin(y*17.+x)*absf(x)
							normal[thin]+=.16*pleat*t
						pos+=normal*(uprise*fullness*t*t-r*(tuck+.036*pleat))
						normal[a]+=uprise*2.*x*(1.-y*y)*absf(t)/half[a]
						normal[b]+=uprise*2.*y*(1.-x*x)*absf(t)/half[b]
						st.set_color(Color(t*.5+.5,.5+.44*fullness,.5+.24*pleat))
					st.set_normal(normal.normalized())
					st.set_uv(Vector2(p[u],p[v]))
					st.add_vertex(pos)
					if i and j:
						var corner=start+(i-1)*stride+j-1
						for k in ([0,2,3,0,3,1] if signum>0. else [0,1,3,0,3,2]):
							st.add_index(corner+(k&1)*stride+(k>>1))
			start+=stride*stride
	m.mesh=st.commit()
	if cloth:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://weave81.gdshader")
		mat.set_shader_parameter("dye",m.material_override.albedo_color)
		mat.set_shader_parameter("flax",pillow)
		mat.next_pass=m.material_override.next_pass
		m.material_override=mat
	return m

# Work along the surface from the seat through the rolled front edge to the fringe.
static func blanket(m):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last=[]
	for j in 73:
		var t=j/72.
		var row=[]
		var arc=smoothstep(.5,.7,t)*PI*.5
		for i in 81:
			var u=i/80.
			var a=TAU*(4.6*u+.13*sin(u*8.+t*3.1)+.057*sin(18.*u-t*4.))
			var fold=(.059*sin(a)+.019*sin(a*2.+.68)+.039*sin(u*9.+t*3.))*(1.-.37*t)
			var r=.317+fold*(.42+.42*sin(arc))
			var x=2.27+2.17*u-.45*t+.088*sin(t*7.+u)
			var y=2.063+cos(arc)*r-4.39*maxf(0.,t-.7)*(1.+.071*sin(8.*u))
			var z=2.345+sin(arc)*r-4.93*maxf(0.,.5-t)
			var p=Vector3(x,y,z)
			var n=Vector3(-.67*cos(a)-.21*cos(a*2.+.68),cos(arc),sin(arc)).normalized()
			row.append([p,n,Vector2(u,t)])
		if j:
			for k in 80:
				for pt in [last[k],row[k],row[k+1],last[k],row[k+1],last[k+1]]:
					st.set_normal(pt[1])
					st.set_uv(pt[2])
					st.add_vertex(pt[0])
		last=row
	for i in 80:
		var p=last[i][0]
		var tip=p+Vector3(.028*sin(i),-.14-.049*sin(i*4.),.013*cos(i))
		var v=Vector3.RIGHT*.008
		for pt in [p-v,tip-v,tip+v,p-v,tip+v,p+v]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(i/80.,1.))
			st.add_vertex(pt)
	st.index()
	m.mesh=st.commit()
	var wool=ShaderMaterial.new()
	wool.shader=preload("res://weave81.gdshader")
	wool.set_shader_parameter("throw_rug",true)
	wool.set_shader_parameter("dye",m.material_override.albedo_color)
	wool.next_pass=m.material_override.next_pass
	m.material_override=wool
