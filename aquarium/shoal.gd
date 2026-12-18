extends Node3D
var rng=RandomNumberGenerator.new()
var fish=[]
var clock=0.
var mesh=SurfaceTool.new()

func _ready():
	rng.seed=517
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 6:
		for col in 9:
			var x=col-4.+rng.randf_range(-.27,.27)
			var z=row-2.5+rng.randf_range(-.24,.24)
			var high=.56+1.92*smoothstep(.43,3.,Vector2(x*.67,z).length())
			var red=(col+row*2)%7 in [1,2]
			var tint=Color(["619729","a2c833","469e46","76bd2e"][rng.randi()%4])
			if red: tint=Color(["c83633","e95c3a","983041"][rng.randi()%3])
			var thin=rng.randf()<.3 and not red
			for j in 22:
				var off=Vector3(rng.randf_range(-.61,.61),0,rng.randf_range(-.61,.61))
				stem(Vector3(x,0,z)+off,high*(1.-off.length()*.45)*rng.randf_range(.77,1.16),tint,thin)
	mesh.generate_normals()
	var grove=MeshInstance3D.new()
	grove.mesh=mesh.commit()
	grove.material_override=ShaderMaterial.new()
	grove.material_override.shader=preload("res://grove.gdshader")
	add_child(grove)
	for n in 15:
		var f=preload("res://guppy.gd").new()
		f.palette=preload("res://shop.gd").STOCK[[10,11,6,8,3,0,1][n%7]]
		add_child(f)
		f.scale=Vector3.ONE*rng.randf_range(.32,.51)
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
	var last=root
	for j in 13:
		var u=(j+1)/13.
		var p=root+Vector3.UP*h*u+lean*u*u
		var w=Vector3(.014,0,.008)
		point(last-w,c)
		point(last+w,c)
		point(p,c)
		last=p
		for k in 2:
			var a=spin+j*2.37+k*PI
			var length=(.32 if thin else .235)*(.97-.45*pow(u,6))*rng.randf_range(.71,1.21)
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

func _process(dt):
	clock+=dt
	for i in fish.size():
		var f=fish[i]
		var rate=(.23+.036*(i%5))*(1 if i%3 else -1)
		var a=clock*rate+2.4*i
		var b=a+.22*sin(clock*.62+i)
		var rx=1.37+.37*(i%6)
		var rz=.69+.2*(i%7)
		f.position=Vector3(rx*cos(a),2.59+.43*sin(i*5.+clock*.52),rz*sin(b))
		f.heading=atan2(-rz*cos(b)*rate,-rx*sin(a)*rate)
		f.pitch=.12*cos(i*5.+clock*.52)
