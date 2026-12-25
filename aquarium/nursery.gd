extends RefCounted

# Mounts are independent of growth: trimming never shrinks the container.
static func part(parent,mesh,p,tint):
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.position=p
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	mat.roughness=.83
	n.material_override=mat
	parent.add_child(n)
	return n

static var mats={}
static func fronds(k,seed_id):
	var key=k*10+seed_id
	if mats.has(key): return mats[key]
	var rng=RandomNumberGenerator.new()
	rng.seed=key*7919
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fresh=Color({4:"8bc842",19:"a4dc4b",20:"86d557",21:"a4db38",22:"6fc647"}[k])
	for i in 180:
		var x=(i%10-4.5)*.082+rng.randf_range(-.034,.034)
		var y=(i/10-8.5)*.078+rng.randf_range(-.035,.035)
		var p=Vector3(x,y,.021)
		var lean=rng.randf_range(-.8,.8)
		var v=Vector3(lean,(-.9 if k==20 else 1.),rng.randf_range(.38,1.))
		if k==21: v.x*=.26
		var side=Vector3(1.,-v.x/v.y,0).normalized()
		var length=rng.randf_range(.095,.19)
		var start=Color("123720").lerp(Color("365e18"),rng.randf())
		var end=fresh.darkened(.06+rng.randf()*.42)
		# Broad basal leaves overlap, pale new tips extend beyond the grid.
		for j in 6:
			var t=j/6.
			var q=p+v*t*length
			if k==21: q.x+=.022*sin(8.*t+x*35.)
			for sign_x in [-1.,1.]:
				var w=side*sign_x*(.057 if k==19 else .041)*((1.-t) if k==19 else sqrt(1.-t))
				var tip=q+w+v*.044+Vector3.BACK*rng.randf_range(.005,.029)
				var rib=q.lerp(tip,.52)+Vector3.BACK*.009
				var a=q+v*.035
				var b=q-v*.009+w*.45
				var col=start.lerp(end,t)
				for pt in [q,a,rib,a,tip,rib,rib,tip,b,q,rib,b]:
					st.set_color((col.lerp(end,.53) if pt==tip else col).srgb_to_linear())
					st.add_vertex(pt)
	st.generate_normals()
	st.index()
	mats[key]=st.commit()
	return mats[key]

static func build(obj,mode,unit,k,variation):
	var crown=Node3D.new()
	crown.name="Crop"
	obj.add_child(crown)
	if mode==2:
		obj.set_meta("sheet",true)
		for i in 2:
			var lines=18 if i else 10
			for j in lines+1:
				var wire=BoxMesh.new()
				wire.size=Vector3(.81,.005,.005) if i else Vector3(.005,1.4,.005)
				part(obj,wire,Vector3(0,(j-9)*.078,0) if i else Vector3((j-5)*.081,0,0),"4b6752")
		for h in [-.53,.53]:
			var disk=CylinderMesh.new()
			disk.top_radius=.032
			disk.bottom_radius=.095
			disk.height=.046
			var pad=part(obj,disk,Vector3(0,h,-.023),"bbecfc82")
			pad.rotation.x=PI*.5
			pad.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			pad.material_override.roughness=.16
		var veil=BoxMesh.new()
		veil.size=Vector3(.81,1.4,.006)
		part(obj,veil,Vector3.BACK*.005,"17371c")
		var shoots=part(obj,fronds(k,variation),Vector3.ZERO,"ffffff")
		shoots.name="Fronds"
		shoots.material_override.vertex_color_use_as_albedo=true
		shoots.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		shoots.material_override.metallic_specular=.12
		crown.rotation.x=PI*.5
	else:
		obj.scale=Vector3.ONE*unit
		for d in [[.18,.134,.22,.11,"87503b"],[.19,.19,.041,.204,"ce8858"],[.167,.167,.012,.226,"3b2a23"],[.15,.136,.023,.028,"ab6941"]]:
			var mesh=CylinderMesh.new()
			mesh.top_radius=d[0]
			mesh.bottom_radius=d[1]
			mesh.height=d[2]
			mesh.radial_segments=24
			part(obj,mesh,Vector3.UP*d[3],d[4])
		crown.position.y=.224
	return crown
