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
var delay=0.
var follow_id=0
var notice=0.
var search_left=0.
var search_point=Vector3.ZERO
# Kick cycle, turn speed and banking by species (SHAPE order).
const GAIT=[
	[.46,8.4,.12],[.51,7.7,.11],[.42,8.7,.13],[.39,8.9,.15],
	[.52,7.1,.12],[.36,9.3,.14],[.78,4.6,.19],[.59,6.1,.16],
	[.5,6.8,.14],[.69,4.9,.21],[.72,5.1,.2],[.4,8.2,.12],
	[.45,8.1,.13],[.64,5.8,.18]
]
var rhythm=0.
var surge=0.
var elite=false
var lips=[]
var jaw=Node3D.new()
# Share only immutable vertex buffers. Each fish has its own animated material.
static var shapes={}

func _ready():
	rng.randomize()
	elite=palette.size()>8 and palette[8]
	goby=kind in [15,16]
	var breadth=1.01 if goby else .64
	depth=spec[1]*(1.07 if female else 1.)*(.86 if subadult else 1.)
	scale=Vector3.ONE*.75
	kick=rng.randf()
	phase=rng.randf()*TAU
	rhythm=phase
	var key=[kind,depth,0]
	if not shapes.has(key):
		var body=SurfaceTool.new()
		body.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Four samples per scale. Even row counts close the staggered seam.
		var rings=112 if kind<14 else 88
		var slices=(80 if depth>.23 else 64) if kind<14 else 48
		for i in rings+1:
			var x=lerpf(-.63,.55,float(i)/rings)
			var h=profile(x)
			var slope=(profile(x+.001)-profile(x-.001))*500.
			var snout=smoothstep(.38,.55,x)*(.046 if kind in [18,43] else -.025 if kind in [17,45] else 0.)
			for j in slices+1:
				var a=j*TAU/slices
				var ridge=relief(x,i,j)
				var radius=h*(1.+.032*ridge.x)
				var normal=Vector3(-slope+ridge.y,cos(a),sin(a)/breadth)
				if kind<14:
					var y=h*cos(a)/depth
					var seam=x-.292+.052*cos(y*3.)
					var flap=(1.-smoothstep(.46,.71,absf(y)))*smoothstep(.16,.215,x)
					var crest=exp(-pow((seam-.013)/.017,2.))*flap
					radius+=h*ridge.x*(.023 if kind in [9,10] else .011)+.008*crest
					normal.x+=.36*crest*clampf((seam-.013)*90.,-1.,1.)
					body.set_uv2(Vector2(i*.25,j*.25))
				body.set_normal(normal.normalized())
				body.set_uv(Vector2(cos(a),sin(a)))
				body.add_vertex(Vector3(x,radius*cos(a)+snout,radius*.64*sin(a)))
				if i*j:
					var k=i*(slices+1)+j
					var prev=k-1-slices
					for index in [prev-1,prev,k-1,prev,k,k-1]: body.add_index(index)
		shapes[key]=body.commit()
	attach(shapes[key],0,self)
	add_child(jaw)
	jaw.position=Vector3(.45,.047 if kind in [18,43] else -.025 if kind in [17,45] else 0.,0.)
	oval(jaw,Vector3(.062,-.013,0),Vector3(.096,.021,.067),"cfab75" if kind==17 else "a5b5bd").rotation.z=.28 if kind==18 else 0.
	for side in [-1,1]:
		if kind==17:
			for j in 2:
				var root=Vector3(.025+j*.043,-.014,side*.036)
				for i in 5:
					var t=(i+1.)/5.
					var tip=Vector3(.025+j*.043-(.027+.013*j)*t*t,-.014-(.094-.037*j)*t,side*(.036+.03*sin(t*1.8)))
					preload("res://field_models.gd").bar(jaw,root,tip,.007-.004*t,"af8344",.006-.004*t)
					root=tip
		lips.append(oval(self,jaw.position+Vector3(.07,0,side*.021),Vector3(.078,.009,.038),"4d4441"))
		var iris="ce4426" if kind==42 else "ffcb43" if kind==12 else "e34023" if kind in [4,7,8,10,13] else "ddc98c"
		var pos=Vector3(.391,.013,side*profile(.391)*.63) if kind==12 else Vector3(.354,.081,side*profile(.354)*.82) if goby else Vector3(.398,.022,side*profile(.398)*.62)
		var eye=glass_eye(pos,Vector3(.123,.123,.069)*(.69 if kind>=17 else 1.),kind,iris)
		if elite:
			eye.mesh.radial_segments=28
			eye.mesh.rings=14
		var fin=Node3D.new()
		add_child(fin)
		fin.position=Vector3(.25,-depth*.23,side*depth*.59)
		fins.append(fin)
		fan(fin,4,0.,-.34 if goby else -.23,.112 if goby else .068)
	add_child(tail)
	tail.position=Vector3(-.59,0,0)
	fan(tail,1,0.,-.51 if elite else -.46,spec[3]*(1.13 if elite else 1.))
	if goby:
		fan(self,2,.176,-.297,spec[4])
		fan(self,2,-.076,-.51,spec[4]*.72)
	else:
		fan(self,2,spec[2],-.62 if kind==17 else -.36,spec[4]*(1.22 if elite else 1.))
	fan(self,3,.003 if kind!=6 else .11,-.51,-spec[5]*(1.32 if kind==14 and not female else 1.))
	if kind<14 or kind==44: fan(self,5,-.392,-.074,.043)
	fan(self,6,.18,-.158,-.082)
	choose_goal()

func profile(x):
	var u=clampf((x+.6)/1.15,0.,1.)
	var peak=(spec[2]+.6)/1.15
	if u<peak:
		return (.046+(depth-.046)*smoothstep(.005,peak,u))*sqrt(maxf(0.,1.-pow(maxf(0.,(-x-.57)/.06),2.)))
	return .012+(depth-.012)*pow(maxf(0.,cos(PI*.5*(u-peak)/(1.-peak))),.74)

func attach(st,part,parent):
	var mesh=MeshInstance3D.new()
	mesh.mesh=st
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://tetra.gdshader")
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("elite",elite)
	mat.set_shader_parameter("display_male",not female and not subadult)
	mat.set_shader_parameter("part",part)
	mat.set_shader_parameter("depth",depth)
	mat.set_shader_parameter("pale",.74 if subadult else 1.)
	mesh.material_override=mat
	parent.add_child(mesh)
	skins.append(mat)

func fan(parent,part,root,span,h):
	var veil=kind==9 and not female and not subadult
	var key=[kind,depth,part,root,span,h,veil]
	if shapes.has(key):
		attach(shapes[key],part,parent)
		return
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lanes=40 if part==1 else 24
	for i in lanes:
		for j in 8:
			for k in [0,1,2,1,3,2]:
				var v=float(i+k%2)/lanes
				var u=(j+(k>>1))/8.
				var t=2.*v-1.
				var p=Vector3.ZERO
				if part==1:
					var fork=.48+.65*pow(t*t,.82)-.19*pow(t*t,9.)
					if kind<14 or kind>=40:
						var notch=.59 if kind in [5,6,10,13] else .51
						fork=notch+(.55 if kind==3 else .48)*pow(t*t,.68)-.14*pow(t*t,7.)
					if goby: fork=.86-.34*t*t
					if kind==3: fork+=.065*exp(-t*t*38.)
					if kind in [5,6,10]: fork+=.049*(1.-absf(t))
					if veil: fork+=.49*exp(-t*t*15.)+.17*exp(-t*t*102.)+.024*cos(43.*t)
					p=Vector3(.058*(1.-u)+span*u*fork,t*lerpf(.033,h,.68*u+.32*u*u),.012*u*sin(t*12.)+.003*u*sin(t*53.))
				elif part==4:
					var cup=(.015+.012*float(goby))*sin(PI*u)
					p=Vector3(span*u*(1.-.32*t*t),u*(h*t-.046),cup+.003*u*cos(v*TAU*10.))
				else:
					var x=root+span*v*(.8 if part!=3 else .69)
					var lift=pow(maxf(0.,sin(PI*v)),.68)*h*(1.48-1.02*v)
					if part==2 and kind<14:
						# Rigid leading ray, then a scalloped, receding membrane.
						var peak=.29 if kind in [6,9,10,13] else .36
						var arch=pow(v/peak,.83) if v<peak else pow((1.-v)/(1.-peak),1.35)
						lift=h*arch*(1.16 if kind in [6,13] else .95)
					if part==3 and kind<14:
						lift*=.87+.31*cos(v*PI)
					if part==5: lift*=.86
					var trail=.146 if part==2 else .085
					if veil and part in [2,3]:
						trail+=.42*(1.-v)
						lift*=1.24
					if part==5: trail=.036
					if part==3 and kind==6: trail=.175
					trail*=pow(sin(PI*v) if v<1. else 0.,.52)
					if part==2 and kind<14:
						trail*=.65+.66*smoothstep(.0,.34,v)
						if veil: trail*=.68+.32*exp(-pow((v-.29)*9.,2.))
					p=Vector3(x-u*trail,sign(h)*(profile(x)-.012)+u*lift,.004*u*sin(v*42.))
				if not goby or part!=1:
					var ray=v*(18. if part==1 else 15. if part==3 else 10.)*TAU
					p.z+=.0034*u*sin(ray)
					p.x+=.002*u*u*cos(ray)
				st.set_uv(Vector2(u,v))
				var rays=18. if part==1 else 15. if part==3 else 10.
				var pleat=cos(TAU*rays*v)*u*.18
				st.set_normal(Vector3(pleat if part!=1 else 0.,pleat if part==1 else .03,1.).normalized())
				st.add_vertex(p)
	st.index()
	shapes[key]=st.commit()
	attach(shapes[key],part,parent)

func pregnancy(_t): pass

# Relative cruising speed and preferred height above the bottom, in SHAPE order.
const CRUISE=[1.,.94,1.07,1.28,1.03,1.15,.76,.91,1.08,.85,.82,1.2,1.09,.93,1.32,.56,.51,.68,1.12]
const LEVEL=[.39,.36,.43,.43,.55,.48,.5,.53,.59,.56,.51,.63,.42,.37,.56,.03,.03,.22,.64]

func regroup(members,g):
	var align=Vector3.ZERO
	var repel=Vector3.ZERO
	var total=0.
	var brake=0.
	var forward=Vector3(cos(heading),0,-sin(heading))
	for f in members:
		if f==self: continue
		var delta=f.position-position
		var dist=delta.length()
		if dist>1.75: continue
		var lane=delta.dot(forward)
		var space=maxf(.18,scale.x*.88)*(1.+.85*absf(lane)/maxf(.01,dist))
		var w=(.35 if lane<0. else 1.)/(.25+dist*dist)
		if f.search_left<=0.:
			align+=Vector3(cos(f.heading),0,-sin(f.heading))*w
			total+=w
		if dist<space:
			var closeness=1.-dist/space
			repel-=delta.normalized()*closeness
			if lane>0.: brake=maxf(brake,closeness)
	spacing=repel.limit_length(.72)
	pace=1.-.68*brake
	surge=0.
	var wish=(goal-position).normalized()
	var level=lerpf(.8,ceiling-.49,LEVEL[kind])
	wish.y=.65*(level-position.y)+.17*wish.y
	if g!=null and search_left>0.:
		var offset=search_point-position
		wish=offset.normalized()
		pace*=clampf(offset.length()*2.1,.12,1.23)
		if offset.length()<.19:
			chewing=.16*maxf(0.,sin(time*7.+rhythm))
			wish=Vector3(g.dir*.47,-.46+.21*cos(time*7.+rhythm),.25*sin(time*3.+rhythm))
	elif g!=null:
		var social=clampf(spec[6]*[1.,.94,1.08,.82,1.06,.9][nature],.28,.98)
		var t=g.age-delay
		var sign_x=g.dir if t>=0. else -g.dir
		var lead=g.center-position
		var rise=.13*sin(time*1.1+rhythm)+.24*sin(time*.84)
		var drift=.18*cos(time*1.6+rhythm)+.22*sin(time*.92)
		var path=Vector3(sign_x,.8*(level+g.height-position.y)+rise,g.lane-position.z+drift)
		if t<0.:
			pace*=.75
		elif t<.95:
			surge=smoothstep(.0,.24,t)*(1.-smoothstep(.45,.95,t))
			path.z+=g.side*.83*(1.-smoothstep(.05,.44,t))
		elif total>0.:
			path+=align/total*.36
		pace*=clampf(1.+lead.x*sign_x*.57,.43,1.72)
		path+=Vector3(lead.x*.36,lead.y*.66,lead.z*.56)
		if kind<14:
			var catch_up=smoothstep(.72,1.85,lead.length())
			if t<0.:
				path=Vector3(sign_x,.35*path.y,.28*path.z)
				social=maxf(.86,social)
			else:
				if t<.68: social=maxf(.91,social)
				path=path.lerp(lead.normalized()*1.6,catch_up*.78)
				social=lerpf(social,.96,catch_up)
				pace*=1.+.38*catch_up
		wish=wish.lerp(path,social)
	wish+=spacing*1.6
	var edge=smoothstep(2.42,3.02,absf(position.x))
	wish.x=lerpf(wish.x,-sign(position.x),edge)
	wish.z-=position.z*smoothstep(.31,.69,absf(position.z))*2.
	if goby: wish.y=clampf((.86-position.y)*1.4,-1.,.12)
	school_dir=wish.normalized()

func swim(dt):
	if servicing or bay>=0:
		super.swim(dt)
		return
	age+=dt
	kick+=dt
	if kick>=interval:
		if age>5. or position.distance_to(goal)<.48 or goby: choose_goal()
		kick=0.
		if kind<14: interval=GAIT[kind][0]*rng.randf_range(.81,1.19)
		else: interval=rng.randf_range(1.6,4.) if goby else rng.randf_range(.37,.61)
	preload("res://schooling.gd").tick(self,dt)
	var pulse=pow(maxf(0.,sin(PI*minf(1.,kick/(.53 if goby else interval*.46)))),2.)
	var course=school_dir if bypass.is_zero_approx() else bypass.normalized()
	var angle=angle_difference(heading,atan2(-course.z,course.x))
	var quick=kind in [0,1,2,3,5,11,12,14]
	var limit=GAIT[kind][1] if kind<14 else (8.2 if quick else 5.2)
	var rate=clampf(angle*(9. if quick else 6.),-limit,limit)
	if goby and kick>.62: rate=0.
	yaw_rate=lerpf(yaw_rate,rate,1.-exp(-dt*16.))
	heading+=yaw_rate*dt
	steering=clampf(yaw_rate/limit,-1.,1.)
	pitch=lerpf(pitch,clampf(course.y,-.68,.68),1.-exp(-dt*5.))
	var thrust=(.35+.78*pulse+.48*surge+.08*sin(time*1.7+rhythm)) if not goby else 2.25*pulse
	var target=comfort_speed*stride*CRUISE[kind]*pace*thrust*maxf(.26,cos(angle))
	speed=lerpf(speed,target,1.-exp(-dt*(13. if goby or target>speed else 4.)))
	position+=Vector3(cos(heading),pitch,-sin(heading))*speed*dt
	position+=spacing*dt*(.38 if bypass.is_zero_approx() else .13)
	if goby and bypass.is_zero_approx(): position.y=move_toward(position.y,.84+.095*pulse,dt*.55)
	position=position.clamp(Vector3(-3.1,retreat_floor,-1.24),Vector3(3.1,ceiling-.49,1.24))

func _process(delta):
	super._process(delta)
	var glide=smoothstep(.1,.67,speed)*(1.-smoothstep(.15,.65,kick))
	var fold=smoothstep(.04,.97,speed+.52*absf(steering))
	if not goby and not fanning:
		rotation.x+=steering*(GAIT[kind][2] if kind<14 else .12)*fold
		fold=lerpf(fold,.86,glide*.54)
	for i in 2:
		var side=2*i-1
		var row=.23*sin(phase*1.32+i*.48+.17*sin(time*2.))*(1.-fold)
		row+=.13*maxf(0.,-side*steering)+.052*sin(time*3.6+i)
		if fanning: row=.61*sin(time*20.+i*.37)*(.64+.36*sin(time*2.3))
		fins[i].rotation.x=side*(.18*sin(phase*1.32+i*.48+.88)*(1.-fold)-.13*steering)
		fins[i].rotation.y=side*(.85-.59*fold+row)+steering*.2
		fins[i].rotation.z=.07+(.35*cos(time*20.+i*.37) if fanning else .1*cos(phase*1.32+i*.48))
	for skin in skins: skin.set_shader_parameter("fold",fold)
