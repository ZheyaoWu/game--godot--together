extends Node3D
# Distances here are metres from the villa. The parent supplies the eye-height scale.
var rng=RandomNumberGenerator.new()
var material=ShaderMaterial.new()
var pieces=[[],[]]

func piece(k,p,size,color,angles=Vector3.ZERO):
	pieces[k].append([Transform3D(Basis.from_euler(angles).scaled_local(size),p),Color(color).srgb_to_linear()])

func build(seed_value):
	rng.seed=int(seed_value*1000.)+6713
	material.shader=preload("res://distance.gdshader")
	# Each ridge has its own depth and silhouette. The gap is the mouth of the bay.
	ridge(-1,246.,.15,60.)
	ridge(1,294.,.36,41.)
	ridge(1,129.,.62,21.)
	village()
	var sphere=SphereMesh.new()
	sphere.radial_segments=26
	sphere.rings=12
	for k in 2:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=BoxMesh.new() if k==0 else sphere
		mm.instance_count=pieces[k].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j,pieces[k][j][0])
			mm.set_instance_color(j,pieces[k][j][1])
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
				piece(1,foot+Vector3(0,face*.87,1.),Vector3(5.,3.,5.),["44542c","76873f","4a682e"][i%3])
	# Separate outcrops, each with a few low houses and a belt of coastal scrub.
	for site in [[-55.,8.,-144.,.15],[-68.,11.,-149.,.37],[-77.,14.,-153.,-.12],
			[-99.,19.,-143.,.52],[-114.,17.,-126.,.29],[-128.,24.,-142.,.05],
			[-149.,28.,-128.,.41],[-164.,24.,-111.,.63],[-186.,32.,-129.,.47]]:
		var base=Vector3(site[0],site[1],site[2])
		var w=rng.randf_range(6.5,9.2)
		piece(1,base-Vector3.UP*6.4,Vector3(25.,13.,23.),"697347")
		house(base,w,1 if site[1] in [11.,24.,19.] else 2,site[3])
		for j in 5:
			var p=base+Vector3((1. if j%2 else -1.)*rng.randf_range(w*.6,11.),.8,rng.randf_range(-4.,5.))
			piece(1,p-Vector3.UP*2.,Vector3(7.,5.,7.),"5b6736")
			piece(1,p,Vector3(2.7,rng.randf_range(3.,8.),2.9),"324e36")
	# Low breakwater below the town and white edge facing open water.
	piece(0,Vector3(-60.,.04,-113.),Vector3(43.,2.2,3.6),"82766b",Vector3(0,.19,0))
	piece(0,Vector3(-60.,1.27,-113.),Vector3(43.2,.31,3.85),"dfcdb0",Vector3(0,.19,0))

func house(base,w,floors,yaw):
	var b=Basis(Vector3.UP,yaw)
	var h=2.95*floors
	var plaster=["efe2d3","e6c09a","f0d9b6","edd4b1","e6cebd","faf4e0","d99e7c"][rng.randi_range(0,6)]
	var roof=["965744","995340","806b60"][rng.randi_range(0,2)]
	piece(0,base+Vector3.DOWN*3.8,Vector3(w,8.,7.2),"887560",Vector3(0,yaw,0))
	piece(0,base+Vector3.UP*(h*.5),Vector3(w,h,7.2),plaster,Vector3(0,yaw,0))
	var deck=base+b*Vector3(0,.02,4.55)
	piece(0,deck,Vector3(w+1.3,.42,3.),"e0c395",Vector3(0,yaw,0))
	piece(0,deck+b*Vector3(0,.94,1.4),Vector3(w+1.32,.14,.12),"7e6347",Vector3(0,yaw,0))
	for side in [-1,1]:
		piece(0,base+b*Vector3(0,h+.55,side*1.86),Vector3(w+.59,.33,4.14),roof,Vector3(.32*side,yaw,0))
	piece(0,base+b*Vector3(w*.26,h+1.,-.5),Vector3(.77,2.3,.77),"ecd3af",Vector3(0,yaw,0))
	for level in floors:
		for j in [-1,0,1]:
			var win=base+b*Vector3(w*j*.294,1.53+level*2.95,3.64)
			piece(0,win,Vector3(1.04,1.63,.18),"283f45",Vector3(0,yaw,0))
			piece(0,win+Vector3.DOWN*.85,Vector3(1.34,.14,.38),"fbe7bd",Vector3(0,yaw,0))
		if level%2:
			piece(0,base+b*Vector3(0,.44+level*2.95,4.),Vector3(w*.84,.21,1.23),"ffe1b8",Vector3(0,yaw,0))
		piece(0,base+b*Vector3(w*.5,1.53+level*2.95,1.),Vector3(.18,1.63,1.1),"334746",Vector3(0,yaw,0))
