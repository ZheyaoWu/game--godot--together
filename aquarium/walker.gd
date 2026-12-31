extends Node3D

var limbs=[]
var beat=0.
var weight=0.
var rise=0.
var speed=0.
var held=false
signal footfall(surface,fast)
var ground="oak"
var foot=preload("res://foot_audio.gd").new()
var velocity=Vector3.ZERO
var local_dir=Vector3.FORWARD
var pace=0.
var landing=0.
var settling=0.
var idle=0.
var sway=0.
var body=Node3D.new()
var offset=0.
var grips=[]
var carried=false
var wet_pose=0.
var action=0.
# In tool coordinates the shaft points down -Z. The palm sits outside it,
# four articulated fingers curl underneath and the thumb opposes them.
func mitten(side):
	var hand=joint(body,Vector3.ZERO)
	var art=preload("res://field_models.gd")
	var palm=Vector3(.039*side,.001,.006)
	oval(hand,palm,Vector3(.048,.093,.105),"eab084")
	var heel=Vector3(side*.041,-.009,.065)
	oval(hand,heel,Vector3(.072,.078,.086),"e6a478")
	for finger in 4:
		var z=(finger-1.5)*.022
		var start=Vector3(.045*side,-.023,z)
		for i in 3:
			var a=(i+1)*.87+.56
			var end=Vector3(side*.036*cos(a),-.035*sin(a),z+.005*i)
			if finger==3: end.y-=.006
			art.bar(hand,start,end,.0116,"edb286",.0108)
			oval(hand,end,Vector3.ONE*.023,"f1b98b")
			start=end
		oval(hand,start+Vector3(-side*.009,.001,0),Vector3(.005,.013,.012),"fbd3ae")
	var last=Vector3(.042*side,.018,.037)
	for p in [Vector3(.019*side,.041,.021),Vector3(-.009*side,.038,-.008),Vector3(-.027*side,.027,-.021)]:
		art.bar(hand,last,p,.017,"e7a476",.014)
		oval(hand,p,Vector3.ONE*.031,"f2ba8e")
		last=p
	oval(hand,last+Vector3(-side*.009,.009,0),Vector3(.014,.009,.019),"ffdbba")
	hand.hide()
	return hand

# The grip pose is expressed in world space so a side camera sees the same
# shoulder, elbow and hand as the player. Return the physically reachable pose.
func hold(index,goal:Transform3D):
	var pair=limbs[index]
	var shoulder=pair[0]
	var elbow=pair[5]
	var side=pair[3]
	var grip=grips[index]
	var unit=global_basis.x.length()
	var heel=goal.basis*Vector3(.041*side,-.009,.065)*unit
	var diff=(goal.origin+heel-shoulder.global_position)/unit
	var reach=clampf(diff.length(),.119,.552)
	var axis=diff.normalized() if diff.length()>.001 else Vector3.FORWARD
	var guide=global_basis.orthonormalized()*Vector3(.61*side,-1.,.46)
	var plane=guide.slide(axis)
	if plane.length_squared()<.001: plane=global_basis.x.slide(axis)
	var along=(.29*.29-.273*.273+reach*reach)/(2.*reach)
	var upper=axis*along+plane.normalized()*sqrt(maxf(0.,.29*.29-along*along))
	var lower=axis*reach-upper
	shoulder.quaternion=Quaternion(Vector3.DOWN,(body.global_basis.inverse()*upper).normalized())
	elbow.quaternion=Quaternion(Vector3.DOWN,(shoulder.global_basis.inverse()*lower).normalized())
	goal.origin=shoulder.global_position+axis*reach*unit-heel
	grip.global_transform=Transform3D(goal.basis.scaled(Vector3.ONE*unit),goal.origin)
	grip.show()
	pair[6].hide()
	return goal

func release_grips():
	for i in grips.size():
		grips[i].hide()
		limbs[i][6].show()
		limbs[i][5].rotation=Vector3(.34,0.,0.)
		limbs[i][0].rotation=Vector3.ZERO

var neck
var lens
var dive_mask=false
func field_face(cam,wear):
	carried=true
	lens=cam
	dive_mask=wear[1]!=0
	neck=joint(body,Vector3(0,1.419,0))
	var base=body.get_child_count()
	preload("res://field_models.gd").kit(self,wear,true)
	# Only the local lens excludes face, mask, hoses and tank. Observers see them.
	cam.set_cull_mask_value(18,false)
	for part in body.get_children().slice(base):
		if not part is MeshInstance3D: continue
		part.layers=1<<17
		if part.has_meta("headgear"):
			var local=part.position
			part.reparent(neck,false)
			part.position=local-neck.position


func oval(parent,p,size,color):
	var m=MeshInstance3D.new()
	m.mesh=SphereMesh.new()
	m.mesh.radial_segments=36
	m.mesh.rings=20
	m.material_override=StandardMaterial3D.new()
	m.material_override.albedo_color=Color(color)
	m.material_override.roughness=.84
	m.material_override.metallic_specular=.16
	if color in ["247771","32938a","28756f","2e4254","364e60","eeb658","c78336","342f31"]:
		var fabric=ShaderMaterial.new()
		fabric.shader=preload("res://suit.gdshader")
		fabric.set_shader_parameter("dye",Color(color))
		fabric.set_shader_parameter("boot",color in ["c78336","342f31"])
		m.material_override=fabric
	parent.add_child(m)
	m.position=p
	m.scale=size
	return m

# Horizontal sections give shoulders, cuffs and trouser legs a continuous outline.
func garment(parent,rows,color):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows.size():
		var r=rows[j]
		for i in 33:
			var u=i/32.
			var a=TAU*u
			var slope=rows[mini(j+1,rows.size()-1)]
			var back=rows[maxi(j-1,0)]
			var tangent=Vector3(r[1]*cos(a),0,-r[2]*sin(a))
			var along=Vector3((slope[1]-back[1])*sin(a),slope[0]-back[0],(slope[2]-back[2])*cos(a))
			st.set_normal(tangent.cross(along).normalized())
			st.set_uv(Vector2(u,(r[0]-rows[0][0])/(rows[-1][0]-rows[0][0])))
			var fold=1.+(.023*sin(7.*a+j*.75)+.015*sin(13.*a-j))*sin(PI*j/(rows.size()-1.))
			st.add_vertex(Vector3(r[1]*sin(a)*fold,r[0],r[2]*cos(a)*fold))
			if j*i:
				var k=j*33+i
				for idx in [k-34,k-33,k,k,k-1,k-34]: st.add_index(idx)
	var shell=oval(parent,Vector3.ZERO,Vector3.ONE,color)
	shell.mesh=st.commit()

func joint(parent,p):
	var j=Node3D.new()
	parent.add_child(j)
	j.position=p
	return j

# Rounded jaw, cheek colour and a swept hairline, sampled in horizontal rings.
func portrait():
	var art=preload("res://field_models.gd")
	for hair in [false,true]:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 41:
			var v=j/40.
			for i in 65:
				var a=TAU*i/64.
				var front=cos(a)
				var t=PI*(v-.5)
				var color=Color("efb48a")
				var x=.137*cos(t)*sin(a)*(.81+.19*smoothstep(-1.,-.08,sin(t)))
				var y=1.546+.142*sin(t)
				var z=-.144*cos(t)*front-.015*maxf(0.,-sin(t))
				var cheek=exp(-pow((absf(x)-.074)/.032,2)-pow((y-1.509)/.021,2))*maxf(front,0.)
				color=color.lerp(Color("f28269"),.82*cheek)
				z-=.006*cheek
				if hair:
					var edge=-.31+.76*front+.067*sin(3.*a+.4)+.032*cos(7.*a)
					t=lerpf(edge,PI*.5,v)
					var wave=a+.73*v+.16*sin(v*PI)
					var ridge=sin(13.*wave)+.43*sin(27.*wave)
					var r=(.157+.004*ridge)*cos(t)
					x=r*sin(a)+.006*sin(v*PI)
					y=1.544+.176*sin(t)+.003*ridge*cos(t)
					z=.007-r*front*1.1
					color=Color("412721").lerp(Color("805036"),.42+.19*ridge+.16*sin(t))
				st.set_color(color)
				st.add_vertex(Vector3(x,y,z))
				if i*j:
					var k=j*65+i
					for idx in [k-66,k,k-65,k,k-66,k-1]: st.add_index(idx)
		st.generate_normals()
		var surface=oval(body,Vector3.ZERO,Vector3.ONE,"ffffff")
		surface.mesh=st.commit()
		surface.material_override.vertex_color_use_as_albedo=true
		surface.material_override.vertex_color_is_srgb=true
		surface.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	for side in [-1.,1.]:
		var eye=Vector3(side*.053,1.541,-.133)
		oval(body,eye,Vector3(.044,.033,.021),"ffefd8").rotation.y=-side*.37
		oval(body,eye+Vector3(-side*.002,0,-.009),Vector3(.028,.032,.017),"6c3824")
		oval(body,eye+Vector3(-side*.002,.002,-.013),Vector3(.021,.027,.014),"251c20")
		oval(body,eye+Vector3(.003,.008,-.02),Vector3.ONE*.009,"fff9e1")
		oval(body,eye+Vector3(0,.033,0),Vector3(.045,.011,.012),"503023").rotation.y=-side*.38
		oval(body,Vector3(side*.133,1.521,0),Vector3(.045,.065,.049),"e9ab82")
		oval(body,Vector3(side*.14,1.522,-.017),Vector3(.02,.039,.016),"c47759")
		oval(body,Vector3(side*.122,1.563,-.041),Vector3(.036,.089,.071),"543528").rotation.x=.32
	for i in 6:
		var lock=oval(body,Vector3(.098-i*.034,1.628+.024*sin(.8*i),-.099+.012*absf(i-2.5)),Vector3(.069,.136,.084),["5a3827","694331","603928"][i%3])
		lock.rotation.z=-.93+.095*i
		lock.rotation.x=.42
	oval(body,Vector3(0,1.511,-.143),Vector3(.032,.035,.025),"e39a72")
	for i in 10:
		var x=(i-5)*.006
		var y=x+.006
		art.bar(body,Vector3(x,1.479+6*x*x,-.136+2*x*x),Vector3(y,1.479+6*y*y,-.136+2*y*y),.003,"8c4637")

func _ready():
	add_child(body)
	body.position.z=.135
	garment(body,[[.90,.14,.104],[.94,.197,.13],[1.,.183,.127],[1.09,.166,.118],[1.24,.202,.148],[1.312,.218,.129],[1.37,.17,.101],[1.406,.081,.084]],"247771")
	garment(body,[[.856,.196,.141],[.873,.208,.146],[.926,.201,.14],[.961,.199,.132]],"2e4254")
	var kit=preload("res://field_models.gd")
	kit.shape(body,BoxMesh.new(),Vector3(0,.945,-.138),Vector3(.071,.046,.014),"c99351",.59)
	kit.bar(body,Vector3(0,1.342,0),Vector3(0,1.466,0),.083,"d79870")
	kit.bar(body,Vector3(0,1.371,0),Vector3(0,1.421,0),.101,"165357",.092)
	kit.hoop(body,Vector3(0,1.416,0),.093,.005,"ffc46e")
	for side in [-1.,1.]:
		kit.bar(body,Vector3(.011*side,1.01,-.128),Vector3(.011*side,1.24,-.149),.004,"12393d")
		kit.bar(body,Vector3(.011*side,1.24,-.149),Vector3(.011*side,1.396,-.099),.004,"12393d")
		kit.bar(body,Vector3(.054*side,1.06,-.12),Vector3(.135*side,1.132,-.091),.007,"e5bd76")
	kit.shape(body,BoxMesh.new(),Vector3(0,1.32,-.135),Vector3(.02,.036,.008),"f6b844",.44)
	oval(body,Vector3(0,.89,0),Vector3(.37,.19,.25),"2e4254")
	for pair in [[1.53,"e8aa83"],[1.632,"54392d"]]:
		var h=oval(body,Vector3(0,pair[0],0),Vector3(.27,.25,.28),pair[1])
		h.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for side in [-1.,1.]:
		var panel=joint(body,Vector3(side*.098,1.231,-.133))
		panel.rotation.y=-side*.41
		if side>0:
			kit.shape(panel,BoxMesh.new(),Vector3.ZERO,Vector3(.099,.089,.016),"21635f")
			kit.shape(panel,BoxMesh.new(),Vector3(0,.031,-.011),Vector3(.103,.027,.011),"31827c")
			oval(panel,Vector3(0,.028,-.017),Vector3.ONE*.013,"f8bc62")
		else:
			oval(panel,Vector3.ZERO,Vector3(.078,.036,.016),"ffe6a1").rotation.z=-.22
			oval(panel,Vector3(.037,-.006,0),Vector3(.019,.039,.012),"f6b95b").rotation.z=.2
			oval(panel,Vector3(-.02,.006,-.009),Vector3.ONE*.009,"163f3e")
		for x in [.065,.158]:
			kit.shape(body,BoxMesh.new(),Vector3(side*x,.944,-.136*sqrt(1.-pow(x/.2,2))),Vector3(.019,.051,.017),"435f6b").rotation.y=-side*asin(x/.2)
		var arm=joint(body,Vector3(side*.208,1.32,0))
		garment(arm,[[-.326,.03,.038],[-.292,.06,.062],[-.231,.063,.068],[-.135,.075,.081],[-.045,.081,.084],[.015,.071,.072],[.037,.053,.055],[.051,.033,.034],[.058,.008,.008]],"32938a")
		kit.hoop(arm,Vector3(0,-.125,0),.078,.006,"f6c476")
		var elbow=joint(arm,Vector3(0,-.29,0))
		elbow.rotation.x=.34
		garment(elbow,[[-.257,.05,.05],[-.207,.057,.059],[-.089,.067,.069],[-.018,.064,.064],[.04,.034,.034]],"28756f")
		garment(elbow,[[-.262,.052,.054],[-.255,.061,.062],[-.222,.064,.065],[-.219,.057,.059]],"eeb658")
		kit.hoop(elbow,Vector3(0,-.242,0),.063,.004,"604b36")
		var relaxed=joint(elbow,Vector3.ZERO)
		grips.append(mitten(side))
		oval(relaxed,Vector3(0,-.315,0),Vector3(.097,.119,.098),"eeb58e")
		oval(relaxed,Vector3(-side*.045,-.29,-.032),Vector3(.053,.087,.048),"e5a57b")
		for finger in 4:
			var tip=oval(relaxed,Vector3(side*.009,-.365+.005*absf(finger-1.4),.021*(finger-1.5)),Vector3(.036,.085-.011*absf(finger-1.4),.024),"eab087")
			tip.rotation.z=-side*.22
		oval(arm,Vector3(side*.072,-.064,0),Vector3(.023,.081,.086),"165357")
		oval(arm,Vector3(side*.081,-.064,0),Vector3(.012,.048,.052),"eeb658")
		var leg=joint(body,Vector3(side*.104,.88,0))
		garment(leg,[[-.442,.04,.052],[-.389,.081,.086],[-.274,.082,.091],[-.119,.097,.111],[.014,.093,.102],[.061,.054,.063]],"2e4254")
		oval(leg,Vector3(side*.081,-.175,-.012),Vector3(.058,.153,.155),"364e60")
		kit.bar(leg,Vector3(side*.105,-.149,-.07),Vector3(side*.105,-.149,.048),.007,"20333e")
		oval(leg,Vector3(side*.11,-.16,-.012),Vector3.ONE*.017,"db9955")
		var knee=joint(leg,Vector3(0,-.401,0))
		garment(knee,[[-.35,.056,.059],[-.251,.061,.066],[-.117,.081,.088],[0.,.073,.082],[.05,.032,.031]],"364e60")
		oval(knee,Vector3(0,-.033,-.064),Vector3(.14,.156,.079),"2e4254")
		var boot=joint(knee,Vector3(0,-.35,0))
		var shoe=joint(boot,Vector3(0,.35,0))
		garment(shoe,[[-.39,.071,.079],[-.279,.076,.079],[-.224,.078,.081]],"c78336")
		kit.hoop(shoe,Vector3(0,-.225,0),.081,.008,"543827")
		for i in 3:
			kit.bar(shoe,Vector3(.036,-.272-i*.024,-.083),Vector3(-.036,-.282-i*.024,-.083),.003,"e5ac68")
			kit.bar(shoe,Vector3(-.036,-.272-i*.024,-.083),Vector3(.036,-.282-i*.024,-.083),.004,"f8ce83")
		oval(shoe,Vector3(0,-.37,-.045),Vector3(.151,.157,.294),"c78336")
		oval(shoe,Vector3(0,-.441,-.051),Vector3(.155,.074,.303),"342f31")
		oval(shoe,Vector3(0,-.399,-.111),Vector3(.154,.103,.188),"795032")
		oval(shoe,Vector3(0,-.418,-.051),Vector3(.16,.063,.314),"c18a52")
		for tread in 6:
			kit.shape(shoe,BoxMesh.new(),Vector3(0,-.465,.041-tread*.039),Vector3(.095,.018,.021),"342f31")
		limbs.append([arm,leg,knee,side,boot,elbow,relaxed])
	add_child(foot)

func step(fast,impact=0.):
	footfall.emit(ground,fast)
	foot.contact(ground,pace,crouch,signf(cos(beat)),impact)

# Exact integral of the velocity response over the frame. Quicker braking
# than acceleration, with enough traction to change direction in a doorway.
func travel(input,heading,fast,dt):
	var target=input.normalized()
	target.x*=.87
	if target.z>0.: target.z*=.77
	target=target.rotated(Vector3.UP,heading)*lerpf(15. if fast else 7.8,3.8,crouch)
	var rate=9.8 if fast else 11.
	if target.is_zero_approx(): rate=16.
	elif velocity.dot(target)<0.: rate=14.
	if rise>0.: rate=3.8
	var delta=velocity-target
	var k=1.-exp(-rate*dt)
	velocity-=delta*k
	if target.is_zero_approx() and velocity.length_squared()<.0004: velocity=Vector3.ZERO
	return target*dt+delta*(k/rate)

var crouch=0.
func reset():
	velocity=Vector3.ZERO
	pace=0.
	beat=0.
	landing=0.
	settling=0.
	sway=0.
	idle=0.
	crouch=0.
	speed=0.
	rise=0.
	offset=0.
	weight=0.
	held=preload("res://preferences.gd").held(KEY_SPACE)
	hide()

# Stance travels backwards against the ground. During recovery lift the toe
# and bring the boot forward; solve a bent two-link knee in the walking plane.
func plant_leg(pair,stride,run,drop,bob):
	var cycle=fposmod(beat/TAU+(.5 if pair[3]<0. else 0.),1.)
	var stance=lerpf(.60,.42,run)
	var swing=clampf((cycle-stance)/(1.-stance),0.,1.)
	var phase=.5-cycle/stance if cycle<stance else smoothstep(0.,1.,swing)-.5
	var lift=sin(PI*swing)*weight
	var reach=local_dir*phase*minf(.575,stride*2.*stance)*weight
	var ankle=reach+Vector3.DOWN*(.748-drop+bob-.109*lift-.12*run*lift-.044*weight)
	ankle.y=minf(ankle.y,-.128)
	var length=clampf(ankle.length(),.095,.7508)
	var axis=ankle.normalized()
	var d=(.401*.401-.35*.35+length*length)/(2.*length)
	var upper=axis*d+Vector3.FORWARD.slide(axis).normalized()*sqrt(maxf(.0,.401*.401-d*d))
	var lower=axis*length-upper
	var thigh=pair[1]
	var knee=pair[2]
	thigh.quaternion=Quaternion(Vector3.DOWN,upper.normalized())
	knee.quaternion=Quaternion(Vector3.DOWN,(thigh.basis.inverse()*lower).normalized())
	var roll=.105*weight*exp(-cycle*29.)-.29*lift*(1.-swing)
	pair[4].basis=(thigh.basis*knee.basis).inverse()*Basis(Vector3.RIGHT,roll)

func pose(dt,eye,heading,motion,wet,fast):
	var unit=scale.x
	var distance=motion.length()/unit
	var actual=distance/maxf(dt,.0001)
	pace=lerpf(pace,actual,1.-exp(-dt*13.))
	if distance>.00001:
		var facing=motion.rotated(Vector3.UP,-heading).normalized()
		local_dir=local_dir.lerp(facing,1.-exp(-dt*17.))
	var down=preload("res://preferences.gd").held(KEY_SPACE)
	if wet:
		rise=0.
		speed=0.
	elif down and not held and rise<=0.:
		speed=2.85
	held=down
	var landed=false
	if speed!=0. or rise>0.:
		rise+=speed*dt-5.*dt*dt
		speed-=10.*dt
		if rise<=0.:
			landing=clampf(-speed/3.,0.,1.)
			settling=0.
			landed=true
			rise=0.
			step(fast,landing)
			speed=0.
	settling+=dt
	var run=smoothstep(1.45,2.85,pace)
	var stride=lerpf(.48,.69,smoothstep(.16,1.55,pace))+.33*run+.13*maxf(0.,pace-3.)
	var old=floori(beat/PI)
	weight=lerpf(weight,smoothstep(.03,.85,actual),1.-exp(-dt*14.))
	if wet: beat+=dt*4.42
	elif rise==0.:
		beat+=distance*PI/stride
		if not landed and idle<=0. and actual>.12 and floori(beat/PI)!=old:
			step(fast)
			idle=.18
	if landed: idle=.23
	idle=maxf(0.,idle-dt)
	var bob=-cos(beat*2.)*weight*(.011+.009*run) if not wet and rise==0. else 0.
	bob-=landing*.045*sin(minf(PI,settling*13.))*exp(-settling*5.)
	sway=.012*sin(beat)*weight*unit if not wet and rise==0. else 0.
	var target=1. if not wet and not down and rise==0. and preload("res://preferences.gd").held(KEY_CTRL) else 0.
	crouch=lerpf(crouch,target,1.-exp(-dt*13.))
	var bend=1.28*crouch
	var drop=.751*(1.-cos(bend)) if not wet else 0.
	offset=(rise+bob-drop)*unit
	position=eye+Vector3.UP*(rise-drop-1.55)*unit
	rotation.y=heading
	show()
	wet_pose=lerpf(wet_pose,1. if wet else 0.,1.-exp(-dt*7.))
	body.rotation.x=-wet_pose*(.83 if carried else 1.12)-(.043+.064*run)*weight*(1.-wet_pose)
	body.rotation.z=.019*sin(beat)*weight-.036*action
	if carried:
		var aim=clampf(lens.rotation.x-body.rotation.x,-.58,.71)
		neck.rotation.x=lerpf(neck.rotation.x,aim*(.48 if dive_mask else .91),1.-exp(-dt*10.))
		body.rotation.y=lerpf(body.rotation.y,-.127*action,1.-exp(-dt*11.))
		neck.rotation.y=-body.rotation.y
	body.position=Vector3(0.,1.55+bob-.044*weight*(1.-wet_pose),.135)-body.basis.y*1.55
	for pair in limbs:
		var swing=cos(beat-.31)*weight*pair[3]
		pair[0].rotation.x=(2.05+swing*.22) if wet else -swing*(.31+.21*run)*(-local_dir.z)+rise*1.6
		pair[4].rotation.x=bend+.21*weight*maxf(.0,cos(beat)*pair[3])
		pair[1].rotation.x=bend+swing*(.43-.26*crouch)+rise*.92
		pair[2].rotation.x=-2.*bend-maxf(0.,cos(beat)*pair[3])*.44*weight-rise*1.2
		if wet_pose<=.01 and rise==0.:
			plant_leg(pair,stride,run,drop,bob)
		if wet_pose>.01:
			var kick=sin(beat+(.55 if pair[3]>0 else PI+.55))
			pair[1].rotation.x=lerpf(pair[1].rotation.x,kick*.32*weight,wet_pose)
			pair[2].rotation.x=lerpf(pair[2].rotation.x,-.21-.34*maxf(.0,kick)*weight,wet_pose)
			pair[4].rotation.x=lerpf(pair[4].rotation.x,-.63+.21*kick*weight,wet_pose)
	return offset
