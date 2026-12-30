extends "res://guppy.gd"

# Two native stream residents retain their original indices. The others
# are appended to the end of SHAPE and STOCK, never inserted into saves.
const NOTES=[
	"Rhinogobius giurinus · 斜纹脸颊 · 守石短冲",
	"Rhinogobius davidi · 第一背鳍眼斑 · 伏底截食",
	"Rhinogobius duospilus · 红白颊纹 · 竖鳍守穴",
	"Rhinogobius zhoui · 雄鱼白缘红斑 · 短冲回守",
	"Stiphodon atropurpureus · 雄鱼蓝绿光泽 · 贴岩刮藻",
	"Stiphodon semoni · 虹彩侧带 · 碎步刮藻",
	"Sewellia lineolata · 网纹与侧条 · 宽鳍贴底",
	"Gastromyzon scitulus · 奶油色点列 · 蓝纹尾鳍",
	"Otocinclus macrospilus · 口盘与尾斑 · 结伴觅藻"]
# head radius, eye x/radius, snout depth ratio, pre-dorsal, tail reach,
# pectoral reach, burst duration, average stop, body impulse
const BUILD=[
	[.146,.391,.076,.58,.196,.31,.297,.45,2.65,1.14],
	[.164,.379,.081,.66,.209,.294,.319,.32,2.21,1.39],
	[.153,.405,.077,.53,.165,.302,.285,.27,1.76,1.28],
	[.138,.397,.069,.49,.178,.325,.294,.37,2.13,1.21],
	[.117,.382,.069,.71,.144,.306,.309,.51,1.29,.71],
	[.109,.401,.064,.66,.159,.284,.278,.4,1.13,.8],
	[.197,.352,.061,.71,.064,.335,.388,.31,1.83,.68],
	[.175,.369,.057,.78,.012,.31,.36,.23,1.54,.79],
	[.116,.347,.074,.53,.125,.356,.249,.67,1.55,.91]]
var spec
var kind:int
var form_id:int
var dimensions
var goby=true
var flat=false
var jaw=Node3D.new()
var impulse=0.
var wait_for=0.
var feeding=0.
var latch={}
var stroke=0.
var amplitude=0.
var turn_front=0.
var turn_back=0.
var grip=0.
var scull=0.
var rasp_cycle=0.
var descent=0.
var last_pose=Transform3D.IDENTITY
var grazing=""
var contact=false
var lip
var last_face=-1
var rest_time=1.
var depth=0.
var prime=false
static var pieces={}

func pregnancy(_t): pass

func section(x):
	var aft=smoothstep(-.56,.22,x)
	var cheek=smoothstep(.04,.31,x)*(1.-smoothstep(.34,.54,x))
	var forehead=clampf((x-.27)/.28,0.,1.)
	var tip=sqrt(maxf(.0001,1.-pow(forehead,3.)))
	var w=lerpf(.021,dimensions[0],pow(aft,1.26))*(1.+.067*cheek)*tip
	var h=lerpf(.046,depth,aft)*(1.-forehead*(1.-dimensions[3]))*tip
	var center=(.023 if form_id<4 else -.042)*forehead
	if flat: center-=.017*cheek
	return Vector3(h,w,center)

func skin(parent,id):
	var key=[form_id,prime,depth,id]
	if not pieces.has(key):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var m=112 if id==0 else 12
		var n=64 if id==0 else 40
		for i in m+1:
			for j in n+1:
				var u=float(i)/m
				var v=float(j)/n
				var p=surface(id,u,v)
				var a=surface(id,u+.0003,v)-surface(id,u-.0003,v)
				var b=surface(id,u,v+.0003)-surface(id,u,v-.0003)
				var normal=b.cross(a).normalized()
				st.set_normal(normal if normal.length_squared()>.1 else Vector3.UP)
				st.set_uv(Vector2(u,v))
				st.add_vertex(p)
				if i*j:
					var k=i*(n+1)+j
					var old=k-n-1
					for idx in [old-1,old,k-1,old,k,k-1]: st.add_index(idx)
		pieces[key]=st.commit()
	var mesh=MeshInstance3D.new()
	mesh.mesh=pieces[key]
	mesh.extra_cull_margin=.55
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://riffle.gdshader")
	mat.set_shader_parameter("species",form_id)
	mat.set_shader_parameter("male",prime)
	mat.set_shader_parameter("part",id)
	mesh.material_override=mat
	parent.add_child(mesh)
	skins.append(mat)
	return mesh

func surface(id,u,v):
	var t=2.*v-1.
	if id==0:
		var x=lerpf(-.608,.55,u)
		var r=section(x)
		var y=cos(v*TAU)
		var relief=.0022*sin(PI*clampf((x+.59)/.93,0.,1.))*cos(u*TAU*28.+.42*cos(v*TAU*14.))*cos(v*TAU*14.)
		if flat and y<0.: y=y*(1.+.26*y)
		return Vector3(x,r.z+(r.x+relief)*y,(r.y+relief)*sin(v*TAU))
	if id==1:
		var edge=(.105*pow(absf(t),1.6) if flat or form_id==8 else -.30*t*t)
		return Vector3(-dimensions[5]*u*(1.+edge),t*lerpf(.052,spec[3],u),.012*sin(t*PI)*u)
	if id in [4,6]:
		var pelvic=id==6
		var reach=dimensions[6]*(.76 if pelvic else 1.)
		if flat:
			var arc=pow(maxf(.0,sin(PI*v)),.62)
			var along=lerpf(.026-.249*v,.078-1.22*reach*v-.081*arc,u)
			return Vector3(along,-.013*u+.032*sin(PI*u)*arc,u*reach*.63*arc-.016*(1.-u))
		return Vector3(-reach*u*(1.-.28*t*t),t*u*(.088 if form_id<4 else .071)-.039*u,.045*u*sin(v*PI))
	var first=id==2
	var height=spec[4] if first else spec[5] if id==3 else spec[4]*.72
	var start=dimensions[4] if first else -.153 if id==3 else -.109
	var span=(.225 if form_id<6 else .25) if first else .289 if id==3 else .331
	var x=start-v*span
	var sail=pow(maxf(0.,sin(PI*clampf(v*.83+.13,.0,1.))),.71)
	if first:
		sail=(1.-v*.67)*(.68+.56*sin(PI*minf(1.,v*1.73))) if form_id<6 else 1.24-.98*v
		if prime and form_id in [0,1,2,3]: sail*=1.25+.27*exp(-pow(absf(v-.31)*9.,2.))
	var y=section(x).x*.77+height*u*sail
	return Vector3(x-u*(.112 if first else .077)*(.58+sail*.41),-y if id==3 else y,.009*sin(PI*v)*u)

func _ready():
	rng.randomize()
	rest_time=rng.randf_range(.7,3.1)
	form_id=kind-15 if kind<17 else kind-44
	dimensions=BUILD[form_id]
	prime=not female and not subadult
	flat=form_id in [6,7]
	depth=spec[1]*(.89 if subadult else 1.04 if female else 1.)
	phase=rng.randf_range(0.,TAU)
	beat_scale=.6/dimensions[7]
	stroke=phase
	rasp_cycle=phase
	scale=Vector3.ONE*.75
	skin(self,0)
	add_child(tail)
	tail.position.x=-.59
	skin(tail,1)
	skin(self,2)
	if form_id<6: skin(self,5)
	skin(self,3)
	add_child(jaw)
	jaw.position=Vector3(.497,.013 if form_id<4 else -.081,0.)
	var art=preload("res://field_models.gd")
	if form_id<4:
		oval(jaw,Vector3(.016,-.021,0),Vector3(.103,.04,.139),"c99967")
		oval(jaw,Vector3(.033,-.006,0),Vector3(.074,.008,.134),"513325")
		oval(jaw,Vector3(.024,.011,0),Vector3(.074,.025,.143),"ddb072")
	else:
		# The soft lip has to extend beyond the lower contour of the head.
		var radius=.046 if form_id==8 else .037
		oval(jaw,Vector3(-.016,-.007,0),Vector3(.143,.047,.152),"d7aa77")
		lip=art.hoop(jaw,Vector3(-.008,-.026,0),radius,.009,"f4ca96")
		lip.scale.z=1.36 if form_id>=6 else 1.59
		oval(jaw,Vector3(-.008,-.026,0),Vector3(1.87,.29,2.62)*radius,"8e533f")
		oval(jaw,Vector3(-.007,-.033,0),Vector3(.88,.14,1.42)*radius,"512f2a")
	if form_id<6:
		var cup=art.hoop(self,Vector3(.119,-depth,0),.073,.014,"cdad81")
		cup.scale.x=1.38
		oval(self,Vector3(.125,-depth+.014,0),Vector3(.22,.051,.159),"c59f70")
	for side in [-1,1]:
		var x=dimensions[1]
		var r=section(x)
		var rad=dimensions[2]
		var eye=glass_eye(Vector3(x,r.z+r.x*(.85 if flat else .59),side*r.y*(.53 if flat else .819)),Vector3(rad,rad,rad*.83),kind,"e5b958" if form_id!=5 else "acd7d2")
		eye.rotation.x=-side*(.86 if flat else .38)
		var fin=Node3D.new()
		fins.append(fin)
		add_child(fin)
		fin.position=Vector3(.3 if flat else .187,-depth*(.51 if flat else .22),side*dimensions[0]*.78)
		skin(fin,4).scale.z=side
		if form_id>=6:
			var pelvic=skin(self,6)
			pelvic.position=Vector3(-.064,-depth*.62,side*section(-.04).y*.64)
			pelvic.scale.z=side
			if not flat: pelvic.rotation.y=.53*side
	choose_goal()

func swim(dt):
	if latch and not servicing and bay<0: return
	if servicing or bay>=0:
		super.swim(dt)
		return
	wait_for-=dt
	if wait_for<=0.:
		choose_goal()
		if form_id!=8 and rock_no>=0 and position.distance_to(bed)>.85: goal=bed
		if form_id==8:
			for other in get_parent().get_children():
				if other!=self and other.get("kind")==kind and position.distance_to(other.position)>1.:
					goal=other.position+Vector3(.42,0.,.26)
					break
		wait_for=dimensions[8]*rng.randf_range(.62,1.33)
		impulse=1.
	impulse=maxf(0.,impulse-dt/dimensions[7])
	var thrust=pow(sin(PI*impulse),2.)
	if form_id>=4: thrust=pow(sin(PI*impulse),1.4)
	var dir=goal-position if bypass.is_zero_approx() else bypass
	var rate=angle_difference(heading,atan2(-dir.z,dir.x))
	var turn=clampf(rate*6.,-7.,7.)*(1. if impulse>0. else .08)
	if form_id>=4:
		var drive=smoothstep(.04,.5,impulse)
		turn_velocity=lerpf(turn_velocity,clampf(rate*4.5,-4.8,4.8)*(.18+.82*drive),1.-exp(-dt*10.))
		turn=turn_velocity
	heading+=turn*dt
	steering=lerpf(steering,turn*.144,1.-exp(-dt*17.))
	var target=comfort_speed*stride*dimensions[9]*(1.93*thrust+.044*feeding)*maxf(.16,cos(rate))
	speed=lerpf(speed,target,1.-exp(-dt*(6.4 if form_id>=4 and target<speed else 16.)))
	pitch=lerpf(pitch,(.104 if form_id<4 else -.052*feeding)+thrust*(.162 if not flat else .04),1.-exp(-dt*10.))
	position+=Vector3(cos(heading),pitch,-sin(heading))*speed*dt
	var rest=.321+(depth+.019)*scale.x
	if not bypass.is_zero_approx(): rest+=clampf(dir.y,-.14,.68)
	if form_id==8: rest+=.24*thrust
	if form_id>=4:
		# Coast back towards the bed after a push, with a shallow dive.
		var gap=rest+(.036 if flat else .115)*thrust-position.y
		descent=lerpf(descent,clampf(gap*3.,-.61,.62),1.-exp(-dt*7.))
		position.y+=descent*dt
		pitch=lerpf(pitch,clampf(gap*.61,-.48,.38),1.-exp(-dt*7.))
		position=position.clamp(Vector3(-4.12,.32,-1.43),Vector3(4.12,ceiling-.13,1.43))
		return
	position.y=move_toward(position.y,rest+thrust*(.03 if flat else .095),dt*.67)
	position=position.clamp(Vector3(-3.1,.32,-1.24),Vector3(3.1,ceiling-.49,1.24))

func _process(dt):
	dt=minf(dt,.05)
	last_pose=transform
	super._process(dt)
	if latch: basis=last_pose.basis # Surface orientation belongs to the contact solver.
	var fold=smoothstep(.035,.75,speed+.23*absf(steering))
	feeding=(1.-fold)*smoothstep(.18,.76,sin(2.7*time+rhythm_offset*TAU)) if form_id>=4 else 0.
	if latch: feeding=1. if contact else 0.
	rasp_cycle+=dt*(16.7 if form_id==8 else 12.4 if flat else 21.3)*(1.+.14*sin(stroke*.37))
	var rasp=feeding*pow(.5+.5*sin(rasp_cycle),1.45)*(1.-.65*scull)
	jaw.rotation.z=-.17*chewing-.22*rasp
	jaw.position.x=.497+.012*rasp
	if lip:
		lip.scale.x=1.+.16*rasp
		jaw.scale=Vector3(1.+.04*rasp,1.,1.+.097*rasp)
		if contact:
			jaw.rotation.z=.045*rasp
			jaw.position.x=.497+.004*rasp
	if not latch:
		rotation.x*=.14 if flat else .33
		rotation.z+=.017*sin(time*3.)*(1.-fold)-.035*rasp
	if form_id>=4:
		animate_stream(dt,fold)
		return
	for j in 2:
		var side=2*j-1
		fins[j].rotation=Vector3(side*.068*sin(phase+j),side*(.07+.046*sin(time*6.+j) if flat else .82-.61*fold+.18*sin(phase+j)),.014 if flat else .164-.11*fold)
	for skin_mat in skins: skin_mat.set_shader_parameter("fold",fold)

func animate_stream(dt,fold):
	# The lip holds while alternating fins push. The tail still balances the
	# fish during a pause, with a slower recoil than the head.
	grip=lerpf(grip,1. if contact else 0.,1.-exp(-dt*12.))
	var swim_force=smoothstep(.015,1.38,speed+.46*absf(steering))
	var drive=maxf(swim_force,scull*.69)
	var base_rate=5.8 if flat else 4.3
	stroke+=dt*(base_rate+(19. if flat else 14.)*drive+1.1*sin(time*2.5+rhythm_offset))
	var target=(.095+.048*sin(time*2.17)+(.81 if flat else 1.07)*drive)
	amplitude=lerpf(amplitude,target,1.-exp(-dt*(16. if target>amplitude else 6.)))
	turn_front=lerpf(turn_front,clampf(steering,-1.,1.),1.-exp(-dt*15.))
	turn_back=lerpf(turn_back,turn_front,1.-exp(-dt*6.7))
	var balance=grip*(.127*sin(time*2.6+rhythm_offset*TAU)+.21*scull*sin(stroke*.5))
	var curve=Vector4(stroke,amplitude,turn_front+balance,turn_back+.63*balance)
	if not latch:
		rotation.y+=.064*amplitude*sin(stroke+.7)
		rotation.x+=.08*turn_front
	for j in 2:
		var side=2*j-1
		var cycle=stroke*.69+j*PI
		var push=sin(cycle-.39*sin(cycle))
		var lift=.5+.5*cos(cycle)
		if flat:
			fins[j].rotation=Vector3(side*(.024+.15*lift*(1.-.72*grip)),side*(.06+.14*fold+.086*push),.012-.044*lift)
		else:
			fins[j].rotation=Vector3(side*.155*push,side*(.82-.54*fold+.22*push),.12-.14*lift)
	for mat in skins:
		mat.set_shader_parameter("flex",curve)
		mat.set_shader_parameter("grip",grip)
		mat.set_shader_parameter("fold",fold)
