extends Node3D
var rng=RandomNumberGenerator.new()
var fish=[]
var clock=0.
var mesh=SurfaceTool.new()

func plant():
	rng.seed=517
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 6:
		for col in 9:
			var x=col-4.+rng.randf_range(-.27,.27)
			var z=row-2.5+rng.randf_range(-.24,.24)
			var channel=absf(x-1.1*sin(z*.92))
			var rise=smoothstep(.3,2.8,channel)
			var high=.12+rise*(1.75+.66*cos(.93*z+.51*x))+.32*smoothstep(1.,3.,absf(z))
			var red=(x< -1.6 and z<.5) or (x>2. and z>1.)
			var tint=Color(["467e2b","97ce36","328251","76bf26"][rng.randi()%4])
			if red: tint=Color(["e12b49","ed583c","a71945"][rng.randi()%3])
			var thin=not red and (x>1. or z>1.)
			for j in 14:
				var off=Vector3(rng.randf_range(-.61,.61),0,rng.randf_range(-.61,.61))
				if absf(x+off.x-1.1*sin((z+off.z)*.92))<.43: continue
				var root=Vector3(x,.045,z)+off
				root.x=clampf(root.x,-4.51,4.51)
				root.z=clampf(root.z,-2.81,2.81)
				stem(root,high*(1.-off.length()*.45)*rng.randf_range(.77,1.16),tint,thin)
	for j in 2100:
		var p=Vector3(rng.randf_range(-4.74,4.74),.055,rng.randf_range(-3.04,3.04))
		var r=rng.randf_range(.023,.092)
		var c=Color("a28e65" if absf(p.x-1.1*sin(p.z*.92))<.55 else "47523a").srgb_to_linear()*rng.randf_range(.46,1.15)
		for i in 5:
			point(p+Vector3.UP*r*.48,c)
			point(p+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/5.)*r,c*.42)
			point(p+Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/5.)*r,c*.42)
		if absf(p.x-1.1*sin(p.z*.92))>.66:
			var tint=Color("76bd26").srgb_to_linear()*rng.randf_range(.48,1.25)
			for blade in 5:
				var a=blade*2.4+r
				var axis=Vector3(cos(a),0,sin(a))
				var side=axis.cross(Vector3.UP)*.026
				point(p-side,tint*.29)
				point(p+side,tint*.48)
				point(p+axis*.123+Vector3.UP*rng.randf_range(.073,.216),tint)
	mesh.generate_normals()
	var grove=MeshInstance3D.new()
	grove.mesh=mesh.commit()
	grove.material_override=ShaderMaterial.new()
	grove.material_override.shader=preload("res://grove.gdshader")
	add_child(grove)

static func make_school(batch):
	for f in batch: f.build_fish()

func stock():
	var batch=[]
	for n in 15:
		var data=preload("res://fish_models.gd").STOCK[[44,17,16,11,28,17,16,19,50,10,17,28,16,19,17][n]]
		var f=preload("res://fish_models.gd").make(data[0])
		f.palette=data
		batch.append(f)
	# First occurrences of each shader family need separate render frames
	# on cold starts. Group only the remaining, already primed models.
	for group in [batch.slice(0,1),batch.slice(1,3),batch.slice(3,4),batch.slice(4)]:
		await preload("res://scene_work.gd").run(self,make_school.bind(group))
		await RenderingServer.frame_post_draw
	for n in batch.size():
		if n%4==0: await get_tree().process_frame
		var f=batch[n]
		f.model_built=true
		add_child(f)
		f.scale=Vector3.ONE*(.59 if n in [0,8] else rng.randf_range(.31,.44))
		preload("res://fish_models.gd").light_skin(f,Vector4(1.1,5.4,2.5,1.13),1.)
		f.courting=true
		f.speed=.56
		fish.append(f)
		_process(0.)

func point(p,c):
	mesh.set_color(c)
	mesh.add_vertex(p)

func stem(root,h,tint,thin):
	var spin=rng.randf()*TAU
	var c=tint.srgb_to_linear() * rng.randf_range(.71,1.12)
	var lean=Vector3(cos(spin),0,sin(spin))*.26
	# Reserve a leaf radius and the full wind excursion in both axes.
	lean.x=clampf(lean.x,-4.52-root.x,4.52-root.x)
	lean.z=clampf(lean.z,-2.82-root.z,2.82-root.z)
	h=minf(h,2.99)
	var last=root
	var count=12 if h>.66 else 4
	for j in count:
		var u=(j+1.)/count
		var p=root+Vector3.UP*h*u+lean*u*u
		var w=Vector3(.014,0,.008)
		point(last-w,c)
		point(last+w,c)
		point(p,c)
		last=p
		for k in 2:
			var a=spin+j*2.37+k*PI
			var length=(.29 if thin else .195)*clampf(h*1.5,.56,1.)*(.97-.45*pow(u,6))*rng.randf_range(.71,1.21)
			var dir=Vector3(cos(a),0,sin(a))*length
			var width=dir.cross(Vector3.UP)*(.09 if thin else .37)
			var tip=p+dir+Vector3.UP*length*(.34+.62*u)
			var mid=p.lerp(tip,.53)+Vector3.UP*.047
			var edge=mid-Vector3.UP*.024
			var base=c*(.28+.58*u)
			var end=c*(.78+.47*u)
			for side in [-1,1]:
				var q=edge+side*width
				point(p,base)
				point(q,c*.77)
				point(mid,end)
				point(mid,end)
				point(q,c*.77)
				point(tip,end)

var lure=Vector3.ZERO
var interest=0.
var attraction=0.

func entice(origin,direction):
	var at=Plane(Vector3.UP,2.53).intersects_ray(origin,direction)
	if at==null or absf(at.x)>5. or absf(at.z)>3.3: return
	lure=Vector3(clampf(at.x,-3.46,3.46),2.53,clampf(at.z,-1.91,1.91))
	interest=2.4

func _process(dt):
	dt=minf(dt,.05)
	clock+=dt
	interest=maxf(0.,interest-dt)
	attraction=lerpf(attraction,smoothstep(0.,1.5,interest),1.-exp(-dt*1.6))
	for i in fish.size():
		var f=fish[i]
		var rate=(.23+.036*(i%5))*(1 if i%3 else -1)
		var a=clock*rate+2.4*i
		var b=a+.22*sin(clock*.62+i)
		var rx=1.29+.31*(i%6)
		var rz=.69+.2*(i%7)
		var home=Vector3(rx*cos(a),2.51+.21*sin(i*5.+clock*.52)+.19*smoothstep(1.,2.2,absf(rx*cos(a))),rz*sin(b))
		var heading=atan2(-rz*cos(b)*rate,-rx*sin(a)*rate)
		if i%3==1 and dt>0. and f.position!=Vector3.ZERO:
			var ring=Vector3(.86*cos(a*3.),home.y-lure.y,.79*sin(a*3.))
			var target=home.lerp(lure+ring,attraction)
			var next=f.position.move_toward(target,1.52*dt)
			var motion=next-f.position
			if motion.length_squared()>.000001:
				heading=atan2(-motion.z,motion.x)
			f.heading=lerp_angle(f.heading,heading,1.-exp(-dt*6.))
			f.position=next
		else:
			f.position=home
			f.heading=heading
		f.pitch=.12*cos(i*5.+clock*.52)
