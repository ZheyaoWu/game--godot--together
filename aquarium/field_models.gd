extends RefCounted
const COLORS=["414954","5e9e91","4176b5","cc6846"]
static func shape(parent,mesh,p,size,color,metal=0.):
	var m=MeshInstance3D.new()
	m.mesh=mesh
	m.material_override=StandardMaterial3D.new()
	m.material_override.albedo_color=Color(color)
	m.material_override.metallic=metal
	m.material_override.roughness=lerpf(.86,.32,metal)
	m.material_override.metallic_specular=.19+.27*metal
	m.position=p
	m.scale=size
	parent.add_child(m)
	return m

static func oval(parent,p,size,color,metal=0.):
	var mesh=SphereMesh.new()
	mesh.radial_segments=28
	mesh.rings=16
	return shape(parent,mesh,p,size,color,metal)

static func bar(parent,a,b,r,color,end=-1.):
	var m=CylinderMesh.new()
	m.bottom_radius=r
	m.top_radius=end if end>=0. else r
	m.height=maxf(.0001,a.distance_to(b))
	m.radial_segments=20 if r>.009 else 10
	m.rings=1
	var alloy=color in ["d5dfe0","d6e2c1","a5afb8","d1ab83","b2c3c0","e3b868","a8b3bb","cea151","b9c5c6","dba455","e3b14f"]
	var body=shape(parent,m,(a+b)*.5,Vector3.ONE,color,.68 if alloy else .13)
	if a!=b: body.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return body

static func hoop(parent,p,r,t,color):
	var m=TorusMesh.new()
	m.inner_radius=r-t
	m.outer_radius=r+t
	m.rings=36
	m.ring_segments=8
	return shape(parent,m,p,Vector3.ONE,color,.42)

static func kit(w,e,portrait):
	var b=w.body
	if portrait:
		var first=b.get_child_count()
		w.portrait()
		for part in b.get_children().slice(first): part.set_meta("headgear",true)
	if e[1]:
		var h=[0.,.38,.46,.54][e[1]]
		var cylinder=bar(b,Vector3(0,.94,.207),Vector3(0,.94+h,.207),.102,"bbc7c8")
		cylinder.mesh.radial_segments=40
		cylinder.material_override.metallic=.56
		for y in [.975,.93+h]:
			hoop(b,Vector3(0,y,.207),.102,.006,"e3b14f")
		for i in 4:
			bar(b,Vector3(-.045,1.12+i*.014,.303),Vector3(.045,1.12+i*.014,.303),.003,"38505a")
		for y in [.94,.94+h]: oval(b,Vector3(0,y,.207),Vector3(.203,.13,.203),"bcc9ce",.38)
		for y in [1.,.87+h]: bar(b,Vector3(0,y,.207),Vector3(0,y+.045,.207),.106,"24383f")
		bar(b,Vector3(0,.97+h,.207),Vector3(0,1.06+h,.207),.029,"cea151")
		bar(b,Vector3(-.055,1.05+h,.207),Vector3(.055,1.05+h,.207),.022,"233844")
		for side in [-1.,1.]:
			for y in [1.021,.892+h]:
				bar(b,Vector3(.082*side,y,.204),Vector3(.158*side,y,.059),.019,"293b42")
			oval(b,Vector3(.118*side,1.173,-.091),Vector3(.081,.444,.118),"263642")
			for y in [1.12,1.28]:
				shape(b,BoxMesh.new(),Vector3(.118*side,y,-.145),Vector3(.065,.038,.018),"e3b349")
		oval(b,Vector3(0,1.,-.115),Vector3(.331,.083,.092),"25343d")
		shape(b,BoxMesh.new(),Vector3(0,1.,-.162),Vector3(.074,.042,.012),"b2c3c0",.6)
		shape(b,BoxMesh.new(),Vector3(0,1.,-.17),Vector3(.057,.026,.007),"243842")
		for side in [-1,1]:
			bar(b,Vector3(.118*side,1.27,-.137),Vector3(.104*side,1.342,-.103),.022,"263642")
			bar(b,Vector3(.104*side,1.342,-.103),Vector3(.104*side,1.388,0),.023,"263642")
			bar(b,Vector3(.104*side,1.388,0),Vector3(.078*side,1.301,.183),.022,"263642")
		# Face hardware crosses the first-person near plane. Show it only on a clothed portrait or an observer layer.
		if portrait:
			var last=Vector3(0,1.+h,.207)
			var hose=Curve3D.new()
			for q in [last,Vector3(.157,1.383,.169),Vector3(.246,1.259,-.103),Vector3(.165,1.214,-.211),Vector3(.071,1.391,-.176),Vector3(0,1.487,-.145)]:
				hose.add_point(q)
			for j in range(1,hose.point_count-1):
				var tangent=(hose.get_point_position(j+1)-hose.get_point_position(j-1))*.16
				hose.set_point_in(j,-tangent)
				hose.set_point_out(j,tangent)
			for i in range(1,33):
				var q=hose.sample_baked(hose.get_baked_length()*i/32.,true)
				var tube=bar(b,last,q,.009,"243437")
				if i>=24: w.hose.append([tube,last,q])
				last=q
			var mouth=b.get_child_count()
			oval(b,last,Vector3(.073,.062,.06),"29343e")
			hoop(b,last+Vector3.FORWARD*.027,.024,.003,"b9c5c6").rotation.x=PI*.5
			oval(b,last+Vector3.FORWARD*.026,Vector3(.044,.044,.017),"b0c5c2")
			for piece in b.get_children().slice(mouth): piece.set_meta("headgear",true)
		oval(b,Vector3(-.15,1.083,-.165),Vector3(.061,.061,.022),"e5edce")
		var gauge=Vector3(-.15,1.083,-.178)
		hoop(b,gauge,.031,.003,"b9c5c6").rotation.x=PI*.5
		for j in 9:
			var a=(j-4)*.53
			var n=Vector3(sin(a),cos(a),0)
			bar(b,gauge+n*.019,gauge+n*.025,.0014,"384852")
		bar(b,gauge,gauge+Vector3(.012,.011,0),.0018,"bc4a23")
		for side in [-1.,1.]:
			for y in [1.12,1.28]:
				shape(b,BoxMesh.new(),Vector3(.118*side,y,-.156),Vector3(.046,.019,.006),"293944")
				bar(b,Vector3(.118*side,y-.014,-.161),Vector3(.118*side,y+.014,-.161),.003,"e3b14f")
	var headgear=b.get_child_count()
	if portrait and e[0]:
		# Terminate at the buckles so the strap never passes across the glass.
		var last=Vector3.ZERO
		for j in 17:
			var a=lerpf(-1.86,1.86,j/16.)
			var at=Vector3(.115*sin(a),1.555+.008*cos(a),.012+.127*cos(a))
			if j: bar(b,last,at,.011,"22323a")
			last=at
		oval(b,Vector3(0,1.52,-.128),Vector3(.049,.066,.047),"21353c")
		var width=.042+.002*e[0]
		for side in [-1.,1.]:
			var p=Vector3(side*.044,1.554,-.126)
			for j in 3:
				var rim=hoop(b,p+Vector3.FORWARD*j*.01,width-.002*j,.009-j*.002,COLORS[e[0]] if j==1 else "192b31")
				rim.rotation.x=PI*.5
				rim.scale=Vector3(1.,1.04,.743)
			var lens=oval(b,p+Vector3.FORWARD*.018,Vector3(width*1.72,.062,.009),"358c9b",.18)
			lens.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			lens.material_override.albedo_color=Color("55b0bb44")
			lens.material_override.clearcoat_enabled=true
			lens.material_override.clearcoat=.84
			lens.material_override.roughness=.18
			lens.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			shape(b,BoxMesh.new(),p+Vector3(.058*side,.0,.056),Vector3(.018,.027,.113),"26353a")
			bar(b,p+Vector3(.057*side,0,.012),p+Vector3(.065*side,0,.012),.008,"b9c5c6")
			oval(b,p+Vector3(-.014,.012,-.023),Vector3(.021,.003,.003),"a1c4c4")
	if portrait and e[3]:
		if not e[0]:
			var band=hoop(b,Vector3(0,1.596,.018),.13,.008,"2b353d")
			band.scale=Vector3(.88,1.47,1.11)
		shape(b,BoxMesh.new(),Vector3(-.119,1.588,-.039),Vector3(.056,.054,.081),"253540")
		var p=Vector3(-.144,1.587,-.038)
		bar(b,p,p+Vector3.FORWARD*.103,.026,COLORS[e[3]],.033)
		for j in 5:
			hoop(b,p+Vector3.FORWARD*(.019+j*.018),.027+j*.0015,.003,"243842").rotation.x=PI*.5
		hoop(b,p+Vector3.FORWARD*.102,.031,.004,"cedcd9").rotation.x=PI*.5
		oval(b,p+Vector3.FORWARD*.103,Vector3(.055,.055,.012),"fff1ba")
	for part in b.get_children().slice(headgear): part.set_meta("headgear",true)
	if e[2]:
		for pair in w.limbs:
			fin(pair[4],e[2])

static func fin(boot,level):
	var color=COLORS[level]
	var web=SurfaceTool.new()
	web.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge=[Vector3.ZERO,Vector3.ZERO]
	for j in 13:
		var v=j/12.
		for i in 11:
			var u=i*.2-1.
			var width=lerpf(.054,.094,smoothstep(.0,.82,v))
			var p=Vector3(u*width,-.071-.025*v+.022*u*u+.019*sin(PI*v),-.104-(.278+.052*level)*v-.039*u*u*pow(v,5.))
			web.add_vertex(p)
			if i>0 and j>0:
				var k=11*j+i
				for ix in [k-12,k-11,k,k,k-1,k-12]: web.add_index(ix)
			if i==0 or i==10:
				var side=int(i==10)
				if j>0: bar(boot,edge[side],p,.0065-.002*v,"203d46" if j<12 else "e3b14f")
				edge[side]=p
	web.generate_normals()
	var blade=shape(boot,web.commit(),Vector3.ZERO,Vector3.ONE,color)
	blade.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	oval(boot,Vector3(0,-.066,-.133),Vector3(.145,.092,.197),"233d46")
	for side in [-1.,1.]:
		bar(boot,Vector3(side*.058,-.054,-.132),Vector3(side*.059,-.011,.032),.011,color)
		oval(boot,Vector3(side*.062,-.038,-.083),Vector3(.019,.032,.039),"e3b14f")
	bar(boot,Vector3(-.061,-.012,.042),Vector3(.061,-.012,.042),.014,"203d46")

# Integrate equal length sections from the handle. Guides use each section's frame.
static func flex(parent,end,bend):
	var parts=parent.get_meta("sections")
	var p=Vector3.ZERO
	for i in parts.size():
		var u=(i+.5)/parts.size()
		var frame=Basis.from_euler(Vector3(-bend.y,-bend.x,0.)*u*u)
		parts[i].transform=Transform3D(frame,p)
		p+=frame*end/parts.size()
	return p

static func rod(parent,spin,level):
	var tint=COLORS[level]
	var end=Vector3(.03,.16,-1.34-.16*level)
	bar(parent,Vector3(0,0,.24),Vector3(0,0,-.25),.028,"c49758" if level<3 else "262d33")
	for j in 18:
		var z=.215-j*.011
		bar(parent,Vector3.BACK*z,Vector3.BACK*(z-.002),.0285,"917048" if level<3 else "434749")
	for z in [.238,.135,-.154,-.226]:
		bar(parent,Vector3.BACK*z,Vector3.BACK*(z-.009),.0305,"e3b868")
	for j in 9:
		var p=Vector3.BACK*(-.107-.006*j)
		bar(parent,p,p+Vector3.FORWARD*.0024,.0295,"414a4c")
	var guides=[]
	var sections=[]
	for i in 18:
		var part=Node3D.new()
		parent.add_child(part)
		sections.append(part)
		var radius=.017-.013*i/18.
		bar(part,Vector3.ZERO,end/18.,radius,tint,radius-.013/18.)
		if i%2 and i>=3:
			var p=end*(.049 if i==17 else .016)
			bar(part,p,p+end*.008,radius+.0014,"f6c266" if level>1 else "253d48")
			var width=.007+.019*(17.-i)/14.
			var center=p+Vector3.DOWN*(radius+width+.004)
			for side in [-1,1]:
				bar(part,p+end*.013,center+Vector3(side*width,0.,0.),.002,"a5afb8")
			var guide=hoop(part,center,width,.002,"d5dfe0")
			guide.rotation.x=PI*.5
			hoop(part,center,width-.002,.0012,"172731").rotation.x=PI*.5
			guides.append(guide)
	parent.set_meta("guides",guides)
	parent.set_meta("sections",sections)
	flex(parent,end,Vector2.ZERO)
	for i in 4:
		var p=Vector3(0,0,.23-i*.13)
		bar(parent,p,p+Vector3.FORWARD*.016,.03,tint)
	var rotor=Node3D.new()
	rotor.name="Rotor"
	parent.add_child(rotor)
	rotor.position=Vector3(0,-.105,.019)
	for j in 7:
		var axis=Vector3.RIGHT.rotated(Vector3.FORWARD,TAU*j/7.)
		bar(rotor,axis*.016,axis*.047,.004,"d4a15c" if j%2 else "758a92")
	bar(rotor,Vector3.ZERO,Vector3.BACK*.009,.018,"d5c195")
	for j in 6:
		var p=Vector3(0,-.105,-.056-.009*j)
		bar(parent,p,p+Vector3.FORWARD*.007,.054,"d6e2c1")
	for i in 12:
		var a=PI*i/12.
		var b=PI*(i+1)/12.
		bar(rotor,Vector3(.07*cos(a),.07*sin(a),-.088-.077*sin(a)),Vector3(.07*cos(b),.07*sin(b),-.088-.077*sin(b)),.003,"e6e5d0")
	for side in [-1,1]:
		bar(rotor,Vector3(side*.041,0,0),Vector3(side*.07,0,-.088),.007,tint)
	var crank=Node3D.new()
	crank.name="Crank"
	parent.add_child(crank)
	crank.position=Vector3(-.069,-.105,.001)
	bar(parent,Vector3(0,-.105,.001),crank.position,.018,"ddae61")
	bar(crank,Vector3.ZERO,Vector3(-.031,-.066,0),.008,"ecd596")
	bar(crank,Vector3(-.031,-.066,0),Vector3(-.136,-.066,0),.016,"233440")
	oval(crank,Vector3(-.137,-.066,0),Vector3(.021,.04,.04),"dba455",.72)
	if not spin:
		bar(parent,Vector3.ZERO,Vector3(0,-.105,-.066),.015,"d1ab83")
		bar(parent,Vector3(0,-.105,.015),Vector3(0,-.105,-.127),.049,"36434d")
		for z in [-.044,-.11]: bar(parent,Vector3(0,-.105,z),Vector3(0,-.105,z-.014),.057,"d99745")
	if spin:
		bar(parent,Vector3.ZERO,Vector3(0,-.109,-.04),.017,"a8b3bb")
		bar(parent,Vector3(0,-.105,.015),Vector3(0,-.105,-.127),.053,"313f45")
		for z in [-.044,-.11]: bar(parent,Vector3(0,-.105,z),Vector3(0,-.105,z-.014),.061,"e2b55a")
	var cap=Vector3(0,-.105,-.128)
	hoop(parent,cap,.035,.0023,"d5dfe0").rotation.x=PI*.5
	for j in 6:
		var spoke=Vector3.RIGHT.rotated(Vector3.FORWARD,j*PI/3.)
		bar(parent,cap+spoke*.014,cap+spoke*.032,.0024,"758a92")
	bar(parent,cap,cap+Vector3.FORWARD*.012,.014,"cea151",.011)
	return end

static func cage(parent,level):
	var r=.23+.032*level
	bar(parent,Vector3(-r,.45,0),Vector3(r,.45,0),.014,"e6b96c")
	for side in [-1,1]:
		bar(parent,Vector3(.09*side,.45,0),Vector3(.213*side,.45,0),.022,"384a41")
	for j in 6: hoop(parent,Vector3(0,j*.09,0),r,.006,COLORS[level])
	for j in 18:
		var axis=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/18.)
		bar(parent,axis*r,axis*r+Vector3.UP*.45,.003,"45665b")
		bar(parent,axis*r+Vector3.UP*.45,axis*.066+Vector3.UP*.225,.004,"77956d")
		bar(parent,axis*r,Vector3.ZERO,.003,"465657")
	hoop(parent,Vector3.UP*.225,.065,.006,"dfba59")
	# A single mesh for the two interlaced sleeves.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		for j in 24:
			var last=Vector3.ZERO
			for i in 13:
				var a=TAU*(j+side*i*.45)/24.
				var tip=Vector3((r+.001*side)*cos(a),i*.0375,(r+.001*side)*sin(a))
				if i>0:
					var delta=Vector3.UP*.0021
					for q in [last-delta,last+delta,tip-delta,tip-delta,last+delta,tip+delta]:
						st.add_vertex(q)
				last=tip
	st.generate_normals()
	var web=shape(parent,st.commit(),Vector3.ZERO,Vector3.ONE,"3c5146")
	web.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED

static func bait(parent,lure,level):
	var p=Vector3.ZERO
	if lure:
		hoop(parent,Vector3(.071,.002,0),.007,.0015,"b9c5c6").rotation.x=PI*.5
		bar(parent,Vector3(.048,.002,0),Vector3(.066,.002,0),.0017,"b9c5c6")
	if lure and level==1:
		var blade=oval(parent,p,Vector3(.14,.046,.018),"f7c569",.8)
		blade.rotation.z=.23
		oval(parent,Vector3(.034,.008,.01),Vector3(.028,.023,.009),"db4432")
	elif lure and level==3:
		oval(parent,p,Vector3(.148,.047,.039),"4c99ad",.53)
		oval(parent,Vector3(0,-.009,0),Vector3(.137,.032,.04),"f2d295",.31)
		for side in [-1,1]:
			oval(parent,Vector3(.042,.006,.017*side),Vector3.ONE*.014,"e0b15e")
			oval(parent,Vector3(.042,.006,.022*side),Vector3.ONE*.009,"162531")
		oval(parent,Vector3(.064,-.019,0),Vector3(.044,.005,.022),"b3e0d9").rotation.z=-.55
		oval(parent,Vector3(-.076,0,0),Vector3(.036,.054,.012),"de6c44")
	elif not lure and level==1:
		for i in 4: oval(parent,Vector3(.015*cos(i*3.),.01*sin(i*4.),0),Vector3.ONE*.038,"deb770")
		for i in 19:
			var a=i*2.4
			oval(parent,Vector3(.025*cos(a),.02*sin(a),.014*sin(i*8.)),Vector3(.009,.011,.01),"bd8e4b" if i%2 else "efcc83")
	else:
		for j in 9:
			if j in [1,3,5] and (level==3 or lure):
				for side in [-1.,1.]:
					var joint=Vector3(.05-.012*j,.015*sin(.65*j),.006*side)
					bar(parent,joint,joint+Vector3(-.009,-.021,.009*side),.0014,"cd6a47")
			oval(parent,Vector3(.05-.012*j,.015*sin(.65*j),0),Vector3.ONE*(.029-.0018*j),"e97945" if lure else ("bc3842" if level==2 else "ffb08a"))
		if level>=3 or lure:
			for i in [-1,1]: bar(parent,Vector3(.05,0,0),Vector3(.1,.03*i,.018),.002,"f7c695")
	for i in 12:
		var a=i*.355
		bar(parent,Vector3(-.039+.015*cos(a),-.02-.015*sin(a),0),Vector3(-.039+.015*cos(a+.355),-.02-.015*sin(a+.355),0),.002,"b2c3c0")
