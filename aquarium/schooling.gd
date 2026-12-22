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
		if f.get_script()!=actor.get_script() or f.is_queued_for_deletion() or not f.visible or not f.is_processing(): continue
		if f.bay>=0 or f.courting or f.servicing or f.activity!="" or is_instance_valid(f.meal_target): continue
		if not groups.has(f.kind): groups[f.kind]=[]
		groups[f.kind].append(f)
	for kind in groups:
		var members=groups[kind]
		if members.size()>=3 and not members[0].goby:
			if not clock.groups.has(kind):
				clock.groups[kind]={"dir":1.,"age":0.,"run":5.,"side":1.,"height":0.,"lane":0.}
			guide(members,clock.groups[kind],clock.elapsed)
		else:
			clock.groups.erase(kind)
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
