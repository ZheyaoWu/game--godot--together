extends Node

# Fish and hardscape use short capsules in tank coordinates.
const Graze=preload("res://grazing.gd")
var shop
var solids=[]
var slices={}
var timber=[]
var plants=[]
var timer=0.0
var habitat=preload("res://habitat.gd").new()

func _ready():
	shop=get_parent()
	process_priority=2
	if shop.preview: process_mode=Node.PROCESS_MODE_ALWAYS

func obstacles():
	solids.clear()
	plants.clear()
	timber.clear()
	var owners=[]
	var tank=shop.get_parent()
	var local=tank.global_transform.affine_inverse()
	for i in shop.garden.models.size():
		var obj=shop.garden.models[i]
		var k=int(shop.state.decor[i].kind)
		if k in [2,3]:
			for c in obj.get_meta("swim_caps",[]):
				solids.append([obj.transform*c[0],obj.transform*c[1],c[2]*obj.scale.x])
				owners.append(obj)
				if k==3: timber.append(solids.back())
		elif k>=4 and k not in [15,16]:
			if not obj.has_meta("canopy"):
				var box=AABB()
				for child in obj.get_children():
					if child is MeshInstance3D: box=box.merge(child.transform*child.get_aabb())
				obj.set_meta("canopy",box)
			var foliage=obj.transform*obj.get_meta("canopy")
			if foliage.size.y>.28:
				var point=foliage.get_center()
				point.y=maxf(.42,point.y+foliage.size.y*.11)
				plants.append([point,minf(.42,foliage.size.x*.48),0])
	for d in shop.gear.devices:
		if not d.visible: continue
		for m in d.get_children():
			if not m is MeshInstance3D or m.position.z<0 or m.position.y>3.6: continue
			var v=m.get_aabb().size
			var h=Vector3.UP*v.y*.5
			solids.append([local*m.global_position-h,local*m.global_position+h,maxf(v.x,v.z)*.54])
	for pipe in [tank.hose,tank.refill]:
		if pipe.visible and pipe.position.y<3.5:
			solids.append([pipe.position,pipe.position+Vector3.UP*4,.116])

	# Bin by tank length so fine twigs across the tank are skipped each frame.
	slices.clear()
	for idx in solids.size():
		var c=solids[idx]
		var box=AABB(c[0],Vector3.ZERO).expand(c[1]).grow(c[2])
		c.append(box)
		if idx<owners.size(): c.append(owners[idx])
		for x in range(floori(box.position.x-.5),floori(box.end.x+.5)+1):
			if not slices.has(x): slices[x]=[]
			slices[x].append(c)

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
		if f.goby: rim.y=(f.depth+.024)*f.scale.x
		if f.has_method("filament"): rim.y=(f.depth+f.spec[4]+.035)*f.scale.x
	elif f.female: rim*=.73
	var head_pad=Vector3.ONE*.14*f.scale.x
	if f.get("form_id") in [4,5,6,7,8]:
		# The full fin span is transverse. Applying it along the length of
		# a nose-on fish can invert the clamp interval in a shallow tank.
		var across=sqrt(maxf(0.,1.-pow(axis.normalized().z,2.)))
		tail=-axis*(.59+f.dimensions[5]*(1.105 if f.form_id>=6 else 1.))
		rim.z=(.026+.29*across)*f.scale.x
		head_pad.z=(.022+.18*across)*f.scale.x
	var a=low-(tail-rim).min(head-head_pad)
	if bay<0 and not shop.viewing and not shop.state.get("strata",{}).is_empty():
		var g=shop.garden
		var floor_y=maxf(g.height_at(f.position),maxf(g.height_at(f.position+tail),g.height_at(f.position+head)))
		a.y=maxf(a.y,floor_y+rim.y-minf(0.,minf(tail.y,head.y)))
	var b=high-(tail+rim).max(head+head_pad)
	if a.z>b.z:
		a.z=(a.z+b.z)*.5
		b.z=a.z
	if is_instance_valid(f.meal_target) or (f.has_method("gulp") and (f.get("station")=="上浮换气" or f.time<f.air_pause)):
		b.y=minf(high.y-.04,high.y-head.y+.048)
	f.position=f.position.clamp(a,b)

func push(a,b):
	var points=Geometry3D.get_closest_points_between_segments(a[0],a[1],b[0],b[1])
	var d=points[0]-points[1]
	var gap=a[2]+b[2]
	if d.length_squared()>=gap*gap: return Vector3.ZERO
	if d.length_squared()<.000001: return Vector3.UP*gap
	return d.normalized()*(gap-d.length())

# A lane is a preference, never permission to pass through a second obstacle.
func blocked(a,b,r,near):
	var box=AABB(a,Vector3.ZERO).expand(b).grow(r)
	for c in near:
		if not box.intersects(c[3]): continue
		var pts=Geometry3D.get_closest_points_between_segments(a,b,c[0],c[1])
		if pts[0].distance_squared_to(pts[1])<(r+c[2])*(r+c[2]): return true
	return false

# Choose both corridors from the same cross-section, before the leading
# fish start steering. Keep each fish's decision until its tail is past.
func split_school(members,g):
	var p=g.center
	var lo=INF
	var hi=-INF
	var front=-INF
	var back=INF
	for c in timber:
		var box=c[3]
		if box.end.y<p.y-.24 or box.position.y>p.y+.24: continue
		if box.position.x>p.x+1.94 or box.end.x<p.x-1.94: continue
		if box.position.z>p.z+.46 or box.end.z<p.z-.46: continue
		lo=minf(lo,box.position.z)
		hi=maxf(hi,box.end.z)
		front=maxf(front,box.end.x)
		back=minf(back,box.position.x)
	if lo==INF: return
	var guard=.14+.48*members[0].scale.x
	if lo-guard< -1.14 or hi+guard>1.14: return
	var entry=back if g.dir>0. else front
	var exit=front if g.dir>0. else back
	var sorted=members.duplicate()
	sorted.sort_custom(func(a,b): return a.position.z<b.position.z)
	for i in sorted.size():
		var f=sorted[i]
		var distance=(entry-f.position.x)*g.dir
		var left=(exit-f.position.x)*g.dir
		if distance>1.48 or left< -f.scale.x: continue
		if "search_left" in f and f.kind<14 and (f.search_left>0. or g.age<f.delay): continue
		if f.lane_memory<=0.:
			f.lane_bias=-1. if i*2<sorted.size() else 1.
		f.lane_memory=.65
		var z=lo-guard if f.lane_bias<0. else hi+guard
		z+=f.lane_bias*.14*sin(PI*i/float(sorted.size()))
		var steer=clampf((z-f.position.z)/maxf(.32,distance-.18),-2.4,2.4)
		f.corridor=Vector3(g.dir,f.school_dir.y*.46,steer).normalized()
		g.crossing=true

func corridors(fish):
	var ready={}
	for f in fish:
		f.corridor=Vector3.ZERO
		if not "kind" in f or not f.free_to_play() or f.activity!="" or f.goby: continue
		if not ready.has(f.kind): ready[f.kind]=[]
		ready[f.kind].append(f)
	for k in ready:
		var members=ready[k]
		var g=members[0].get_parent().get_meta("shoals",{}).get("groups",{}).get(k)
		if g==null: continue
		g.crossing=false
		if members.size()>=4 and g.age>.78: split_school(members,g)

func plan(f):
	f.bypass=Vector3.ZERO
	f.lane_memory=maxf(0.,f.lane_memory-.12)
	if f.bay>=0 or f.courting or is_instance_valid(f.meal_target) or f.activity in ["守石","夜间休息"]: return
	var p=f.position
	var cruise="kind" in f and not f.goby and not f.has_method("gulp") and not f.servicing and f.activity==""
	var travel=f.school_dir if cruise else (f.destination if f.activity!="" else f.goal)-p
	if cruise and not f.corridor.is_zero_approx():
		travel=f.corridor
		f.bypass=travel
	if travel.length_squared()<.006 or (f.get("station")=="沉木伏击" and travel.length()<.32*f.scale.x): return
	var reach=1.1+.58*f.scale.x+.21*f.speed
	if not cruise: reach=minf(reach,travel.length())
	var ahead=travel.normalized()*reach
	var pad=.055+.33*f.scale.x
	var near=[]
	var area=AABB(p,Vector3.ZERO).grow(reach+pad+.18)
	for c in solids:
		if area.intersects(c[3]): near.append(c)
	if not blocked(p,p+ahead,pad,near): return
	var side=f.lane_bias
	if f.lane_memory<=0.:
		side=signf(p.z) if absf(p.z)>.05 else (1. if f.rng.randf()>.5 else -1.)
	var axis=Vector3(ahead.x,0,ahead.z).normalized()
	var across=Vector3(-axis.z,0,axis.x)
	if across.z<0.: across=-across
	if across.is_zero_approx(): across=Vector3.BACK
	var low=Vector3(-3.13,.8,-1.2)
	var high=Vector3(3.13,f.ceiling-.47,1.2)
	if f.activity!="" or f.servicing: low.y=.39
	# Test shallow bends first, then a climb or a turn in place.
	for turn in [.28,.57,.91,1.32,1.74]:
		for way in [across*side,-across*side,Vector3.UP,Vector3.DOWN]:
			var lateral=way.y==0.
			if not lateral and turn<.57: continue
			var v=(ahead.normalized()*cos(turn)+way*sin(turn)).normalized()
			var step=(p+v*reach).clamp(low,high)-p
			if step.length()<.24: continue
			if blocked(p,p+step,pad,near): continue
			f.bypass=step
			if lateral:
				f.lane_bias=signf(way.dot(across))
				f.lane_memory=.84
			return
	# Already within the padded margin: move away from the closest surface.
	var clearance=INF
	for c in near:
		var d=p-Geometry3D.get_closest_point_to_segment(p,c[0],c[1])
		var gap=d.length()-c[2]
		if gap<clearance:
			clearance=gap
			f.bypass=d.normalized()*.42

func refuge(f,source):
	var best=INF
	var result=null
	for clump in plants:
		var q=clump[0]
		var r=clump[1]
		if r<f.scale.x*.29 or q.y>f.ceiling-.25: continue
		var distance=f.position.distance_to(q)
		if distance>3.65 or q.distance_to(source)<.56: continue
		var score=distance-.38*minf(2.,q.distance_to(source))-.44*r+clump[2]*.38
		if score>=best: continue
		var target=q+Vector3(f.rng.randf_range(-.45,.45),.18,f.rng.randf_range(-.45,.45))*r
		if blocked(target,target+Vector3.UP*.01,f.scale.x*.4,solids): continue
		best=score
		result=[target,clump]
	if result==null: return null
	result[1][2]+=1
	return result[0]

func startle(source,caught,selected=[]):
	obstacles()
	for f in shop.residents():
		if f.spawning or f==caught or f in selected or not f.free_to_play() or f.position.distance_to(source)>1.58: continue
		var target=refuge(f,source)
		f.finish_activity()
		f.corridor=Vector3.ZERO
		f.cover=target!=null
		f.activity="躲藏" if f.cover else "避让"
		f.remaining=f.rng.randf_range(3.7,5.6) if f.cover else 1.3
		f.destination=target if f.cover else (f.position+(f.position-source).normalized()*1.4).clamp(Vector3(-3.,.82,-1.),Vector3(3.,f.ceiling-.45,1.))
		plan(f)

func _process(dt):
	if shop.garden.editing:
		for f in shop.residents():
			if f.get("latch"): Graze.cancel(f)
		return
	var fish=[]
	if shop.viewing:
		for f in shop.get_parent().pool.get_children():
			if f.has_meta("patient") and not f.is_queued_for_deletion(): fish.append(f)
	else: fish=shop.residents()
	if fish.is_empty(): return
	timer-=dt
	if timer<=0:
		timer=.12
		if shop.viewing:
			solids.clear()
			slices.clear()
		else:
			obstacles()
			habitat.tend(self,fish,shop.state.playtime)
			corridors(fish)
		for f in fish:
			if shop.viewing or f.get("latch"): continue
			if f.servicing and not f.inspect and not f.cover and f.reaction_time<.25:
				var shelter=refuge(f,f.intake)
				if shelter!=null:
					f.cover=true
					f.route.clear()
					f.goal=shelter
			if not shop.preview and f.rock_no<0 and habits(f,fish,shop.garden.models,shop.garden): shop.family.play(f,f.partner)
			if f.has_method("notice_player") and not f.servicing:
				f.shelter=null
				var best_gap=INF
				for c in timber:
					var spot=(c[0]+c[1])*.5-Vector3.UP*(c[2]+.34*f.scale.x+.09)
					if spot.y<.77 or spot.y>2.15 or absf(spot.z)>.96 or absf(spot.x)>2.82: continue
					var dist=spot.distance_squared_to(f.domain)
					if dist<best_gap and not blocked(spot,spot+Vector3.UP*.02,.21*f.scale.x,solids):
						best_gap=dist
						f.shelter=spot
			plan(f)
	var fixed={}
	var gliding={}
	if not shop.viewing:
		for f in fish:
			if f.get("form_id") in [4,5,6,7,8]:
				Graze.update(f,self,dt)
				if f.latch: fixed[f]=true
				else: gliding[f]=f.last_pose
	# Cache world-space centres and broad phase radii, update after contact.
	var centres=PackedVector3Array()
	var radii=PackedFloat32Array()
	for f in fish:
		centres.append(f.position)
		radii.append(1.15*f.scale.x)
	for pass_id in 3:
		var displaced=false
		for i in fish.size():
			var f=fish[i]
			var a=body(f)
			for j in range(i):
				var r=radii[i]+radii[j]
				if centres[i].distance_squared_to(centres[j])>r*r: continue
				var other=fish[j]
				if f.bay!=other.bay: continue
				if fixed.has(f) and fixed.has(other): continue
				var shift=push(a,body(other))*(1. if fixed.has(f) or fixed.has(other) else .5)
				if shift.is_zero_approx(): continue
				displaced=true
				if not fixed.has(f): f.position+=shift
				if not fixed.has(other):
					other.position-=shift
					bounds(other)
				centres[i]=f.position
				centres[j]=other.position
				a=body(f)
			if fixed.has(f): continue
			if not shop.viewing:
				var box=AABB(a[0],Vector3.ZERO).expand(a[1]).grow(a[2])
				var nearby=slices.get(floori(f.position.x),[]) if f.scale.x<.42 else solids
				for obstacle in nearby:
					if not box.intersects(obstacle[3]): continue
					var shift=push(a,obstacle)
					if not shift.is_zero_approx():
						displaced=true
						f.position+=shift
						a=body(f)
						box=AABB(a[0],Vector3.ZERO).expand(a[1]).grow(a[2])
			bounds(f)
			centres[i]=f.position
		if not displaced: break
	# Several overlapping branch capsules can otherwise shove a low swimmer
	# half a body length in one tick. Keep the hard tank bounds authoritative.
	for f in gliding:
		var prior=gliding[f]
		var limit=minf(.05,dt)*(1.52+1.21*f.scale.x)
		if f.position.distance_squared_to(prior.origin)>limit*limit:
			if not is_equal_approx(prior.basis.x.length(),f.scale.x): continue
			f.position=prior.origin.move_toward(f.position,limit)
			bounds(f)
			# A turn close to glass can force more translation than a
			# stroke allows. Delay the rotation instead of crossing glass.
			for attempt in 4:
				var distance=f.position.distance_to(prior.origin)
				if distance<=limit*1.05 or prior.basis.determinant()<=0.: break
				f.transform=prior.interpolate_with(f.transform,.92*limit/distance)
				bounds(f)

static func habits(f,fish,models,garden=null):
	if f.has_method("filament") or f.has_method("gulp") or not f.free_to_play() or f.activity!="": return
	f.idle_wait-=.12
	if f.idle_wait>0: return
	f.idle_wait=f.rng.randf_range(12.,25.)*[1.2,.73,.8,1.3,1.5,.84][f.nature]
	# Preserve a swimming core during independent pecking and social play.
	var grouped="search_left" in f and f.kind<14
	var can_chase=true
	var available=1
	var population=1
	if grouped:
		if f.search_left>0.: return
		for b in fish:
			if b==f or b.get_script()!=f.get_script() or b.kind!=f.kind: continue
			population+=1
			if b.free_to_play() and b.activity=="" and b.search_left<=0.: available+=1
		if population>=3:
			var reserve=maxi(3,ceili(population*f.spec[6]*.84))
			if available<=reserve: return
			can_chase=available>=reserve+2
	var peers=[]
	for b in fish:
		if b==f or b.rock_no>=0 or not b.free_to_play() or b.activity!="" or b.get_script()!=f.get_script(): continue
		if "kind" in f and b.kind!=f.kind: continue
		if grouped and b.search_left>0.: continue
		peers.append(b)
	peers.sort_custom(func(a,b):return a.position.distance_squared_to(f.position)<b.position.distance_squared_to(f.position))
	if not "kind" in f and f.strain()>=0 and f.rng.randf()<.9:
		if f.mingle(peers): return f.activity=="结伴巡游"
		# Explore nearby surfaces instead of starting a generic chase.
		peers.clear()
	if peers and f.nature in [3,4] and f.position.distance_to(peers[0].position)<1.15:
		f.activity="避让"
		f.remaining=1.1
		f.destination=(f.position+(f.position-peers[0].position).normalized()*1.3).clamp(Vector3(-3.,1.,-.8),Vector3(3.,2.7,.8))
		return
	var chasing=0
	for b in fish:
		if "kind" in f and "kind" in b and b.kind==f.kind and b.activity in ["领跑","追逐"]: chasing+=1
	if peers and not chasing and can_chase and f.rng.randf()<[.16,.74,.88,.05,.07,.57][f.nature]:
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
	var guppy=not "kind" in f and f.strain()>=0
	if guppy:
		f.remaining=4.6
		target=Vector3(clampf(p.x+cos(f.heading)*.53,-3.,3.),.54,p.z)
		if garden: target.y=maxf(.39,garden.height_at(target)+.06)
	if f.rng.randf()<(.73 if guppy else .74):
		for obj in models:
			var q=obj.position+Vector3.UP*.22
			if obj.has_meta("points"):
				var pts=obj.get_meta("points")
				q=obj.transform*pts[f.rng.randi_range(0,pts.size()-1)]
			else: q.y+=minf(.8,obj.scale.y*.5)
			if guppy and (q.y<.38 or q.y>f.ceiling-.18): continue
			if q.distance_to(p)<best:
				target=q
				best=q.distance_to(p)
	f.destination=target
