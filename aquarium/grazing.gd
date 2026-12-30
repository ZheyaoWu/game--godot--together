extends RefCounted
# The collision capsules include the whole crown of a rock. Only use them
# to find a likely surface. Contact is sampled from the rendered triangles.
const LABEL=["前玻璃","石面","沉木"]
const STEPS=6
const LIP=Vector3(.489,-.115,0.)
const GLASS=1.455

static func ray(obj,p,n,reach):
	if not obj.has_meta("grazing_mesh"):
		var shape=TriangleMesh.new()
		if not shape.create_from_faces(obj.get_child(0).mesh.get_faces()): return null
		obj.set_meta("grazing_mesh",shape)
	var inv=obj.transform.affine_inverse()
	var hit=obj.get_meta("grazing_mesh").intersect_segment(inv*(p+n*reach),inv*(p-n*reach))
	if hit.is_empty(): return null
	return obj.transform*hit.position

static func on_mesh(f,obj):
	var caps=obj.get_meta("swim_caps")
	if not caps: return []
	var c=caps[f.rng.randi()%caps.size()]
	for i in 6:
		var alt=caps[f.rng.randi()%caps.size()]
		if alt[2]>c[2]: c=alt
	var s=f.scale.x
	var n=Vector3(f.rng.randf_range(-.53,.53),f.rng.randf_range(.42,1.3),f.rng.randf_range(.38,1.)).normalized()
	var dir=(obj.basis*(c[1]-c[0])).slide(n)
	if dir.length()<.012 or not obj.has_meta("is_bole"): dir=Vector3.RIGHT.slide(n)
	var axis=dir.normalized()*(1. if f.rng.randf()<.5 else -1.)
	var aim=obj.transform*((c[0]+c[1])*.5)
	var start=ray(obj,aim,n,c[2]*obj.scale.x*1.42+.26)
	if start==null: return []
	var line=[]
	var last=n
	var side=axis.cross(n)
	# Probe the slope both beneath the belly and across the pectorals.
	for j in STEPS+1:
		var p=ray(obj,start+axis*((j-2)*s*.074),n,s*.39)
		if p==null: break
		var rear=ray(obj,p-axis*s*.32,n,s*.34)
		var left=ray(obj,p-side*s*.085,n,s*.18)
		var right=ray(obj,p+side*s*.085,n,s*.18)
		if rear==null or left==null or right==null: break
		var x=(p-rear).normalized()
		var normal=(right-left).cross(x).normalized()
		if normal.dot(last)<.71 or normal.dot(n)<.62: break
		if line and p.distance_to(line.back().origin)>s*.13: break
		last=normal
		line.append(Transform3D(Basis(x,normal,x.cross(normal)),p))
	return line if line.size()>=4 else []

static func on_glass(f,g,side):
	var line=[]
	var sign_x=1. if f.rng.randf()<.5 else -1.
	var tilt=f.rng.randf_range(.24,1.09)
	var x=Vector3(sign_x*sin(tilt),cos(tilt),0.)
	var n=Vector3.FORWARD
	var frame=Basis(x,n,x.cross(n))
	var p=Vector3(f.rng.randf_range(-3.3,3.3),f.rng.randf_range(1.35,2.39),GLASS)
	var patches=g.films.soft_spots
	if side:
		var sign_side=signf(f.position.x) if absf(f.position.x)>.05 else sign_x
		n=Vector3.LEFT*sign_side
		x=Vector3(0.,cos(tilt),sign_x*sin(tilt))
		frame=Basis(x,n,x.cross(n))
		p=Vector3(sign_side*4.12,p.y,p.x*.23)
	elif patches:
		p=patches[f.rng.randi()%patches.size()]
		if absf(p.x)>2.7 and p.x*x.x<0: return []
	p.y=clampf(p.y,1.52*f.scale.x*x.y+.49,f.ceiling-.68*f.scale.x)
	for j in STEPS+1: line.append(Transform3D(frame,p+x*(j-2)*.089*f.scale.x))
	return line

static func clear_path(f,g,track,obj,scene):
	var s=f.scale.x
	var radius=s*.23
	var other=[]
	for c in scene.solids:
		if obj==null or c.size()<5 or c[4]!=obj: other.append(c)
	for frame in [track.front(),track.back()]:
		var nose=frame.origin
		var tail=nose-frame.basis.x*s*1.49
		for p in [nose,tail]:
			if (obj or absf(frame.basis.y.x)<.99) and absf(p.x)>4.06-radius: return false
			if (obj or absf(frame.basis.y.z)<.99) and absf(p.z)>1.43-radius: return false
			if p.y>f.ceiling-radius or p.y<maxf(.31,g.height_at(p))+radius: return false
		if scene.blocked(nose,tail,radius,other): return false
	var center=track[0].origin-track[0].basis*LIP*s
	var gate=center+track[0].basis.y*.72*s
	if scene.blocked(f.position,gate,.14*s,other): return false
	if obj:
		if (f.position-gate).dot(track[0].basis.y)<-.63*s: return false
		var inv=obj.transform.affine_inverse()
		var tri=obj.get_meta("grazing_mesh")
		if tri.intersect_segment(inv*f.position,inv*gate): return false
	for fish in scene.shop.residents():
		if fish==f or not fish.get("latch"): continue
		if fish.latch.line[0].origin.distance_to(track[0].origin)<1.19*(s+fish.scale.x): return false
	return true

static func choose(f,scene):
	var g=scene.shop.garden
	var options=[[],[],[]]
	for i in mini(g.models.size(),scene.shop.state.decor.size()):
		var k=int(scene.shop.state.decor[i].kind)
		if k in [2,3]: options[k-1].append(g.models[i])
	var order=[0,1,2]
	if f.form_id in [4,5] and f.rng.randf()<.75: order=[1,2,0]
	elif f.rng.randf()<.5: order=[0,2,1]
	if f.last_face>=0:
		var next=(f.last_face+1)%3
		order=[next,(next+1)%3,f.last_face]
	elif f.form_id==7: order=[2,1,0]
	elif f.form_id==6: order=[1,0,2]
	var best=INF
	var winner={}
	for k in order:
		if k and not options[k]: continue
		for j in 9:
			var obj=options[k][f.rng.randi()%options[k].size()] if k else null
			var track=on_mesh(f,obj) if k else on_glass(f,g,f.last_face>=0 and j<5)
			if track.is_empty(): continue
			var distance=f.position.distance_to(track[0].origin)
			if distance>=best or not clear_path(f,g,track,obj,scene): continue
			best=distance
			winner={"line":track,"obj":obj,"surface":k,"elapsed":0.,"last":-1,
				"pose":obj.transform if obj else Transform3D.IDENTITY,
				"start":f.transform,"travel":clampf(distance/1.57,.92,4.9),
				"beat":f.rng.randf_range(.92,1.43)*(.8 if f.form_id in [4,5] else 1.),
				"size":f.scale.x,"sway":f.rng.randf_range(0.,TAU)}
		if winner: break
	f.latch=winner
	if winner:
		f.route.clear()
		f.bypass=Vector3.ZERO
		f.last_face=winner.surface
	else: f.rest_time=f.rng.randf_range(.9,2.6)

static func cancel(f):
	f.latch={}
	f.rest_time=f.rng.randf_range(3.,8.)
	f.wait_for=0.
	f.contact=false
	f.scull=0.
	f.descent=0.
	f.turn_velocity=0.
	f.grazing=""

static func update(f,scene,dt):
	var s=scene.shop
	if not f.free_to_play() or f.activity!="" or not s.state.wet or s.garden.editing:
		if f.latch: cancel(f)
		return
	if not f.latch:
		f.rest_time-=dt
		if f.rest_time<=0.: choose(f,scene)
		if not f.latch: return
	var a=f.latch
	var line=a.line
	if (a.surface and (not is_instance_valid(a.obj) or a.obj.is_queued_for_deletion() or a.obj.transform!=a.pose)) or absf(a.size-f.scale.x)>.001 or line.back().origin.y>f.ceiling-.15*a.size:
		cancel(f)
		return
	a.elapsed+=minf(.06,dt)
	var t=(a.elapsed-a.travel)/a.beat
	var steps=line.size()-1
	var j=clampi(floori(t),0,steps-1)
	# Short strokes, with pauses of different lengths between mouthfuls.
	var cycle=t-j
	var push=.54+.13*sin(a.sway+j*2.4)
	var u=smoothstep(push,.98,cycle)
	var frame=line[j].interpolate_with(line[j+1],u)
	var rot=frame.basis*Basis(Vector3.BACK,-clampf((f.depth-.105)*3.4,.0,.11))
	var nose=frame.origin
	var pos=nose-rot*LIP*a.size
	var normal=frame.basis.y
	f.contact=t>=0. and t<steps+.57
	var face="侧玻璃" if a.surface==0 and absf(normal.x)>.99 else LABEL[a.surface]
	f.grazing=("刮藻 · " if f.contact else ("游向" if t<0. else "离开"))+face
	var previous=f.basis.orthonormalized()
	f.scull=0.
	if t<0.:
		var q=a.elapsed/a.travel
		var gate=pos+normal*.72*a.size
		var dir=(gate-a.start.origin).normalized()
		var path=Basis(Vector3.UP,atan2(-dir.z,dir.x))*Basis(Vector3.BACK,asin(clampf(dir.y,-.65,.65)))
		rot=a.start.basis.orthonormalized().slerp(path,smoothstep(0.,.34,q)).slerp(rot,smoothstep(.38,.97,q))
		var cruise=smoothstep(.08,.83,q)
		var settle=smoothstep(.57,1.,q)
		var approach=a.start.origin.lerp(gate,cruise)
		approach-=frame.basis.x*.16*a.size*sin(PI*cruise)
		pos=approach.lerp(pos,settle)
		f.speed=lerpf(f.speed,1.32*sin(PI*q),1.-exp(-dt*11.))
	elif f.contact:
		var step=mini(floori(t),steps)
		if step!=a.last and t-step>.12:
			s.garden.films.bite(s.garden,a.obj,nose,a.size)
			a.last=step
		# Rotate around the lip, not around the body centre. The tip stays
		# on the sampled surface even as the hindquarters sweep sideways.
		var ease=smoothstep(0.,.31,t)*(1.-smoothstep(steps+.14,steps+.57,t))
		var sway=sin(a.sway+t*PI)*(.093 if f.flat else .137)
		var breathe=.014*(.5+.5*cos(f.rasp_cycle))
		rot=rot*Basis(Vector3.UP,ease*sway)*Basis(Vector3.BACK,-ease*breathe)
		pos=nose-rot*LIP*a.size
		f.scull=ease*sin(PI*smoothstep(push-.18,1.,cycle))
		f.speed=.135*sin(PI*u)
	else:
		var release=(t-steps-.57)/1.16
		var q=smoothstep(0.,1.,release)
		var exit_dir=(rot.x*.49+normal).slide(Vector3.UP)
		if exit_dir.length_squared()<.03: exit_dir=Vector3.FORWARD
		f.heading=atan2(-exit_dir.z,exit_dir.x)
		# Lift clear before turning the tail towards the glass.
		var peel=smoothstep(.22,1.,release)
		var facing=Basis(Vector3.UP,f.heading)
		# Compute a legal landing point once. In a narrow tank the far wall
		# can already be within one tail sweep of the departure point.
		if not a.has("exit"):
			var old=f.transform
			var target=pos+normal*a.size*1.39
			f.transform=Transform3D(facing.scaled(Vector3.ONE*a.size),target)
			scene.bounds(f)
			a.exit=f.position
			f.transform=old
		rot=rot.slerp(facing,peel)
		pos=pos.lerp(a.exit,.49*smoothstep(0.,.54,release)+.51*q)
		pos+=frame.basis.x*.092*a.size*sin(PI*q)
		f.speed=.44*q+.79*sin(PI*q)
		f.scull=sin(PI*q)
		if q>=1.:
			f.pitch=0.
			cancel(f)
	# Signed change of forward vector in the local swimming plane.
	var yaw=previous.x.cross(rot.x).dot(previous.y)
	f.steering=lerpf(f.steering,clampf(yaw/maxf(.001,dt*4.1),-1.,1.),1.-exp(-dt*14.))
	f.transform=Transform3D(rot.scaled(Vector3.ONE*a.size),pos)
