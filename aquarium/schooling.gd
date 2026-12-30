extends RefCounted
# One snapshot per tank, shared by the swimmers. No node references survive a tick.
static func tick(actor,dt):
	var tank=actor.get_parent()
	if not tank.has_meta("shoals"):
		tank.set_meta("shoals",{"frame":-1,"elapsed":.09,"groups":{}})
	var clock=tank.get_meta("shoals")
	var frame=Engine.get_process_frames()
	if clock.frame==frame: return
	clock.frame=frame
	clock.elapsed+=dt
	if clock.elapsed<.085: return
	var groups={}
	for f in tank.get_children():
		if not f.has_method("uses_shoal") or not f.uses_shoal() or f.is_queued_for_deletion() or not f.visible or not f.is_processing(): continue
		if not f.free_to_play() or f.activity!="":
			f.search_left=0.
			f.delay=0.
			continue
		if not groups.has(f.kind): groups[f.kind]=[]
		groups[f.kind].append(f)
	for k in clock.groups.keys():
		if not groups.has(k): clock.groups.erase(k)
	for kind in groups:
		var members=groups[kind]
		if members.size()>=3 and not members[0].goby and kind not in [17,18,40,45]:
			if not clock.groups.has(kind):
				clock.groups[kind]={"dir":1.,"age":0.,"run":5.,"side":1.,"height":0.,"lane":0.}
			var g=clock.groups[kind]
			if kind<14 or kind==44:
				cruise(members,g,clock.elapsed)
			else:
				guide(members,g,clock.elapsed)
		else:
			clock.groups.erase(kind)
			for f in members:
				f.search_left=0.
				f.delay=0.
		for f in members: f.regroup(members,clock.groups.get(kind))
	clock.elapsed=0.

static func guide(members,g,dt):
	var center=Vector3.ZERO
	var front=-INF
	for f in members:
		center+=f.position
		front=maxf(front,g.dir*f.position.x)
	center/=members.size()
	g.center=center
	g.age+=dt
	var rng=members[0].rng
	# Sparse spontaneous reversals, or a turn ahead of the glass.
	if g.get("crossing",false) and center.x*g.dir<2.14 and g.age<g.run+4.: return
	if g.age<1.65 or (center.x*g.dir<1.82 and g.age<g.run): return
	g.dir=-g.dir
	g.side=-1. if center.z>0. else 1.
	g.age=0.
	g.run=rng.randf_range(4.9,8.8)
	g.height=rng.randf_range(-.21,.21)
	g.lane=rng.randf_range(-.24,.24)
	for f in members:
		# Freeze the wave's starting order so catching up cannot retrigger a turn.
		f.delay=clampf((front+g.dir*f.position.x)*.17,0.,.62)+rng.randf_range(0.,.065)

# In SHAPE order. Seconds between searches, depth of excursion, reaction lag.
const HABITS=[
	[9.,.46,.12],[12.,.36,.10],[10.,.43,.11],[16.,.26,.08],
	[9.,.38,.12],[6.,.52,.16],[6.5,.65,.21],[8.,.55,.16],
	[8.,.45,.13],[11.,.39,.14],[7.,.57,.19],[10.,.32,.09],
	[10.,.41,.11],[7.,.61,.17]
]

static func cruise(members,g,dt):
	var habits=[9.5,.49,.124] if members[0].kind==44 else HABITS[members[0].kind]
	var rng=members[0].rng
	var core=[]
	var center=Vector3.ZERO
	for f in members:
		f.search_left=maxf(0.,f.search_left-dt)
		if f.search_left>0.: continue
		core.append(f)
		center+=f.position
	if core.size()<3:
		core=members.duplicate()
		center=Vector3.ZERO
		for f in core:
			f.search_left=0.
			center+=f.position
	center/=core.size()
	g.center=center
	g.age+=dt
	g.scout=g.get("scout",habits[0]*.45)-dt
	var lead=core[0]
	for f in core:
		if (f.position.x-lead.position.x)*g.dir>0.: lead=f
	var near_wall=lead.position.x*g.dir>2.38 and center.x*g.dir>.42
	var crossing=g.get("crossing",false) and lead.position.x*g.dir<2.58
	if g.age>1.9 and (not crossing or g.age>g.run+4.) and (near_wall or center.x*g.dir>1.73 or g.age>g.run):
		g.dir=-g.dir
		g.side=-1. if lead.position.z>0. else 1.
		g.age=0.
		g.run=rng.randf_range(5.7,9.3)
		g.height=rng.randf_range(-.18,.18)
		g.lane=rng.randf_range(-.26,.26)
		# Snapshot front-to-back order. Only instance IDs persist between ticks.
		core.sort_custom(func(a,b): return a.position.x*g.dir<b.position.x*g.dir)
		for i in core.size():
			var f=core[i]
			f.delay=0.
			if i==0: continue
			var neighbor=core[i-1]
			for j in range(maxi(0,i-5),i-1):
				if f.position.distance_squared_to(core[j].position)<f.position.distance_squared_to(neighbor.position):
					neighbor=core[j]
			f.follow_id=neighbor.get_instance_id()
			f.notice=habits[2]*rng.randf_range(.75,1.25)
			f.delay=.39+.91*float(i)/core.size()
	elif g.age<1.35:
		# See the neighbor start to turn. Fall back to the wave deadline if
		# it leaves the school, stops to eat or gets stuck behind driftwood.
		var turning={}
		for f in core:
			if g.age>=f.delay and cos(f.heading)*g.dir>-.45:
				turning[f.get_instance_id()]=true
		for f in core:
			if f.delay>g.age and turning.has(f.follow_id):
				f.delay=minf(f.delay,g.age+f.notice)
	elif g.scout<=0. and core.size()>=4 and not crossing and absf(center.x)<1.48:
		g.scout=habits[0]*rng.randf_range(.78,1.28)
		var count=clampi(roundi(core.size()*(.53-.37*lead.spec[6])),1,core.size()-3)
		core.erase(lead)
		for i in count:
			var index=rng.randi_range(0,core.size()-1)
			var f=core.pop_at(index)
			f.idle_wait=maxf(f.idle_wait,4.)
			f.search_left=rng.randf_range(1.35,2.35)
			f.search_point=Vector3(clampf(f.position.x+g.dir*rng.randf_range(.18,.62),-2.35,2.35),
				clampf(f.position.y+(.32 if f.kind==11 else -habits[1])*rng.randf_range(.56,1.16),.85,f.ceiling-.52),
				clampf(f.position.z+(.53 if i%2==0 else -.53),-.92,.92))
