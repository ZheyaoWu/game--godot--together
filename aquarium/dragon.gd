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

func profile(x):
	var h=depth*lerpf(.46,1.,smoothstep(-.64,.02,x))
	h*=1.-.39*smoothstep(.25,.54,x)
	if variant>=4:
		var skull=smoothstep(.19,.46,x)
		h=lerpf(h,depth*(.73 if variant==6 else .69),skull)
		return h*sqrt(maxf(0.,1.-pow(maxf(0.,(x-.396)/.159),3.3)))
	return h*sqrt(maxf(0.,1.-pow(maxf(0.,(x-.44)/.115),2)))

func point(part,u,v):
	var x=lerpf(-.65,.555,u)
	if part==0:
		var w=profile(x)*lerpf(.55,WIDTH[variant],smoothstep(-.36,.39,x))
		return Vector3(x,profile(x)*sin(TAU*v),w*cos(TAU*v))
	if part==6:
		var a=(v-.5)*2.48
		return Vector3(-u*(.06+.115*cos(a)),depth*.67*sin(a),(.009+.037*u)*cos(a)-.038*pow(sin(a),2))
	if part==5:
		# Curved inner mouth, stretched between the skull and the moving jaw.
		var a=TAU*u
		return Vector3(.41+.145*v*(1.-.56*sin(a)*sin(a)),cos(a)*v,.08*sin(a)*v)
	if part in [1,2]:
		x=lerpf(-.61,.235 if part==1 else -.062,u)
		var h=spec[part+3]*pow(maxf(0.,sin(PI*u)),.23 if variant>=4 else .38)*(1.-(.012 if variant>=4 else .04)*cos(TAU*u*RAYS[variant]))
		if part==1 and female: h*=.87
		if variant>=4:
			if part==1: h*=plumage.sail*(1.+.09*sin(PI*u*1.7))
			else: h*=sqrt(plumage.fan)
		elif elite: h*=1.24
		return Vector3(x-(.057 if variant>=4 else .108)*v,(profile(x)*.84+h*v)*(1 if part==1 else -1),.007*sin(PI*v))
	var a=(u-.5)*1.56
	if part==3:
		if variant>=4:
			return Vector3(-.61-v*(.221+.189*cos(a*2.07))+.035*pow(absf(a/.78),5.)*v,lerpf(sin(a)*.073,sin(a*2.07)*spec[3]*.94*plumage.fan,v)+.028*sin(a*2.07)*sin(v*PI),0.)
		return Vector3(-.61-(.464 if elite else .414)*v*cos(a),sin(a)*lerpf(.073,spec[3]*1.31,v),0)
	if variant>=4: return Vector3(-.234*v*cos(a),.161*v*sin(a),.024*sin(v*PI))
	return Vector3(-.208*v*cos(a),.119*v*sin(a),0)

func sheet(parent,part,m,n):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in m+1:
		for j in n+1:
			var u=float(i)/m
			var v=float(j)/n
			st.set_uv(Vector2(u,v))
			st.add_vertex(point(part,u,v))
			if i*j>0:
				var k=i*(n+1)+j
				for a in [k-n-2,k-n-1,k,k,k-1,k-n-2]: st.add_index(a)
	st.generate_normals()
	var obj=MeshInstance3D.new()
	obj.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://dragon.gdshader")
	mat.set_shader_parameter("part",part)
	mat.set_shader_parameter("species",variant)
	mat.set_shader_parameter("royal",elite)
	if variant>=4:
		mat.set_shader_parameter("markings",Vector4(plumage.density,plumage.order,plumage.pattern,plumage.patch))
		mat.set_shader_parameter("rays",float(RAYS[variant]))
	skins.append(mat)
	obj.material_override=mat
	parent.add_child(obj)

func _ready():
	rng.randomize()
	phase=rng.randf()*TAU
	breath_at=rng.randf_range(6.,16.)
	variant=kind-19
	if variant>=4:
		plumage=palette[10] if palette.size()>10 else preload("res://lineage.gd").traits({"id":kind+16})
	depth=spec[1]
	elite=palette.size()>8 and palette[8]
	add_child(tail)
	sheet(self,0,88 if variant>=4 else 62,36 if variant>=4 else 28)
	sheet(self,5,44,8)
	sheet(self,1,RAYS[variant]*4 if variant>=4 else 96,7)
	sheet(self,2,68,4)
	sheet(tail,3,44,8)
	add_child(jaw)
	jaw.position=Vector3(.39,-.019,0)
	Form.oval(jaw,Vector3(.084,-.016,0),Vector3(.193,.054,.132),"6a787a" if variant>=4 else "c8b894")
	for side in [-1,1]:
		var root=Node3D.new()
		add_child(root)
		root.position=Vector3(.205,-.018,side*depth*.84)
		fins.append(root)
		sheet(root,4,48,9)
		if variant>=2:
			Form.oval(self,Vector3(.089,-depth,.046*side),Vector3(.144,.018,.05),"ab8753").rotation.z=.33
		var g=Node3D.new()
		add_child(g)
		g.position=Vector3(.389,0,depth*.78*side)
		plates.append(g)
		if variant>=4:
			g.position.z=depth*side*(WIDTH[variant]-.125)
			g.scale.z=side
			sheet(g,6,12,24)
		else:
			Form.oval(g,Vector3(-.077,0,0),Vector3(.172,depth*1.46,.052),palette[4],.32)
			for j in 7:
				Form.oval(g,Vector3(-.14+j*.018,.026*sin(j*2.),.025*side),Vector3(.012,.008,.005),palette[5])
		var eye=Vector3(.451,.037,side*profile(.451)*[.95,.93,1.,1.08,.96,1.01,1.08,.73,.98][variant])
		Form.oval(self,eye,Vector3(.071,.068,.038),"241919")
		Form.oval(self,eye+Vector3(0,0,.009*side),Vector3(.059,.056,.029),"ff5220" if variant==4 else "d9bba4" if variant==8 else "f7b850",.27)
		Form.oval(self,eye+Vector3(.004,0,.017*side),Vector3(.042,.043,.019),"090f16")
		Form.oval(self,eye+Vector3(.012,.012,.026*side),Vector3.ONE*.012,"ffffff")
		if variant<4: lips.append(Form.bar(self,Vector3(.398,-.029,eye.z),Vector3(.555,-.003,side*.026),.005,"261a17"))
		nares.append(Form.oval(self,Vector3(.521,.023,.051*side),Vector3(.014,.012,.011),"322c22"))

func regroup(_members,_g): pass

func aim_at(target,dt,rate):
	var gap=target-position
	var delta_yaw=angle_difference(heading,atan2(-gap.z,gap.x))
	steering=lerpf(steering,clampf(delta_yaw,-1.,1.),minf(dt*8.,1.))
	heading+=clampf(delta_yaw,-rate*dt,rate*dt)
	pitch=move_toward(pitch,clampf(atan2(gap.y,Vector2(gap.x,gap.z).length()),-1.,1.19),dt*rate*.72)
	return maxf(.03,cos(delta_yaw))

func chase_food(dt):
	var target=meal_target.position
	var alignment=aim_at(target,dt,8.)
	speed=move_toward(speed,BURST[variant],dt*14.)
	var center=target-Basis.from_euler(Vector3(0,heading,pitch))*Vector3(.52,.035,0)*scale.x
	position=position.move_toward(center,alignment*speed*dt)
	if mouth().distance_to(target)<.46: bite=.16

func gulp(special):
	var e=get_meta("record",{})
	e.bond=mini(100,e.get("bond",0)+(7 if special else 2))
	bite=.13
	chewing=1.38
	retreat=.82
	goal=Vector3(clampf(position.x-2.3*cos(heading),-3.,3.),1.24,0.)

func swim(dt):
	if servicing or bay>=0:
		super.swim(dt)
		return
	if domain==Vector3.ZERO:
		domain=Vector3(clampf(position.x,-2.5,2.5),1.14,position.z)
	if retreat>0.:
		retreat-=dt
		speed=3.4*aim_at(goal,dt,9.)
	elif display_time>0.:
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
		patrol-=dt
		if patrol<=0.:
			patrol=rng.randf_range(2.6,5.3)
			goal=domain+Vector3(rng.randf_range(-1.3,1.3),rng.randf_range(-.16,.78),rng.randf_range(-.38,.38))
			if variant==6:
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
			goal.x=clampf(goal.x,-2.95,2.95)
			if time>breath_at:
				goal=position+Vector3(.72*cos(heading),0.,-.72*sin(heading))
				goal.y=ceiling-.42*scale.x
				goal.x=clampf(goal.x,-2.98,2.98)
				patrol=5.
				breath_at=time+rng.randf_range(14.,26.)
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
		if gap<.13:
			pitch=move_toward(pitch,0.,dt*1.8)
			steering=move_toward(steering,0.,dt*2.)
		speed=move_toward(speed,0. if gap<.13 else ((.88 if variant==7 else .55)+flare*2.)*stride*comfort_speed*aim_at(dest,dt,3.),dt*2.)
	position=position.move_toward(goal if bypass.is_zero_approx() or retreat>0 else position+bypass,dt*speed)
	position.y=clampf(position.y,.65,ceiling-.18)

func _process(delta):
	super._process(delta)
	display_time=maxf(0.,display_time-delta)
	spread=move_toward(spread,flare,delta*(5. if variant==6 else 8.))
	flare=maxf(0.,flare-delta*(.78 if variant>=4 else 1.35))
	var show_fin=spread if variant>=4 else flare
	if bite>0. and courting and bite<=delta: jaw.rotation.z=0.
	bite=maxf(0.,bite-delta)
	for i in 2:
		plates[i].rotation.y=(2*i-1)*(.048*sin(time*5.)+show_fin*(.71 if variant==6 else .54))
		if variant>=4:
			fins[i].rotation.y=(2*i-1)*(.43+.19*sin(phase+i*.3)+.36*show_fin)
			fins[i].rotation.z+=.31
		else: fins[i].rotation.y+=(2*i-1)*show_fin*.53
	if not courting or bite>0.: jaw.rotation.z=-.34*smoothstep(0.,.13,bite)-.08*show_fin
	gape_pose(smoothstep(0.,.15,bite))
	for mat in skins:
		mat.set_shader_parameter("flare",show_fin)
		mat.set_shader_parameter("gape",smoothstep(0.,.15,bite))

func gape_pose(open):
	for n in nares:
		n.position.x=.521-.033*open
		n.position.y=.023+.046*open
	if variant>=4:
		jaw.get_child(0).scale=Vector3(.171,.04,.128)
		jaw.get_child(0).position=Vector3(.073,-.013-.025*open,0.)
		return
	jaw.get_child(0).scale=Vector3(.193,.054-.028*open,.132)
	jaw.get_child(0).position.y=-.016-.025*open
