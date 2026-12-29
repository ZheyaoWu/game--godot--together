extends "res://coast.gd"

var forest=false
var meadow=false
var rotors=[]
var receivers=[]
var materials=[]
var flecks
var quiet=false

func material(shader):
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("quiet",1. if quiet else 0.)
	materials.append(mat)
	return mat

func install(span,seed_value):
	quiet=span<30.
	atmosphere(seed_value,false)
	sky.set_shader_parameter("inland",true)
	sky.set_shader_parameter("cloud_seed",fmod(seed_value,39.))
	var half=span*.5
	if not quiet and not terrace:
		rain_curtain(span)
		shower.position.z=-24.
		shower.amount=1250
	if meadow:
		if not terrace: window(span)
		preload("res://hillside.gd").build(self)
		return
	if terrace:
		if forest: woods()
		else: city()
		return
	if forest:
		window(span)
		cabin(half)
		woods()
	else:
		for y in [-4.9,10.64]:
			bar(self,Vector3(0,y,-8),Vector3(span,.85,.6),"333642")
		for x in [-1.,-.65,.65,1.]:
			bar(self,Vector3(x*(half-.12),3,-8),Vector3(.22,15.1,.32),"242937")
		bar(self,Vector3(0,-4.37,-8),Vector3(span,.16,.7),"616776")
		if not quiet:
			furnish(half)
			for y in [-4.9,10.64]:
				bar(self,Vector3(half,y,-1.25),Vector3(.6,.85,13.6),"333642")
			for z in [-1.,5.5]:
				bar(self,Vector3(half,3,z),Vector3(.23,15.1,.23),"262934")
		city()

func tide(phase,day,gold,rain):
	super.tide(phase,day,gold,rain)
	for rotor in rotors: rotor.rotate_z(-get_process_delta_time()*.34)
	if flecks: flecks.set_shader_parameter("sun",day*(1.-rain*.89))
	for mat in materials:
		mat.set_shader_parameter("day",day)
		mat.set_shader_parameter("gold",gold)
		mat.set_shader_parameter("rain",rain)

# One instanced draw per material and mesh, even for distant streets.
func batch(mesh,mat,entries):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=entries.size()
	for i in entries.size():
		mm.set_instance_transform(i,entries[i][0])
		mm.set_instance_custom_data(i,entries[i][1])
	var node=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func piece(group,p,size,data,rot=Basis.IDENTITY):
	group.append([Transform3D(rot*Basis.from_scale(size),p),data])

func strip(mode,p,size):
	var mat=material(preload("res://avenue.gdshader"))
	mat.set_shader_parameter("mode",mode)
	var plane=PlaneMesh.new()
	plane.size=size
	shape(self,plane,p,Vector3.ONE,mat)

func city():
	# District geometry is in street units. Keep building floors at room scale.
	var district=Node3D.new()
	add_child(district)
	var first=get_child_count()
	build_city()
	for i in range(first,get_child_count()):
		get_child(first).reparent(district,false)
	district.scale=Vector3.ONE*5.
	district.position.y=-21.84

func build_city():
	var blocks=[]
	var facade=material(preload("res://blocks.gdshader"))
	bar(self,Vector3(0,-44,-210),Vector3(1000,1,610),"263045")
	strip(2,Vector3(0,-43.2,-106),Vector2(970,53))
	for z in [-68.,-140.,-224.]:
		strip(0,Vector3(0,-42.8,z),Vector2(980,6.))
	for x in [-81.,9.,99.]:
		bar(self,Vector3(x,-41.86,-158),Vector3(5.58,.65,344),"343847")
		strip(1,Vector3(x,-41.5,-158),Vector2(6.,344))
		for z in range(-126,-78,10):
			piece(blocks,Vector3(x,-42.8,z),Vector3(4,2.5,1.4),Color(.4,.2,.1,0))
	for row in 27:
		var z=29.-row*18.
		if z==-61.: z=-57.
		if absf(z+106)<42. or absf(z+224)<11.: continue
		for col in range(-23,24):
			var x=col*18.+rng.randf_range(-1.3,1.3)
			if z>-10 and absf(x)<42.: continue
			var w=rng.randf_range(6.,11.)
			if absf(x-9.)<11. or absf(x-99.)<11. or absf(x+81.)<11.: w=minf(w,8.4)
			var h=rng.randf_range(5.,22.) if z>-70 else rng.randf_range(9.,44.)
			if z<-150 and rng.randf()<.089: h+=rng.randf_range(13.,35.)
			if z==-151. and col in [-3,2]: h=66. if col==-3 else 58.
			if z==-187. and col==5: h=78.
			if z==-151. and col==-1: h=8.
			var d=rng.randf_range(8.,13.)
			var data=Color(rng.randf(),rng.randf(),rng.randf(),0.)
			piece(blocks,Vector3(x,h*.5-44,z),Vector3(w,h,d),data)
			var roof=h-44.
			if h>52. and (data.g>.57 or (z==-151. and col==-3)):
				for j in 3:
					var width=w*(.83-.23*j)
					piece(blocks,Vector3(x,roof+1.62,z),Vector3(width,3.25,d*width/w),data)
					if j==0: piece(blocks,Vector3(x,roof,z),Vector3(w+.08,.32,d+.08),Color(.7,data.g,.5,.7))
					roof+=3.23
				piece(blocks,Vector3(x,roof+2.5,z),Vector3(.38,5.,.38),data)
				piece(blocks,Vector3(x,roof+5.,z),Vector3(.62,.65,.62),Color(data.b,0.,0.,1.))
			elif h>47.:
				var trim=Color(.7,data.g,.5,.7)
				for j in (3 if data.r>.65 else 1):
					piece(blocks,Vector3(x,roof-.31-j*2.,z),Vector3(w+.05,.24,d+.05),trim)
				piece(blocks,Vector3(x,roof+1.,z),Vector3(w*.65,2.,d*.62),data)
			elif data.g>.42:
				piece(blocks,Vector3(x,roof+.58,z),Vector3(w*.48,1.2,d*.47),data)
	# A low observation deck and a lit lattice mast break up the roofline.
	var spire=[]
	var steel=Color(.3,.33,.54,0.)
	for side in [-1,1]:
		piece(blocks,Vector3(-18.+side*2.,-12.,-151.),Vector3(1.43,64.,1.43),steel,Basis(Vector3.BACK,side*.04))
	piece(blocks,Vector3(-18.,20.,-151.),Vector3(1.,24.,1.),steel)
	piece(blocks,Vector3(-18.,32.,-151.),Vector3(.7,.88,.7),Color(.4,.2,.7,1.))
	for i in 2:
		var radius=10.-i*5.
		var y=7.+i*15.
		piece(spire,Vector3(-18.,y,-151.),Vector3(radius,radius*.85,radius),steel)
		piece(spire,Vector3(-18.,y,-151.),Vector3(radius*1.02,.85,radius*1.02),Color(.3,.23,.6,.73))
	waterfront(blocks)
	batch(orb,facade,spire)
	batch(BoxMesh.new(),facade,blocks)

func beam(group,a,b,width,c):
	var d=b-a
	var rot=Basis(Quaternion(Vector3.UP,d.normalized()))
	piece(group,(a+b)*.5,Vector3(width,d.length()+width*.32,width),c,rot)

func waterfront(lights):
	var paint_mat=material(preload("res://landscape.gdshader"))
	paint_mat.set_shader_parameter("distance_scale",.2)
	var iron=Color("387172").srgb_to_linear()
	var cream=Color("ffdba4").srgb_to_linear()
	var lamps=Color(.4,.4,.3,.75)
	var parts=[]
	var crowns=[]
	for z in [-75.3,-134.5]:
		piece(parts,Vector3(0,-43.24,z),Vector3(850,.74,5.7),iron)
		for j in range(-90,91):
			var x=j*3.5
			if absf(fposmod(x-9.+45.,90.)-45.)<4.: continue
			var h=rng.randf_range(1.6,3.6)
			var p=Vector3(x,-42.92,z)
			piece(parts,p+Vector3.UP*h*.33,Vector3(.22,h*.74,.22),iron)
			var hue=Color("276552").lerp(Color("b7bb57"),rng.randf()).srgb_to_linear()
			piece(crowns,p+Vector3.UP*h*.77,Vector3(.87,.93,.8)*h,hue)
			var foot=p+Vector3(0,0,-2.3 if z>-100 else 2.3)
			piece(parts,foot+Vector3.UP*.91,Vector3(.13,1.93,.13),cream)
			piece(lights,foot+Vector3.UP*1.94,Vector3.ONE*.43,lamps)
	for k in [-1,1]:
		var x=9.+k*3.16
		for z in [-120.,-92.]:
			piece(parts,Vector3(x,-34.6,z),Vector3(.78,17.3,.98),cream)
			piece(parts,Vector3(x,-26.,z),Vector3(1.,.73,1.13),iron)
			piece(lights,Vector3(x,-25.54,z),Vector3(.91,.24,1.1),lamps)
			if k==1:
				for y in [-28.,-36.]:
					piece(parts,Vector3(9.,y,z),Vector3(6.4,.65,.62),cream)
		var prev
		for j in 29:
			var off=j*2.-28.
			var h=12.4*pow(off/14.,2.) if absf(off)<14. else 12.4*(2.-absf(off)/14.)
			var tip=Vector3(x,-39.+h,-106.+off)
			if j>0: beam(parts,prev,tip,.25,cream)
			beam(parts,tip,Vector3(x,-41.5,tip.z),.116,cream)
			piece(lights,tip,Vector3.ONE*.26,lamps)
			prev=tip
		piece(parts,Vector3(x,-41.31,-106.),Vector3(.25,.52,58.),iron)
	batch(BoxMesh.new(),paint_mat,parts)
	batch(orb,paint_mat,crowns)

func cabin(half):
	flecks=ShaderMaterial.new()
	flecks.shader=preload("res://sunfleck.gdshader")
	for part in receivers: part.material_override.next_pass=flecks
	for side in [-1,1]:
		bar(self,Vector3(side*half*.59,3,-7.78),Vector3(.35,14.42,.42),"854e31")
	bar(self,Vector3(0,-2.8,-7.99),Vector3(half*2.,2.6,.48),"925936")
	bar(self,Vector3(0,-1.45,-7.84),Vector3(half*2.,.26,1.12),"ca935f")

func woods():
	var trunks=[]
	var canopy=[]
	var blades=[]
	var foliage=[]
	var leaves=[]
	var bark=CylinderMesh.new()
	bark.radial_segments=8
	bark.top_radius=.32
	bark.bottom_radius=.56
	bark.height=1.
	var puff=SphereMesh.new()
	puff.radial_segments=9
	puff.rings=5
	for row in 12:
		for col in range(-11,12):
			var x=col*5.+rng.randf_range(-2.,2.)
			var z=-18.-row*5.+rng.randf_range(-2.,2.)
			if absf(x-3.*sin(z*.18))<4. and row<8: continue
			var h=rng.randf_range(16.,30.)
			var r=rng.randf_range(.53,1.64)
			var base=Vector3(x,-6.,z)
			var tilt=rng.randf_range(-.14,.14)
			var rot=Basis(Vector3.BACK,tilt)
			var hue=rng.randf()
			piece(trunks,base+rot.y*h*.5,Vector3(r,h,r),Color(hue,0,0,0),rot)
			# Crown clusters follow the leaning trunk, with a separate deterministic pattern.
			var crown=base+rot.y*h
			piece(canopy,crown,Vector3(6.7,5.4,6.1),Color(hue,1,0,0))
			for branch in 5:
				var a=h+branch*2.4
				var axis=Basis(Vector3.UP,a)*Basis(Vector3.BACK,.74)
				var start=crown-rot.y*(3.2+branch*.45)
				piece(trunks,start+axis.y*2.5,Vector3(r*.42,5.1,r*.42),Color(hue,0,0,0),axis)
				var end=start+axis.y*5.
				piece(canopy,end,Vector3(5.3,4.,5.),Color(.47+.42*cos(a),1,0,0))
				if row<4:
					for j in 8:
						var u=a+j*2.4
						piece(foliage,end+Vector3(2.5*cos(u),1.28*sin(3.*u),2.42*sin(u)),Vector3(2.46,1.13,1.76),Color(.5+.45*sin(u),1,0,0),Basis(Vector3.BACK,u))
			for j in 4:
				var fork=base+rot.y*h*(.41+j*.116)
				var dir=Basis(Vector3.UP,j*2.+h)*Basis(Vector3.BACK,.85)
				piece(trunks,fork+dir.y*2.55,Vector3(.33*r,5.5,.33*r),Color(hue,0,0,0),dir)
				var tip=fork+dir.y*5.
				tip.z=minf(tip.z,-13.5)
				for k in 3:
					var off=Vector3(rng.randf_range(-2.,2.),rng.randf_range(-1.,1.),rng.randf_range(-2.,2.))
					piece(canopy,tip+off,Vector3(4.12,2.2,3.94),Color(rng.randf(),1,0,0))
					if row<4:
						for m in 8:
							var a=rng.randf()*TAU
							var b=tip+off+Vector3(1.88*cos(a),rng.randf_range(-1.24,.15),1.82*sin(a))
							piece(foliage,b,Vector3(1.98,1.11,1.84),Color(rng.randf(),1,0,0),Basis(Vector3.BACK,a*.35))
			for j in 6:
				var b=base+Vector3(rng.randf_range(-3.,3.),1.,rng.randf_range(-2.,2.))
				piece(canopy,b,Vector3(2.,rng.randf_range(.68,1.99),1.96),Color(rng.randf(),1,0,0))
	for i in 600:
		var p=Vector3(rng.randf_range(-38.,38.),-5.45,rng.randf_range(-32.,-9.))
		if absf(p.x-3.*sin(p.z*.18))<2. or (not quiet and p.z> -17.): continue
		var rot=Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.BACK,rng.randf_range(.1,1.))
		piece(blades,p,Vector3(.42,rng.randf_range(.8,2.6),.13),Color(rng.randf(),1,0,0),rot)
	# Distances, half-width, fireflies, leaves, perspective compensation.
	for layer in [[15.,24.,26.,64,33,1.],[24.,39.,36.,112,57,1.32],[39.,62.,46.,116,69,1.78]]:
		for i in layer[3]+layer[4]:
			var bug=i<layer[3]
			var z=-rng.randf_range(layer[0],layer[1])
			var x=rng.randf_range(-layer[2],layer[2])
			if i%5==0: x=3.*sin(z*.18)+rng.randf_range(-3.,3.)
			var y=-4.8+7.7*pow(rng.randf(),1.6) if bug else 0.
			var size=Vector3.ONE*.101 if bug else Vector3(.186,.088,.048)
			var rot=Basis(Vector3.BACK,rng.randf_range(-.85,.85))
			piece(leaves,Vector3(x,y,z),size*layer[5],Color(rng.randf(),0,.36 if bug else 1,0),rot)
	var mat=material(preload("res://canopy.gdshader"))
	batch(bark,mat,trunks)
	batch(puff,mat,canopy)
	batch(preload("res://hillside.gd").spray(14),mat,foliage)
	var floor_plants=material(preload("res://landscape.gdshader"))
	floor_plants.set_shader_parameter("forest",true)
	preload("res://hillside.gd").flowers(self,floor_plants,true)
	batch(puff,mat,blades)
	var drift=batch(puff,mat,leaves)
	drift.custom_aabb=AABB(Vector3(-50,-7,-64),Vector3(100,22,51))
	var floor_mesh=PlaneMesh.new()
	floor_mesh.size=Vector2(170,78)
	floor_mesh.subdivide_width=96
	floor_mesh.subdivide_depth=64
	shape(self,floor_mesh,Vector3(0,-5.81,-42),Vector3.ONE,mat)
