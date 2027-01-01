extends Node3D
# Distances here are metres from the villa. The parent supplies the eye-height scale.
var rng=RandomNumberGenerator.new()
var material=ShaderMaterial.new()
var pieces=[[],[],[],[],[],[]]
var grove=RandomNumberGenerator.new()

func piece(k,p,size,color,angles=Vector3.ZERO):
	pieces[k].append([Transform3D(Basis.from_euler(angles).scaled_local(size),p),Color(color).srgb_to_linear()])

func build(seed_value):
	rng.seed=int(seed_value*1000.)+6713
	grove.seed=rng.seed+389
	material.shader=preload("res://distance.gdshader")
	var relief=preload("res://relief.gd").new()
	var meshes=[BoxMesh.new(),relief.slab(),preload("res://copse.gd").spray(4,true),BoxMesh.new(),BoxMesh.new(),BoxMesh.new()]
	for args in [[-1,246.,.15,60.],[1,294.,.36,41.],[1,129.,.62,21.],[0,0.,0.,0.]]:
		pieces.append([[Transform3D.IDENTITY,Color.WHITE]])
		meshes.append(relief.mass(args[0],args[1],args[2],args[3]))
	village(relief)
	for k in meshes.size():
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=true
		mm.mesh=meshes[k]
		mm.instance_count=pieces[k].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j,pieces[k][j][0])
			mm.set_instance_color(j,pieces[k][j][1])
			var origin=pieces[k][j][0].origin
			mm.set_instance_custom_data(j,Color(k,origin.x,origin.y,origin.z))
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=material
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	pieces.clear()

func village(land):
	var stone=RandomNumberGenerator.new()
	stone.seed=21212
	var palette=["827869","8d867a","9f9280","a69a84","756e62","646056"]
	for i in 94:
		var x=-37.-i*1.86
		var shelf=land.edge(x)
		var height=land.altitude(x,shelf-5.)
		var pitch=-.12+.36*sin(.21*x)+stone.randf_range(-.21,.17)
		# A bank of tilted beds, jointed blocks below, small wash at the toe.
		for j in 3:
			var p=Vector3(x+stone.randf_range(-1.4,1.4),0,shelf+stone.randf_range(-2.6,2.))
			var h=maxf(1.,height*stone.randf_range(.31,.73))
			p.y=h*.28-.31
			piece(1,p,Vector3(stone.randf_range(2.6,8.),h,stone.randf_range(3.,7.)),palette[stone.randi_range(0,4)],Vector3(stone.randf_range(-.31,.22),stone.randf_range(-.94,.92),pitch))
		# Split smaller talus into fans below each gully.
		for j in 14:
			var r=stone.randf_range(.12,1.44) if j<12 else stone.randf_range(1.7,3.5)
			var p=Vector3(x+stone.randf_range(-2.,2.),-.14+r*.21,shelf+stone.randf_range(1.,8.))
			piece(1,p,Vector3(1.3,.51+.26*sin(x),1.12)*r,palette[stone.randi_range(1,5)],Vector3(stone.randf_range(-.44,.51),j*1.872,pitch+.18))
		for j in 5:
			var z=shelf-stone.randf_range(5.5,43.)
			var root=Vector3(x,land.altitude(x,z)-.28,z)
			var clear_plot=true
			for plot in land.PLOTS:
				if absf(plot[0]-x)<5.8 and absf(plot[2]-z)<7.:clear_plot=false
			if root.y<.4 or not clear_plot:continue
			if j<2:pine(root,grove.randf_range(2.4,6.8),j==1 and i%3==0)
			else:scrub(root,stone.randf_range(1.3,3.6))
	for site in land.PLOTS:
		var base=Vector3(site[0],site[1]+1.24,site[2])
		var w=rng.randf_range(6.5,9.2)
		house(base,w,1 if site[1] in [11.,24.,19.] else 2,site[3])
		for j in 4:
			var p=base+Vector3((1. if j%2 else -1.)*rng.randf_range(w*.72,10.),0,rng.randf_range(-4.,2.))
			p.y=land.altitude(p.x,p.z)-.29
			pine(p,rng.randf_range(3.,7.),j%3==0)
			scrub(p,2.18)

func scrub(p,r):
	var tint=["3e522c","61723d","8a874b","5c6e35"][grove.randi_range(0,3)]
	for i in 9:
		var ang=i*2.4
		var q=p+Vector3(.34*cos(ang),grove.randf_range(-.23,.29),.34*sin(ang))*r
		piece(2,q,Vector3(1.38,1.08,1.31)*r,tint,Vector3(0,ang,.24))

func pine(p,h,slim):
	piece(0,p+Vector3.UP*h*.34,Vector3(.041,.86,.041)*h,"463929")
	var color="253b29" if slim else ["384a23","395333","566638"][grove.randi_range(0,2)]
	for j in 18:
		var t=j/18.
		var a=j*2.4
		var radius=(.096 if slim else .39)*sqrt(1.-t)
		var up=.16+.77*t if slim else .61+.284*t+.074*sin(p.x+a+1.5*t)
		var q=p+h*Vector3(radius*cos(a),up+grove.randf_range(-.065,.075),radius*sin(a))
		var w=.34 if slim else .72+.12*sin(p.x+h*1.97)
		if not slim:
			var start=p+Vector3.UP*h*.49
			var rot=Basis(Quaternion(Vector3.UP,(q-start).normalized()))
			piece(0,(q+start)*.5,Vector3(.022*h,q.distance_to(start),.022*h),"493f2c",rot.get_euler())
		piece(2,q,Vector3(w*(1.-.43*t),.44,w*(1.-.43*t))*h,color,Vector3(.18,a,.23))

# The wall colour, roof tiles, deep reveals and metalwork share instanced profiles.
func house(base,w,floors,yaw):
	var b=Basis(Vector3.UP,yaw)
	var turn=Vector3(0,yaw,0)
	var h=2.95*floors
	var plaster=["f3e7d2","e8b596","e6c79b","e5c79e","dfc4ab","f3efde","c78c70"][(rng.randi_range(0,6)+int(w*12.))%7]
	var roof=["964d32","ae6142","834935"][rng.randi_range(0,2)]
	var wood=["273d36","384952","4b382f","325349"][grove.randi_range(0,3)]
	piece(0,base+Vector3.DOWN*3.8,Vector3(w,8.,7.2),"77624f",turn)
	piece(3,base+Vector3.UP*h*.5,Vector3(w,h,7.2),plaster,turn)
	var deck=base+b*Vector3(0,.02,4.55)
	piece(0,deck,Vector3(w+1.3,.42,3.),"cbb598",turn)
	piece(0,deck+b*Vector3(0,.94,1.4),Vector3(w+1.32,.091,.12),wood,turn)
	for i in 18:
		piece(0,deck+b*Vector3((i/17.-.5)*(w+1.19),.58,1.4),Vector3(.046,.77,.046),wood,turn)
	for side in [-1,1]:
		piece(4,base+b*Vector3(0,h+.55,side*1.91),Vector3(w+.69,.26,4.19),roof,Vector3(.32*side,yaw,0))
		piece(0,base+b*Vector3(0,h-.16,side*3.78),Vector3(w+.44,.16,.43),"604639",turn)
	# Fill the gables under the pitched tile roof.
	for i in 10:
		piece(0,base+Vector3.UP*(h+.11*i),Vector3(w,.114,6.93-.68*i),plaster,turn)
	piece(0,base+Vector3.UP*(h+1.29),Vector3(w+.76,.19,.25),roof,turn)
	var chimney=base+b*Vector3(w*.26,h+1.,-.5)
	piece(0,chimney,Vector3(.67,2.3,.67),"cebda6",turn)
	piece(0,chimney+Vector3.UP*1.2,Vector3(.82,.14,.82),roof,turn)
	for level in floors:
		for j in [-1,0,1]:
			var win=base+b*Vector3(w*j*.294,1.53+level*2.95,3.64)
			var door=not j and not level
			if door: win.y-=.26
			var ht=2.36 if door else 1.58
			piece(0,win,Vector3(1.24,ht+.23,.13),"594537",turn)
			piece(5,win+b*Vector3(0,0,.088),Vector3(1.06,ht,.067),"243942",turn)
			piece(0,win+b*Vector3(0,0,.15),Vector3(.062,ht,.05),"b9ac93",turn)
			piece(0,win+b*Vector3(0,.22,.16),Vector3(1.07,.064,.06),"c9b8a1",turn)
			for side in [-1.,1.]:
				piece(0,win+b*Vector3(side*.62,0,.1),Vector3(.105,ht+.24,.19),"f4e2c5",turn)
				if not door:
					piece(0,win+b*Vector3(side*.87,0,.15),Vector3(.37,ht+.1,.11),wood,Vector3(0,yaw+side*.32,0))
			for signum in [-1.,1.]:
				piece(0,win+b*Vector3(0,(ht*.5+.111)*signum,.11),Vector3(1.43,.143,.37),"efdcb8",turn)
		if level:
			var ledge=base+b*Vector3(0,.23+level*2.95,4.)
			piece(0,ledge,Vector3(w*.84,.21,1.23),"ecd9bd",turn)
			for i in 19:
				piece(0,ledge+b*Vector3((i/18.-.5)*w*.82,.51,.54),Vector3(.045,.91,.052),wood,turn)
			piece(0,ledge+b*Vector3(0,.99,.54),Vector3(w*.86,.085,.094),wood,turn)
		for k in [-1.,1.]:
			var sidewin=base+b*Vector3(w*.5,1.53+level*2.95,1.72*k)
			piece(5,sidewin,Vector3(.18,1.56,1.02),"20363d",turn)
			piece(0,sidewin+Vector3.DOWN*.84,Vector3(.41,.12,1.29),"dcc5a4",turn)
