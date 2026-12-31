extends "res://guppy.gd"
const Anatomy=preload("res://fin_profiles.gd")
var contour:Vector4
var blade:Vector4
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

func build_fish():
	rng.randomize()
	elite=palette.size()>8 and palette[8]
	goby=kind in [15,16]
	var proportions=Anatomy.FORM[kind]
	contour=proportions[0]
	blade=proportions[3]
	beat_scale=blade.z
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
			var snout=Anatomy.midline(kind,x)
			var breadth=Anatomy.width(kind,x)
			var incline=(Anatomy.midline(kind,x+.001)-Anatomy.midline(kind,x-.001))*500.
			for j in slices+1:
				var a=j*TAU/slices
				var ridge=relief(x,i,j)
				var radius=h*(1.+.032*ridge.x)
				var normal=Vector3(-slope-incline*cos(a)+ridge.y,cos(a),sin(a)/breadth)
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
				body.add_vertex(Vector3(x,radius*cos(a)+snout,radius*breadth*sin(a)))
				if i*j:
					var k=i*(slices+1)+j
					var prev=k-1-slices
					for index in [prev-1,prev,k-1,prev,k,k-1]: body.add_index(index)
		shapes[key]=body.commit()
	attach(shapes[key],0,self)
	add_child(jaw)
	var pitch_lip=.64 if kind==16 else clampf(contour.z*7.,-.31,.46)
	jaw.position=Vector3(.45,contour.z,0.)
	oval(jaw,Vector3(.062,-.012,0),Vector3(.111 if kind in [18,16] else .096,.024,.067),"cfab75" if kind==17 else "a5b5bd").rotation.z=pitch_lip
	for side in [-1,1]:
		if kind==17:
			for j in 2:
				var root=Vector3(.025+j*.043,-.014,side*.036)
				for i in 5:
					var t=(i+1.)/5.
					var tip=Vector3(.025+j*.043-(.027+.013*j)*t*t,-.014-(.094-.037*j)*t,side*(.036+.053*sin(t*1.8)))
					preload("res://field_models.gd").bar(jaw,root,tip,.007-.004*t,"af8344",.006-.004*t)
					root=tip
		lips.append(oval(self,jaw.position+Vector3(.064,0,side*.021),Vector3(.096 if kind in [16,18] else .078,.009,.038),"4d4441"))
		lips.back().rotation.z=pitch_lip
		var iris="ce4426" if kind==42 else "ffcb43" if kind==12 else "e34023" if kind in [4,7,8,10,13] else "ddc98c"
		var socket=proportions[1]
		var z=Anatomy.width(kind,socket.x)*sqrt(maxf(.00001,pow(profile(socket.x),2.)-pow(socket.y-Anatomy.midline(kind,socket.x),2.)))
		var pos=Vector3(socket.x,socket.y,side*z*.965)
		var eye=glass_eye(pos,Vector3(socket.z,socket.z,socket.z*.53),kind,iris)
		eye.rotation.y=side*(.16 if goby else .32)
		if elite:
			eye.mesh.radial_segments=28
			eye.mesh.rings=14
		var fin=Node3D.new()
		add_child(fin)
		fin.position=Vector3(.25,-depth*.23,side*profile(.25)*contour.x*.94)
		fins.append(fin)
		fan(fin,4,0.,-.31 if goby else -.245 if kind in [14,17,18,41,45] else -.21,.104 if goby else .076 if depth>.235 else .058)
		fin.get_child(0).scale.z=side
	add_child(tail)
	tail.position=Vector3(-.59,0,0)
	fan(tail,1,0.,-blade.x*(1.1 if elite else 1.),spec[3]*(1.13 if elite else 1.))
	var sail=proportions[2]
	fan(self,2,sail.x,-sail.y,spec[4]*(1.22 if elite else 1.))
	if goby: fan(self,2,-.094,-.359,spec[4]*.71)
	fan(self,3,sail.z,-sail.w,-spec[5]*(1.32 if kind==14 and not female and not subadult else 1.))
	if kind<14 or kind==44: fan(self,5,-.392,-.064,.043)
	if goby:
		fan(self,6,0.,0.,0.)
	else:
		var pelvic=.136 if kind<14 or kind==44 else .04 if kind in [18,41] else .083
		for side in [-1,1]:
			fan(self,6,pelvic,-.134,-.092 if depth>.2 else -.064)
			get_child(-1).scale.z=side
	choose_goal()

func profile(x):
	var u=clampf((x+.6)/1.15,0.,1.)
	var peak=(spec[2]+.6)/1.15
	if u<peak:
		return (contour.y+(depth-contour.y)*smoothstep(.005,peak,u))*sqrt(maxf(0.,1.-pow(maxf(0.,(-x-.57)/.06),2.)))
	return .012+(depth-.012)*pow(maxf(0.,cos(PI*.5*(u-peak)/(1.-peak))),contour.w)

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
	var adult=not female and not subadult
	var veil=kind==9 and adult
	var key=[kind,depth,part,root,span,h,adult]
	if shapes.has(key):
		attach(shapes[key],part,parent)
		return
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lanes=48 if part==1 or part==2 else 36
	for i in lanes:
		for j in 8:
			for k in [0,1,2,1,3,2]:
				var v=float(i+k%2)/lanes
				var u=(j+(k>>1))/8.
				var t=2.*v-1.
				var p=Vector3.ZERO
				if part==1:
					var fork=blade.y+(.98-blade.y)*pow(t*t,.71)-.12*pow(t*t,9.)
					if goby: fork=blade.y-.52*(1.-sqrt(maxf(.0,1.-t*t)))
					if kind==3: fork+=.048*exp(-t*t*38.)
					if kind in [18,41,14]: fork-=.047*t
					if veil: fork+=.49*exp(-t*t*15.)+.17*exp(-t*t*102.)+.024*cos(43.*t)
					p=Vector3(.058*(1.-u)+span*u*fork,t*lerpf(.033,h,.68*u+.32*u*u),.012*u*sin(t*12.)+.003*u*sin(t*53.))
				elif part==6 and goby:
					p=Anatomy.disc_point(u,v,depth)
				elif part==4:
					var cup=(.015+.012*float(goby))*sin(PI*u)
					p=Vector3(span*u*(1.-(.61 if goby else .34)*t*t),u*(h*t-.046),cup+.003*u*cos(v*TAU*10.))
				else:
					var x=root+span*v
					var lift=pow(maxf(0.,sin(PI*v)),.68)*h*(1.48-1.02*v)
					if part==2 and kind<14:
						# Rigid leading ray, then a scalloped, receding membrane.
						var peak=.29 if kind in [6,9,10,13] else .36
						var arch=pow(v/peak,.83) if v<peak else pow((1.-v)/(1.-peak),1.35)
						lift=h*arch*(1.16 if kind in [6,13] else .95)
					if part==3 and kind<14:
						lift*=.87+.31*cos(v*PI)
					if part==2 and kind in [17,40]:
						lift=h*smoothstep(0.,.137,v)*(1.-.54*smoothstep(.14,.45,v))*(1.-smoothstep(.87,1.,v))
					if part==3 and kind==6:
						lift=h*smoothstep(0.,.19,v)*(1.-.54*v)*(1.-smoothstep(.77,1.,v))
					if part==2 and goby:
						lift=h*pow(maxf(.0,sin(PI*v)),.49)*(1.13-.27*v)
					if part==5: lift*=.86
					var trail=.146 if part==2 else .085
					if veil and part in [2,3]:
						trail+=.42*(1.-v)
						lift*=1.24
					if part==5: trail=.036
					if part==3 and kind==6: trail=.137
					if part in [2,3] and adult and kind in [10,11,14]:
						var extra=.133 if kind==10 else .086 if part==3 else 0.
						var lock=exp(-pow((v-(.29 if part==2 else .21))*9.,2.))
						trail+=extra*lock
						lift*=1.+extra*1.82*lock
					trail*=pow(sin(PI*v) if v<1. else 0.,.52)
					if part==2 and kind<14:
						trail*=.65+.66*smoothstep(.0,.34,v)
						if veil: trail*=.68+.32*exp(-pow((v-.29)*9.,2.))
					p=Vector3(x-u*trail,Anatomy.midline(kind,x)+sign(h)*(profile(x)-.012)+u*lift,.004*u*sin(v*42.))
					if part==6:
						p.z+=.024+.069*u+.013*sin(u*PI)
						p.y+=.015*(1.-u)
				if not goby or part not in [1,6]:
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

func uses_shoal():
	return kind<19 or kind>=40

# Home aquarium. River currents, fishing and social interactions have their own
# goals and still use the same fin posture and tailbeat in _process.
const FIELD_LEVEL=[.16,.78,.34,.58,.48,.08]
const FIELD_SPEED=[.63,1.29,.87,1.06,1.11,.69]
var grazing=0.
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
	var level=lerpf(.8,ceiling-.49,FIELD_LEVEL[kind-40] if kind>=40 else LEVEL[kind])
	wish.y=.65*(level-position.y)+.17*wish.y
	if g!=null and search_left>0.:
		var offset=search_point-position
		wish=offset.normalized()
		pace*=clampf(offset.length()*2.1,.12,1.23)
		if offset.length()<.19:
			chewing=.16*maxf(0.,sin(time*7.+rhythm))
			wish=Vector3(g.dir*.47,(.38 if kind==11 else -.46)+.21*cos(time*7.+rhythm),.25*sin(time*3.+rhythm))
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
		if kind<14 or kind==44:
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
	if kind in [17,40,45]:
		# Probe the substrate, pause to work the mouth, then level out.
		var cycle=time*(.77 if kind==17 else 1.06 if kind==40 else 1.42)+rhythm
		grazing=smoothstep(-.28,.59,sin(cycle))
		var low=retreat_floor+.045+.14*scale.x
		wish.y=lerpf(wish.y,(low-position.y)*2.3,grazing)
		grazing*=1.-smoothstep(.09,.41,position.y-low)
		pace*=1.-.84*grazing
	elif kind in [18,41,43]:
		var skip=smoothstep(.64,.95,sin(time*(1.25 if kind==18 else 2.18 if kind==41 else 2.89)+rhythm))
		wish.y+=skip*.29
		pace*=.86+skip*(1.13 if kind==18 else .47)
	elif kind in [5,7,10,13,42]:
		# Loose schools intermittently stop and show their flank.
		var check=smoothstep(.68,.99,sin(time*(1.09+.12*blade.z)+rhythm))
		if surge<.05 and search_left<=0.:
			pace*=1.-.62*check
			wish.z+=check*.38*cos(rhythm)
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
		elif goby: interval=rng.randf_range(1.8,4.1) if kind==15 else rng.randf_range(1.24,3.35)
		else: interval=rng.randf_range(.41,.68)/blade.z
	preload("res://schooling.gd").tick(self,dt)
	var pulse=pow(maxf(0.,sin(PI*minf(1.,kick/((.49 if kind==15 else .375) if goby else interval*blade.w)))),2.)
	var course=school_dir if bypass.is_zero_approx() else bypass.normalized()
	var angle=angle_difference(heading,atan2(-course.z,course.x))
	var quick=kind in [0,1,2,3,5,11,12,14,41,43,44]
	var limit=GAIT[kind][1] if kind<14 else (8.2 if quick else 5.2)
	var rate=clampf(angle*(9. if quick else 6.),-limit,limit)
	if goby and kick>.62: rate=0.
	if kind in [17,40,45]: rate*=1.-.72*grazing
	yaw_rate=lerpf(yaw_rate,rate,1.-exp(-dt*16.))
	heading+=yaw_rate*dt
	steering=clampf(yaw_rate/limit,-1.,1.)
	var nose=course.y*.61
	if goby: nose=.097+.18*pulse
	elif kind in [17,40,45] and bypass.is_zero_approx():
		var peck=.5+.5*sin(time*(6.4 if kind==17 else 8.9)+rhythm)
		nose-=grazing*(.24+.29*peck)
		chewing=maxf(chewing,grazing*peck)
	elif kind in [11,18,41,43]: nose+=.068
	pitch=lerpf(pitch,clampf(nose,-.61,.46),1.-exp(-dt*5.))
	var thrust=(.35+.78*pulse+.48*surge+.08*sin(time*1.7+rhythm)) if not goby else 2.25*pulse
	if kind in [3,11,14,18,41,43]: thrust=.21+1.21*pulse+.52*surge
	elif kind in [6,9,10]: thrust=.49+.41*pulse+.31*surge
	var cruise=FIELD_SPEED[kind-40] if kind>=40 else CRUISE[kind]
	var target=comfort_speed*stride*cruise*pace*thrust*maxf(.26,cos(angle))
	speed=lerpf(speed,target,1.-exp(-dt*(13. if goby or target>speed else 4.)))
	position+=Vector3(cos(heading),pitch,-sin(heading))*speed*dt
	position+=spacing*dt*(.38 if bypass.is_zero_approx() else .13)
	if goby and bypass.is_zero_approx(): position.y=move_toward(position.y,.84+.095*pulse,dt*.55)
	position=position.clamp(Vector3(-3.1,retreat_floor,-1.24),Vector3(3.1,ceiling-.49,1.24))

func _process(delta):
	super._process(delta)
	var glide=smoothstep(.1,.67,speed)*smoothstep(.32,.83,kick/maxf(interval,.01))
	if kind in [17,40,45] and not courting:
		jaw.rotation.z=-.32*chewing
		jaw.position.x=.45+.023*chewing
	if goby and not fanning:
		rotation.x*=.23
		rotation.z+=.041*sin(time*3.+rhythm)*(1.-smoothstep(.13,.51,speed))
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
		if goby:
			fins[i].rotation.y=side*(1.14-.85*fold+row*.41)
			fins[i].rotation.z=.26+.13*sin(phase+i)
	for skin in skins: skin.set_shader_parameter("fold",fold)
