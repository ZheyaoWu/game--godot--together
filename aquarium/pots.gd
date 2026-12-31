extends RefCounted
var model
var leaf_meshes={}

# Fold two leaf halves around a raised midrib. Interrupt the edge in
# opposing pairs for the mature monstera leaves.
func leaf(origin,angle,slope,length,width,species,index):
	var key=species*10+index%3
	if not leaf_meshes.has(key):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var shades=[["20654a","2c8155","479653"],["22634c","39855b","36705a"],["497f32","759935","326d3f"]][species]
		var base=Color(shades[index%3])
		for side in [-1,1]:
			for j in 32:
				for k in 4:
					for corner in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
						var t=(j+corner.x)/32.
						var u=(k+corner.y)*.25
						var span=pow(maxf(0.,sin(t*PI)),.52)
						if species==0:
							span=pow(span,.59)*(1.18-.45*t)
							if j+corner.x in [7,13,18,23,27]: span*=.38
						var v=Vector3(side*u*span,.16*sin(t*PI)-.21*t*t-.056*u*u*span,-t)
						var col=base.lightened(.08*(1.-u)+.04*side)
						if species==1 and k<3 and (j-k*2)%5 in [0,1]: col=Color("a3ce78")
						if k==0 and u==0: col=col.lightened(.23)
						st.set_color(col)
						st.add_vertex(v)
		st.generate_normals()
		leaf_meshes[key]=st.commit()
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.53
		leaf_meshes[key].surface_set_material(0,mat)
	var m=MeshInstance3D.new()
	m.mesh=leaf_meshes[key]
	model.add_child(m)
	m.position=origin
	m.rotation=Vector3(slope,angle,0.)
	m.scale=Vector3(width,length,length)

func fruit(p,scale_v,c):
	var m=model.part(model,p.x,p.y,p.z,1,1,1,c)
	m.mesh=SphereMesh.new()
	m.mesh.radial_segments=12
	m.mesh.rings=7
	m.scale=scale_v

func plant(n,kind,a,b):
	model=n
	var size=[1.,.78,1.13][kind-23]
	n.round_part(n,0,.11,0,1.04*size,.2,b)
	n.round_part(n,0,.19+size*.85,0,.88*size,1.7*size,a,1.23*size)
	for h in [1.52,1.67]:
		n.round_part(n,0,.19+h*size,0,1.26*size,.09,b if h<1.6 else a)
	var y=.2+1.7*size
	n.round_part(n,0,y,0,1.15*size,.07,"49362a")
	for j in 19:
		var p=Vector3.FORWARD.rotated(Vector3.UP,j*2.4)*sqrt((j+1)/20.)*size
		fruit(p+Vector3.UP*(y+.06),Vector3(.19,.105,.18),"93745c" if j%2 else "685348")
	if kind<25:
		var count=12 if kind==23 else 21
		for j in count:
			var a0=j*2.4
			var d=Vector3.FORWARD.rotated(Vector3.UP,a0)
			var t=float(j)/count
			var p=Vector3.UP*y+d*.22
			var end=p+d*(.92-.86*t)+Vector3.UP*((1.1+2.87*t) if kind==23 else (.36+1.12*t))
			n.beam(n,p,end,.056 if kind==23 else .042,"608436")
			leaf(end,a0,.16+t*1.11,1.75 if kind==23 else 1.29,.8 if kind==23 else .42,kind-23,j)
		return
	var trunk=Vector3(.23,5.48,.11)
	n.beam(n,Vector3.UP*y,trunk,.27,"825133")
	for j in 14:
		var angle=j*2.4
		var d=Vector3.FORWARD.rotated(Vector3.UP,angle)
		var p=Vector3.UP*y
		var q=trunk+d*(1.85-j*.06)+Vector3.UP*(j*.216-.6)
		n.beam(n,p.lerp(trunk,.45+j*.035),q,.103,"825133")
		for k in 11:
			var spin=angle+k*2.4
			var twig=q+Vector3.FORWARD.rotated(Vector3.UP,spin)*.32+Vector3.UP*(k*.088-.32)
			n.beam(n,q,twig,.035,"688341")
			leaf(twig,spin,.13+.72*sin(k*3.65),.78,.27,2,k+j)
		if j%3!=2:
			n.beam(n,q,q-Vector3.UP*.19,.045,"738533")
			fruit(q-Vector3.UP*.46,Vector3(.48,.69,.49),"ffbb20" if j%2 else "ffd746")
			fruit(q-Vector3.UP*.78,Vector3(.13,.16,.13),"e3981c")
