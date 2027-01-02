extends "res://tetra.gd"
const Form=preload("res://field_models.gd")
var nares=[]
var plates=[]
var flare=0.
var display_time=0.
var bite=0.
var breath_at=7.
var lure=Vector3.ZERO
var retreat=0.
var domain=Vector3.ZERO
var patrol=0.
var variant=0
var spread=0.
var plumage={}
const WIDTH=[1.03,.99,1.08,1.18,1.04,1.11,1.18,.79,1.06]
const RAYS=[39,39,39,39,33,37,51,42,39]
const GUARD=[.37,.69,.83,.74,.91,.89,.82,.19,.73]
const COMMIT=[54,44,36,41,41,32,52,67,38]
const BURST=[4.7,5.3,6.5,7.,5.6,6.,7.6,6.7,6.1]

# Dorsal origin, arch emphasis, pectoral reach, trunk rate. Keep the fitted
# sail/fan multipliers inherited from lineage.gd on top of the species outline.
const FINISH=[
	Vector4(.243,.12,1.1,1.08), # 七彩
	Vector4(.248,.08,.98,.92), # 月鳢
	Vector4(.28,.17,1.04,.85), # 黄金眼镜蛇
	Vector4(.269,-.09,.91,.81), # 乌鳢
	Vector4(.224,.24,1.16,1.13), # 冰火
	Vector4(.251,.19,1.09,1.04), # 蓝月光
	Vector4(.294,.31,1.14,.74), # 巴卡
	Vector4(.261,.03,.93,1.02), # 七彩海象
	Vector4(.24,.17,1.03,.93) # 鬼王
]
const CRANIUM=[1.046,1.012,1.091,1.038,1.074,1.089,1.16,.996,1.068]
var build_fin:Vector4
var fullness=0.
var stroke=0.

func profile(x):
	var barrel=.63+.37*smoothstep(-.67,.09,x)
	if variant==7: barrel+=.132*exp(-pow((x+.12)*4.2,2.))
	var skull=CRANIUM[variant]-(.09 if subadult else 0.)
	var h=lerpf(barrel,skull,smoothstep(.19,.37,x))
	# The last rings close around the buried bases of the caudal rays.
	var peduncle=sqrt(maxf(0.,1.-pow(maxf(0.,(-x-.642)/.096),2.)))
	return depth*h*peduncle*sqrt(maxf(0.,1.-pow(maxf(0.,(x-.328)/.227),2.6)))

func width_at(x):
	return profile(x)*lerpf(.26,WIDTH[variant],smoothstep(-.63,.39,x))

func center_y(x):
	return -.16*depth*smoothstep(.20,.37,x)-(.017-.16*depth)*smoothstep(.39,.555,x)

func cleft(t):
	return -.019-.053*t*t+.017*pow(t,8.)+.002*cos(8.*t)

func point(part,u,v):
	var x=lerpf(-.738,.555,u)
	if part==0:
		return Vector3(x,center_y(x)+profile(x)*sin(TAU*v),width_at(x)*cos(TAU*v))
	if part==6:
		var a=(v-.5)*2.65
		var dx=-u*(.057+.109*cos(a))
		return Vector3(dx,profile(.387+dx)*.86*sin(a),width_at(.387+dx)*sqrt(1.-.74*sin(a)*sin(a))-width_at(.387)+.013*sin(u*PI)+.004)
	if part==5:
		# The oral lining spans the same two arcs as the mobile lips.
		var p=point(8,u,.25).lerp(point(7,u,.75),v)
		p.x-=.09*sin(PI*v)*(1.-pow(2.*u-1.,2.))
		p.z*=1.-.42*sin(PI*v)
		return p
	if part in [7,8,9]:
		# Three continuous arcs wrap the muzzle, with a dark cleft between the lips.
		var t=2.*u-1.
		x=.555-.156*t*t
		var r=(.005 if part==9 else .009 if part==7 else .011)*(1.-.83*pow(absf(t),4.))
		var y=cleft(t)+(.008 if part==7 else -.01 if part==8 else 0.)*(1.-pow(t,6.))
		var local_y=clampf((y-center_y(x))/maxf(.001,profile(x)),-1.,1.)
		var z=signf(t)*width_at(x)*sqrt(1.-local_y*local_y)*(1.-.029*pow(t,6.))
		return Vector3(x+r*cos(TAU*v)*(1.-absf(t)),y+r*sin(TAU*v),z+t*r*(cos(TAU*v)-.36*absf(t)))
	if part in [1,2]:
		x=lerpf(-.654,build_fin.x if part==1 else -.045,u)
		var upper=part==1
		var h=spec[part+3]*(plumage.sail*(.87 if female else 1.) if upper else sqrt(plumage.fan))
		var arc=pow(maxf(0.,sin(PI*u)),.215)
		arc*=1.+build_fin.y*(exp(-pow((u-.26)*3.5,2.))-.29)
		var rake=(.085-.109*u)*v+.039*v*v
		var rim=1.-.026*cos(TAU*u*(RAYS[variant] if upper else round(RAYS[variant]*.61)))
		return Vector3(x-rake*smoothstep(0.,.31,u)-.036*v,center_y(x)+(profile(x)*(.86+.14*v)+h*v*arc*rim)*(1 if upper else -1),.006*sin(PI*v)+.0035*v*cos(TAU*u*(RAYS[variant] if upper else round(RAYS[variant]*.61))))
	var a=(u-.5)*3.34
	if part==3:
		var span=spec[3]*plumage.fan
		var scallop=.004*cos(TAU*u*16.)
		var tip=Vector2(-.818-(.201+scallop)*cos(a)*(1.-build_fin.y*.56*sin(a)*sin(a)),(span+scallop)*sin(a))
		var root=Vector2(-.607,.39*depth*sin(a))
		var tip_pos=root.lerp(tip,v)
		tip_pos.y+=.025*sin(a)*sin(v*PI)*smoothstep(.08,.54,v)
		return Vector3(tip_pos.x,tip_pos.y,v*(.004*sin(TAU*u*16.)+.008*sin(4.*a+v)))
	if part==10:
		var span=(.149+.04*cos(a)-.04*u)*v
		return Vector3(-span,-v*(.061+.052*sin(a)),.014*sin(PI*v)+v*(.044+.021*sin(a))+.003*v*cos(u*TAU*5.))
	var edge=.004*cos(TAU*u*15.)*v
	var chord=(.11+.117*cos(a)+.016*sin(a))*(.93+depth)*build_fin.z
	var fan_height=depth*(1.06 if variant in [0,4,5,8] else .92)
	var bowl=.034*sin(v*PI)*(1.-.44*sin(a)*sin(a))
	return Vector3(-v*chord+edge,v*fan_height*sin(a)+.014*sin(PI*v),bowl+edge+.019*v*v*sin(a))

# Supraorbital canal, infraorbital arc and posterior naris. Each pit has a
# raised annulus and a recessed dark centre on the moving head mesh.
func pores(st,start):
	for side in [-1,1]:
		for pit in [[.505,.62,.006],[.487,.84,.004],[.463,.95,.0044],[.432,1.04,.004],[.394,1.12,.0045],[.352,1.24,.004],[.315,1.15,.004],[.419,.26,.0036],[.397,.1,.0038],[.425,-.14,.003],[.468,-.17,.003],[.494,-.08,.0034]]:
			var angle=pit[1] if side==1 else PI-pit[1]
			for ring in 4:
				for j in 11:
					var a=j*TAU/10.
					var r=pit[2]*[.04,.5,.79,1.36][ring]
					var u=(pit[0]+r*cos(a)*(1.32 if pit[2]>.005 else 1.)+.738)/1.293
					var v=fposmod(angle+r*sin(a)/depth,TAU)/TAU
					var p=point(0,u,v)
					var normal=Vector3(.6*smoothstep(.38,.53,p.x),sin(v*TAU),cos(v*TAU)).normalized()
					st.set_uv(Vector2(u,0.)) # Head pores stay on the upper jaw.
					st.set_uv2(Vector2([1.,.92,0.,0.][ring],[0.,0.,1.,0.][ring]))
					st.add_vertex(p+normal*pit[2]*[.045,.27,.44,-.25][ring])
					if ring*j:
						var k=start+ring*11+j
						for idx in [k-12,k-11,k,k,k-1,k-12]: st.add_index(idx)
			start+=44

func nostril(side):
	var nose=Node3D.new()
	add_child(nose)
	nares.append(nose)
	nose.position=Vector3(.534,.001,side*width_at(.534)*.59)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var r=[.007,.005,.0044,.0052,.0058,.0036,.0031][i]
		var x=[-.007,.007,.019,.026,.028,.028,.023][i]
		for j in 15:
			var a=j*TAU/14.
			st.set_color(Color(["786557","a28765","ab976f","c0a780","d9c993","71573b","181316"][i]))
			st.add_vertex(Vector3(x,r*sin(a)+12.*x*x,side*(.57*x+r*cos(a))))
			if i*j:
				var k=i*15+j
				for idx in [k-16,k-15,k,k,k-1,k-16]: st.add_index(idx)
	st.generate_normals()
	var tube=MeshInstance3D.new()
	tube.mesh=st.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.79
	tube.material_override=mat
	nose.add_child(tube)

func sheet(parent,part,m,n):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in m+1:
		for j in n+1:
			var u=float(i)/m
			var v=float(j)/n
			st.set_uv(Vector2(u,v))
			var pos=point(part,u,v)
			if part==0:
				st.set_uv2(Vector2.ZERO)
				# Split the head rings at the mouth. The two copies of the edge
				# have the same rest position but can follow different jaw bones.
				var x=pos.x
				var t=sqrt(clampf((.555-x)/.156,0.,1.))
				var start_angle=asin(clampf((cleft(t)-center_y(x))/maxf(.001,profile(x)),-.96,.96))*smoothstep(.32,.397,x)
				var lower=v>.5
				var half_ring=(n-1)*.5
				var a=lerpf(PI-start_angle,TAU+start_angle,(j-half_ring-1)/half_ring) if lower else lerpf(start_angle,PI-start_angle,j/half_ring)
				v=a/TAU
				pos=point(0,u,v)
				var ridge=relief(x,i,j-(1 if lower else 0))
				pos+=Vector3(0.,sin(a),cos(a))*.0038*ridge.x*(1.-smoothstep(.32,.39,x))
			st.add_vertex(pos)
			if i*j>0 and not (part==0 and j*2==n+1):
				var k=i*(n+1)+j
				for a in [k-n-2,k-n-1,k,k,k-1,k-n-2]: st.add_index(a)
	if part==0: pores(st,(m+1)*(n+1))
	st.generate_normals()
	var obj=MeshInstance3D.new()
	obj.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://dragon.gdshader")
	mat.set_shader_parameter("part",part)
	mat.set_shader_parameter("species",variant)
	mat.set_shader_parameter("royal",elite)
	mat.set_shader_parameter("markings",Vector4(plumage.density,plumage.order,plumage.pattern,plumage.patch))
	mat.set_shader_parameter("rays",float(RAYS[variant]))
	mat.set_shader_parameter("lustre",plumage.metal)
	mat.set_shader_parameter("mature",not subadult)
	skins.append(mat)
	obj.material_override=mat
	parent.add_child(obj)

func build_fish():
	rng.randomize()
	phase=rng.randf()*TAU
	rhythm=phase
	breath_at=rng.randf_range(6.,16.)
	variant=kind-19
	build_fin=FINISH[variant]
	beat_scale=build_fin.w
	var record={"id":kind+16,"elite":palette.size()>8 and palette[8]}
	if palette.size()>10: record.plumage=palette[10]
	preload("res://lineage.gd").complete(record)
	plumage=record.plumage
	depth=spec[1]
	elite=palette.size()>8 and palette[8]
	add_child(tail)
	sheet(self,0,192,73)
	sheet(self,5,48,12)
	sheet(self,1,RAYS[variant]*4,9)
	sheet(self,2,roundi(RAYS[variant]*.61)*4,10)
	sheet(tail,3,96,12)
	add_child(jaw)
	jaw.position=Vector3(.39,-.023,0)
	for part in [7,8,9]:
		sheet(self,part,48,8)
		lips.append(get_child(-1))
	for side in [-1,1]:
		var root=Node3D.new()
		add_child(root)
		root.position=Vector3(.211,-.018,side*width_at(.211)*.95)
		fins.append(root)
		sheet(root,4,60,14)
		root.get_child(0).scale.z=side
		if variant>=2:
			var pelvic=Node3D.new()
			add_child(pelvic)
			pelvic.position=Vector3(.16,-depth*.77,.029*side)
			pelvic.scale.z=side
			sheet(pelvic,10,30,9)
		var g=Node3D.new()
		add_child(g)
		g.position=Vector3(.387,-.014,width_at(.387)*side)
		plates.append(g)
		sheet(g,6,16,24)
		g.get_child(0).scale.z=side
		var orbit=.458 if variant in [2,3,6] else .47 if variant in [0,4,5] else .463
		var eye=Vector3(orbit,.006,side*width_at(orbit)*.882)
		var rim="d4411a" if variant==4 else "97472f" if variant==6 else "977148"
		glass_eye(eye+Vector3(.002,0,.004*side),Vector3(.054,.05,.041)*[1.08,.99,.91,.84,1.12,1.04,.94,1.02,1.06][variant],kind,rim)
		nostril(side)

func regroup(_members,_g): pass

var yaw_speed=0.
var tilt_speed=0.
var wake=Vector3.ZERO
var drive=0.
var pulse=0.
var previous_speed=0.
var fin_turn=0.
var recoil=0.

func aim_at(target,dt,rate):
	var gap=target-position
	var planar=Vector2(gap.x,gap.z).length()
	var turn=angle_difference(heading,atan2(-gap.z,gap.x)) if planar>.035 else 0.
	# Keep the chosen side of a U-turn when a moving target crosses directly behind.
	if absf(turn)>2.85 and yaw_speed*turn<-.35: turn=signf(yaw_speed)*absf(turn)
	var urgency=smoothstep(3.,8.,rate)
	var limit=rate*lerpf(.8,1.08,clampf(HABIT[variant][1]/6.,0.,1.))
	var response=lerpf(9.,17.,urgency)
	var desired=limit*tanh(turn*(1.8+urgency))
	yaw_speed=lerpf(yaw_speed,desired,1.-exp(-dt*response))
	heading+=yaw_speed*dt
	steering=clampf(yaw_speed/3.5,-1.,1.)
	var slope=atan2(gap.y,maxf(planar,.035))
	if station!="上浮换气" and display_time<=0. and not is_instance_valid(meal_target):
		slope=clampf(slope,-.4,.45)
	tilt_speed=lerpf(tilt_speed,clampf((clampf(slope,-1.,1.19)-pitch)*5.,-rate*.72,rate*.72),1.-exp(-dt*10.))
	pitch+=tilt_speed*dt
	return .08+.92*smoothstep(-.41,.93,cos(turn))

func advance_to(dest,dt):
	var delta=dest-position
	var travel=minf(speed*dt,delta.length())
	if travel<.00001: return
	var nose=Vector3(cos(heading)*cos(pitch),sin(pitch),-sin(heading)*cos(pitch))
	var course=delta.normalized()
	# Round the arc while the nose leads. Settle precisely on a nearby waypoint.
	var weight=.63*smoothstep(.12,.62,delta.length())*smoothstep(-.8,.6,nose.dot(course))
	position+=travel*course.lerp(nose,weight).normalized()

func chase_food(dt):
	if station=="沉木伏击":
		flare=.7
		pulse=1.
		station="突袭"
	var target=meal_target.position
	var alignment=aim_at(target,dt,8.)
	speed=move_toward(speed,BURST[variant],dt*14.)
	var center=target-Basis.from_euler(Vector3(0,heading,pitch))*Vector3(.52,.035,0)*scale.x
	advance_to(center,dt*alignment)
	if mouth().distance_to(target)<.46: bite=.16

func gulp(special):
	fullness=minf(1.,fullness+(.52 if special else .3))
	var e=get_meta("record",{})
	e.bond=mini(100,e.get("bond",0)+(7 if special else 2))
	bite=.13
	chewing=1.38
	retreat=.82
	goal=Vector3(clampf(position.x-2.3*cos(heading),-3.,3.),1.24,0.)

# Patrol speed, sculling cadence, shelter preference, boldness, air interval.
const HABIT=[
	[.49,5.7,.44,.67,19.],[.38,4.8,.73,.4,22.],[.68,4.1,.41,.8,17.],
	[.41,3.3,.82,.36,21.],[.56,5.9,.54,.81,18.],[.52,5.2,.58,.65,20.],
	[.31,3.5,.93,.29,24.],[.92,4.7,.11,.86,16.],[.44,4.3,.69,.51,21.]]
var shelter=null
var station=""
var air_limit=0.
var air_pause=0.
var visitor=0.
var watching=false
var pause_until=0.
var visitor_point=Vector3.ZERO

func notice_player(point):
	var near=absf(position.x-point.x)<2. and point.z>1.4 and point.z<4.3
	if near and not watching and time>pause_until and free_to_play() and activity=="":
		attend(get_parent().to_global(point),1.66)
		visitor=time+2.8
		pause_until=time+8.
		var bold=HABIT[variant][3]+get_meta("record",{}).get("bond",0.)*.009
		if bold>.53:
			visitor_point=Vector3(clampf(point.x,-2.8,2.8),clampf(point.y,.9,ceiling-.56),.91)
			flare=.68
		else:
			visitor_point=shelter if shelter!=null else Vector3(domain.x,1.,-.72)
		watching=true
	if not near: watching=false

# Contact time belongs to the fish clock in both the aquarium and the river.
# A sip is independent of the predatory bite / hooked jaw overrides.
var sip_at=-10.
var sip_size=0.
var air_open=0.
const SIP_LENGTH=.66

func sip(water_y):
	if time-sip_at<SIP_LENGTH: return
	sip_at=time
	sip_size=.59+.09*cos(rhythm)
	var lip=mouth()
	preload("res://splash.gd").at(get_parent(),Vector3(lip.x,water_y,lip.z),clampf(.25*scale.x,.075,.42),true)

func breathe(dt):
	if station!="上浮换气":
		station="上浮换气"
		air_limit=time+6.
		goal=Vector3(clampf(position.x+.55*cos(heading),-2.85,2.85),ceiling-.27*scale.x,position.z*.8)
	var dest=goal if bypass.is_zero_approx() else position+bypass
	var depth_left=ceiling-mouth().y
	var braking=smoothstep(.025,.55,depth_left)
	var response=aim_at(dest,dt,2.5+1.5*braking)
	speed=move_toward(speed,(.18+.98*braking)*response,dt*2.5)
	advance_to(dest,dt)
	if mouth().y>=ceiling-.025 or time>air_limit:
		var reached=mouth().y>=ceiling-.025
		if reached:
			sip(ceiling)
			air_pause=time+SIP_LENGTH
		breath_at=time+(HABIT[variant][4]*rng.randf_range(.81,1.23) if reached else 3.)
		station="回潜"
		goal=domain
		patrol=2.7

func swim(dt):
	if servicing or bay>=0:
		super.swim(dt)
		return
	if domain==Vector3.ZERO:
		domain=Vector3(clampf(position.x,-2.5,2.5),1.14,position.z)
	if retreat>0.:
		retreat-=dt
		speed=move_toward(speed,3.4*aim_at(goal,dt,9.),dt*12.)
	elif display_time>0.:
		attend(get_parent().to_global(lure),.19)
		var bond=get_meta("record",{}).get("bond",0.)
		var contact=mouth().distance_to(lure)
		var face=aim_at(lure,dt,6.)
		speed=face*minf(2.2+bond*.023,maxf(0.,contact-(.46 if bond<20 else .11))*5.)
		if contact<.74 and bond>=20:
			flare=1.
			if variant>=4 and contact>.23:
				heading+=dt*4.6*sin(time*3.)
				pitch=move_toward(pitch,.085,dt*.48)
		if contact<.24 and bond>=COMMIT[variant] and bite<=0.:
			bite=.24
			goal=domain
			retreat=.5
		position=position.move_toward(lure-basis*Vector3(.52,.035,0),dt*speed)
		return
	else:
		if time<air_pause:
			var t=time-sip_at
			speed*=exp(-dt*12.)
			yaw_speed*=exp(-dt*10.)
			steering=yaw_speed/3.5
			tilt_speed*=exp(-dt*9.)
			pitch-=.31*smoothstep(.39,.63,t)*dt
			var air_gap=.003+.046*smoothstep(.38,SIP_LENGTH,t)
			position.y+=clampf(ceiling-air_gap-mouth().y,-.36*dt,.26*dt)
			return
		if time>=breath_at:
			breathe(dt)
			return
		if visitor>time:
			goal=visitor_point
			station="观察来客" if goal.z>.8 else "隐蔽观察"
			patrol=.24
		patrol-=dt
		if patrol<=0.:
			patrol=rng.randf_range(2.6,5.3)
			goal=domain+Vector3(rng.randf_range(-1.3,1.3),rng.randf_range(-.16,.78),rng.randf_range(-.38,.38))
			if variant in [0,1,2,3,5]:
				match variant:
					0:
						goal.y=lerpf(1.04,ceiling-.51,rng.randf_range(.16,.59))
						patrol*=.87
					1:
						goal=domain.lerp(goal,.62)
						goal.z=-.63
						patrol+=.98
					2:
						goal.x+=signf(goal.x-position.x)*.67
						goal.y=1.12
					3:
						goal=domain.lerp(goal,.73)
						goal.y=.89
						patrol+=1.8
					5:
						goal.z=.61 if position.z<.0 else -.54
						patrol*=.84
			elif variant==6:
				# Short excursions from a low refuge between ambushes.
				goal=domain.lerp(goal,.42)
				goal.y=.84
				patrol+=2.
			elif variant==7:
				goal=Vector3(-2.66 if position.x>0 else 2.66,ceiling*.65,rng.randf_range(-.65,.65))
				for peer in get_parent().get_children():
					if peer!=self and peer.get("variant")==7 and position.distance_to(peer.position)<2.:
						goal.x=2.66 if cos(peer.heading)>0 else -2.66
						goal.z=clampf(peer.position.z+(.62 if position.z>peer.position.z else -.62),-.86,.86)
						break
			elif variant==4 or variant==8:
				goal=domain.lerp(goal,.65 if variant==4 else .51)
				patrol*=.69 if variant==4 else 1.18
			goal=goal.clamp(Vector3(-2.95,.78,-1.),Vector3(2.95,ceiling-.36,1.))
			station="巡游"
			if shelter!=null and rng.randf()<HABIT[variant][2]:
				goal=shelter
				station="沉木伏击"
				patrol+=3.
			else:
				for other in get_parent().get_children():
					if other==self or not other.has_method("mouth") or other.position.distance_to(domain)>(1.42 if variant==5 else .95): continue
					if variant==7 and other.get("variant")==7: continue
					if rng.randf()>GUARD[variant]: continue
					flare=1.
					goal=other.position
					if other.free_to_play() and not other.spawning:
						other.activity="退让"
						other.remaining=1.28
						other.destination=(other.position+(other.position-position).normalized()*1.55).clamp(Vector3(-3.,.72,-.91),Vector3(3.,ceiling-.38,.91))
					break
		var dest=goal if bypass.is_zero_approx() else position+bypass
		var gap=position.distance_to(dest)
		var settled=gap<.13 or (station=="沉木伏击" and position.distance_to(goal)<.32*scale.x)
		if settled:
			if station=="巡游": station="悬停"
			position.y+=.023*dt*cos(time*1.84+variant)
			pitch=move_toward(pitch,.027*sin(time*1.88+variant)-(.042 if station=="沉木伏击" else .0),dt*1.2)
			yaw_speed*=exp(-dt*9.)
			tilt_speed*=exp(-dt*9.)
			steering=yaw_speed/3.5
		var cycle=.5+.5*sin(time*(1.84*beat_scale)+rhythm)
		var glide=lerpf(.49+.69*cycle*cycle,.97+.09*cycle,.88 if variant==7 else .22)
		if variant in [1,3,6] and gap<.41: glide*=.78
		var brake=smoothstep(.11,.66,gap)
		var cruise=(HABIT[variant][0]*glide+flare*2.)*stride*comfort_speed
		speed=move_toward(speed,0. if settled else cruise*(.29+.71*brake)*aim_at(dest,dt,3.),dt*(1.52+flare*2.))
	advance_to(goal if bypass.is_zero_approx() or retreat>0 else position+bypass,dt)
	position.y=clampf(position.y,.65,ceiling-.18)

func _process(delta):
	var before=heading
	super._process(delta)
	var dt=clampf(delta,.0001,.05)
	# Cascaded yaw response along the spine; larger, slower forms carry more lag.
	var angular=clampf(angle_difference(before,heading)/dt,-7.,7.)
	if courting: angular=clampf(steering*2.6,-4.,4.)
	var delay=lerpf(.136,.084,smoothstep(3.,6.,HABIT[variant][1]))/beat_scale
	var blend=1.-exp(-dt/delay)
	wake.x=lerpf(wake.x,angular,blend)
	wake.y=lerpf(wake.y,wake.x,blend)
	wake.z=lerpf(wake.z,wake.y,blend)
	fin_turn=lerpf(fin_turn,clampf(angular*.34,-1.,1.),1.-exp(-dt*12.))
	var accel=(speed-previous_speed)/dt
	previous_speed=speed
	recoil=lerpf(recoil,clampf(-accel*.24,0.,1.),1.-exp(-dt*7.))
	pulse=maxf(pulse-dt*2.8,clampf(accel*.13,0.,1.))
	var bend=Vector3(wake.x*.82,wake.x*.67+wake.y*1.34,wake.y*.9+wake.z*2.5)*delay
	bend=bend.clamp(Vector3.ONE*-1.48,Vector3.ONE*1.48)
	var propulsion=.075+.56*smoothstep(.02,.96,speed)+.25*absf(fin_turn)+.51*pulse
	drive=lerpf(drive,minf(1.16,propulsion),1.-exp(-dt*(13. if propulsion>drive else 5.)))
	rotation.x=lean*.46+fin_turn*.105+.018*drive*sin(phase-.7)
	display_time=maxf(0.,display_time-delta)
	spread=move_toward(spread,flare,delta*(5. if variant==6 else 8.))
	flare=maxf(0.,flare-delta*(.78 if variant>=4 else 1.35))
	var show_fin=spread
	if speed<.12 and not courting: effort*=.48
	fullness=move_toward(fullness,0.,delta/110.)
	stroke+=delta*(HABIT[variant][1]+minf(speed,2.)*2.7+show_fin*1.4)
	rotation.y+=.13*show_fin*sin(stroke*.66)+.046*effort*sin(phase*.78)
	rotation.z+=.038*show_fin*cos(stroke*.66)
	if bite>0. and courting and bite<=delta: jaw.rotation.z=0.
	bite=maxf(0.,bite-delta)
	var sip_time=time-sip_at
	var intake=sip_size*smoothstep(-.15,.21,sip_time)*(1.-smoothstep(.28,.56,sip_time))
	var ready=station=="上浮换气" and not courting and not is_instance_valid(meal_target)
	var preopen=.17*(1.-smoothstep(.021,.18,ceiling-mouth().y)) if ready else 0.
	var was_open=air_open>.001
	air_open=lerpf(air_open,maxf(intake,preopen),1.-exp(-dt*24.))
	var release=.16*smoothstep(.19,.4,sip_time)*(1.-smoothstep(.42,.78,sip_time))
	for i in 2:
		plates[i].rotation.y=(2*i-1)*(release+.048*sin(time*5.)+show_fin*(.71 if variant==6 else .54))
		var beat=stroke+.22*sin(stroke)+(.16+.78*(1.-smoothstep(.09,.52,speed)))*i+steering*(2*i-1)*.6
		var scull=1.-.65*smoothstep(.42,2.,speed)
		var side=2*i-1
		var pivot=-side*fin_turn
		fins[i].rotation.y=side*(.27+scull*(.36+.32*sin(beat))+.34*show_fin+.26*recoil+.24*pivot)
		fins[i].rotation.z=.38+.29*cos(beat)*scull+.15*pivot
		fins[i].rotation.x=(2*i-1)*.43*sin(beat+.81)
		fins[i].scale.y=.81+.19*cos(beat+.92)+.09*pivot
		fins[i].scale.x=1.-.14*sin(beat+.74)*scull+.048*recoil
	if not courting or bite>0. or air_open>.001 or was_open:
		jaw.rotation.z=-.34*maxf(air_open,smoothstep(0.,.13,bite))-.08*show_fin
	gape_pose(maxf(air_open,smoothstep(0.,.15,bite)))
	for mat in skins:
		mat.set_shader_parameter("spine",bend)
		mat.set_shader_parameter("power",drive)
		mat.set_shader_parameter("flare",show_fin)
		mat.set_shader_parameter("belly",fullness)
		mat.set_shader_parameter("stroke",stroke)

func gape_pose(open):
	for n in nares:
		n.rotation.z=.14*sin(stroke*.76)+.22*open
		n.position.x=.534-.033*open
		n.position.y=.001+.048*open
	for mat in skins:
		mat.set_shader_parameter("gape",open)
