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
	# Each ridge has its own depth and silhouette. The gap is the mouth of the bay.
	ridge(-1,246.,.15,60.)
	ridge(1,294.,.36,41.)
	ridge(1,129.,.62,21.)
	village()
	var sphere=SphereMesh.new()
	sphere.radial_segments=32
	sphere.rings=16
	var meshes=[BoxMesh.new(),sphere,preload("res://copse.gd").spray(4),BoxMesh.new(),BoxMesh.new(),BoxMesh.new()]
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
			mm.set_instance_custom_data(j,Color(k,0.,0.,0.))
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=material
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	pieces.clear()

func ridge(side,distance,bearing,peak):
	for i in 72:
		var t=i/71.
		var x=distance*(bearing+t*1.37)
		var z=-distance*(1.-.61*t+.055*sin(t*23.))
		var h=peak*pow(t,.66)*(1.28+.32*sin(t*15.)+.23*sin(t*38.)+.1*sin(t*79.))
		var p=Vector3(side*x,-2.,z)
		piece(1,p,Vector3(distance*.16,h*2.+4.,distance*.23),"486255",Vector3(0,t,.18*side))
		for j in 3:
			var cliff=p+Vector3(-side*distance*.034,0,distance*.083+rng.randf_range(0,6))
			piece(1,cliff,Vector3(14.,h*.78+5.,18.),["716e68","878574","526957"][j],Vector3(.19,t,.32*side))

func village():
	# A curving spur that descends into the water. Foundations disappear inside rock.
	for i in 48:
		var t=i/47.
		var x=-36.-i*3.6
		var z=-135.+36.*t+sin(9.*t)*5.
		var h=1.+minf(24.,34.*t)+2.6*sin(10.*t)
		piece(1,Vector3(x,-1,z-21),Vector3(32.,2.*h+9.,53.),"657743")
		piece(1,Vector3(x,0,z-42.),Vector3(43.,2.*h+25.*t,51.),"435d48")
		for j in 5:
			var foot=Vector3(x+rng.randf_range(-4.,4.),-1.,z+rng.randf_range(0.,9.))
			var face=h*rng.randf_range(.52,1.07)
			piece(1,foot,Vector3(11.,face*2.+3.,14.),["817971","716e70","625f57","948576"][j%4],Vector3(-.26,t,.29))
			piece(1,foot+Vector3(0,0,rng.randf_range(6.,12.)),Vector3(6.,rng.randf_range(2.,8.),7.),"625d57",Vector3(.26,t,.4))
			if j%2==0:
				scrub(foot+Vector3(0,face*.91,1.),grove.randf_range(1.4,4.3))
		if i%2==0:
			for j in 4:
				var root=Vector3(x+grove.randf_range(-6.,6.),h+2.65,z-18.+grove.randf_range(-2.,3.))
				pine(root,grove.randf_range(2.1,6.5),j==1)
	# Separate outcrops, each with a few low houses and a belt of coastal scrub.
	for site in [[-55.,8.,-144.,.15],[-68.,11.,-149.,.37],[-77.,14.,-153.,-.12],
			[-99.,19.,-143.,.52],[-114.,17.,-126.,.29],[-128.,24.,-142.,.05],
			[-149.,28.,-128.,.41],[-164.,24.,-111.,.63],[-186.,32.,-129.,.47]]:
		var base=Vector3(site[0],site[1]+1.24,site[2])
		var w=rng.randf_range(6.5,9.2)
		piece(1,base-Vector3.UP*6.4,Vector3(25.,13.,23.),"697347")
		house(base,w,1 if site[1] in [11.,24.,19.] else 2,site[3])
		for j in 5:
			var p=base+Vector3((1. if j%2 else -1.)*rng.randf_range(w*.6,11.),.8,rng.randf_range(-4.,5.))
			piece(1,p-Vector3.UP*2.,Vector3(6.,3.22,5.4),"5b6736")
			pine(p-Vector3.UP*.4,rng.randf_range(3.,8.),j%3==0)
			scrub(p,2.25)
	# Low breakwater below the town and white edge facing open water.
	for i in 66:
		var p=Vector3(-36.-i*.68,-.23,-112.+grove.randf_range(-1.1,1.2))
		piece(1,p,Vector3(2.6,grove.randf_range(.8,2.55),2.5),"625a52",Vector3(.38,i,.24))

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
		var up=.16+.77*t if slim else .65+.238*t
		var q=p+h*Vector3(radius*cos(a),up+grove.randf_range(-.065,.075),radius*sin(a))
		var w=.34 if slim else .79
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
