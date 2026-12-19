extends Node

# Fish and hardscape use short capsules in tank coordinates.
var shop
var solids=[]
var timer=0.0

func _ready():
	shop=get_parent()
	process_priority=2

func obstacles():
	solids.clear()
	for i in shop.garden.models.size():
		var obj=shop.garden.models[i]
		var k=int(shop.state.decor[i].kind)
		if k==2 or k==3:
			for c in obj.get_meta("caps",[]):
				solids.append([obj.global_transform*c[0],obj.global_transform*c[1],c[2]*obj.scale.x])
		elif k==10 or k==5:
			var p=obj.position
			solids.append([p,p+Vector3.UP*obj.scale.y,.19*obj.scale.x])
	for d in shop.gear.devices:
		if not d.visible: continue
		for m in d.get_children():
			if not m is MeshInstance3D or m.position.z<0 or m.position.y>3.6: continue
			var v=m.get_aabb().size
			var h=Vector3.UP*v.y*.5
			solids.append([m.global_position-h,m.global_position+h,maxf(v.x,v.z)*.54])
	var tank=shop.get_parent()
	for pipe in [tank.hose,tank.refill]:
		if pipe.visible and pipe.position.y<3.5:
			solids.append([pipe.position,pipe.position+Vector3.UP*4,.116])

func body(f):
	var axis=f.basis.x
	if "kind" in f:
		return [f.position+axis*.38,f.position-axis*.81,maxf(.18,f.depth*.88)*f.scale.x]
	return [f.position+axis*.38,f.position-axis*(.64 if f.female else .89),(.235 if f.female else .21)*f.scale.x]

func bounds(f):
	var bay=f.bay
	var x=0.0 if bay<0 else (bay-1)*2.78
	var width=4.14 if bay<0 else 1.36
	var low=Vector3(x-width,.31,-1.45)
	var high=Vector3(x+width,f.ceiling-.03,1.45)
	var axis=f.basis.x
	var tail=-axis*(.84 if f.female else 1.1)
	var head=axis*.56
	var rim=Vector3(.17,.425,.31)*f.scale.x
	if "kind" in f:
		tail=-axis*1.06
		rim.y=(f.depth+.22)*f.scale.x
	elif f.female: rim*=.73
	var a=low-(tail-rim).min(head-Vector3.ONE*.14*f.scale.x)
	var b=high-(tail+rim).max(head+Vector3.ONE*.14*f.scale.x)
	f.position=f.position.clamp(a,b)

func push(a,b):
	var points=Geometry3D.get_closest_points_between_segments(a[0],a[1],b[0],b[1])
	var d=points[0]-points[1]
	var gap=a[2]+b[2]
	if d.length_squared()>=gap*gap: return Vector3.ZERO
	if d.length_squared()<.000001: return Vector3.UP*gap
	return d.normalized()*(gap-d.length())

func plan(f,fish):
	if f.courting or f.servicing or f.bay>=0: return
	var forward=(f.goal-f.position).normalized()
	var end=f.position+forward*minf(1.25,f.position.distance_to(f.goal))
	# Yield vertically before head-on encounters, keeping the same side until clear.
	for other in fish:
		if other==f: continue
		var delta=other.position-f.position
		var reach=.72*(f.scale.x+other.scale.x)+.65
		if delta.length_squared()>reach*reach or forward.dot(delta)<.1: continue
		var gap=.28*(f.scale.x+other.scale.x)
		if absf(delta.y)>gap or absf(delta.z)>gap: continue
		if forward.dot(other.basis.x.normalized())>0: continue
		var up=delta.y<0 if absf(delta.y)>.02 else f.get_instance_id()<other.get_instance_id()
		f.goal.y=clampf(other.position.y+(gap+.14 if up else -gap-.14),.9,2.72)
		break
	var path=[f.position,end,.26*f.scale.x+.08]
	for obstacle in solids:
		if push(path,obstacle).is_zero_approx(): continue
		var top=maxf(obstacle[0].y,obstacle[1].y)+obstacle[2]+path[2]+.14
		if top<2.85:
			f.goal.y=maxf(top,f.goal.y)
			f.detour=top
		else:
			f.goal.z=.55 if obstacle[0].z<0 else -.55
			f.goal.x=clampf(f.position.x-forward.x*.7,-3,3)
		break

func _process(dt):
	if shop.garden.editing: return
	var fish=[]
	if shop.viewing:
		for f in shop.get_parent().pool.get_children():
			if f.has_meta("patient") and not f.is_queued_for_deletion(): fish.append(f)
	else: fish=shop.residents()
	if fish.is_empty(): return
	timer-=dt
	if timer<=0:
		timer=.12
		if not shop.viewing: obstacles()
		for f in fish:
			if not shop.viewing and habits(f,fish,shop.garden.models): shop.family.play(f,f.partner)
			if f.activity=="": plan(f,fish)
	for pass_id in 3:
		for i in fish.size():
			var f=fish[i]
			var a=body(f)
			for j in range(i):
				var other=fish[j]
				if f.bay!=other.bay: continue
				if f.position.distance_squared_to(other.position)>pow(1.15*(f.scale.x+other.scale.x),2): continue
				var shift=push(a,body(other))*.5
				if shift.is_zero_approx(): continue
				f.position+=shift
				other.position-=shift
				bounds(other)
				a=body(f)
			if not shop.viewing:
				for obstacle in solids:
					if absf(f.position.x-obstacle[0].x)>1.2*f.scale.x+obstacle[2]+absf(obstacle[1].x-obstacle[0].x): continue
					var shift=push(a,obstacle)
					if not shift.is_zero_approx():
						f.position+=shift
						a=body(f)
			bounds(f)

static func habits(f,fish,models):
	if not f.free_to_play() or f.activity!="": return
	f.idle_wait-=.12
	if f.idle_wait>0: return
	f.idle_wait=f.rng.randf_range(12.,25.)*[1.2,.73,.8,1.3,1.5,.84][f.nature]
	var peers=[]
	for b in fish:
		if b==f or not b.free_to_play() or b.activity!="" or b.get_script()!=f.get_script(): continue
		if "kind" in f and b.kind!=f.kind: continue
		peers.append(b)
	peers.sort_custom(func(a,b):return a.position.distance_squared_to(f.position)<b.position.distance_squared_to(f.position))
	if peers and f.nature in [3,4] and f.position.distance_to(peers[0].position)<1.15:
		f.activity="避让"
		f.remaining=1.1
		f.destination=(f.position+(f.position-peers[0].position).normalized()*1.3).clamp(Vector3(-3.,1.,-.8),Vector3(3.,2.7,.8))
		return
	var chasing=0
	for b in fish:
		if "kind" in f and "kind" in b and b.kind==f.kind and b.activity in ["领跑","追逐"]: chasing+=1
	if peers and not chasing and f.rng.randf()<[.16,.74,.88,.05,.07,.57][f.nature]:
		var b=peers[0]
		f.partner=b
		b.partner=f
		f.activity="追逐"
		b.activity="领跑"
		f.remaining=f.rng.randf_range(2.6,4.4)
		b.remaining=f.remaining
		b.idle_wait=14.
		b.destination=Vector3(-2.9 if b.position.x>0 else 2.9,f.rng.randf_range(1.,2.6),.92 if b.position.z<0 else -.92)
		return true
	f.activity="啄食"
	f.remaining=7.
	var p=f.position
	var target=Vector3(p.x,p.y,1.44 if p.z>0 else -1.44)
	if absf(p.x)>2.8: target=Vector3(signf(p.x)*4.13,p.y,p.z)
	var best=3.8 if f.nature==5 else 2.7
	if f.rng.randf()<.74:
		for obj in models:
			var q=obj.position+Vector3.UP*.22
			if obj.has_meta("points"):
				var pts=obj.get_meta("points")
				q=obj.transform*pts[f.rng.randi_range(0,pts.size()-1)]
			else: q.y+=minf(.8,obj.scale.y*.5)
			if q.distance_to(p)<best:
				target=q
				best=q.distance_to(p)
	f.destination=target
