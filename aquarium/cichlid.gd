extends "res://tetra.gd"

# One shared mesh per silhouette. UV is fin span and ray number.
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

func _ready():
	rng.randomize()
	add_child(jaw)
	phase=rng.randf()*TAU
	rhythm=phase
	disc=kind>=34
	tall=kind==33
	depth=spec[1]
	make_surface(self,0,88,64)
	add_child(tail)
	tail.position.x=-.565
	make_surface(tail,1,18,64)
	for sign_y in [2,3]: make_surface(self,sign_y,24,96)
	for side in [-1,1]:
		var x=.36 if disc else .374
		var z=.128 if disc else .089
		glass_eye(Vector3(x,.059,side*z),Vector3(.159,.159,.068),kind,"dd4122" if disc or kind in [28,33] else "b0945e")
		var fin=Node3D.new()
		add_child(fin)
		fin.position=Vector3(.192,-.07,side*(.148 if disc else .103))
		fins.append(fin)
		make_surface(fin,4,14,18)
		make_surface(self,5 if side>0 else 6,34,4)
	for i in 2:
		var lip=oval(self,Vector3(.532,.012-i*.028,0.),Vector3(.065,.022,.064),"403434" if kind==30 else "cba68d")
		lip.rotation.z=.14-i*.26
		lips.append(lip)
	choose_goal()

func silhouette(x):
	var u=clampf((x+.59)/1.143,0.,1.)
	var h=pow(maxf(.0,sin(PI*pow(u,1.12))),.52 if disc else .78)
	var base=.068+.016*float(not disc)
	var crown=depth*h+.016
	if not disc and x>.24: crown*=1.-(.23 if tall else .085)*exp(-pow((x-.434)*22.,2.))
	return lerpf(base,crown,smoothstep(-.59 if disc else -.535,-.42 if disc else -.33,x))

func filament(u,v,side):
	var s=.38 if disc else (1.34 if tall else 1.08)
	var b=Vector3(.229,-silhouette(.229)*.83,side*.045)
	var ray=Vector2.ZERO.bezier_interpolate(Vector2(-.11,-.36),Vector2(-.51,-.72),Vector2(-1.06,-.65 if tall else -.57),u)
	var edge=(v-.5)*(.032*pow(1.-u,2.4)+.003)
	return b+Vector3(ray.x*s-edge,ray.y*s*(1.+side*.085)+edge*(.24+u*1.4),side*(.13*u+.04*sin(PI*u)))

# Sweep each ray from a buried root to an independent dorsal / anal outline.
func margin(top,v,start):
	var a=Vector2(start,silhouette(start)-.018)
	if disc:
		var crest=Vector2(.016,.638 if top else .623)
		if v<.36:
			return a.bezier_interpolate(Vector2(start-.068,a.y+.121),Vector2(.136,crest.y),crest,v/.36)
		if v<.86:
			return crest.bezier_interpolate(Vector2(-.32,crest.y),Vector2(-.52,.419),Vector2(-.603,.246),(v-.36)/.5)
		return Vector2(-.603,.246).bezier_interpolate(Vector2(-.641,.153),Vector2(-.563,.14),Vector2(-.558,.072),(v-.86)/.14)
	var rise=depth+spec[4 if top else 5]
	var peak=Vector2((-.83 if top else -.86)-(.16 if tall else .0),rise)
	if v<.375:
		var elbow=Vector2(.041 if top else -.09,rise*(.853 if top else .77))
		return a.bezier_interpolate(elbow,Vector2(peak.x+.51,rise-.012),peak,v/.375)
	if v<.62:
		return peak.bezier_interpolate(peak+Vector2(.266,-.041),Vector2(-.465,rise*.69),Vector2(-.483,rise*.53),(v-.375)/.245)
	return Vector2(-.483,rise*.53).bezier_interpolate(Vector2(-.464,rise*.35),Vector2(-.484,.179),Vector2(-.55,.076),(v-.62)/.38)

func vertex(part,u,v):
	var a=v*2.-1.
	if part==0:
		var x=lerpf(-.59,.553,u)
		var h=silhouette(x)
		var w = (.158 if disc else .115)*pow(h/depth,.68)
		return Vector3(x,h*cos(TAU*v),w*sin(TAU*v))
	if part==1:
		var streamer=pow(absf(a),22.)*(.27 if tall else .169)
		var span=.265-.068*a*a if disc else .382+.055*a*a+streamer
		var h=spec[3]+(.0 if disc else .36*streamer)
		return Vector3(-u*span+.034,a*lerpf(.069,h,u)+.018*a*sin(PI*u),.012*sin(PI*u)*cos(PI*a))
	if part==4: return Vector3(-.30*u+.029*a*a*u,.103*a*u-.045*u,.031*sin(u*PI))
	if part>=5: return filament(u,v,1. if part==5 else -1.)
	var top=part==2
	var sign_y=1. if top else -1.
	var start=(.36 if top else .22) if disc else (.19 if top else .059)
	var x=lerpf(start,-.55,v)
	var outer=margin(top,v,start)
	var lip=.011*pow(.5+.5*cos(TAU*24.*v),2.)*(1.-smoothstep(.24,.42,v))
	var base=Vector2(x,silhouette(x)-.037)
	var edge=base.lerp(outer+Vector2(-lip,lip),u)
	edge.x+=sin(u*PI)*(.018 if disc else .061)*sin(v*PI)
	return Vector3(edge.x,sign_y*edge.y,.009*u*sin(v*TAU*24.))

func make_surface(parent,part,m,n):
	var key=Vector2i(2 if tall else (1 if disc else 0),part)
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
		forage=disc and rng.randf()<.36
		if forage: goal.y=retreat_floor+.41
	var dir=(goal-position).normalized()
	if company: dir+=(centre-position)*(.37 if disc else .14)+drift*2.
	school_dir=dir.normalized()
	if not bypass.is_zero_approx(): school_dir=bypass.normalized()
	var delta=angle_difference(heading,atan2(-school_dir.z,school_dir.x))
	var rate=2.15 if disc else 2.84
	turn=lerpf(turn,clampf(delta*3.,-rate,rate),1.-exp(-dt*6.))
	heading+=turn*dt
	steering=turn/rate
	var dip=-.32 if forage and position.y<1.56 else .0
	pitch=lerpf(pitch,clampf(school_dir.y*.52+dip,-.41,.32),1.-exp(-dt*3.6))
	var stroke=.82+.18*sin(time*3.+rhythm)
	var target=(.34 if disc else .43)*comfort_speed*stride*stroke*maxf(.09,cos(delta))
	if time<resting_until: target=.026
	speed=lerpf(speed,target,1.-exp(-dt*4.))
	position+=(Vector3(cos(heading),pitch,-sin(heading))*speed+drift*.15)*dt
	position=position.clamp(Vector3(-3.24,retreat_floor,-1.19),Vector3(3.24,ceiling-.47,1.19))

func _process(dt):
	super._process(dt)
	rotation.x*=.38
	lips[1].position.y=-.016-.008*(.5+.5*sin(time*5.+rhythm))-.022*chewing
