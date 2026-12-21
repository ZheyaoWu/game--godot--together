extends "res://guppy.gd"
var spec
var kind:int
var depth:float
var kick=0.
var interval=.53
var school_dir=Vector3.RIGHT
var yaw_rate=0.
var spacing=Vector3.ZERO
var pace=1.
var goby=false
var body=SurfaceTool.new()

func _ready():
	rng.randomize()
	goby=kind in [15,16]
	var breadth=1.01 if goby else .64
	depth=spec[1]*(1.07 if female else 1.)*(.86 if subadult else 1.)
	scale=Vector3.ONE*.75
	kick=rng.randf()
	phase=rng.randf()*TAU
	body.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 36:
		for j in 24:
			for corner in [0,1,2,1,3,2]:
				var x=lerpf(-.6,.55,(i+(corner>>1))/36.)
				var a=(j+corner%2)*TAU/24.
				var h=profile(x)
				var slope=(profile(x+.001)-profile(x-.001))*500.
				body.set_normal(Vector3(-slope,cos(a),sin(a)/breadth).normalized())
				body.add_vertex(Vector3(x,h*cos(a),h*.64*sin(a)))
	attach(body,0,self)
	for side in [-1,1]:
		oval(self,Vector3(.52,-.008,side*.021),Vector3(.078,.009,.038),"4d4441")
		var iris="ffcb43" if kind==12 else "e34023" if kind in [4,7,8,10,13] else "ddc98c"
		var pos=Vector3(.391,.013,side*profile(.391)*.63) if kind==12 else Vector3(.354,.081,side*profile(.354)*.82) if goby else Vector3(.398,.022,side*profile(.398)*.62)
		for part in [[.135,iris,0.],[.097,"091424",.014],[.031,"ffffff",.032]]:
			var p=pos+Vector3(0,0,side*part[2])
			if part[0]<.05: p+=Vector3(.018,.021,0)
			oval(self,p,Vector3(1,1,.36)*part[0],part[1])
		var fin=Node3D.new()
		add_child(fin)
		fin.position=Vector3(.25,-depth*.23,side*depth*.55)
		fins.append(fin)
		fan(fin,4,0.,-.34 if goby else -.23,.112 if goby else .068)
	add_child(tail)
	tail.position=Vector3(-.59,0,0)
	fan(tail,1,0.,-.46,spec[3])
	if goby:
		fan(self,2,.176,-.297,spec[4])
		fan(self,2,-.076,-.51,spec[4]*.72)
	else:
		fan(self,2,spec[2],-.36,spec[4])
	fan(self,3,.003 if kind!=6 else .11,-.51,-spec[5]*(1.32 if kind==14 and not female else 1.))
	if kind<14: fan(self,5,-.392,-.096,.056)
	fan(self,6,.18,-.158,-.082)
	choose_goal()

func profile(x):
	var u=clampf((x+.6)/1.15,0.,1.)
	var peak=(spec[2]+.6)/1.15
	if u<peak:
		return .048+(depth-.048)*smoothstep(.005,peak,u)
	return .012+(depth-.012)*pow(maxf(0.,cos(PI*.5*(u-peak)/(1.-peak))),.74)

func attach(st,part,parent):
	var mesh=MeshInstance3D.new()
	mesh.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://tetra.gdshader")
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("display_male",not female and not subadult)
	mat.set_shader_parameter("part",part)
	mat.set_shader_parameter("depth",depth)
	mat.set_shader_parameter("pale",.74 if subadult else 1.)
	mesh.material_override=mat
	parent.add_child(mesh)
	skins.append(mat)

func fan(parent,part,root,span,h):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var veil=kind==9 and not female and not subadult
	for i in 24:
		for j in 8:
			for k in [0,1,2,1,3,2]:
				var v=(i+k%2)/24.
				var u=(j+(k>>1))/8.
				var t=2.*v-1.
				var p=Vector3.ZERO
				if part==1:
					var fork=.52+.57*pow(absf(t),1.28)-.12*pow(t*t,8.)
					if goby: fork=.86-.34*t*t
					if kind==3: fork+=.095*exp(-t*t*62.)
					if kind in [5,6,10]: fork+=.13*(1.-absf(t))
					if veil: fork+=.59*exp(-t*t*21.)+.044*sin(17.*t)
					p=Vector3(span*u*fork,t*lerpf(.044,h,u),.015*u*sin(t*12.))
				elif part==4:
					p=Vector3(span*u*(1.-.35*t*t),u*(h*t-.046),0)
				else:
					var x=root+span*v*(.8 if part!=3 else .69)
					var lift=pow(maxf(0.,sin(PI*v)),.62)*h*(1.26-.79*v)
					var trail=.146 if part==2 else .085
					if veil and part in [2,3]:
						trail+=.43*(1.-v)
						lift*=1.24
					if part==5: trail=.036
					if part==3 and kind==6: trail=.175
					trail*=pow(sin(PI*v) if v<1. else 0.,.52)
					p=Vector3(x-u*trail,sign(h)*(profile(x)-.012)+u*lift,0)
				st.set_uv(Vector2(u,v))
				st.set_normal(Vector3.BACK)
				st.add_vertex(p)
	attach(st,part,parent)

func pregnancy(_t): pass

func regroup():
	var center=Vector3.ZERO
	var align=Vector3.ZERO
	var repel=Vector3.ZERO
	var total=0.
	var brake=0.
	var forward=Vector3(cos(heading),0,-sin(heading))
	for f in get_parent().get_children():
		if f==self or not f is Node3D or f.get_script()!=get_script() or f.kind!=kind or not f.visible or f.courting or f.activity!="": continue
		var delta=f.position-position
		var dist=delta.length()
		var lane=delta.dot(forward)
		var space=maxf(.38,scale.x*(1.03+.93*absf(lane)/maxf(.01,dist)))
		var w=1./(.35+dist*dist)
		center+=delta*w
		align+=Vector3(cos(f.heading),0,-sin(f.heading))*w
		total+=w
		if dist<space:
			var closeness=1.-dist/space
			repel-=delta.normalized()*closeness
			if lane>0.: brake=maxf(brake,closeness)
	spacing=repel.limit_length(.7)
	pace=1.-.74*brake
	var wish=(goal-position).normalized()
	if total>0:
		var cohesion=center/total
		var pull=align/total+cohesion*.43
		wish=wish.lerp(pull,minf(.97,spec[6]*[.78,.92,1.16,.55,1.12,.88][nature]))+repel*1.22
	var edge=smoothstep(1.85,2.92,absf(position.x))
	wish.x=lerpf(wish.x,-sign(position.x),edge)
	wish.z=wish.z*.52-position.z*.54
	if edge>.42 and absf(wish.z)<.22: wish.z=.32 if position.z<0 else -.32
	wish.y+=.23*(1.85-position.y)
	if goby: wish.y=clampf((.86-position.y)*1.4,-1.,.12)
	school_dir=wish.normalized()

func swim(dt):
	if servicing or bay>=0:
		super.swim(dt)
		return
	age+=dt
	kick+=dt
	if kick>=interval:
		if age>5. or position.distance_to(goal)<.48: choose_goal()
		regroup()
		kick=0.
		interval=rng.randf_range(.39,.68)*(1.22 if kind in [6,9,10] else 1.)
	var pulse=pow(maxf(0.,sin(PI*minf(1.,kick/interval*2.9))),2.)
	var angle=angle_difference(heading,atan2(-school_dir.z,school_dir.x))
	yaw_rate=lerpf(yaw_rate,clampf(angle*4.,-4.3,4.3),1.-exp(-dt*9.))
	heading+=yaw_rate*dt
	steering=yaw_rate*.24
	pitch=lerpf(pitch,clampf(school_dir.y,-.25,.25),1.-exp(-dt*5.))
	speed=lerpf(speed,comfort_speed*stride*[1.,.94,1.07,1.28,1.03,1.15,.76,.91,1.08,.85,.82,1.2,1.09,.93,1.32,.56,.51][kind]*pace*(.21+1.38*pulse)*maxf(.18,cos(angle)),1.-exp(-dt*(16. if pulse>.1 else 4.)))
	position+=Vector3(cos(heading),pitch,-sin(heading))*speed*dt
	position+=spacing*dt*.68
	if detour>position.y: position.y=move_toward(position.y,detour,.52*dt)
	else: detour=0.
	position=position.clamp(Vector3(-3.1,.8,-.72),Vector3(3.1,ceiling-.49,.72))

func _process(delta):
	super._process(delta)
	var fold=smoothstep(.31,1.,speed)
	for i in 2:
		fins[i].rotation.y=(2*i-1)*(.81-.72*fold)
		fins[i].rotation.z=.07
	for skin in skins: skin.set_shader_parameter("fold",fold)
