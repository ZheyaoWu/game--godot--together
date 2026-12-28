extends Node3D
# All distances live in the room's coordinate system, including the boats.
var sky=ShaderMaterial.new()
var ocean=ShaderMaterial.new()
var cloud=ShaderMaterial.new()
var banks=[]
var boats=[]
var rng=RandomNumberGenerator.new()
var lamp
var orb=SphereMesh.new()

func shape(parent,mesh,point,size,mat):
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.position=point
	n.scale=size
	n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func paint(hex):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.roughness=.87
	return m

func bar(parent,point,size,hex):
	return shape(parent,BoxMesh.new(),point,size,paint(hex))

func atmosphere(seed_value):
	rng.seed=int(seed_value*1000.)+796
	orb.radial_segments=16
	orb.rings=9
	sky.shader=preload("res://bay.gdshader")
	cloud.shader=preload("res://puff.gdshader")
	shape(self,BoxMesh.new(),Vector3.ZERO,Vector3.ONE*1800,sky)
	for i in 17:
		var bank=Node3D.new()
		add_child(bank)
		var z=rng.randf_range(95.,232.)
		var x=-2.+4.*(i+rng.randf())/17.
		var y=rng.randf_range(.066,.37)
		bank.position=Vector3(x*z,y*z,-z)
		banks.append([bank,x,z])
		var r=z*rng.randf_range(.034,.086)
		shape(bank,orb,Vector3.ZERO,Vector3(2.8,.41,.82)*r,cloud)
		for j in 7:
			var k=(j-3)*.39
			var h=(1.22-.65*absf(k))*rng.randf_range(.55,1.43)
			shape(bank,orb,Vector3(k,h*.24,rng.randf_range(-.25,.25))*r,Vector3(.82,h,.86)*r,cloud)

var terrace=false
func install(span,seed_value):
	atmosphere(seed_value)
	ocean.shader=sky.shader
	ocean.set_shader_parameter("water",true)
	ocean.set_shader_parameter("quiet",span<30. and not terrace)
	var waves=PlaneMesh.new()
	waves.size=Vector2(600,360)
	waves.subdivide_width=380
	waves.subdivide_depth=300
	shape(self,waves,Vector3(0,-10,-180),Vector3.ONE,ocean)
	for side in [-1,1]:
		headland(side,64.,54.,9)
		headland(side,32.,25.,6)
		sail(side*(36. if span<30. else 17.),-81.-side*18.,.78 if side>0 else .54)
	if span>30.: sail(3.,-133.,.57)
	shore(span)
	if not terrace: window(span)

var shower
var clusters={}
func dot_shape(pos,dims,color,angles=Vector3.ZERO):
	if not clusters.has(color): clusters[color]=[]
	clusters[color].append(Transform3D(Basis.from_euler(angles).scaled_local(dims),pos))

func shore(span):
	# A sloping bluff, tide line and rock pools below the villa.
	var half=maxf(21.,span*.6)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-ceili(half),ceili(half)):
		for j in 21:
			for uv in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var x=i+uv.x
				var t=j+uv.y
				var z=-8.-t+1.22*sin(x*.32)*smoothstep(0.,14.,t)
				var y=-5.19-.37*minf(t,11.)-.112*maxf(0.,t-11.)+.11*sin(x*.62+t*.5)
				var color=Color("72945a").lerp(Color("eec98b"),smoothstep(8.,12.,t)).lerp(Color("b99f72"),smoothstep(14.,19.,t))
				st.set_color(color.srgb_to_linear())
				st.add_vertex(Vector3(x,y,z))
	st.generate_normals()
	var sand=paint("ffffff")
	sand.vertex_color_use_as_albedo=true
	sand.cull_mode=BaseMaterial3D.CULL_DISABLED
	shape(self,st.commit(),Vector3.ZERO,Vector3.ONE,sand)
	for i in int(half*5):
		var x=rng.randf_range(-half,half)
		var t=rng.randf_range(.7,9.)
		var p=Vector3(x,-5.17-t*.37,-8.-t)
		var h=rng.randf_range(.36,1.54)
		for j in 11:
			var a=j*2.4
			dot_shape(p+Vector3(sin(a),.86,cos(a))*h*.35,Vector3(.18,.99,.36)*h,["246747","689944","95af55","407558"][j%4],Vector3(.83,a,0))
		if i%3: continue
		for j in 5:
			var flower=p+Vector3(rng.randf_range(-.43,.43),h*.7,rng.randf_range(-.42,.42))
			for k in 6:
				var a=k*TAU/6.
				dot_shape(flower+Vector3(sin(a),cos(a),0)*.071,Vector3(.086,.132,.058),"fff9dc" if i%2 else "ec8f99",Vector3(0,0,-a))
			dot_shape(flower+Vector3.BACK*.037,Vector3.ONE*.071,"ffb538")
	for j in int(half*4):
		var x=rng.randf_range(-half,half)
		var t=rng.randf_range(11.,16.)
		var p=Vector3(x,-9.19-.112*(t-11.)+.11*sin(x*.62+t*.5),-8.-t+1.22*sin(x*.32))
		for k in range(-3,4): dot_shape(p+Vector3(k*.019,0,0),Vector3(.033,.059,.17),"ffdfc6" if j%2 else "fff7db",Vector3(.18,k*.21,0))
		if j%4==0:
			dot_shape(Vector3(x,-10.,-rng.randf_range(23.,34.)),Vector3(2.3,1.37,1.75)*rng.randf_range(.4,1.9),"716c65",Vector3(.2,x,.38))
	for i in 62:
		var x=rng.randf_range(-53.,-24.)
		var t=clampf((-x-24.)/27.,0.,1.)
		var z=-31.+rng.randf_range(-2.,2.5)+t*4.
		var y=-10.+(3.+9.*t)*rng.randf_range(.12,.45)
		var h=2.*(y+10.)+1.5
		dot_shape(Vector3(x,y,z),Vector3(5.,h,4.),["887d72","9d907d","686e6a","767674"][i%4],Vector3(.21,.13,.27))
		for j in 5:
			dot_shape(Vector3(x+sin(j),y+.4*h,z+cos(j)),Vector3(2.,1.6,1.8),["466647","85964e","616d35"][j%3])
	for c in clusters:
		var item=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=orb
		mm.instance_count=clusters[c].size()
		for j in mm.instance_count: mm.set_instance_transform(j,clusters[c][j])
		item.multimesh=mm
		item.material_override=paint(c)
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
	clusters.clear()
	for i in 23:
		var row=floori(i/8.)
		var base=Vector3(-26-(i%8)*3.4+row*1.2,-7+row*3.+(i%8)*.86,-34.-row*4.)
		bar(self,base+Vector3.DOWN*4,Vector3(3.3,11.,4.),"817469")
		bar(self,base+Vector3.UP*2.9,Vector3(3.16,4.7,3.5),["ec9268","f0c773","ffdca5","dc725c"][i%4])
		for sign_x in [-1,1]:
			bar(self,base+Vector3(sign_x*.84,5.5,0),Vector3(1.89,.16,3.91),"b65842").rotation.z=-sign_x*.28
		bar(self,base+Vector3.UP*5.28,Vector3(3.38,.27,3.73),"9c4e3b")
		for a in [-.79,.79]:
			for h in [2.4,4.12]:
				bar(self,base+Vector3(a,h,1.76),Vector3(.62,1.,.08),"27545d")
				bar(self,base+Vector3(a,h-.54,1.9),Vector3(.9,.08,.39),"ffecbd")
				for off in [-.35,.35]: bar(self,base+Vector3(a+off,h,1.81),Vector3(.11,1.,.08),"366964")
	shower=GPUParticles3D.new()
	var pm=ParticleProcessMaterial.new()
	pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents=Vector3(half,.3,6.)
	pm.direction=Vector3(.07,-1.,0)
	pm.spread=2.
	pm.initial_velocity_min=16.
	pm.initial_velocity_max=22.
	shower.process_material=pm
	shower.amount=2600
	shower.lifetime=1.38
	shower.position=Vector3(0,14,-18)
	shower.visibility_aabb=AABB(Vector3(-half,-36,-7),Vector3(half*2,38,14))
	var drop=BoxMesh.new()
	drop.size=Vector3(.013,.43,.013)
	drop.material=paint("c9e8ff56")
	drop.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shower.draw_pass_1=drop
	shower.emitting=false
	add_child(shower)

func headland(side,z,x,count):
	var rock=paint("877f76")
	var shrub=paint("699548")
	var pine=paint("32624c")
	for i in count:
		var p=Vector3(side*(x+i*4.),-11.7+i*.68,-z+rng.randf_range(-3.,3.))
		var h=4.+i*1.22
		var cliff=shape(self,orb,p,Vector3(12,h,13),rock)
		cliff.rotation.z=side*.24
		if i>0:
			for j in 5:
				var ledge=p+Vector3(rng.randf_range(-6.,6.),h*.19,rng.randf_range(3.,6.))
				var stone=shape(self,orb,ledge,Vector3(3.,h*.59,4.),rock)
				stone.rotation.z=rng.randf_range(-.45,.45)
				var pos=p+Vector3(rng.randf_range(-2.,2.),h*.42,rng.randf_range(-3.,3.))
				shape(self,orb,pos,Vector3(4.9,rng.randf_range(2.,4.4),5.),pine if j==0 else shrub)

func sail(x,z,size):
	var hull=Node3D.new()
	add_child(hull)
	boats.append([hull,x,z])
	hull.scale=Vector3.ONE*size
	shape(hull,orb,Vector3(0,.14,0),Vector3(5.,.84,1.65),paint("ae5835"))
	bar(hull,Vector3(0,.54,0),Vector3(4.28,.21,1.29),"fff2c8")
	bar(hull,Vector3(0,3.3,0),Vector3(.083,5.93,.083),"775235")
	for side in [-1,1]:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(side*.12,1.,0),Vector3(side*2.05,1.1,0),Vector3(side*.12,5.6+side*.51,0)]:
			st.add_vertex(v)
		st.generate_normals()
		var canvas=paint("fff7d4" if side==1 else "f1a263")
		canvas.cull_mode=BaseMaterial3D.CULL_DISABLED
		shape(hull,st.commit(),Vector3.ZERO,Vector3.ONE,canvas)

func window(span):
	var half=span*.5
	for y in [-4.72,10.54]:
		bar(self,Vector3(0,y,-8),Vector3(span,1.,.5),"f0d9b2")
		bar(self,Vector3(0,y+(.58 if y<0 else -.58),-7.85),Vector3(span,.22,.66),"c88b53")
	for side in [-1,1]:
		bar(self,Vector3(side*(half-.85),3,-8),Vector3(1.8,15,.52),"ffe8bd")
		for a in [.74,.96]:
			bar(self,Vector3(side*(half-1.8)*a,3,-8),Vector3(.18,14.3,.27),"b57947")
		var drape=QuadMesh.new()
		drape.size=Vector2(half*.25,14.35)
		drape.subdivide_width=84
		drape.subdivide_depth=24
		var cloth=ShaderMaterial.new()
		cloth.shader=preload("res://linen.gdshader")
		shape(self,drape,Vector3(side*(half*.86),2.86,-7.44),Vector3.ONE,cloth)
	bar(self,Vector3(0,-4.08,-7.49),Vector3(span,.23,1.37),"e6ad75")
	if span<30.: return
	for side in [-1,1]:
		var pivot=Node3D.new()
		add_child(pivot)
		pivot.position=Vector3(side*half*.71,3,-8.23)
		pivot.rotation.y=-side*1.08
		for u in [0,1]:
			bar(pivot,Vector3(-side*u*4.,0,0),Vector3(.17,14.,.18),"e7b986")
		for y in [-6.96,-2.25,2.25,6.96]:
			bar(pivot,Vector3(-side*2.,y,0),Vector3(4.,.14,.19),"e9be8a")
	furnish(half)

var movable={}
func furniture_group(id,first,center):
	var group=Node3D.new()
	var pieces=get_children().slice(first)
	add_child(group)
	group.position=center
	for piece in pieces: piece.reparent(group)
	movable[id]=group

func furnish(half):
	var first=get_child_count()
	# Window seat at the quiet end of the table.
	var x=half-4.1
	bar(self,Vector3(x,-4.13,.7),Vector3(6.,1.86,7.5),"a56943")
	bar(self,Vector3(x,-2.95,.7),Vector3(6.14,.62,7.63),"efcf9d")
	bar(self,Vector3(x+2.61,-1.73,.7),Vector3(.91,2.58,7.6),"e4bd93")
	for j in 3:
		var pillow=shape(self,orb,Vector3(x+1.43,-1.59,j*2.1-1.43),Vector3(1.36,2.8,2.46),paint(["86b9af","ffda99","e6a37a"][j]))
		pillow.rotation.z=-.34
	furniture_group("Seat",first,Vector3(x,-5.08,.7))
	var lx=-half+4.
	first=get_child_count()
	var rug=paint("ba795b")
	shape(self,orb,Vector3(x-1.5,-5.08,3.6),Vector3(10.,.11,10.),rug)
	furniture_group("Rug",first,Vector3(x-1.5,-5.08,3.6))
	first=get_child_count()
	var tray=Vector3(x-1.8,-2.18,6.3)
	bar(self,tray,Vector3(3.4,.21,2.15),"ce8a4c")
	for sign_x in [-1,1]:
		for sign_z in [-1,1]:
			bar(self,tray+Vector3(sign_x*1.37,-1.5,sign_z*.8),Vector3(.21,2.9,.21),"946042")
	for j in 2:
		var book=bar(self,tray+Vector3(.46,.19+.17*j,.13),Vector3(1.17,.16,1.46),["466965","f8dfb2"][j])
		book.rotation.y=.16*j
	var wick=tray+Vector3(-.94,.8,-.1)
	var wax=CylinderMesh.new()
	wax.height=.64
	wax.top_radius=.28
	wax.bottom_radius=.28
	shape(self,wax,wick-Vector3.UP*.38,Vector3.ONE,paint("ffe1ab"))
	var fire=paint("ffd669")
	fire.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shape(self,orb,wick+Vector3.UP*.1,Vector3(.14,.34,.14),fire).set_meta("flame",true)
	var candle=OmniLight3D.new()
	add_child(candle)
	candle.position=wick+Vector3.UP*.21
	candle.light_color=Color("ffad57")
	candle.omni_range=6.
	candle.light_energy=2.6
	furniture_group("Coffee",first,Vector3(tray.x,-5.08,tray.z))
	first=get_child_count()
	bar(self,Vector3(lx,-2.31,1),Vector3(.15,5.52,.15),"936139")
	bar(self,Vector3(lx,-4.96,1),Vector3(2.,.21,2.),"845234")
	var shade=CylinderMesh.new()
	shade.top_radius=.91
	shade.bottom_radius=1.52
	shade.height=1.85
	var fabric=paint("ffc887")
	fabric.emission_enabled=true
	fabric.emission=Color("ffbe74")
	shape(self,shade,Vector3(lx,.89,1),Vector3.ONE,fabric).set_meta("bulb",true)
	lamp=OmniLight3D.new()
	lamp.position=Vector3(lx,-.24,1)
	lamp.light_color=Color("ffb661")
	lamp.omni_range=10.
	add_child(lamp)
	furniture_group("Light",first,Vector3(lx,-5.08,1))

func tide(phase,day,gold,rain):
	if shower: shower.emitting=rain>.5
	var u=phase/720. if phase<720. else (phase-720.)/480.
	var dir=Vector3(.43*cos(PI*u),.049+.102*sin(PI*u),-1.).normalized()
	for mat in [sky,cloud,ocean]:
		if not mat.shader: continue
		mat.set_shader_parameter("star",dir)
		mat.set_shader_parameter("day",day)
		mat.set_shader_parameter("gold",gold)
		mat.set_shader_parameter("rain",rain)
	if lamp and not lamp.has_meta("manual"): lamp.light_energy=3.8-3.1*day
	for bank in banks:
		bank[0].position.x=wrapf(bank[1]+phase/600.,-2.,2.)*bank[2]
	for boat in boats:
		var t=phase*TAU/120.+boat[1]
		boat[0].position=Vector3(boat[1]+sin(t)*6.,-10.+.15*sin(t*21.),boat[2])
		boat[0].rotation.z=.064*sin(t*15.)
