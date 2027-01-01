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

func atmosphere(seed_value,cloud_meshes=true):
	rng.seed=int(seed_value*1000.)+796
	orb.radial_segments=16
	orb.rings=9
	sky.shader=preload("res://bay.gdshader")
	cloud.shader=preload("res://puff.gdshader")
	shape(self,BoxMesh.new(),Vector3.ZERO,Vector3.ONE*4140,sky)
	if not cloud_meshes: return
	for i in 17:
		var bank=Node3D.new()
		add_child(bank)
		var z=rng.randf_range(95.,232.)*(1. if "forest" in self else 8.)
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
const METRE=6.8 # Same scale as the 1.55 m eye height in gallery.
const SEA=-57.
const TIDE_LINE=-147.
var cape
var island_half=0.

func install(span,seed_value):
	atmosphere(seed_value,false)
	sky.set_shader_parameter("cloud_seed",fmod(seed_value,39.))
	ocean.shader=sky.shader
	ocean.set_shader_parameter("water",true)
	ocean.set_shader_parameter("quiet",span<30. and not terrace)
	var waves=PlaneMesh.new()
	var wrap=span>30. and not terrace
	if wrap:
		island_half=ceili(maxf(195.,span*1.7)/4.)*4.
		ocean.set_shader_parameter("ocean_center",0.)
	waves.size=Vector2(4300,4300 if wrap else 2150)
	waves.subdivide_width=280
	waves.subdivide_depth=400 if wrap else 200
	shape(self,waves,Vector3(0,SEA,0 if wrap else -1075),Vector3.ONE,ocean)
	cape=preload("res://cape.gd").new()
	add_child(cape)
	cape.position.y=SEA
	cape.scale=Vector3.ONE*METRE
	sail(18.*METRE,-74.*METRE,1.27*METRE)
	sail(-13.*METRE,-147.*METRE,1.65*METRE)
	sail(89.*METRE,-207.*METRE,1.52*METRE)
	shore(span)
	cape.build(seed_value)
	cape.material.set_shader_parameter("metre",1. if terrace else METRE)
	if not terrace: window(span)

var shower
var clusters={}
func dot_shape(pos,dims,color,angles=Vector3.ZERO):
	if not clusters.has(color): clusters[color]=[]
	clusters[color].append(Transform3D(Basis.from_euler(angles).scaled_local(dims),pos))

# Shared profile for the bank, plants and tide pools. t=1 is the mean waterline.
func bank(x,t):
	var swell=sin(x*.047)*9.+sin(x*.107)*3.
	var z=lerpf(-8.,TIDE_LINE+swell,t)
	var undulation=(sin(x*.104+4.*t)*1.3+sin(x*.35+t)*.63)*sin(PI*t)
	var y=-5.14-44.*minf(t/.64,1.)-7.86*maxf(0.,(t-.64)/.36)
	y+=undulation
	if island_half>0.: y=lerpf(y,-66.,smoothstep(island_half-46.,island_half,absf(x)))
	return Vector3(x,y,z)

func shore(span):
	var half=maxf(195.,span*1.7)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-ceili(half/4.),ceili(half/4.)):
		for j in 25:
			for uv in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var x=(i+uv.x)*4.
				var t=(j+uv.y)/21.
				var p=bank(x,t)
				var c=Color("658545").lerp(Color("96ae53"),.48+.36*sin(x*.22+32.*t))
				c=c.lerp(Color("f3cc8b"),smoothstep(.52,.67,t+.022*sin(.18*x)))
				c=c.lerp(Color("bc935e"),smoothstep(.88,1.08,t))
				st.set_color(c.srgb_to_linear())
				st.add_vertex(p)
	st.generate_normals()
	var sand=paint("ffffff")
	sand.vertex_color_use_as_albedo=true
	sand.cull_mode=BaseMaterial3D.CULL_DISABLED
	shape(self,st.commit(),Vector3.ZERO,Vector3.ONE,sand)
	var detail=preload("res://garden_detail.gd").new(self)
	var clump=Vector2.ZERO
	var spray=RandomNumberGenerator.new()
	spray.seed=7126
	for i in 460:
		var x=rng.randf_range(-half,half)
		var t=rng.randf_range(.025,.54)
		var offset=i%5
		if offset==0: clump=Vector2(x,t)
		elif offset<4:
			var drift=Vector2.from_angle(i*2.4)*spray.randf_range(1.4,4.6)
			x=clampf(clump.x+drift.x,-half,half)
			t=clampf(clump.y+drift.y*.011,.025,.54)
		var p=bank(x,t)
		var h=rng.randf_range(2.,7.)*(1.16-.12*offset)
		if x< -span*.5 and t<.14: continue
		for j in 8:
			var a=j*2.4+i*.63
			detail.blade(p,Vector3(sin(a)*.43,.52+.13*sin(j*2.7),cos(a)*.43)*h,.13*h,Color(["225c3b","689944","95af55","407558"][j%4]),.55)
		if i%3: continue
		for j in 5:
			var flower=p+Vector3(rng.randf_range(-1.62,1.62),h*.63,rng.randf_range(-1.6,1.6))
			for k in 6:
				var a=k*TAU/6.
				dot_shape(flower+Vector3(sin(a),cos(a),0)*.32,Vector3(.36,.54,.23),"fff9dc" if i%2 else "eb7184",Vector3(0,0,-a))
			dot_shape(flower+Vector3.BACK*.14,Vector3.ONE*.32,"ffb538")
	detail.finish()
	for i in 85:
		var x=rng.randf_range(-half,half)
		var p=bank(x,rng.randf_range(.71,.95))
		for k in range(-3,4): dot_shape(p+Vector3(k*.07,0,0),Vector3(.12,.21,.61),"ffdfc6" if i%2 else "fff7db",Vector3(.18,k*.21,0))
	for i in 28:
		var x=rng.randf_range(-half,half)
		var p=bank(x,rng.randf_range(.87,1.21))
		for j in 5:
			var pos=p+Vector3(sin(j)*8.,0,cos(j)*7.)
			var p_local=(pos-Vector3.UP*SEA)/METRE
			var size=Vector3(14.,9.8,16.)*rng.randf_range(.34,1.24)/METRE
			cape.piece(1,p_local,size,["625c52","8b7c6b","766d62"][j%3],Vector3(.2,x,.48))
	var pebble=SphereMesh.new()
	pebble.radial_segments=9
	pebble.rings=5
	for c in clusters:
		var item=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=pebble
		mm.instance_count=clusters[c].size()
		for j in mm.instance_count: mm.set_instance_transform(j,clusters[c][j])
		item.multimesh=mm
		item.material_override=paint(c)
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
	clusters.clear()
	rain_curtain(span)

func rain_curtain(span):
	var half=span*.6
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

func sail(x,z,size):
	var boat=preload("res://sloop.gd").new()
	add_child(boat)
	boat.rig(Vector3(x,SEA,z),boats.size())
	boat.scale=Vector3.ONE*size/1.44
	boat.drift(0.,0.)
	boats.append(boat)

var curtains=[]
func breeze(wind):
	for drape in curtains:
		if drape.get_meta("wind",-1.)!=wind:
			drape.set_meta("wind",wind)
			drape.material_override.set_shader_parameter("wind",wind)

var window_head=9.88

func jamb(x,z,width,depth,color,bottom=-4.2):
	bar(self,Vector3(x,(window_head+bottom)*.5,z),Vector3(width,window_head-bottom,depth),color)

func window(span):
	var half=span*.5
	bar(self,Vector3(0,-4.72,-8),Vector3(span,1.,.5),"f0d9b2")
	bar(self,Vector3(0,-4.14,-7.85),Vector3(span,.22,.66),"c88b53")
	bar(self,Vector3(0,window_head+.45,-7.85),Vector3(span,.93,.5),"635244")
	for side in [-1,1]:
		jamb(side*(half-.36),-8,.72,.52,"ffe8bd")
		jamb(side*(half-.82),-8,.12,.27,"765c46")
	curtains_at(half)
	bar(self,Vector3(0,-4.08,-7.49),Vector3(span,.23,1.37),"e6ad75")
	if span<30.: return
	furnish(half)
	if not ("forest" in self): window_grove(half)

func window_grove(half):
	var grove=preload("res://copse.gd").new()
	var wood=preload("res://olive_wood.gd").new()
	var gen=RandomNumberGenerator.new()
	gen.seed=7257
	# The front edge of the crown stays outside the arc of the top-hung glass.
	var reach=window_head+.92
	for side in [-1.,1.]:
		var x=side*(half+.72)
		var t=(reach+7.)/(-8.-bank(x,1.).z)
		var base=bank(x,t)-Vector3.UP*1.21
		var elbow=Vector3(x-side*2.28,.83,base.z-.6)
		var fork=Vector3(x-side*5.23,window_head*.45,base.z+.31)
		var knot=base.lerp(elbow,.66)+Vector3(side*1.31,.39,-.66)
		var trunk=wood.sweep([base,knot,elbow,fork],1.61,.59,36)
		for i in 13:
			var f=i/12.
			var a=trunk.sample(2,1.-.57*f)
			var b=a+Vector3(-side*(.37+f*half*.142),3.78+.76*cos(2.*i),3.1*sin(i*2.4))
			var end=b+Vector3(-side*(.84+f*half*.139),3.56*sin(i*1.52)+1.38,.82*cos(i*2.17))
			var bough=wood.sweep([a,b,end],.48,.112,12)
			for j in 7:
				var arm=bough.sample(1,.64)
				var q=end+Vector3(2.86*cos(j*2.4),gen.randf_range(-.8,2.26),2.62*sin(j*2.4))
				grove.limb(arm,q,.181)
				for k in 4:
					var p=q+Vector3(1.86*cos(k*2.4+j),gen.randf_range(-1.14,1.2),1.71*sin(k*2.4+j))
					p.z=minf(p.z,-7.28-reach-3.56)
					grove.limb(q,p,.066)
					var hue=Color(["53672f","465633","798146","7a8937","44552d"][gen.randi_range(0,4)])
					grove.cluster(p,Vector3(4.8,3.75,4.09),hue,4 if k%2 else 1)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://sprigs.gdshader")
	grove.bake(self,mat,true)
	wood.bake(self)

func curtains_at(half):
	for side in [-1,1]:
		var drape=QuadMesh.new()
		var width=minf(half*.213,5.85)
		var drop=window_head+4.92
		drape.size=Vector2(width,drop)
		drape.subdivide_width=148
		drape.subdivide_depth=24
		var cloth=ShaderMaterial.new()
		cloth.shader=preload("res://linen.gdshader")
		cloth.set_shader_parameter("side",float(side))
		var curtain=shape(self,drape,Vector3(side*(half-width*.5-.08),window_head-drop*.5,-6.97),Vector3.ONE,cloth)
		curtain.extra_cull_margin=1.6
		curtains.append(curtain)

var movable={}
func furniture_group(id,first,center):
	var group=Node3D.new()
	var pieces=get_children().slice(first)
	add_child(group)
	group.position=center
	for piece in pieces:
		piece.reparent(group,false)
		piece.position-=center
		if piece is MeshInstance3D and id!="Rug":
			piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if piece.mesh is BoxMesh and id in ["Seat","Coffee"] and piece.material_override is StandardMaterial3D:
				var wood=ShaderMaterial.new()
				wood.shader=preload("res://wood.gdshader")
				wood.set_shader_parameter("honey",piece.material_override.albedo_color.lerp(Color("684432"),.49))
				piece.material_override=wood
	if id=="Seat": group.scale.y=1.15
	movable[id]=group

const Soft=preload("res://upholstery.gd")
func furnish(half):
	var first=get_child_count()
	# Window seat at the quiet end of the table.
	var x=half-4.1
	bar(self,Vector3(x,-4.13,.7),Vector3(6.,1.86,7.5),"a56943")
	Soft.soften(bar(self,Vector3(x,-2.95,.7),Vector3(6.14,.72,7.63),"f0d7ae"),.27,true)
	Soft.soften(bar(self,Vector3(x+2.61,-1.73,.7),Vector3(.91,2.58,7.6),"d6ad80"),.32,true)
	for j in [-1,1]:
		Soft.soften(bar(self,Vector3(x-.22,-2.26,.7+j*3.44),Vector3(5.57,1.48,.79),"e6c392"),.31,true)
		bar(self,Vector3(x,-4.69,.7+j*3.72),Vector3(5.96,.09,.12),"deae61")
	for i in 19:
		bar(self,Vector3(x-3.,-4.1,.39*i-2.82),Vector3(.067,.89,.19),"845339")
	for j in 3:
		var pillow=Soft.soften(bar(self,Vector3(x+1.46,-1.59,j*2.05-1.34),Vector3(1.26,2.46,2.01),["495a54","d2c6b4","905643"][j]),.54,true)
		pillow.rotation.z=-.31
		pillow.rotation.x=(j-1)*.13
		shape(pillow,orb,Vector3(-.625,0,0),Vector3(.08,.21,.21),paint("d5ad6a"))
	furniture_group("Seat",first,Vector3(x,-5.08,.7))
	var lx=-half+4.
	first=get_child_count()
	var rug=paint("ba795b")
	for i in 6:
		var radius=[10.,9.68,9.5,8.92,8.75,8.32][i]
		var disk=CylinderMesh.new()
		disk.radial_segments=64
		disk.height=.018
		shape(self,disk,Vector3(x-1.5,-5.072+i*.013,3.6),Vector3(radius,1,radius),paint(["6d5144","b59d82","63584c","d2c2ab","896653","c9ac8c"][i]))
	for i in 36:
		var a=i*TAU/36.
		var knot=bar(self,Vector3(x-1.5+sin(a)*4.6,-5.02,3.6+cos(a)*4.6),Vector3(.174,.016,.174),"eec389")
		knot.rotation.y=a+PI*.25
	furniture_group("Rug",first,Vector3(x-1.5,-5.08,3.6))
	first=get_child_count()
	var tray=Vector3(x-1.8,-2.18,6.3)
	Soft.soften(bar(self,tray,Vector3(3.4,.24,2.15),"be773c"),.094)
	bar(self,tray-Vector3.UP*.17,Vector3(3.25,.08,2.02),"e0ac65")
	Soft.soften(bar(self,tray-Vector3.UP*2.13,Vector3(2.91,.14,1.78),"914c31"),.052)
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
	if cape:
		cape.material.set_shader_parameter("sun_dir",Vector3(dir.x*2.1,.31+dir.y*3.8,.41).normalized())
		cape.material.set_shader_parameter("day",day)
		cape.material.set_shader_parameter("gold",gold)
		cape.material.set_shader_parameter("rain",rain)
	for bank in banks:
		bank[0].position.x=wrapf(bank[1]+phase/600.,-2.,2.)*bank[2]
	if boats:
		ocean.set_shader_parameter("swell",phase*TAU/6.)
		var wakes=PackedVector4Array()
		for boat in boats: wakes.append(boat.drift(phase,rain))
		ocean.set_shader_parameter("fleet",wakes)
