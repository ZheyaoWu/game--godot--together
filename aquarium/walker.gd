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
var draw_time=0.

func draw_tool():
	draw_time=.31

func tool_shift():
	var lift=smoothstep(0.,.31,draw_time)
	return Vector3(.021*sin(beat)*weight,-.183*lift-.009*weight*cos(beat*2.),.089*lift)

# In tool coordinates the shaft points down -Z. The palm sits outside it,
# four articulated fingers curl underneath and the thumb opposes them.
func mitten(side):
	var hand=joint(body,Vector3.ZERO)
	preload("res://hand_mesh.gd").new().build(hand,side,true)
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

var hose=[]
func follow_hose():
	if hose.is_empty(): return
	# Interpolate the moving end of the hose in torso coordinates.
	var last=hose[0][1]
	for i in hose.size():
		var segment=hose[i][0]
		var rest=hose[i][2]
		var tip=rest.lerp(neck.transform*(rest-neck.position),smoothstep(0.,1.,(i+1.)/hose.size()))
		segment.position=(last+tip)*.5
		segment.scale.y=(last.distance_to(tip)+.001)/segment.mesh.height
		if last!=tip: segment.quaternion=Quaternion(Vector3.UP,(tip-last).normalized())
		last=tip

var neck
var face_mesh
var outfit_mesh
var pelvis
var preview_walk=false
var elapsed_pose=0.
var previous_look=Vector3.ZERO
var last_pace=0.
var hair=Vector4.ZERO
var hair_speed=Vector4.ZERO
var cloth=Vector4.ZERO
var cloth_speed=Vector4.ZERO
var lens
var dive_mask=false
func field_face(cam,wear,travel_kit=true):
	carried=travel_kit and cam!=null
	lens=cam
	dive_mask=wear[1]!=0
	neck=joint(body,Vector3(0,1.43,0))
	var base=body.get_child_count()
	preload("res://field_models.gd").kit(self,wear,true)
	# Only the local lens excludes face, mask, hoses and tank. Observers see them.
	if cam: cam.set_cull_mask_value(18,false)
	for part in body.get_children().slice(base):
		if not part is MeshInstance3D: continue
		if cam: part.layers=1<<17
		elif part.has_meta("eyelids"): part.set_instance_shader_parameter("studio",true)
		if part.has_meta("headgear"):
			var local=part.position
			part.reparent(neck,false)
			part.position=local-neck.position
			if part.has_meta("eyelids"): face_mesh=part


func oval(parent,p,size,color):
	var m=MeshInstance3D.new()
	m.mesh=SphereMesh.new()
	m.mesh.radial_segments=36
	m.mesh.rings=20
	m.material_override=StandardMaterial3D.new()
	m.material_override.albedo_color=Color(color)
	m.material_override.roughness=.84
	m.material_override.metallic_specular=.16
	if color in ["c9e3da","247771","32938a","28756f","2e4254","364e60","eeb658","c78336","342f31","795032"]:
		var fabric=ShaderMaterial.new()
		fabric.shader=preload("res://suit.gdshader")
		var dyes={"247771":"216761","32938a":"276761","28756f":"235053","eeb658":"23393c","c78336":"774e31","2e4254":"253441","364e60":"2c3e4b"}
		fabric.set_shader_parameter("dye",Color(dyes.get(color,color)))
		fabric.set_shader_parameter("boot",color in ["c78336","342f31","795032"])
		m.material_override=fabric
	parent.add_child(m)
	m.position=p
	m.scale=size
	return m

# Horizontal sections give shoulders, cuffs and trouser legs a continuous outline.
func garment(parent,profile,color):
	var rows=[]
	for i in profile.size()-1:
		var lo=profile[maxi(0,i-1)]
		var hi=profile[mini(profile.size()-1,i+2)]
		for step in 4:
			var row=[]
			for axis in 3:
				var a=profile[i][axis]
				var b=profile[i+1][axis]
				row.append(lerpf(a,b,step*.25) if axis==0 else cubic_interpolate(a,b,lo[axis],hi[axis],step*.25))
			rows.append(row)
	rows.append(profile[-1])
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows.size():
		var r=rows[j]
		for i in 49:
			var u=i/48.
			var a=TAU*u
			st.set_uv(Vector2(u,(r[0]-rows[0][0])/(rows[-1][0]-rows[0][0])))
			var v=float(j)/(rows.size()-1.)
			var gather=.35+.74*pow(absf(2.*v-1.),1.3)
			var crease=sin(7.*a+j*.16)+.61*sin(13.*a-j*.31)+1.24*cos(j*1.26+sin(3.*a)*2.)
			var fold=1.+.024*crease*gather*sin(PI*v)
			st.add_vertex(Vector3(r[1]*sin(a)*fold,r[0],r[2]*cos(a)*fold))
			if j*i:
				var k=j*49+i
				for idx in [k-50,k-49,k,k,k-1,k-50]: st.add_index(idx)
	var shell=oval(parent,Vector3.ZERO,Vector3.ONE,color)
	st.generate_normals()
	shell.mesh=st.commit()
	shell.material_override.set_shader_parameter("jacket",color=="247771")

func footwear(parent,profile,color):
	# Heel and toe are independent of shaft height. The welt and sole have
	# a flattened tread, while the leather rolls over the toe box.
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in profile.size():
		var row=profile[j]
		for i in 49:
			var a=i*TAU/48.
			var x=signf(sin(a))*pow(absf(sin(a)),.74)
			var z=signf(cos(a))*pow(absf(cos(a)),.79)
			var y=row[0]+.012*pow(maxf(0.,-z),6.)
			var shift=lerpf(row[1],row[2],.5+.5*z)
			mesh.set_uv(Vector2(i/48.,float(j)/(profile.size()-1)))
			mesh.add_vertex(Vector3(x*row[3]*(1.-.1*z-.07*sin(5.*z)),y,shift))
			if i*j:
				var k=j*49+i
				for idx in [k-50,k-49,k,k,k-1,k-50]:mesh.add_index(idx)
	mesh.generate_normals()
	var part=oval(parent,Vector3.ZERO,Vector3.ONE,color)
	part.mesh=mesh.commit()

func joint(parent,p):
	var j=Node3D.new()
	parent.add_child(j)
	j.position=p
	return j

var head_proxies=[]
func portrait():
	for proxy in head_proxies: proxy.hide()
	preload("res://portrait_mesh.gd").new().build(body)

var collar_skin
var trim=[]
var daily=-1
const CLOTHES=["res://mint.res","res://sailor.res","res://atelier.res","res://coast.res",
	"res://mariner.res","res://fieldcoat.res","res://rowan.res"]
const COAST=3
const BOOT_DEPTH=.841
var navigator=false

# Daywear and dive gear share the same bind pose, wrist and ankle sockets.
func set_navigator(coast):
	navigator=coast
	if not face_mesh: return
	face_mesh.mesh=load("res://cedar_head.res" if coast else "res://mio_head.res")
	face_mesh.material_override.set_shader_parameter("coast",coast)

func dress(index):
	index=clampi(index,0,CLOTHES.size()-1)
	if daily==index: return
	var fitted=load(CLOTHES[index])
	if not fitted: return
	daily=index
	set_navigator(index>=COAST)
	# Preserve contact height, shoulder sockets and rig rest matrices.
	body.scale=Vector3(.982,1.,.968) if navigator else Vector3(.86,1.,.882)
	neck.scale=Vector3(1.01,.995,1.) if navigator else Vector3(1.078,.934,1.043)
	neck.position.y=1.431
	collar_skin.scale.x=1.19 if navigator else 1.
	collar_skin.scale.z=1.13 if navigator else 1.
	for part in trim: part.hide()
	collar_skin.material_override=ShaderMaterial.new()
	collar_skin.material_override.shader=preload("res://portrait_skin.gdshader")
	collar_skin.set_instance_shader_parameter("throat",true)
	collar_skin.set_instance_shader_parameter("studio",lens==null)
	var suit=rig.get_node("TidalSuit")
	suit.mesh=fitted
	suit.material_override.shader=preload("res://daywear.gdshader")
	suit.material_override.set_shader_parameter("cut",index)
	suit.set_instance_shader_parameter("studio",lens==null)
	for pair in limbs:
		pair[6].get_child(0).set_instance_shader_parameter("studio",lens==null)
		pair[4].scale=Vector3(.929,1.,.954)
		for base in [pair[2],pair[4].get_child(0)]:
			for shoe in base.get_children():
				if base==pair[2] and shoe is MeshInstance3D and not shoe.has_meta("trimmed"):
					shoe.set_meta("trimmed",true)
					shoe.position.y=-.366+(shoe.position.y+.366)*.75
					if not shoe.mesh is CylinderMesh: shoe.scale.y*=.75
				if shoe is MeshInstance3D and shoe.material_override is ShaderMaterial:
					shoe.scale.x=.915
					if not shoe.has_meta("welt"):
						shoe.set_meta("welt",shoe.material_override.get_shader_parameter("dye")==Color("342f31"))
					var dark=shoe.get_meta("welt")
					shoe.material_override.set_shader_parameter("dye",Color(["dfdad2","31293c","dfdad2","302728","dedaca","342823","282022"][index] if dark else ["60867f","714550","435270","634339","315674","905735","4c3531"][index]))

func _ready():
	if not body.get_parent(): assemble()

func assemble():
	add_child(body)
	body.position.z=.135
	garment(body,[[.918,.177,.128],[.922,.191,.137],[.955,.185,.134],[.962,.176,.121]],"2e4254")
	var kit=preload("res://field_models.gd")
	kit.shape(body,BoxMesh.new(),Vector3(0,.945,-.138),Vector3(.061,.033,.009),"d6a969",.64)
	kit.shape(body,BoxMesh.new(),Vector3(0,.945,-.144),Vector3(.046,.02,.005),"21403e",.29)
	trim.append_array(body.get_children())
	collar_skin=kit.bar(body,Vector3(0,1.343,.004),Vector3(0,1.508,.008),.044,"f0bc9f",.038)
	var collar_start=body.get_child_count()
	garment(body,[[1.367,.108,.098],[1.382,.091,.092],[1.412,.072,.073],[1.426,.066,.064],[1.427,.042,.042]],"28756f")
	kit.hoop(body,Vector3(0,1.424,0),.066,.0034,"142527")
	kit.shape(body,BoxMesh.new(),Vector3(0,1.38,-.096),Vector3(.013,.018,.006),"af895d",.77)
	kit.bar(body,Vector3(0,1.38,-.1),Vector3(.006,1.35,-.104),.0036,"a98d63")
	trim.append_array(body.get_children().slice(collar_start))
	for pair in [[1.53,"e8aa83"],[1.632,"54392d"]]:
		var h=oval(body,Vector3(0,pair[0],0),Vector3(.27,.25,.28),pair[1])
		h.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		head_proxies.append(h)
	for side in [-1.,1.]:
		var loop_start=body.get_child_count()
		for x in [.065,.158]:
			kit.shape(body,BoxMesh.new(),Vector3(side*x,.944,-.136*sqrt(1.-pow(x/.19,2))),Vector3(.014,.04,.013),"273642").rotation.y=-side*asin(x/.2)
		trim.append_array(body.get_children().slice(loop_start))
		var arm=joint(body,Vector3(side*.167,1.317,0))
		var elbow=joint(arm,Vector3(0,-.29,0))
		elbow.rotation.x=.34
		garment(elbow,[[-.262,.034,.035],[-.255,.043,.043],[-.222,.046,.047],[-.219,.044,.044]],"eeb658")
		kit.hoop(elbow,Vector3(0,-.242,0),.043,.002,"18312f")
		trim.append_array(elbow.get_children())
		arm.rotation.z=side*.166
		var relaxed=joint(elbow,Vector3.ZERO)
		grips.append(mitten(side))
		preload("res://hand_mesh.gd").new().build(relaxed,side,false)
		var leg=joint(body,Vector3(side*.104,.88,0))
		var knee=joint(leg,Vector3(0,-.401,0))
		var boot=joint(knee,Vector3(0,-.35,0))
		var shoe=joint(boot,Vector3(0,.35,0))
		footwear(shoe,[[-.465,-.051,-.051,.0002],[-.465,-.18,.073,.054],[-.457,-.195,.081,.06],[-.434,-.196,.082,.064],[-.429,-.193,.079,.06]],"342f31")
		footwear(shoe,[[-.434,-.191,.077,.061],[-.428,-.195,.081,.063],[-.419,-.194,.079,.062],[-.416,-.19,.078,.06]],"795032")
		footwear(shoe,[[-.421,-.19,.076,.06],[-.404,-.187,.074,.061],[-.39,-.177,.073,.059],[-.384,-.155,.072,.057],[-.373,-.117,.069,.057],[-.349,-.081,.067,.056],[-.325,-.061,.049,.045],[-.317,-.014,.001,.003]],"c78336")
		# Shaft follows the shin. The rounded instep turns under it at the ankle.
		footwear(knee,[[-.382,-.061,.062,.053],[-.35,-.077,.066,.058],[-.31,-.067,.063,.055],[-.279,-.061,.062,.055],[-.27,-.065,.064,.058],[-.247,-.065,.065,.061],[-.243,-.06,.061,.055]],"c78336")
		footwear(knee,[[-.27,-.065,.066,.058],[-.259,-.069,.067,.063],[-.239,-.067,.065,.062],[-.232,-.062,.062,.057]],"342f31")
		for i in 5:
			var upper=knee if i<4 else shoe
			var pos=Vector3(0,-.284-i*.019,-.068-.027*pow(i/4.,3.))
			for s in [-1.,1.]:
				var end=Vector3(.033*s,.006,.006)
				oval(upper,pos+end,Vector3(.011,.013,.009),"886743")
				var knot=pos+Vector3(0,0,-.001-.002*i)
				kit.bar(upper,pos+end,knot,.0022,"af9469")
				kit.bar(upper,knot,pos+Vector3(-end.x,-.006,.004-.003*i),.0022,"af9469")
		for tread in 7:
			for s in [-1.,1.]:
				var cleat=kit.shape(shoe,BoxMesh.new(),Vector3(.023*s,-.47,.04-tread*.033),Vector3(.046,.014,.02),"282727")
				cleat.rotation.y=s*.29
		limbs.append([arm,leg,knee,side,boot,elbow,relaxed])
	bind_suit()
	add_child(foot)

# One continuous garment, in an A pose. Each side has an upper limb,
# lower limb and a half-rotation joint to preserve volume during flexion.
var rig=Skeleton3D.new()
var drivers=[]

func add_joint(label,parent_index,rest,driver,half=false):
	var index=rig.add_bone(label)
	rig.set_bone_parent(index,parent_index)
	rig.set_bone_rest(index,rest)
	drivers.append([driver,half])
	return index

func bind_suit():
	body.add_child(rig)
	add_joint("Torso",-1,Transform3D.IDENTITY,null)
	for pair in limbs:
		var prefix="L" if pair[3]<0 else "R"
		for parts in [[0,5,"Sleeve"],[1,2,"Leg"]]:
			var upper=pair[parts[0]]
			var lower=pair[parts[1]]
			var label=prefix+parts[2]
			var angle=pair[3]*.68 if parts[0]==0 else 0.
			var bind=Transform3D(Basis(Vector3.BACK,angle),upper.position)
			var parent_index=add_joint(label,0,bind,upper)
			var distal=Transform3D(Basis.IDENTITY,lower.position)
			add_joint(label+"End",parent_index,distal,lower)
			add_joint(label+"Bend",parent_index,distal,lower,true)
	# Extra socket after the original bones preserves all dive bind indices.
	pelvis=joint(body,Vector3(0,.88,0))
	add_joint("Pelvis",0,pelvis.transform,pelvis)
	rig.reset_bone_poses()
	var suit=MeshInstance3D.new()
	suit.name="TidalSuit"
	outfit_mesh=suit
	suit.mesh=preload("res://mio_suit.res")
	suit.skin=rig.create_skin_from_rest_transforms()
	suit.material_override=ShaderMaterial.new()
	suit.material_override.shader=preload("res://mio_suit.gdshader")
	suit.skeleton=NodePath("..")
	rig.add_child(suit)
	# The map and equipment preview both finish hand IK before this pass.
	process_priority=20
	update_suit()

func _process(dt):
	if not is_visible_in_tree():
		previous_look=Vector3.ZERO
		return
	update_suit()
	if face_mesh: secondary_motion(dt)

func pulse(t,start):
	# The upper lid returns more slowly than it descends.
	return smoothstep(start,start+.081,t)*(1.-smoothstep(start+.092,start+.244,t))

func secondary_motion(delta):
	var dt=minf(.1,delta)
	elapsed_pose=fmod(elapsed_pose+dt,27.6)
	var t=elapsed_pose
	var blink=0.
	for onset in [2.17,6.35,6.69,11.44,15.67,19.52,24.25]:
		blink=maxf(blink,pulse(t,onset))
	var gaze=fmod(t,9.2)
	var a=smoothstep(1.45,1.554,gaze)-smoothstep(2.34,2.454,gaze)
	var b=smoothstep(5.15,5.267,gaze)-smoothstep(6.36,6.481,gaze)
	var c=smoothstep(7.78,7.918,gaze)-smoothstep(8.29,8.418,gaze)
	var look=neck.global_basis.z.normalized()
	var turn=0.
	if previous_look!=Vector3.ZERO and delta<.18:
		turn=clampf(previous_look.cross(look).y/maxf(dt,.001),-3.,3.)
	previous_look=look
	var smile=.22+.62*smoothstep(.07,.91,sin(1.366*t-.84))*(1.-.53*weight)
	var iris=Vector2(.184*a-.144*b+.071*c+.014*sin(4.1*t),-.121*b+.074*a-.045*c)
	iris.x+=.03*turn
	face_mesh.set_instance_shader_parameter("expression",Vector4(iris.x,iris.y,blink,smile))
	var stride=weight*(1.-wet_pose)*(1.-crouch)
	var travel=clampf(pace/1.55,0.,1.65)*stride
	var lateral=sin(beat)*stride
	var drive=clampf((pace-last_pace)/maxf(dt,.001),-5.,5.)
	last_pace=pace
	var bob=sin(2.*beat-.35)*travel
	var wind=.0016*sin(t*2.54)+.00086*sin(t*4.43)
	var strands=Vector4(wind+.009*lateral,.004*bob+.0028*drive+.006*travel,
			-.051*turn+.054*lateral,.0028*travel+.0039*bob+.009*contact_weight)
	var hem=Vector4(.013*lateral,.01*bob+.003*drive+.007*travel,
			-.046*turn+.08*lateral,.009*bob+.014*travel)
	# Small bounded integration steps keep the same damping at 30/60/120 Hz.
	var steps=maxi(1,ceili(dt*120.))
	var h=dt/steps
	for i in steps:
		hair_speed+=((strands-hair)*286.-hair_speed*19.)*h
		hair+=hair_speed*h
		cloth_speed+=((hem-cloth)*158.-cloth_speed*14.5)*h
		cloth+=cloth_speed*h
	face_mesh.set_instance_shader_parameter("locks",hair)
	if daily>=0:
		outfit_mesh.set_instance_shader_parameter("drape",cloth)
		if daily==1 or daily==COAST:
			# Distances swept by the two upper legs, in garment space.
			var leg_l=limbs[0][1]
			var leg_r=limbs[1][1]
			var ahead=Vector2(leg_l.basis.y.z,leg_r.basis.y.z)
			outfit_mesh.set_instance_shader_parameter("stride",Vector4(ahead.x,ahead.y,crouch,travel))


func update_suit():
	if daily>=0:
		for bone in [4,10,13]: rig.set_bone_pose_position(bone,drivers[bone][0].position)
	for i in range(1,drivers.size()):
		var q=drivers[i][0].quaternion
		rig.set_bone_pose_rotation(i,Quaternion.IDENTITY.slerp(q,.5) if drivers[i][1] else q)

func step(fast,impact=0.):
	if preview_walk: return
	footfall.emit(ground,fast)
	foot.contact(ground,pace,crouch,signf(cos(beat)),impact)

# Exact integral of the velocity response over the frame. Quicker braking
# than acceleration, with enough traction to change direction in a doorway.
func travel(input,heading,fast,dt):
	var target=input.normalized()
	target.x*=.87
	if target.z>0.: target.z*=.77
	target=target.rotated(Vector3.UP,heading)*lerpf(19.2 if fast else 8.6,3.8,crouch)
	var rate=15. if fast else 18.
	if target.is_zero_approx(): rate=27.
	elif velocity.dot(target)<0.: rate=23.
	if rise>0.: rate=3.8
	var delta=velocity-target
	var k=1.-exp(-rate*dt)
	velocity-=delta*k
	if target.is_zero_approx() and velocity.length_squared()<.0004: velocity=Vector3.ZERO
	return target*dt+delta*(k/rate)

# Only the coastal house supplies a flight. River and swim movement do not.
var flight
var tread=-1
var climbing=0.
var contact_weight=0.
var crouch=0.
func reset():
	previous_look=Vector3.ZERO
	last_pace=0.
	hair=Vector4.ZERO
	hair_speed=Vector4.ZERO
	cloth=Vector4.ZERO
	cloth_speed=Vector4.ZERO
	pelvis.rotation=Vector3.ZERO
	for pair in limbs: pair[1].position=Vector3(.104*pair[3],.88,0.)
	flight=null
	tread=-1
	climbing=0.
	contact_weight=0.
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
func stair_ankle(pair):
	# Alternate support on even/odd treads. The swing foot rises before
	# crossing the nosing and settles flat at the next contact, in either direction.
	var unit=scale.x
	var phase=clampf((position.z-flight.START)/flight.RUN-tread+.5,0.,1.)
	var left=pair[3]<0.
	var support=(tread%2==0)==left
	var active=climbing*weight
	var gap=0. if support else (smoothstep(.25,.74,phase)*2.-1.)*active
	var foot_z=flight.START+(tread+gap)*flight.RUN
	var level=flight.level(tread)
	if not support:
		var top=flight.level(tread-1)
		var bottom=flight.level(tread+1)
		var up=sin(phase*PI)
		var height=lerpf(top,bottom,smoothstep(.555,.995,phase))+unit*.092*up
		level=lerpf(level,height,active)
	var across=rotation.y
	var spread=pair[1].position.x
	var x=cos(across)*spread
	# When facing the rail, separate the boots along the run instead.
	var margin=maxf(.0,flight.RUN*.5/unit-.146*absf(cos(across))-.073*absf(sin(across)))
	foot_z+=clampf(-sin(across)*spread,-margin,margin)*unit
	if absf(velocity.z)>.02:
		x+=clampf(velocity.x/velocity.z,-1.,1.)*(foot_z-position.z)/unit*active
	var target=Vector3(x,(level-position.y)/unit+.127,(foot_z-position.z)/unit)
	target=target.rotated(Vector3.UP,-across)+Vector3.BACK*.051
	return body.to_local(to_global(target))-pair[1].position

func arm_rest():
	if daily==COAST: return .214
	if daily<0: return .158
	return .153 if navigator else .128

func plant_leg(pair,stride,run,drop,bob):
	var cycle=fposmod(beat/TAU+(.5 if pair[3]<0. else 0.),1.)
	var stance=lerpf(.595 if navigator else .61,.42,run)
	var swing=clampf((cycle-stance)/(1.-stance),0.,1.)
	var phase=.5-cycle/stance if cycle<stance else smoothstep(0.,1.,swing)-.5
	var lift=sin(PI*swing)*weight
	var reach=local_dir*phase*minf(.733,stride*2.*stance)*weight
	# Ease the boot from heel strike onto the sole, pivot around the toe
	# before lift-off, then clear the ground and prepare for the next heel.
	var forward=clampf(-local_dir.z,-1.,1.)
	var heel=1.-smoothstep(0.,.122,cycle)+smoothstep(.68,.968,swing)
	var push=smoothstep(stance*.73,stance,cycle)*(1.-smoothstep(.06,.64,swing))
	var roll=(.151*heel-(.31+.14*run)*push)*weight*forward*(1.-crouch)
	var ankle=reach+Vector3.DOWN*(.748-drop+bob-.109*lift-.12*run*lift-.044*weight)
	if daily>=0:
		# Land in the walking plane, cancelling torso lean, pelvis shift and roll.
		var width=lerpf(.091 if navigator else .085,.063 if navigator else .052,weight*absf(forward))
		var goal=reach+Vector3(width*pair[3],.1276+.118*run*lift,.149)
		var pivot_z=(.071 if roll>0. else -.175)*BOOT_DEPTH
		goal.y+=pivot_z*sin(roll)-.127*(1.-cos(roll))
		goal.z+=pivot_z*(1.-cos(roll))+.127*sin(roll)
		goal.y+=lift*(.038+.035*(1.-swing))
		goal.z+=.031*lift*forward*(1.-swing)
		ankle=body.transform.affine_inverse()*goal-pair[1].position
	if flight and tread>=0:
		var plant=stair_ankle(pair)
		# A lateral step keeps walking cadence but lands at the same height.
		if climbing<1.:
			ankle.y=plant.y+.077*lift
		ankle=ankle.lerp(plant,climbing)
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
	var turnout=(.087 if navigator else .059)*pair[3] if daily>=0 else 0.
	var foot_basis=Basis.IDENTITY if flight or daily>=0 else body.basis
	pair[4].basis=(body.basis*thigh.basis*knee.basis).inverse()*foot_basis*Basis(Vector3.UP,-turnout)*Basis(Vector3.RIGHT,roll*(1.-climbing))
	if daily>=0:
		pair[4].basis=pair[4].basis.scaled_local(Vector3(.799,1.,BOOT_DEPTH))

func pose(dt,eye,heading,motion,wet,fast):
	draw_time=maxf(0.,draw_time-dt)
	var unit=scale.x
	var distance=motion.length()/unit
	var actual=distance/maxf(dt,.0001)
	pace=lerpf(pace,actual,1.-exp(-dt*13.))
	if distance>.00001:
		var facing=motion.rotated(Vector3.UP,-heading).normalized()
		local_dir=local_dir.lerp(facing,1.-exp(-dt*17.))
	var down=not preview_walk and preload("res://preferences.gd").held(KEY_SPACE)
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
	# Distance sets the cadence. A full cycle contains two footfalls.
	var stride=lerpf(.387,.612 if navigator else .567,smoothstep(.14,1.63,pace))
	stride+=.40*run+.13*maxf(0.,pace-3.)
	var old=floori(beat/PI)
	weight=lerpf(weight,smoothstep(.03,.85,actual),1.-exp(-dt*14.))
	var next=flight.step_at(eye.z) if flight else -1
	var changed=tread>=0 and next>=0 and next!=tread
	var descent=next>tread
	tread=next
	var tracking=flight and (distance<.00001 or changed or absf(motion.z)>.17*motion.length())
	climbing=lerpf(climbing,1. if tracking else 0.,1.-exp(-dt*18.))
	contact_weight*=exp(-dt*14.)
	if wet: beat+=dt*lerpf(2.1,4.6,weight)
	elif rise==0. and tracking:
		var phase=(eye.z-flight.START)/flight.RUN+.5
		beat=phase*PI
		if changed and not landed and idle<=0.:
			contact_weight=.83 if descent else .52
			step(fast,contact_weight*.54)
			idle=.116
	elif rise==0.:
		beat+=distance*PI/stride
		if not landed and idle<=0. and actual>.12 and floori(beat/PI)!=old:
			step(fast)
			idle=.18
	if landed: idle=.23
	idle=maxf(0.,idle-dt)
	var bob=-cos(beat*2.)*weight*(.011+.009*run) if not wet and rise==0. else 0.
	bob-=landing*.045*sin(minf(PI,settling*13.))*exp(-settling*5.)
	bob-=.013*contact_weight
	bob*=1.-.39*climbing
	var head=preload("res://mouse_look.gd").head_motion
	sway=head*(.012-.005*climbing)*sin(beat)*weight*unit if not wet and rise==0. else 0.
	var target=1. if not preview_walk and not wet and not down and rise==0. and preload("res://preferences.gd").held(KEY_CTRL) else 0.
	crouch=lerpf(crouch,target,1.-exp(-dt*13.))
	var bend=1.28*crouch
	var drop=.751*(1.-cos(bend)) if not wet else 0.
	offset=(rise+bob*head-drop-.047*climbing)*unit
	position=eye+Vector3.UP*(rise-drop-1.55)*unit
	rotation.y=heading
	show()
	wet_pose=lerpf(wet_pose,1. if wet else 0.,1.-exp(-dt*7.))
	body.rotation.x=-wet_pose*(.83 if carried else 1.12)-((.043 if navigator else .032)+.064*run)*weight*(1.-wet_pose)
	body.rotation.z=.019*sin(beat)*weight-.036*action+.025*wet_pose*sin(beat-.28)
	var advancing=weight*(1.-wet_pose)*(1.-crouch)
	if neck and lens:
		var aim=clampf(lens.rotation.x-body.rotation.x,-.58,.71)
		neck.rotation.x=lerpf(neck.rotation.x,aim*(.48 if dive_mask else .91),1.-exp(-dt*10.))
		if daily<0: body.rotation.y=lerpf(body.rotation.y,-.127*action+.044*weight*cos(beat),1.-exp(-dt*11.))
		neck.rotation.y=-body.rotation.y
		follow_hose()
	if daily>=0:
		var speed_mix=smoothstep(.29,1.43,pace)
		var yaw=(.062 if navigator else .081)*advancing*cos(beat-.26)*(-local_dir.z)
		var thorax=(.051 if navigator else .06)*advancing*cos(beat-.26-lerpf(.31,2.58,speed_mix))*(-local_dir.z)
		body.rotation.y=thorax
		var bank=(.029 if navigator else .042)*advancing*sin(beat-.24)
		pelvis.rotation=Vector3(0.,yaw-thorax,bank-body.rotation.z)
		for pair in limbs:
			pair[1].position=pelvis.transform*Vector3(.104*pair[3],0.,0.)
		neck.rotation.y=-thorax*.86
		neck.rotation.z=-body.rotation.z*(.74 if navigator else .87)
		if preview_walk: neck.rotation.x=.021*advancing*sin(beat*2.-.73)-body.rotation.x*.7
	body.position=Vector3(0.,1.55+bob-.044*weight*(1.-wet_pose)-.083*climbing,.135-.091*climbing)-body.basis.y*1.55
	if daily>=0:
		body.position.x+=(.017 if navigator else .014)*advancing*sin(beat-.29)
		# Settle into double support, then rise over the planted leg.
		var support=cos(beat*2.-.31)
		body.position.y+=(-.001-.018*support)*advancing*(1.-run)*(1.-climbing)
	for pair in limbs:
		var swing=cos(beat-.31)*weight*pair[3]
		var elbow_delay=cos(beat-.71)*weight*pair[3]
		var sweep=lerpf(.66,1.,smoothstep(.27,1.32,pace))
		var clearance=(.032 if navigator else .023)+.015*absf(swing)
		pair[0].rotation.z=pair[3]*(arm_rest()+clearance*weight*(1.-wet_pose))
		var stroke=sin(beat-.42)*pair[3]
		var arm_swing=-swing*((.28 if navigator else .317)+.235*run)*sweep*(-local_dir.z)+rise*1.6
		pair[0].rotation.x=lerpf(arm_swing,1.78+stroke*(.12+.38*weight),wet_pose)
		pair[0].rotation.z+=pair[3]*wet_pose*(.21+.12*cos(beat))
		pair[5].rotation.x=lerpf((.242 if navigator else .201)+.31*run-.087*elbow_delay*(-local_dir.z),.55-.22*stroke,wet_pose)
		pair[4].rotation.x=bend+.21*weight*maxf(.0,cos(beat)*pair[3])
		pair[1].rotation.x=bend+swing*(.43-.26*crouch)+rise*.92
		pair[2].rotation.x=-2.*bend-maxf(0.,cos(beat)*pair[3])*.44*weight-rise*1.2
		if wet_pose<=.01 and rise==0.:
			plant_leg(pair,stride,run,drop,bob)
		if wet_pose>.01:
			var kick=sin(beat+(.55 if pair[3]>0 else PI+.55))
			pair[1].rotation.x=lerpf(pair[1].rotation.x,kick*(.083+.28*weight),wet_pose)
			pair[2].rotation.x=lerpf(pair[2].rotation.x,-.21-.34*maxf(.0,kick)*weight,wet_pose)
			pair[4].rotation.x=lerpf(pair[4].rotation.x,-.64+.19*sin(beat-.4)*pair[3]*(.28+.72*weight),wet_pose)
	return offset
