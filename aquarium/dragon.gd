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

func profile(x):
	var h=depth*lerpf(.46,1.,smoothstep(-.64,.02,x))
	h*=1.-.39*smoothstep(.25,.54,x)
	return h*sqrt(maxf(0.,1.-pow(maxf(0.,(x-.44)/.115),2)))

func point(part,u,v):
	var x=lerpf(-.65,.555,u)
	if part==0:
		var w=profile(x)*lerpf(.55,[1.03,.99,1.08,1.18][variant],smoothstep(-.36,.39,x))
		return Vector3(x,profile(x)*sin(TAU*v),w*cos(TAU*v))
	if part==5:
		# Curved inner mouth, stretched between the skull and the moving jaw.
		var a=TAU*u
		return Vector3(.41+.145*v*(1.-.56*sin(a)*sin(a)),cos(a)*v,.08*sin(a)*v)
	if part in [1,2]:
		x=lerpf(-.61,.235 if part==1 else -.062,u)
		var h=spec[part+3]*pow(maxf(0.,sin(PI*u)),.38)*(1.-.04*cos(TAU*u*39.))
		if part==1 and female: h*=.87
		if elite: h*=1.24
		return Vector3(x-.108*v,(profile(x)*.84+h*v)*(1 if part==1 else -1),.007*sin(PI*v))
	var a=(u-.5)*1.56
	if part==3:
		return Vector3(-.61-(.464 if elite else .414)*v*cos(a),sin(a)*lerpf(.073,spec[3]*1.31,v),0)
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
	skins.append(mat)
	obj.material_override=mat
	parent.add_child(obj)

func _ready():
	rng.randomize()
	phase=rng.randf()*TAU
	breath_at=rng.randf_range(6.,16.)
	variant=kind-19
	depth=spec[1]
	elite=palette.size()>8 and palette[8]
	add_child(tail)
	sheet(self,0,62,28)
	sheet(self,5,44,8)
	sheet(self,1,96,5)
	sheet(self,2,68,4)
	sheet(tail,3,44,8)
	add_child(jaw)
	jaw.position=Vector3(.39,-.019,0)
	Form.oval(jaw,Vector3(.084,-.016,0),Vector3(.193,.054,.132),"c8b894")
	for side in [-1,1]:
		var root=Node3D.new()
		add_child(root)
		root.position=Vector3(.205,-.018,side*depth*.84)
		fins.append(root)
		sheet(root,4,32,7)
		if variant>=2:
			Form.oval(self,Vector3(.089,-depth,.046*side),Vector3(.144,.018,.05),"ab8753").rotation.z=.33
		var g=Node3D.new()
		add_child(g)
		g.position=Vector3(.389,0,depth*.78*side)
		plates.append(g)
		Form.oval(g,Vector3(-.077,0,0),Vector3(.172,depth*1.46,.052),palette[4],.32)
		for j in 7:
			Form.oval(g,Vector3(-.14+j*.018,.026*sin(j*2.),.025*side),Vector3(.012,.008,.005),palette[5])
		var eye=Vector3(.451,.037,side*profile(.451)*[.95,.93,1.,1.08][variant])
		Form.oval(self,eye,Vector3(.071,.068,.038),"241919")
		Form.oval(self,eye+Vector3(0,0,.009*side),Vector3(.059,.056,.029),"f7b850",.27)
		Form.oval(self,eye+Vector3(.004,0,.017*side),Vector3(.042,.043,.019),"090f16")
		Form.oval(self,eye+Vector3(.012,.012,.026*side),Vector3.ONE*.012,"ffffff")
		lips.append(Form.bar(self,Vector3(.398,-.029,eye.z),Vector3(.555,-.003,side*.026),.005,"261a17"))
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
	speed=move_toward(speed,[4.7,5.3,6.5,7.][variant],dt*14.)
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
		if contact<.74 and bond>=20: flare=1.
		if contact<.24 and bond>=[54,44,36,41][variant] and bite<=0.:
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
			goal.x=clampf(goal.x,-2.95,2.95)
			if time>breath_at:
				goal=position+Vector3(.72*cos(heading),0.,-.72*sin(heading))
				goal.y=ceiling-.42*scale.x
				goal.x=clampf(goal.x,-2.98,2.98)
				patrol=5.
				breath_at=time+rng.randf_range(14.,26.)
			else:
				for other in get_parent().get_children():
					if other==self or not other.has_method("mouth") or other.position.distance_to(domain)>.95: continue
					if rng.randf()>[.37,.69,.83,.74][variant]: continue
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
		speed=move_toward(speed,0. if gap<.13 else (.55+flare*2.)*stride*comfort_speed*aim_at(dest,dt,3.),dt*2.)
	position=position.move_toward(goal if bypass.is_zero_approx() or retreat>0 else position+bypass,dt*speed)
	position.y=clampf(position.y,.65,ceiling-.18)

func _process(delta):
	super._process(delta)
	display_time=maxf(0.,display_time-delta)
	flare=maxf(0.,flare-delta*1.35)
	if bite>0. and courting and bite<=delta: jaw.rotation.z=0.
	bite=maxf(0.,bite-delta)
	for i in 2:
		plates[i].rotation.y=(2*i-1)*(.048*sin(time*5.)+flare*.54)
		fins[i].rotation.y+=(2*i-1)*flare*.53
	if not courting or bite>0.: jaw.rotation.z=-.34*smoothstep(0.,.13,bite)-.04*flare
	gape_pose(smoothstep(0.,.15,bite))
	for mat in skins:
		mat.set_shader_parameter("flare",flare)
		mat.set_shader_parameter("gape",smoothstep(0.,.15,bite))

func gape_pose(open):
	for n in nares:
		n.position.x=.521-.033*open
		n.position.y=.023+.046*open
	jaw.get_child(0).scale=Vector3(.193,.054-.028*open,.132)
	jaw.get_child(0).position.y=-.016-.025*open
