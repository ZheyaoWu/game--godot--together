extends RefCounted

# The local +Z axis faces out of the wet wall. Keep the backing, plant pockets
# and catch basin in one frame so that roots always meet the growing medium.
var leaf_count=0
var leaves=SurfaceTool.new()
var moss=SurfaceTool.new()
var rng=RandomNumberGenerator.new()
var s
var center
var yaw
var basis
var half

func part(id,p,d,c,glow=false):
	s.piece(id,center+basis*p,d,c,Vector3(0,yaw,0),glow)

func build(host,origin,angle,width,h,small=false):
	s=host
	center=origin
	yaw=angle
	basis=Basis(Vector3.UP,yaw)
	rng.seed=30677 if small else 64932
	half=width*.5
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaf_count=0
	moss.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim=s.palette[1]
	var rock="343a34" if not small else trim
	var base=1.82
	part(0,Vector3(0,h*.5,.145),Vector3(width,h,.29),rock)
	for side in [-1.,1.]:
		part(0,Vector3(side*half,h*.5,.37),Vector3(.26,h,.84),rock)
		part(4,Vector3(side*half,h*.5,.81),Vector3(.045,h,.042),s.palette[4])
	part(0,Vector3(0,.87,1.12),Vector3(width+.38,1.74,2.16),rock)
	part(0,Vector3(0,1.7,1.16),Vector3(width+.59,.21,2.32),trim)
	part(0,Vector3(0,1.81,1.19),Vector3(width-.14,.045,1.79),"28251d")
	part(0,Vector3(0,h,.78),Vector3(width+.39,.33,1.71),rock)
	part(0,Vector3(0,h-.19,1.47),Vector3(width-.31,.062,.144),"fff0c5",true)
	var n=2 if small else 3
	for i in n:
		var x=(float(i)+.49)/n*width-half
		part(9,Vector3(x,h-.41,1.45),Vector3(.52,.76,.52),"363730")
		part(9,Vector3(x,h-.795,1.45),Vector3(.38,.06,.38),"ffefc0",true)
		var light=SpotLight3D.new()
		s.zone.add_child(light)
		light.position=origin+basis*Vector3(x,h-.86,2.04)
		light.rotation=Vector3(-1.405,yaw,0)
		light.light_color=Color("ffedc6")
		light.spot_angle=28.
		light.spot_range=h
		light.light_energy=4.9
		light.light_specular=.24
	# Moss cushions vary in relief. Two diagonals of planting pockets leave
	# the rock face exposed between the main masses.
	var nx=ceili(width/.67)
	var ny=ceili((h-base)/.68)
	for i in nx:
		for j in ny:
			var x=(i+rng.randf_range(.26,.74))*width/nx-half
			var y=base+(j+rng.randf_range(.19,.78))*(h-base-.51)/ny
			var lush=.5+.26*sin(.77*x-.52*y)+.24*cos(y*.91+x*.25)
			var p=Vector3(x,y,.27)
			var dye=Color("1a2b1b").lerp(Color("6c8532"),.14+.86*lush*rng.randf_range(.43,1.))
			hummock(p,Vector3(.73,.75,.21+.46*lush)*rng.randf_range(.73,1.16),dye)
	for k in ceili(width*1.43):
		var x=rng.randf_range(-half+.53,half-.53)
		var p=Vector3(x,base+.11,1.34+rng.randf_range(-.32,.48))
		var size=rng.randf_range(.33,.94)
		hummock(p,Vector3(.85,.52,.69)*size,Color("535445") if k%4==0 else Color("465b27"))
		if k%2: crown(p,size*1.92,true)
	for k in ceili(width*1.67):
		var t=(k+.5)/ceili(width*1.67)
		var x=(t-.5)*(width-1.62)
		var y=(h-4.9)*(.46+.32*sin(t*7.24)+rng.randf_range(-.16,.19))+2.6
		var root=Vector3(x,y,.62)
		var span=rng.randf_range(.69,1.25)
		if k%3==0: fern(root,span*1.18)
		else: crown(root,span,false)
	for i in 3 if small else 6:
		var t=(i+.37)/(3. if small else 6.)
		var root=Vector3((t-.5)*(width-1.27),h-rng.randf_range(1.18,3.47),.54)
		fern(root,.87)
		if i%3!=2: trail(root,rng.randi_range(5,15))
	s.pool_of_light(origin+basis*Vector3(-half*.41,4.78,4.63),"ffeebf",10.9,2.64)
	for data in [[moss,0],[leaves,1]]:
		var node=MeshInstance3D.new()
		node.mesh=data[0].commit()
		node.position=origin
		node.rotation.y=angle
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://bryophyte.gdshader")
		mat.set_shader_parameter("blade",data[1]==1)
		node.material_override=mat
		s.zone.add_child(node)

# Local +Z points out over the sill. Each runner climbs from an embedded
# node, crosses the lip, then hangs clear. One mesh per planter.
func spilling(host,at,angle,width,depth,number,label):
	rng.seed=1117+label*71
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaf_count=0
	for i in number:
		var x=((i+.5)/number-.5)*width
		var start=Vector3(x,-.062,0)
		var span=rng.randf_range(.51,.83) if width>1. else .38
		crown(start,span,true)
		var length_v=rng.randf_range(1.68,4.53) if i%3 else rng.randf_range(.82,1.68)
		var phase=rng.randf()*TAU
		var drift=.39*sin(phase*3.27)
		var stride=rng.randf_range(.245,.352)
		var over=start+Vector3(.07,.13,depth+.18)
		var p=start
		var steps=ceili(length_v/stride)
		for j in range(-5,steps):
			var t=(j+1.+(.133*sin(j*1.67+phase) if j>=0 and j<steps-1 else 0.))/steps
			var q
			if j<0:
				q=start.bezier_interpolate(start+Vector3.UP*.59,over+Vector3.UP*.32,over,(j+6)/5.)
			else:
				q=over+Vector3(.179*(sin(t*6.+phase)-sin(phase))+drift*t,-length_v*t,.18*sin(5.*t+phase)*t+.24*t)
			# Closed, tapering stem keeps the same attachment from below.
			var axis=p.direction_to(q)
			var tangent=axis.cross(Vector3.RIGHT).normalized()
			for k in 5:
				for h in [0,1,3,0,3,2]:
					var n=tangent.rotated(axis,TAU*(k+h%2)/5.)
					leaves.set_normal(n)
					leaves.set_color(Color("42562a").srgb_to_linear())
					leaves.set_uv(Vector2(.91,.57))
					leaves.set_uv2(Vector2.ZERO)
					leaves.add_index(leaf_count)
					leaf_count+=1
					leaves.add_vertex((p if h<2 else q)+n*.022*(1.07-.49*t))
			var side=-1. if (j+i)%2 else 1.
			var scale_v=(1.-.51*maxf(0.,t))*rng.randf_range(.69,1.31)
			var azimuth=phase+.94*j
			var petiole=Vector3(.133*side,.04+.093*cos(azimuth),.113+.071*sin(azimuth))*scale_v
			var hue=Color("174526").lerp(Color("a3b35a"),clampf(.27*t+rng.randf_range(.03,.63),.06,.84))
			blade(q,petiole,.027,hue,Vector3.UP*.042)
			blade(q+petiole,Vector3(side*(.269+.149*sin(azimuth)),rng.randf_range(-.58,-.25),.11+.23*cos(azimuth))*scale_v,.211*scale_v,hue,Vector3(.082*sin(azimuth),.096,.13),true)
			p=q
	var node=MeshInstance3D.new()
	node.mesh=leaves.commit()
	node.position=at
	node.rotation.y=angle
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://bryophyte.gdshader")
	mat.set_shader_parameter("blade",true)
	node.material_override=mat
	host.zone.add_child(node)

func hummock(p,r,dye):
	var phase=rng.randf_range(0.,TAU)
	for j in 5:
		for i in 9:
			for corner in [0,1,3,0,3,2]:
				var u=(i+corner%2)*TAU/9.
				var v=(j+(corner>>1))*PI/10.
				var n=Vector3(cos(u)*cos(v),sin(u)*cos(v),sin(v))
				var b=.97+.09*sin(phase+u*3.)*cos(v*3.)+.047*cos(5.*v+phase)
				moss.set_normal((n/r).normalized())
				moss.set_color(dye.srgb_to_linear())
				moss.add_vertex(p+n*r*b)

func blade(p,delta,width,dye,curve,heart=false):
	var cross_axis=Vector3(-delta.y,delta.x,0).normalized()
	var roll=rng.randf_range(-.73,.73)
	var show_detail=heart or width>.14
	var rows=12 if show_detail else 4
	var cols=7 if show_detail else 3
	var base=leaf_count
	var tint=dye.srgb_to_linear()
	var phase=p.x*1.36+p.y*.81+roll
	var stem=width<.03
	for j in rows+1:
		var t=float(j)/rows
		var mid=p+delta*t+curve*sin(PI*t)
		var tangent=(delta+curve*PI*cos(PI*t)).normalized()
		var side=(cross_axis-tangent*cross_axis.dot(tangent)).normalized().rotated(tangent,roll*(1.62*t-.48))
		var normal=tangent.cross(side).normalized()
		if normal.z<0.: normal=-normal
		var w=width*pow(maxf(.0,sin(PI*t)),.64)*((1.51-1.22*t) if heart else 1.13-.32*t)
		if stem: w=width*(1.-.4*t)
		var lobe=sin(PI*minf(1.,t/.51)) if heart else 0.
		for k in cols:
			var v=2.*k/(cols-1.)-1.
			var u=absf(v)
			var roll_at=.19+.12*sin(t*8.+phase+v)+.076*sin(t*17.+2.*v)
			var b=mid+side*w*v*(1.+.135*v*sin(phase+3.*t))
			b-=delta*(u*.207*lobe)
			b+=normal*w*(.138*u+v*v*roll_at)
			var slope=signf(v)*.138+2.*v*roll_at
			leaves.set_color(tint)
			leaves.set_uv(Vector2(v,t))
			leaves.set_uv2(Vector2(0. if stem else width*t*(t+.38*u),roll))
			leaves.set_normal((normal-slope*side).normalized())
			leaves.add_vertex(b)
			leaf_count+=1
			if k>0 and j>0:
				var idx=base+(j-1)*cols+k-1
				for offset in [0,1,cols+1,0,cols+1,cols]:
					leaves.add_index(idx+offset)

func crown(p,scale_v,ground):
	for i in 10:
		var a=i*2.4
		var span=scale_v*rng.randf_range(.82,1.67)
		var dir=Vector3(cos(a),rng.randf_range(.5,1.63) if ground else sin(a)*.85,.38+rng.randf_range(0.,.45)).normalized()
		var dye=Color("13432c").lerp(Color("84a34a"),rng.randf_range(.06,.89))
		blade(p,dir*span,span*rng.randf_range(.116,.31),dye,Vector3(.035,.24,.13)*span,i%3==1)

func fern(p,m):
	for j in 5:
		var dir=Vector3((j-2)*.49,rng.randf_range(-1.16,-.31),rng.randf_range(.28,.58))*m*1.28
		var curve=Vector3(0,.33,.23)*m
		var dye=Color("37642b").lerp(Color("a4b747"),rng.randf_range(.06,.77))
		blade(p,dir,.022,dye,curve)
		for k in 10:
			var t=.13+.084*k
			var start=p+dir*t+curve*sin(PI*t)
			var axis=(dir+curve*PI*cos(PI*t)).normalized()
			for side in [-1.,1.]:
				var reach=(axis*.56+side*Vector3(-axis.y,axis.x,.05))*(.15+.16*sin(PI*t))*m
				blade(start,reach,.063*m,dye,Vector3(.01,.016,.045))

func trail(root,count):
	var p=root
	for j in count:
		var q=p+Vector3(.168*cos(j*1.07),-.323,.44*exp(-j*.53))
		blade(p,q-p,.024,Color("42582b"),Vector3(.03,0,0))
		var dir=Vector3(.36 if j%2==0 else -.36,rng.randf_range(-.54,-.19),.24)*rng.randf_range(.62,1.26)
		blade(q,dir,.194,Color("346432").lerp(Color("84a84d"),rng.randf()),Vector3(0,.068,.074),true)
		p=q
