extends RefCounted

const FLOOR=-5.81
var rng=RandomNumberGenerator.new()
var scene
var twigs=[]
var fans=[]

func _init(s):
	scene=s
	rng.seed=8194

func limb(a,b,width,hue):
	var delta=b-a
	var rot=Basis(Quaternion(Vector3.UP,delta.normalized()))
	scene.piece(twigs,(a+b)*.5,Vector3(width,delta.length()*1.056,width),Color(hue,0,0,0),rot)

func spray(p,size,hue,tilt):
	var rot=Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis(Vector3.BACK,tilt)
	scene.piece(fans,p,Vector3(size,size*.78,size),Color(hue,1,0,1),rot)

func bough(p,angle,length,width,hue):
	var dir=Vector3(cos(angle),0,sin(angle))
	var fork=p+dir*length*.51+Vector3.UP*length*rng.randf_range(.18,.51)
	limb(p,fork,width,hue)
	for side in [-1.,1.]:
		var shoot=dir.rotated(Vector3.UP,side*rng.randf_range(.28,.83))
		var tip=fork+shoot*length*.56+Vector3.UP*length*rng.randf_range(.05,.35)
		limb(fork,tip,width*.55,hue)
		for k in 3:
			var v=shoot.rotated(Vector3.UP,(k-1)*1.17)
			var end=tip+v*length*.27+Vector3.UP*length*(.23-.1*k)
			limb(tip,end,width*.26,hue)
			spray(end,length*rng.randf_range(.33,.61),rng.randf_range(.26,.92),rng.randf_range(-.61,.61))
			spray(end.lerp(tip,.59),length*.4,rng.randf_range(.18,.6),-.4)

func tree(base,axis,h,r,hue):
	# Only detail the trunks that can be seen from the window or terrace.
	if base.z< -46. or absf(base.x)>35.: return
	for j in 5:
		var t=j*TAU/5.+h
		var outward=Vector3(cos(t),0,sin(t))
		var heel=base+outward*r*.72+Vector3.UP*.48
		limb(base+axis*r*1.28,heel,r*.52,hue)
		limb(heel,base+outward*r*1.89,r*.34,hue)
	var start=rng.randf_range(2.6,4.4)
	for j in rng.randi_range(2,4):
		var angle=h+j*2.4
		var p=base+axis*(start+j*1.83)
		var length=rng.randf_range(1.55,3.44)
		if absf(p.x+length*cos(angle)-3.*sin(.18*p.z))<1.85: length*=.55
		bough(p,angle,length,r*.24,hue)
	# Pockets of epiphytic ferns on one face of the trunk.
	var t=rng.randf_range(.21,2.93)
	for j in rng.randi_range(2,6):
		var a=t+.24*j
		var p=base+axis*(start-.59+.16*j)+r*.46*Vector3(cos(a),0,sin(a))
		spray(p,rng.randf_range(.42,.83),rng.randf_range(.53,.97),.52)

func undergrowth(p):
	if absf(p.x-3.*sin(.18*p.z))<1.93: return
	if absf(p.x)>34.: return
	for j in 3:
		var t=j*2.4+p.x
		var q=p+Vector3(.48*cos(t),-.74+j*.19,.48*sin(t))
		spray(q,rng.randf_range(1.04,1.88),rng.randf_range(.14,.72),rng.randf_range(-.46,.46))

func trail():
	var rocks=preload("res://stone_batch.gd").new()
	var z=-9.7
	# Follow the path tangent. Some wider steps split into two smaller flags.
	while z> -54.:
		var x=3.*sin(.18*z)
		var yaw=atan(.54*cos(.18*z))
		var across=Vector3(cos(yaw),0,-sin(yaw))
		var center=Vector3(x,FLOOR,z)+across*rng.randf_range(-.22,.22)
		var split=rng.randf()<.33
		var length=rng.randf_range(.8,1.28)
		for side in ([-1.,1.] if split else [0.]):
			var pt=center+across*side*.45
			var size=Vector3((.92 if split else 1.78)*rng.randf_range(.88,1.13),rng.randf_range(.19,.27),length)
			var color=["89846f","817b70","988e77","908774","78796b"][rng.randi_range(0,4)]
			rocks.add(pt,size,yaw+rng.randf_range(-.15,.15),color,.16)
		for side in [-1.,1.]:
			var edge=center+across*side*rng.randf_range(1.39,2.18)
			if rng.randf()<.32:
				rocks.add(edge,Vector3(.99,.74,1.31)*rng.randf_range(.59,1.26),yaw,"565d49")
			for k in rng.randi_range(2,6):
				var q=edge+Vector3(rng.randf_range(-.31,.31),0,rng.randf_range(-.55,.55))
				rocks.add(q,Vector3(.34,.16,.26)*rng.randf_range(.37,1.21),rng.randf_range(0.,TAU),"6b6756")
				spray(q+across*side*.32,rng.randf_range(.27,.86),rng.randf_range(.35,.94),.25)
		z-=length*.88+.14
	var shader=preload("res://forest_floor.gdshader")
	var mat=scene.material(shader)
	mat.set_shader_parameter("rock",true)
	scene.shape(scene,rocks.build(),Vector3.ZERO,Vector3.ONE,mat)
	var ground=PlaneMesh.new()
	ground.size=Vector2(170,78)
	scene.shape(scene,ground,Vector3(0,FLOOR,-42),Vector3.ONE,scene.material(shader))

# Pairs of folded leaves on arching shoots, shared by the sub-canopy and shrubs.
func fronds():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 6:
		var angle=j*2.4
		var dir=Vector3(cos(angle),0,sin(angle))
		var side=Vector3(-dir.z,0,dir.x)
		var reach=dir*(.77-.068*j)+Vector3.UP*(.14+.108*j)
		for k in 3:
			var origin=reach*(.28*k)
			var tip=origin+reach*.53+side*(.16 if k==1 else -.13)+Vector3.UP*(.11-.102*k)
			var mid=origin.lerp(tip,.53)
			var rib=mid+Vector3.UP*.078
			for sign_side in [-1.,1.]:
				var edge=mid+side*sign_side*(.138-.018*k)
				var n=(Vector3.UP+side*sign_side*.6+dir*.35).normalized()
				for p in [origin,rib,edge,rib,tip,edge]:
					st.set_normal(n)
					st.add_vertex(p)
	st.index()
	return st.commit()

func build(mat):
	# Small trees of different ages avoid an empty layer below the high canopy.
	for i in 34:
		var z=rng.randf_range(-43.,-17.)
		var side=1. if i%2 else -1.
		var x=3.*sin(.18*z)+side*rng.randf_range(4.1,22.)
		var base=Vector3(x,FLOOR,z)
		var bend=base+Vector3(side*.42,rng.randf_range(1.33,2.81),.33)
		limb(base,bend,.27,.47)
		for j in 3:
			var a=i*2.4+j*2.1
			var tip=bend+Vector3(cos(a),rng.randf_range(.81,2.44),sin(a))
			limb(bend,tip,.16,.57)
			bough(tip,a,rng.randf_range(1.32,2.08),.102,.53)
	trail()
	var stem=CylinderMesh.new()
	stem.radial_segments=6
	stem.height=1.
	stem.top_radius=.29
	stem.bottom_radius=.59
	scene.batch(stem,mat,twigs)
	var leaves=fronds()
	scene.batch(leaves,mat,fans)
	return leaves
