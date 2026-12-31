extends Node3D

# Street coordinates use about half a unit per metre. The district parent
# scales buildings, roads, aircraft and water together.
var airship=Node3D.new()
var heli=Node3D.new()
var rotors=[]
var beams=[]
var skin
var st=SurfaceTool.new()
const STEEL="42566c"
const GLASS="12384d"
const WHITE="f5ead7"
const DARK="182131"

func start():
	st.clear()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(parent):
	var node=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=skin
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func paint(tint,tag):
	var c=Color(tint).srgb_to_linear()
	c.a=tag
	st.set_color(c)

func quad(a,b,c,d):
	st.set_normal((b-a).cross(d-a).normalized())
	for v in [a,b,c,a,c,d]: st.add_vertex(v)

func box(p,size,tint,tag=.09,rot=Basis.IDENTITY):
	paint(tint,tag)
	var axes=[rot.x*size.x*.5,rot.y*size.y*.5,rot.z*size.z*.5]
	for i in 3:
		for side in [-1.,1.]:
			var center=p+axes[i]*side
			var u=axes[(i+1)%3]
			var v=axes[(i+2)%3]*side
			quad(center-u-v,center+u-v,center+u+v,center-u+v)

func rod(a,b,r,tint):
	box((a+b)*.5,Vector3(r,a.distance_to(b),r),tint,.09,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

# Elliptical sections perpendicular to the longitudinal axis. Plain rings,
# tapered tail cones and the airship envelope share smooth analytic normals.
func hull(p,r,tint,tag=.09,taper=0.,steps=16,drape=false):
	for i in steps:
		for j in steps*2:
			var col=tint
			if drape:
				var band=sin(TAU*(j+.5)/(steps*2.))
				if band<-.32: col="137b96"
				if band<-.67: col="164064"
				if i in [4,5,24] or absf(band+.29)<.047: col="ec8e37"
				if j%3==0: col=Color(col).darkened(.046)
			paint(col,tag)
			for k in [0,1,3,0,3,2]:
				var a=PI*((i+k%2)/float(steps)-.5)
				var b=PI*(j+floorf(k*.5))/steps
				var x=sin(a)
				var radius=cos(a)*(1.+taper*x)
				var tangent=x*(1.+taper*x)-taper*cos(a)*cos(a)
				st.set_normal((Vector3(tangent,radius*sin(b),radius*cos(b))/r).normalized())
				st.add_vertex(p+Vector3(x,radius*sin(b),radius*cos(b))*r)

# Closed, chamfered cross sections at each longitudinal station.
func coachwork(rows,tint,tag):
	paint(tint,tag)
	var prev=[]
	for r in rows:
		var ring=[]
		for yz in [[0,-.86],[.17,-1.],[.78,-1.],[1.,-.86],[1.,.86],[.78,1.],[.17,1.],[0.,.86]]:
			ring.append(Vector3(r[0],lerpf(r[1],r[2],yz[0]),r[3]*yz[1]))
		if prev:
			for j in 8:
				var k=(j+1)%8
				quad(prev[j],prev[k],ring[k],ring[j])
		else:
			for j in 3: quad(ring[7-j],ring[6-j],ring[j+1],ring[j])
		prev=ring
	for j in 3: quad(prev[j],prev[j+1],prev[6-j],prev[7-j])

func car(k):
	start()
	var enamel=["d2d2ca","792329","24515c","c99950","394450"][k]
	var high=.09 if k==2 or k==4 else 0.
	var length=2.23+high
	var aft=[-.46,-.38,-.77,-.51,-.69][k]
	var front=[.307,.18,.34,.294,.22][k]
	var roof=.702+high-(.05 if k==1 else .0)
	var rear=aft-.29
	var end_x=length*.5
	coachwork([[-end_x,.189,.445,.415],[-.91,.128,.488,.47],[.43,.128,.486,.47],[.89,.137,.461,.466],[end_x,.194,.425,.419]],enamel,.04)
	coachwork([[rear,.458,.491,.439],[aft,.463,roof,.407],[front,.46,roof,.407],[.723,.455,.479,.437]],GLASS,.19)
	coachwork([[aft-.04,roof-.021,roof+.016,.372],[(front+aft)*.5,roof-.008,roof+.041,.38],[front+.038,roof-.021,roof+.015,.364]],enamel,.04)
	box(Vector3(-end_x,.248,0),Vector3(.054,.081,.78),STEEL)
	box(Vector3(-end_x,.361,0),Vector3(.063,.086,.22),"efdbc1")
	box(Vector3(0,.151,0),Vector3(2.11,.066,.934),DARK)
	if k==3: box(Vector3(-.09,.79,0),Vector3(.18,.094,.36),"ffcf62",.46)
	for side in [-1.,1.]:
		box(Vector3(.563,.54,side*.505),Vector3(.114,.083,.112),enamel,.04)
		for a in [[rear,aft],[.713,front],[-.12,-.128]]:
			var rise=roof-.472
			var span=a[1]-a[0]
			box(Vector3((a[1]+a[0])*.5,.472+rise*.5,side*.412),Vector3(.057 if a[0]>0. else .086,Vector2(span,rise).length(),.038),enamel if a[0]!=-.12 else DARK,.04,Basis(Vector3.BACK,-atan2(span,rise)))
		box(Vector3(0,.47,side*.45),Vector3(1.74,.025,.021),"abc8cf")
		for x in [-.48,.019]: box(Vector3(x,.405,side*.472),Vector3(.118,.023,.014),"b8cbce")
		for x in [-.714,.72]:
			var p=Vector3(x,.176,side*.465)
			var lip=Vector3.BACK*side*.051
			for i in 12:
				var a=Vector3(cos(i*PI/6.),sin(i*PI/6.),0)*.174
				var b=Vector3(cos((i+1)*PI/6.),sin((i+1)*PI/6.),0)*.174
				paint(DARK,.09)
				quad(p+a,p+b,p+b+lip,p+a+lip)
				quad(p+a+lip,p+b+lip,p+b*.61+lip,p+a*.61+lip)
				paint("b5c4ce" if i%2 else STEEL,.09)
				quad(p+a*.61+lip,p+b*.61+lip,p+lip*1.18,p+a*.61+lip)
		for end in [-1.,1.]:
			var tint="fff1bc" if end>0. else "ff2813"
			box(Vector3(end*length*.501,.385,side*.31),Vector3(.061,.078,.221),tint,.6)
			box(Vector3(end*(length*.5-.1),.393,side*.45),Vector3(.208,.091,.023),tint,.6)
	box(Vector3(length*.51,.318,0),Vector3(.046,.165,.421),DARK)
	return st.commit()

func roads(city):
	var rng=RandomNumberGenerator.new()
	rng.seed=19409
	var paintwork=city.material(preload("res://transit.gdshader"))
	paintwork.set_shader_parameter("traffic",true)
	paintwork.set_shader_parameter("lift",city.BRIDGE_LIFT)
	var groups=[[],[],[],[],[]]
	for street in [-68.,-140.,-224.,-81.,9.,99.]:
		var bridge=street in [-81.,9.,99.]
		var length=344. if bridge else 980.
		for dir in [-1.,1.]:
			for lane in 2:
				# A lane shares one speed, so the random headways cannot close.
				var speed=dir*(4.6+lane*1.44+rng.randf_range(-.41,.44))
				var offset=dir*(.677+lane*1.295)*(-1. if bridge else 1.)
				var x=rng.randf_range(4.,22.)
				while x<length-5.:
					var group=groups[rng.randi_range(0,4)]
					group.append([Transform3D.IDENTITY,Color(x,speed,(street+500. if bridge else street),offset)])
					x+=rng.randf_range(12.,39.)*(1.5 if lane else 1.) if rng.randf()>.14 else rng.randf_range(5.,9.)
	# A separate set of short east-west links shares the signals' green interval.
	for row in [-16.,-34.,-160.,-178.]:
		for dir in [-1.,1.]:
			for i in 6:
				var group=groups[rng.randi_range(0,4)]
				group.append([Transform3D.IDENTITY,Color(float(i*2),dir,row-600.,dir*.81)])
	var road_bounds=AABB(Vector3(-495,-45,-335),Vector3(990,13,355))
	var spill=city.material(preload("res://headlights.gdshader"))
	spill.set_shader_parameter("lift",city.BRIDGE_LIFT)
	city.bind_street(paintwork)
	var lamps=[]
	for k in groups.size():
		var close=[]
		var distant=[]
		for item in groups[k]:
			var road=item[1].b
			if road< -600. or road==509. or road==-68.:
				close.append(item)
			else:
				distant.append(item)
		if close:
			var model=preload("res://automobile.gd").new().build(k)
			city.batch(model,paintwork,close).custom_aabb=road_bounds
		if distant:
			city.batch(car(k),paintwork,distant).custom_aabb=road_bounds
		lamps.append_array(groups[k])
	var patch=PlaneMesh.new()
	patch.size=Vector2(6.5,1.78)
	patch.subdivide_width=5
	city.batch(patch,spill,lamps).custom_aabb=road_bounds
	var shadow=ShaderMaterial.new()
	shadow.shader=preload("res://car_shadow.gdshader")
	shadow.set_shader_parameter("lift",city.BRIDGE_LIFT)
	city.batch(patch,shadow,lamps).custom_aabb=road_bounds

func blimp():
	start()
	hull(Vector3.ZERO,Vector3(16.,3.91,3.91),WHITE,.09,.21,30,true)
	for s in [-1.,1.]:
		# Swept cruciform stabilisers and a pair of engine pods.
		for axis in [Vector3.UP,Vector3.BACK]:
			var p=axis*s
			paint("147ba0",.09)
			quad(Vector3.LEFT*15.6,Vector3.LEFT*16.+p*4.47,Vector3.LEFT*13.9+p*4.47,Vector3.LEFT*8.85)
			rod(Vector3.LEFT*15.92+p*4.43,Vector3.LEFT*13.88+p*4.43,.18,"efa44e")
			rod(Vector3.LEFT*13.88+p*4.43,Vector3.LEFT*9.42+p*.52,.091,WHITE)
		hull(Vector3(-2.7,-3.82,s*1.62),Vector3(1.12,.37,.37),WHITE,.09,.06,9)
		rod(Vector3(-2.,-4.,s*.61),Vector3(-3.,-3.81,s*1.72),.22,STEEL)
		box(Vector3(-3.81,-3.82,s*1.62),Vector3(.1,1.75,.12),STEEL)
	hull(Vector3(.76,-3.91,0),Vector3(3.26,.871,.96),WHITE,.09,.17,13)
	hull(Vector3(1.44,-4.026,0),Vector3(2.46,.47,.988),GLASS,.19,.16,12)
	for j in 5: box(Vector3(.14+j*.67,-4.05,0),Vector3(.067,.74,1.977),WHITE)
	for sign_z in [-1,1]:
		rod(Vector3(-1.,-4.02,sign_z*.73),Vector3(-2.35,-3.32,sign_z*1.97),.044,STEEL)
		rod(Vector3(2.82,-3.82,sign_z*.81),Vector3(4.73,-3.07,sign_z*1.91),.042,STEEL)
	rod(Vector3(-2.48,-3.2,0),Vector3(-2.,-4.,0),.11,STEEL)
	finish(airship)

func helicopter():
	start()
	hull(Vector3(.46,0,0),Vector3(1.81,.717,.642),"e6e8ec",.09,.23)
	hull(Vector3(1.13,.13,0),Vector3(1.21,.612,.666),"223d52",.19,.18)
	hull(Vector3(.11,.63,0),Vector3(.967,.349,.442),"537080")
	hull(Vector3(.61,-.295,0),Vector3(1.66,.413,.628),"d44c26")
	rod(Vector3(-.16,0,0),Vector3(-4.34,.54,0),.225,"e0e8dd")
	rod(Vector3(-4.,.36,0),Vector3(-4.49,1.45,0),.24,"d44921")
	box(Vector3(-3.31,.452,0),Vector3(.64,.068,1.63),WHITE)
	for s in [-1.,1.]:
		box(Vector3(.056,.133,s*.604),Vector3(.862,.504,.077),GLASS,.2)
		rod(Vector3(.715,-.154,s*.664),Vector3(.766,.591,s*.494),.059,STEEL)
		rod(Vector3(1.53,.685,s*.263),Vector3(2.195,.011,s*.392),.054,STEEL)
		rod(Vector3(-.89,-.97,s*.64),Vector3(1.51,-.97,s*.64),.066,STEEL)
		rod(Vector3(1.51,-.97,s*.64),Vector3(1.75,-.84,s*.64),.063,STEEL)
		for x in [-.49,1.06]: rod(Vector3(x,-.56,s*.293),Vector3(x,-.962,s*.64),.057,WHITE)
		hull(Vector3(-.39,.038,s*.73),Vector3.ONE*.093,"ff210c" if s<0 else "35ff8a",.62,0.,6)
		hull(Vector3(-.69,.62,s*.315),Vector3(.33,.134,.134),DARK,.09,0.,7)
	hull(Vector3(-4.48,1.48,0),Vector3.ONE*.112,"ff1c0b",.91,0.,6)
	hull(Vector3(1.97,-.36,0),Vector3.ONE*.127,"fffccb",.7,0.,7)
	rod(Vector3.ZERO,Vector3.UP*1.18,.108,STEEL)
	box(Vector3(0,1.14,0),Vector3(.39,.116,.39),DARK)
	finish(heli)
	for main in [true,false]:
		start()
		var blade=3.41 if main else .674
		for k in (4 if main else 2):
			var b=Basis(Vector3.UP,PI*k*(.5 if main else 1.))
			box(b.x*blade*.5,Vector3(blade,.035,.117 if main else .069),STEEL,.09,b)
			box(b.x*blade*.97,Vector3(.13,.039,.123 if main else .07),"e7af48",.09,b)
		var rotor=finish(heli)
		rotor.position=Vector3.UP*1.18 if main else Vector3(-4.31,.92,.19)
		rotors.append(rotor)

func build(city):
	skin=city.material(preload("res://transit.gdshader"))
	add_child(airship)
	add_child(heli)
	roads(city)
	blimp()
	helicopter()
	var haze=city.material(preload("res://skylight.gdshader"))
	for site in city.beacons:
		for side in [-1.,1.]:
			var pivot=Node3D.new()
			add_child(pivot)
			pivot.position=site[0]+Vector3.RIGHT*side*site[1]
			var cone=CylinderMesh.new()
			cone.height=59.
			cone.bottom_radius=.25
			cone.top_radius=4.18
			cone.cap_top=false
			cone.cap_bottom=false
			city.shape(pivot,cone,Vector3.UP*29.5,Vector3.ONE,haze)
			start()
			box(Vector3.ZERO,Vector3(.69,.61,.69),STEEL)
			box(Vector3.UP*.344,Vector3(.52,.092,.52),"a1dcff",.63)
			finish(pivot)
			beams.append(pivot)

func fly(phase,day):
	# The river is an unobstructed east-west corridor. Turn around beyond
	# the vista; keep a higher and more distant return leg.
	var t=fposmod(phase,360.)-180.
	var d=1. if phase<360. else -1.
	airship.visible=phase<720. and absf(t)<163.
	if airship.visible:
		airship.position=Vector3(d*t*2.32,19.+3.6*cos(t*.022),-107.+d*12.*sin(t*.034))
		airship.rotation=Vector3(.016*sin(t*.32),(0. if d>0 else PI)-.174*cos(t*.034),.014*sin(t*.22))
	var leg=floori((phase-720.)/96.)
	var h=fposmod(phase-720.,96.)-48.
	d=1. if leg%2==0 else -1.
	heli.visible=phase>=720. and absf(h)<39.
	if heli.visible:
		var a=h*.126+leg
		heli.position=Vector3(h*d*10.85,9.7+2.6*sin(a)+leg%2*5.,-87.-leg%2*25.+8.2*cos(a))
		heli.rotation=Vector3(.085*cos(a),(0. if d>0 else PI)+.096*d*sin(a),-.056+.03*cos(a))
		rotors[0].rotation.y=fmod(phase*23.,TAU)
		rotors[1].basis=Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,fmod(phase*47.,TAU))
	for i in beams.size():
		var light=beams[i]
		light.visible=day<.53
		if light.visible:
			light.rotation=Vector3(.22+.15*cos(phase*.24+i*.83),0.,.57*sin(phase*.29+i*2.1))
