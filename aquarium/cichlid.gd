extends "res://tetra.gd"

# Body sections stay anatomical. Exhibition fin outlines are fitted to the
# selected morph, not behavioural claims about colour genes.
# Streamer reach, caudal height, paired filament length, pectoral sweep.
const TRIM=[
	Vector4(1.,1.,1.,1.),Vector4(.94,1.04,.96,.96),Vector4(1.08,.98,1.05,1.03),
	Vector4(.98,1.03,.97,1.01),Vector4(1.06,1.02,1.04,.98),Vector4(1.11,.98,1.06,1.08),
	Vector4(.98,.97,.994,.94),Vector4(1.,1.02,1.02,1.02),Vector4(.96,1.01,.98,.99),
	Vector4(1.01,1.04,1.,1.04),Vector4(.99,1.,.96,1.),Vector4(1.02,.99,1.01,.98)
]
var trim:Vector4
var brake=0.
static var library={}
var disc=false
var tall=false
var resting_until=0.
var forage=false
var turn=0.
var drift=Vector3.ZERO
var centre=Vector3.ZERO
var company=0
var sample_in=0.

func build_fish():
	rng.randomize()
	add_child(jaw)
	phase=rng.randf()*TAU
	rhythm=phase
	disc=kind>=34
	tall=kind==33
	depth=spec[1]
	trim=TRIM[kind-28]
	beat_scale=(.84 if disc else .79 if tall else .95)/trim.w
	make_surface(self,0,104 if disc else 88,64)
	add_child(tail)
	tail.position.x=-.565
	make_surface(tail,1,18,64)
	for sign_y in [2,3]: make_surface(self,sign_y,24,96)
	for side in [-1,1]:
		if disc:
			# Seat the cornea tangent to the cheek, with the inner edge buried.
			var diameter=.104 if kind==34 else .091
			var eye=glass_eye(Vector3(.408,.032,side*.084),Vector3(diameter*1.05,diameter,.039),kind,"c42713" if kind!=37 else "de6320")
			eye.rotation.y=side*.30
		else:
			glass_eye(Vector3(.374,.059,side*.089),Vector3(.131,.131,.058),kind,"dd4122" if kind in [28,33] else "b0945e")
		var fin=Node3D.new()
		add_child(fin)
		fin.position=Vector3(.214,-.079,side*.123) if disc else Vector3(.192,-.07,side*.103)
		fins.append(fin)
		make_surface(fin,4,14,18)
		make_surface(self,5 if side>0 else 6,52,24)
	for i in 2:
		var lip=oval(self,Vector3(.532,.012-i*.028,0.),Vector3(.065,.022,.064),"403434" if kind==30 else "cba68d")
		if disc:
			lip.position=Vector3(.533+i*.003,-.033-i*.018,0.)
			lip.scale=Vector3(.047,.018,.046)
		lip.rotation.z=.14-i*.26
		lips.append(lip)
	choose_goal()

# Sections from caudal peduncle to snout (x, back, belly, half thickness).
# Independent dorsal and ventral arcs, with a short chin below the mouth.
const SECTIONS=[
	Vector4(-.59,.065,-.074,.018),Vector4(-.535,.091,-.098,.027),
	Vector4(-.46,.177,-.181,.043),Vector4(-.35,.29,-.288,.068),
	Vector4(-.20,.385,-.384,.096),Vector4(-.04,.435,-.435,.12),
	Vector4(.089,.443,-.439,.129),Vector4(.202,.426,-.418,.123),
	Vector4(.305,.379,-.376,.111),Vector4(.396,.296,-.303,.091),
	Vector4(.456,.202,-.236,.072),Vector4(.491,.111,-.176,.055),
	Vector4(.517,.018,-.11,.042),Vector4(.542,-.018,-.069,.027),
	Vector4(.55,-.031,-.053,.016),Vector4(.553,-.042,-.042,0.)
]

func section(x):
	var i=1
	while SECTIONS[i].x<x and i<SECTIONS.size()-1: i+=1
	var a=SECTIONS[i-1]
	var b=SECTIONS[i]
	var prev=SECTIONS[maxi(0,i-2)]
	var after=SECTIONS[mini(i+1,SECTIONS.size()-1)]
	var t=clampf((x-a.x)/(b.x-a.x),0.,1.)
	var da=(b-prev)*((b.x-a.x)/(b.x-prev.x))
	var db=(after-a)*((b.x-a.x)/(after.x-a.x))
	return a.lerp(b,t*t*(3.-2.*t))+t*(1.-t)*((1.-t)*da-t*db)

func silhouette(x):
	var u=clampf((x+.59)/1.143,0.,1.)
	var h=pow(maxf(.0,sin(PI*pow(u,1.12))),.78)
	var base=.084
	var crown=depth*h+.016
	if x>.24: crown*=1.-(.23 if tall else .085)*exp(-pow((x-.434)*22.,2.))
	return lerpf(base,crown,smoothstep(-.535,-.33,x))

# Leading ray and pleated web share the same moving edge. The free ray
# straightens under tension at its base, trailing back only near its tip.
func filament(u,v,side):
	var root=Vector3(.266,-.358,side*.046) if disc else Vector3(.229,-silhouette(.229)*.81,side*.045)
	var s=1.34 if tall else 1.08
	var t=u*u*u*u
	var path=Vector2(-.414*u-.155*t,-.523*u+.199*t) if disc else Vector2(-.418*u-.644*u*u,-1.01*u+.395*u*u*u)*s
	path*=trim.z
	var web=1.-smoothstep(.22,.51 if disc else .34,u)
	var width=(.11 if disc else .065)*web*smoothstep(-.04,.24,u)
	var along=Vector2(-.414-.62*u*u*u,-.523+.796*u*u*u) if disc else Vector2(-.418-1.288*u,-1.01+1.185*u*u)
	var across=Vector2(along.y,-along.x).normalized()
	var span=lerpf(.019,.0025,u)+width
	path+=across*(v*span-.005*(1.-u))
	path.y*=1.+side*(.048 if disc else .073)*smoothstep(.07,.83,u)
	var spread=(.138 if disc else .151)*u+.025*sin(PI*u)
	var rib=.005*sin(TAU*5.*v)*web*sin(PI*u)
	return root+Vector3(path.x,path.y,side*(spread+rib))

# Sweep each ray from a buried root to an independent dorsal / anal outline.
func margin(top,v,start):
	var a=Vector2(start,silhouette(start)-.018)
	if disc:
		var root=section(start)
		a.y=(root.y if top else -root.z)-.018
		var crest=Vector2(-.052 if top else -.109,.585 if top else .552)
		if v<.43:
			return a.bezier_interpolate(a+Vector2(-.078,.16 if top else .098),Vector2(.094,crest.y),crest,v/.43)
		var fan=Vector2(-.635,.221 if top else .202)
		if v<.885:
			return crest.bezier_interpolate(Vector2(-.328,crest.y),Vector2(-.567,.347),fan,(v-.43)/.455)
		return fan.bezier_interpolate(fan+Vector2(-.027,-.062),Vector2(-.565,.117),Vector2(-.552,.069),(v-.885)/.115)
	var rise=depth+spec[4 if top else 5]
	var peak=Vector2((-.83 if top else -.86)-(.16 if tall else .0)-.57*(trim.x-1.),rise)
	if v<.375:
		var elbow=Vector2(.02 if top else -.063,rise*(.876 if top else .79))
		return a.bezier_interpolate(elbow,Vector2(peak.x+.56,rise-.091),peak,v/.375)
	if v<.62:
		return peak.bezier_interpolate(peak+Vector2(.249,-.086),Vector2(-.463,rise*.71),Vector2(-.483,rise*.53),(v-.375)/.245)
	return Vector2(-.483,rise*.53).bezier_interpolate(Vector2(-.464,rise*.35),Vector2(-.484,.179),Vector2(-.55,.076),(v-.62)/.38)

func vertex(part,u,v):
	var a=v*2.-1.
	if part==0:
		var x=lerpf(-.59,.553,u)
		if disc:
			var p=section(x)
			var center=(p.y+p.z)*.5
			return Vector3(x,center+(p.y-center)*cos(TAU*v),p.w*sin(TAU*v))
		var h=silhouette(x)
		var w=.115*pow(h/depth,.68)
		return Vector3(x,h*cos(TAU*v),w*sin(TAU*v))
	if part==1:
		if disc:
			var span=.244*trim.x-.045*a*a-.017*pow(absf(a),8.)
			return Vector3(.024-u*span,a*lerpf(.07,.164*trim.y,u)+.007*a*sin(PI*u)-.006,.008*sin(u*PI)*cos(a*PI))
		var streamer=trim.x*pow(absf(a),22.)*(.27 if tall else .169)
		var span=.382+.055*a*a+streamer
		var h=spec[3]*trim.y+.36*streamer
		return Vector3(-u*span+.034,a*lerpf(.069,h,u)+.018*a*sin(PI*u),.012*sin(PI*u)*cos(PI*a))
	if disc and part==4:
		return Vector3(-u*trim.w*(.242-.043*a*a),u*(.083*a-.012)+.027*sin(PI*u),.023*sin(u*PI))
	if part==4: return Vector3(-.30*trim.w*u+.029*a*a*u,.103*a*u-.045*u,.031*sin(u*PI))
	if part>=5: return filament(u,v,1. if part==5 else -1.)
	var top=part==2
	var sign_y=1. if top else -1.
	var start=(.336 if top else .165) if disc else (.19 if top else .059)
	var x=lerpf(start,-.55,v)
	var outer=margin(top,v,start)
	var lip=.011*pow(.5+.5*cos(TAU*24.*v),2.)*(1.-smoothstep(.24,.42,v))
	var base=Vector2(x,silhouette(x)-.037)
	if disc:
		var p=section(x)
		base.y=(p.y if top else -p.z)-.029
		lip=.006*pow(.5+.5*cos(TAU*32.*v),2.)*(1.-smoothstep(.26,.44,v))
	lip+=.004*pow(.5+.5*cos(TAU*(32. if disc else 24.)*v),3.)*smoothstep(.44,.75,v)
	var edge=base.lerp(outer+Vector2(-lip,lip),u)
	edge.x+=sin(u*PI)*(.018 if disc else .061)*sin(v*PI)
	return Vector3(edge.x,sign_y*edge.y,.017*sin(u*PI)*sin(PI*v)+.006*u*cos(v*TAU*(32. if disc else 24.)))

func make_surface(parent,part,m,n):
	var key=Vector2i((2 if tall else (1 if disc else 0)) if part==0 else kind,part)
	if not library.has(key):
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in m+1:
			var u=float(i)/m
			for j in n+1:
				var v=float(j)/n
				var p=vertex(part,u,v)
				var normal=Vector3.BACK
				if part==0:
					var du=vertex(part,minf(1.,u+.001),v)-vertex(part,maxf(0.,u-.001),v)
					var dv=vertex(part,u,v+.001)-vertex(part,u,v-.001)
					normal=dv.cross(du).normalized()
				st.set_normal(normal)
				st.set_uv(Vector2(u,v))
				st.add_vertex(p)
				if i*j:
					var k=i*(n+1)+j
					for ix in [k-n-2,k-1,k-n-1,k-n-1,k-1,k]: st.add_index(ix)
		library[key]=st.commit()
	var node=MeshInstance3D.new()
	node.mesh=library[key]
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://cichlid.gdshader")
	mat.set_shader_parameter("morph",kind-28)
	mat.set_shader_parameter("part",part)
	mat.set_shader_parameter("body_depth",depth)
	mat.set_shader_parameter("pigment",Color(palette[4]))
	node.material_override=mat
	if part>=4: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	skins.append(mat)

func swim(dt):
	if servicing or bay>=0:
		super.swim(dt)
		return
	age+=dt
	sample_in-=dt
	if sample_in<=0.:
		sample_in=.21
		centre=Vector3.ZERO
		drift=Vector3.ZERO
		company=0
		for peer in get_parent().get_children():
			if peer==self or peer.get_script()!=get_script() or peer.disc!=disc or not peer.visible: continue
			var diff=position-peer.position
			var d=diff.length()
			if d<3.6:
				company+=1
				centre+=peer.position
				drift+=diff.normalized()*maxf(0.,(scale.x+peer.scale.x)*.64-d)
		if company: centre/=company
	if age>6.5 or position.distance_to(goal)<.39:
		choose_goal()
		resting_until=time+rng.randf_range(.27,1.55)
		forage=disc and rng.randf()<.42
		if not disc and rng.randf()<.38:
			goal.x=clampf(position.x+.38*cos(heading),-2.76,2.76)
			goal.y=clampf(position.y+(.71 if position.y<1.84 else -.64),1.11,ceiling-.6)
		if forage: goal.y=retreat_floor+.41
	var dir=(goal-position).normalized()
	if company: dir+=(centre-position)*(.37 if disc else .14)+drift*2.
	school_dir=dir.normalized()
	if not bypass.is_zero_approx(): school_dir=bypass.normalized()
	var delta=angle_difference(heading,atan2(-school_dir.z,school_dir.x))
	var rate=2.15 if disc else 2.32 if tall else 2.84
	turn=lerpf(turn,clampf(delta*3.,-rate,rate),1.-exp(-dt*6.))
	heading+=turn*dt
	steering=turn/rate
	var peck=forage and position.y<retreat_floor+.83
	var dip=-.18-.28*smoothstep(-.25,.91,sin(time*4.2+rhythm)) if peck else .0
	if peck: chewing=maxf(0.,sin(time*4.2+rhythm))
	pitch=lerpf(pitch,clampf(school_dir.y*.52+dip,-.41,.32),1.-exp(-dt*3.6))
	var stroke=.76+.24*sin(time*(2.05 if disc else 2.84)+rhythm)
	var target=(.34 if disc else .43)*comfort_speed*stride*stroke*maxf(.09,cos(delta))
	if time<resting_until: target=.026
	elif peck: target*=.52
	brake=lerpf(brake,clampf((speed-target)*4.,0.,1.),1.-exp(-dt*7.))
	speed=lerpf(speed,target,1.-exp(-dt*4.))
	var lift=clampf(school_dir.y*.36,-.24,.24) if not disc else clampf(school_dir.y*.23,-.16,.16)
	if time<resting_until: lift*=.12
	position+=(Vector3(cos(heading),pitch,-sin(heading))*speed+drift*.15+Vector3.UP*lift)*dt
	position=position.clamp(Vector3(-3.24,retreat_floor,-1.19),Vector3(3.24,ceiling-.47,1.19))

func _process(dt):
	super._process(dt)
	rotation.x*=.38
	for i in 2:
		var side=i*2-1
		var scull=sin(phase*.83+i*.81+.37*sin(phase*.83)+.43*brake)
		var brace=maxf(.0,-side*steering)
		fins[i].rotation.y=side*(.41+.41*(1.-smoothstep(.05,.65,speed))+.31*scull+.28*brace+.17*brake)
		fins[i].rotation.z=.09+.145*cos(phase*.83+i*.81)
		fins[i].scale.y=.84+.15*scull+.14*brace+.12*brake
	lips[1].position.y=(-.051 if disc else -.016)-(.004 if disc else .008)*(.5+.5*sin(time*5.+rhythm))-.014*chewing
