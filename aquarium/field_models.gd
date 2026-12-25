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
	m.radial_segments=12
	m.rings=1
	var body=shape(parent,m,(a+b)*.5,Vector3.ONE,color,.21)
	if a!=b: body.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return body

static func hoop(parent,p,r,t,color):
	var m=TorusMesh.new()
	m.inner_radius=r-t
	m.outer_radius=r+t
	m.rings=24
	m.ring_segments=6
	return shape(parent,m,p,Vector3.ONE,color,.42)

static func kit(w,e,portrait):
	var b=w.body
	if portrait:
		oval(b,Vector3(0,1.505,-.132),Vector3(.034,.04,.026),"da926c")
		for i in 15:
			var x=(i-7)*.016
			var fringe=oval(b,Vector3(x,1.614+.016*sin(i*.43),-.104+.055*pow(x/.115,2)),Vector3(.042,.097+.021*cos(i),.065),["583728","4a3026","633e2b"][i%3])
			fringe.rotation.z=.32+.26*sin(i*.37)
		for j in 9:
			var t=(j-4)*.009
			oval(b,Vector3(t,1.472+3.2*t*t,-.125+3.*t*t),Vector3(.014,.006,.009),"874534")
		for m in b.get_children():
			if m is MeshInstance3D: m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for side in [-1.,1.]:
			oval(b,Vector3(side*.059,1.507,-.121),Vector3(.053,.023,.009),"ec9979")
			oval(b,Vector3(side*.054,1.534,-.124),Vector3(.039,.031,.019),"fff1d6")
			oval(b,Vector3(side*.054,1.534,-.13),Vector3(.023,.027,.021),"362f2b")
			bar(b,Vector3(side*.031,1.559,-.132),Vector3(side*.074,1.563,-.118),.005,"643c2d")
			oval(b,Vector3(side*.053,1.54,-.14),Vector3(.007,.007,.006),"ffefd5")
			oval(b,Vector3(side*.129,1.523,0),Vector3(.044,.069,.052),"d39670")
			oval(b,Vector3(side*.137,1.521,-.019),Vector3(.021,.041,.016),"b77359")
			oval(b,Vector3(side*.116,1.567,-.035),Vector3(.034,.086,.069),"54392d").rotation.x=.28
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
			oval(b,Vector3(.123*side,1.173,-.074),Vector3(.128,.49,.155),"263642")
			for y in [1.12,1.28]:
				shape(b,BoxMesh.new(),Vector3(.118*side,y,-.145),Vector3(.065,.038,.018),"e3b349")
		oval(b,Vector3(0,1.,-.115),Vector3(.36,.13,.114),"25343d")
		var last=Vector3(0,1.+h,.207)
		for q in [Vector3(.184,1.37,.19),Vector3(.244,1.24,-.12),Vector3(.17,1.22,-.224),Vector3(.076,1.4,-.188),Vector3(0,1.458,-.144)]:
			bar(b,last,q,.012,"243437")
			last=q
		oval(b,last,Vector3(.087,.072,.046),"29343e")
		oval(b,last+Vector3.FORWARD*.02,Vector3(.048,.048,.017),"b0c5c2")
		oval(b,Vector3(-.15,1.083,-.165),Vector3(.061,.061,.022),"e5edce")
	if e[0]:
		hoop(b,Vector3(0,1.54,0),.138,.014,"22323a")
		for side in [-1.,1.]:
			var p=Vector3(side*.06,1.54,-.123)
			oval(b,p,Vector3(.154,.114,.078),COLORS[e[0]])
			oval(b,p+Vector3.FORWARD*.023,Vector3(.13,.094,.065),"1a485b",.35)
			oval(b,p+Vector3(-.019,.015,-.054),Vector3(.053,.012,.012),"94eeed")
	if e[3]:
		var p=Vector3(-.157,1.59,-.05)
		bar(b,p,p+Vector3.FORWARD*.107,.036,COLORS[e[3]],.045)
		oval(b,p+Vector3.FORWARD*.11,Vector3(.071,.071,.012),"fff1ba")
	if e[2]:
		for pair in w.limbs:
			var fin=oval(pair[2],Vector3(0,-.405,-.243),Vector3(.2,.063,.39+.08*e[2]),COLORS[e[2]])
			for side in [-1.,1.]:
				bar(pair[2],Vector3(side*.062,-.394,-.09),Vector3(side*.079,-.396,-.355-.04*e[2]),.011,"203d46")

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
			if spin: hoop(part,p+Vector3.DOWN*radius,radius+.004,.0025,"becbd0").rotation.x=PI*.5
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
	bar(rotor,Vector3.ZERO,Vector3(.068,0,0),.009,"e6ad40")
	oval(rotor,Vector3(.068,0,0),Vector3.ONE*.023,"ef6542")
	if not spin:
		bar(parent,Vector3.ZERO,Vector3(0,-.105,-.066),.015,"d1ab83")
		bar(parent,Vector3(0,-.105,.015),Vector3(0,-.105,-.127),.049,"36434d")
		for z in [-.044,-.11]: bar(parent,Vector3(0,-.105,z),Vector3(0,-.105,z-.014),.057,"d99745")
	if spin:
		bar(parent,Vector3.ZERO,Vector3(0,-.109,-.04),.017,"a8b3bb")
		bar(parent,Vector3(0,-.105,.015),Vector3(0,-.105,-.127),.053,"313f45")
		for z in [-.044,-.11]: bar(parent,Vector3(0,-.105,z),Vector3(0,-.105,z-.014),.061,"e2b55a")
		bar(parent,Vector3(0,-.105,0),Vector3(-.094,-.073,0),.01,"c8d4d8")
		oval(parent,Vector3(-.097,-.068,0),Vector3(.035,.043,.071),tint)
	return end

static func cage(parent,level):
	var r=.23+.032*level
	for j in 6: hoop(parent,Vector3(0,j*.09,0),r,.006,COLORS[level])
	for j in 18:
		var axis=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/18.)
		bar(parent,axis*r,axis*r+Vector3.UP*.45,.003,"45665b")
		bar(parent,axis*r+Vector3.UP*.45,axis*.066+Vector3.UP*.225,.004,"77956d")
		bar(parent,axis*r,Vector3.ZERO,.003,"465657")
	hoop(parent,Vector3.UP*.225,.065,.006,"dfba59")

static func bait(parent,lure,level):
	var p=Vector3.ZERO
	if lure and level==1:
		var blade=oval(parent,p,Vector3(.14,.046,.018),"f7c569",.8)
		blade.rotation.z=.23
		oval(parent,Vector3(.034,.008,.01),Vector3(.028,.023,.009),"db4432")
	elif lure and level==3:
		oval(parent,p,Vector3(.148,.047,.039),"4c99ad",.53)
		oval(parent,Vector3(0,-.009,0),Vector3(.137,.032,.04),"f2d295",.31)
		for side in [-1,1]:
			oval(parent,Vector3(.042,.006,.017*side),Vector3.ONE*.012,"162531")
		oval(parent,Vector3(.064,-.019,0),Vector3(.044,.005,.022),"b3e0d9").rotation.z=-.55
		oval(parent,Vector3(-.076,0,0),Vector3(.036,.054,.012),"de6c44")
	elif not lure and level==1:
		for i in 4: oval(parent,Vector3(.015*cos(i*3.),.01*sin(i*4.),0),Vector3.ONE*.038,"deb770")
	else:
		for j in 9:
			oval(parent,Vector3(.05-.012*j,.015*sin(.65*j),0),Vector3.ONE*(.029-.0018*j),"e97945" if lure else ("bc3842" if level==2 else "ffb08a"))
		if level>=3 or lure:
			for i in [-1,1]: bar(parent,Vector3(.05,0,0),Vector3(.1,.03*i,.018),.002,"f7c695")
	for i in 6:
		var a=i*.71
		bar(parent,Vector3(-.039+.015*cos(a),-.02-.015*sin(a),0),Vector3(-.039+.015*cos(a+.71),-.02-.015*sin(a+.71),0),.002,"b2c3c0")
