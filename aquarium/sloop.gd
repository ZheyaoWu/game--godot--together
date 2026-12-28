extends MeshInstance3D

# Metre-space single-masted daysailer. Bow is +X, waterline y=0.
var surface=SurfaceTool.new()
var accent
var navy
var berth
var offset
const CREAM="f7ebcf"
const TACK="344350"
const TEAK="b87742"

func tri(a,b,c,color):
	surface.set_color(Color(color))
	for v in [a,b,c]: surface.add_vertex(v)

func quad(a,b,c,d,color):
	tri(a,b,c,color)
	tri(c,d,a,color)

func rod(a,b,r,color):
	var axis=(b-a).normalized()
	var u=axis.cross(Vector3.UP if absf(axis.y)<.94 else Vector3.BACK).normalized()*r
	var v=axis.cross(u)
	for j in 7:
		var x=u*cos(j*TAU/7.)+v*sin(j*TAU/7.)
		var y=u*cos((j+1)*TAU/7.)+v*sin((j+1)*TAU/7.)
		quad(a+x,b+x,b+y,a+y,color)

func breadth(u):
	return 1.26*(.73+.27*sin(u*PI*1.46))*(1.-pow(u,4.))

func point(u,k,side):
	var x=7.29*u-3.645
	var y=[-.5,-.16,.118,.203,.525,.607,.72,.738][k]
	var w=[.11,.73,.89,.918,.977,.99,1.,.965][k]
	return Vector3(x*(1.-.072*maxf(.0,.37-y)),y+(.15*pow(u,3.)+.055*cos(TAU*u))*smoothstep(-.4,.6,y),side*w*breadth(u))

func hull():
	for side in [-1,1]:
		for i in 32:
			var u=i/32.
			var v=(i+1)/32.
			for k in 7:
				var a=point(u,k,side)
				var b=point(u,k+1,side)
				var c=point(v,k+1,side)
				var d=point(v,k,side)
				var tint=[navy,navy,accent,CREAM,navy,CREAM,TEAK][k]
				if side>0: quad(a,b,c,d,tint)
				else: quad(d,c,b,a,tint)
			var p=point(u,7,side)
			var q=point(v,7,side)
			quad(p,q,Vector3(q.x,q.y,0),Vector3(p.x,p.y,0),"d29a62")
			rod(p,q,.026,"f5eedc")
		for j in 8:
			var a=point(j/8.,7,side)
			var b=point((j+1)/8.,7,side)
			rod(a,a+Vector3.UP*.49,.014,"d8cfb5")
			rod(a+Vector3.UP*.49,b+Vector3.UP*.49,.009,"decdae")
		for i in 6:
			var x=-1.58+i*.58
			var a=Vector3(x,.77,.84*side)
			var b=Vector3(x+.58,.77,.84*side)
			var c=Vector3(x+.58,1.25,.655*side)
			var d=Vector3(x,1.25,.655*side)
			quad(a,b,c,d,"fffae2")
			if i in [1,2,3,4]:
				var t=Vector3(0,0,.014*side)
				quad(a.lerp(d,.38)+t,b.lerp(c,.38)+t,b.lerp(c,.85)+t,d.lerp(a,.15)+t,"16384a")
			quad(d,c,c*Vector3(1,1,0),d*Vector3(1,1,0),CREAM)
		for j in 3:
			var p=Vector3(-3.44,.82+j*.069,side*.69)
			rod(p,p+Vector3.RIGHT*1.85,.114,TEAK if j<2 else CREAM)
	for k in 7: quad(point(0,k,-1),point(0,k,1),point(0,k+1,1),point(0,k+1,-1),navy if k<3 else CREAM)
	for x in [-1.58,1.9]:
		quad(Vector3(x,.77,.84),Vector3(x,.77,-.84),Vector3(x,1.25,-.655),Vector3(x,1.25,.655),CREAM)
	rod(Vector3(-3.14,.82,0),Vector3(-2.,1.17,0),.05,TEAK)

func cloth(jib,u,v):
	var tack=Vector3(3.39,1.,0.) if jib else Vector3(.36,1.86,0.)
	var clew=Vector3(.03,1.71,.67) if jib else Vector3(-3.,2.03,1.03)
	var head=Vector3(.46,8.36,0.) if jib else Vector3(.35,9.48,0.)
	var p=tack.lerp(clew,u).lerp(head,v)
	var curve=sin(v*PI)
	p.z+=sin(u*PI)*(.46+.32*curve)*(1.-v)+u*.155*curve
	p.x-=u*curve*(.073 if jib else .55)
	p.y+=.047*sin(u*PI)*(1.-v)
	return p

func sail(jib):
	for j in 32:
		for i in 16:
			var a=i/16.
			var b=(i+1)/16.
			var v=j/32.
			var w=(j+1)/32.
			var color="fbefd6" if jib else "f6f6f0"
			if i==0 or j==0 or j==27: color=navy
			elif j in [1,2,23,24,25,26] or j>=30: color=accent
			elif j==22 or i==15: color="e7c998"
			quad(cloth(jib,a,v),cloth(jib,b,v),cloth(jib,b,w),cloth(jib,a,w),color)
		if j%4==0:
			for k in 12:
				rod(cloth(jib,k/12.,j/32.),cloth(jib,(k+1)/12.,j/32.),.011,"bfa980")

func rig(origin,index):
	berth=origin
	offset=1.27+index*2.14
	accent=["de6034","309ba2","cc9441"][index]
	navy=["163e59","254753","5a3643"][index]
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	hull()
	sail(true)
	sail(false)
	var mast=Vector3(.41,9.71,0.)
	rod(Vector3(.41,1.2,0.),mast,.056,"c2c2b5")
	rod(Vector3(.41,1.78,0.),Vector3(-3.06,1.96,1.03),.048,TACK)
	rod(mast,Vector3(-3.53,.85,0),.012,TACK)
	rod(Vector3(.42,8.53,0),Vector3(3.61,.93,0),.013,TACK)
	rod(Vector3(-2.34,1.91,.8),Vector3(-2.21,.84,.1),.022,TEAK)
	for end in [-1,1]:
		var crossbar=Vector3(.18,5.4,.88*end)
		rod(Vector3(.41,5.4,0),crossbar,.029,TACK)
		rod(crossbar,mast,.012,"bdb59e")
		rod(crossbar,Vector3(.0,.76,1.06*end),.012,TACK)
		rod(cloth(true,1.,0.),Vector3(-1.8,.87,1.02*end),.014,TEAK)
	tri(mast+Vector3.UP*.16,mast-Vector3.UP*.16,mast+Vector3(-.82,-.09,.26),accent)
	surface.generate_normals()
	mesh=surface.commit()
	surface=null
	var enamel=StandardMaterial3D.new()
	enamel.vertex_color_use_as_albedo=true
	enamel.vertex_color_is_srgb=true
	enamel.cull_mode=BaseMaterial3D.CULL_DISABLED
	enamel.roughness=.67
	material_override=enamel

# Same two swells as the water mesh, sampled at the keel, bow and beam.
func sea_at(p,t):
	return .72*sin(p.z*.049+p.x*.024+t)+.35*sin(p.z*.034-p.x*.058+t*1.5)

func drift(phase,rain):
	var t=phase*TAU/6.
	var glide=t/30.+offset
	var p=berth+Vector3(34.*sin(glide),0.,9.*cos(glide))
	var yaw=.34*sin(glide+.7)+.22*sin(offset)
	var bow=Vector3.RIGHT.rotated(Vector3.UP,yaw)*scale.x*2.6
	var beam=Vector3.BACK.rotated(Vector3.UP,yaw)*scale.x
	var pitch=(sea_at(p+bow,t)-sea_at(p-bow,t))/(2.*bow.length())
	var roll=(sea_at(p-beam,t)-sea_at(p+beam,t))/(2.*beam.length())
	p.y+=sea_at(p,t)
	position=p
	rotation=Vector3(-.097+roll+.046*sin(t*.75+offset)*(1.+rain),yaw,pitch+.017*cos(t+offset))
	return Vector4(p.x,p.z,yaw,scale.x)
