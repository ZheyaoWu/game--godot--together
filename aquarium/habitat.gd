extends RefCounted

# Site choices are regenerated in permanent fish-number order, never in
# transient node order. No node references or timers go into a save.
const SLEEP=["寻找歇脚处","夜间休息"]
const GUARD=["回到岩边","守石","巡领地"]
const CONTEST=["驱赶同类","退让"]
var layout=[]
var rocks=[]
var leaves=[]

func refresh(nav,fish):
	var key=[]
	for i in nav.shop.garden.models.size():
		var obj=nav.shop.garden.models[i]
		key.append(obj.get_instance_id())
		if int(nav.shop.state.decor[i].kind) not in [15,16]: key.append(obj.position)
	for f in fish: key.append(f.get_instance_id())
	if key==layout: return
	layout=key
	rocks.clear()
	leaves.clear()
	for i in nav.shop.garden.models.size():
		var obj=nav.shop.garden.models[i]
		if int(nav.shop.state.decor[i].kind)!=2: continue
		var box=AABB(obj.position,Vector3.ZERO)
		for c in obj.get_meta("swim_caps",[]):
			for p in [c[0],c[1]]:
				box=box.expand(obj.transform*p)
		if box.position.y<=.85: rocks.append(box.get_center())
	for plant in nav.plants: leaves.append(plant[0])
	var order=fish.duplicate()
	order.sort_custom(func(a,b):return a.tag_number<b.tag_number)
	var taken={}
	var beds=[]
	for f in order:
		var rng=RandomNumberGenerator.new()
		rng.seed=14963+f.tag_number*709
		f.rhythm_offset=rng.randf()
		f.rock_no=-1
		f.next_patrol=f.time+4.+f.rhythm_offset*9.
		var bottom=f.get("goby")==true
		if bottom and rocks.size()>0:
			var first=rng.randi_range(0,rocks.size()-1)
			for j in rocks.size():
				var index=(first+j)%rocks.size()
				if taken.has(index): continue
				var perch=stone_side(nav,f,rocks[index],rng.randf()*TAU)
				if perch==null: continue
				f.rock_no=index
				taken[index]=true
				f.bed=perch
				break
		if f.rock_no<0: f.bed=rest_site(nav,f,rng,beds,bottom)
		beds.append(f.bed)
		if f.activity in SLEEP or f.activity in GUARD or f.activity in CONTEST: f.finish_activity()

func available(nav,f,q):
	var r=f.scale.x
	return not nav.blocked(q-Vector3.RIGHT*.82*r,q+Vector3.RIGHT*.5*r,.36*r+.075,nav.solids)

func stone_side(nav,f,center,start):
	for ring in 7:
		var radius=.27+ring*.15
		for i in 12:
			var a=start+i*TAU/12.
			var q=Vector3(center.x+radius*cos(a),.4+.22*f.scale.x,center.z+radius*sin(a))
			if absf(q.x)>3.55 or absf(q.z)>1.19: continue
			if available(nav,f,q): return q
	return null

func rest_site(nav,f,rng,beds,bottom):
	var guppy=not "kind" in f
	var best=-INF
	var choice=Vector3(0,.55 if bottom else 1.35,-.92)
	# Spread sleepers between shoots, including when there are few plants.
	for i in 20:
		var in_grass=i<14 and not leaves.is_empty()
		var q=Vector3(rng.randf_range(-3.35,3.35),rng.randf_range(.62,1.14),rng.randf_range(-1.12,1.12))
		if in_grass:
			q=leaves[rng.randi_range(0,leaves.size()-1)]+Vector3(rng.randf_range(-.25,.25),rng.randf_range(-.17,.18),rng.randf_range(-.23,.23))
		if bottom: q.y=.44+.22*f.scale.x
		elif guppy: q.y+=.67
		elif f.kind==1: q.y-=.17
		elif f.kind==14: q.y+=.24
		q=q.clamp(Vector3(-3.5,.43,-1.18),Vector3(3.5,2.56,1.18))
		var score=.76 if in_grass else 0.
		score+=rng.randf()*.14
		for b in beds: score-=1.4*(1.-smoothstep(.06,.42+f.scale.x*.45,q.distance_to(b)))
		if score>best and available(nav,f,q):
			choice=q
			best=score
	return choice

func go(f,label,q,duration=1.):
	if f.activity!=label:
		f.partner=null
		f.bypass=Vector3.ZERO
		f.activity=label
	f.destination=q
	f.remaining=duration

func tend(nav,fish,elapsed):
	refresh(nav,fish)
	var phase=fmod(elapsed,1200.)
	for f in fish:
		var offset=f.rhythm_offset
		var evening=720.+offset*12.
		var morning=2.+offset*14.
		var asleep=phase>=evening or (elapsed>=1200. and phase<morning)
		if f.get("kind") in [0,1]:
			var dark=smoothstep(720.,740.+offset*8.,phase)
			if elapsed>=1200. and phase<30.: dark=1.-smoothstep(0.,morning+9.,phase)
			if absf(f.night_tint-dark)>.005 or (dark!=f.night_tint and dark in [0.,1.]):
				f.night_tint=dark
				for skin in f.skins: skin.set_shader_parameter("night_rest",dark)
		if f.spawning or not f.free_to_play() or f.activity in ["躲藏","避让"]: continue
		if f.has_method("gulp") and (f.display_time>0 or f.retreat>0):
			if f.activity in SLEEP: f.finish_activity()
			continue
		if asleep:
			var q=f.bed
			q.y=minf(q.y,f.ceiling-.28)
			var settled=f.position.distance_to(q)<f.berth_radius()+(.1 if f.activity=="夜间休息" else 0.)
			go(f,"夜间休息" if settled else "寻找歇脚处",q)
		elif f.activity in SLEEP:
			f.finish_activity()
			f.idle_wait=8.
			f.next_patrol=f.time+3.+offset*6.
		if asleep or f.rock_no<0 or f.get("form_id") in [4,5,6,7,8]: continue
		if f.activity in CONTEST: continue
		if f.activity=="巡领地" and f.remaining>.16: continue
		if f.time>=f.next_patrol:
			f.next_patrol=f.time+f.rng.randf_range(7.,16.)
			var q=f.bed+Vector3(f.rng.randf_range(-1.55,1.55),.12,f.rng.randf_range(-.57,.57))
			go(f,"巡领地",q.clamp(Vector3(-3.5,.42,-1.18),Vector3(3.5,.92,1.18)),2.3)
		else:
			go(f,"守石" if f.position.distance_to(f.bed)<f.berth_radius() else "回到岩边",f.bed)
	if phase<720.: defend(fish)

func defend(fish):
	for owner in fish:
		if owner.rock_no<0 or not owner.free_to_play() or owner.activity not in GUARD: continue
		if owner.time<owner.truce or owner.position.distance_to(owner.bed)>.74: continue
		var radius=(.74 if owner.female else 1.06)+.24*owner.scale.x
		for guest in fish:
			if guest==owner or guest.get("kind")!=owner.kind or not guest.free_to_play(): continue
			if guest.time<guest.truce or (guest.activity!="" and guest.activity not in GUARD): continue
			if guest.position.distance_to(owner.bed)>radius: continue
			if guest.rock_no>=0 and guest.position.distance_to(guest.bed)<.32: continue
			var away=guest.position-owner.bed
			away.y=0.
			if away.length()<.01: away=Vector3.RIGHT
			var end=guest.position+away.normalized()*1.21
			if absf(end.x)>3.55 or absf(end.z)>1.18:
				end=guest.position+Vector3(-signf(guest.position.x),.14,-guest.position.z)
			go(owner,"驱赶同类",owner.bed+away.limit_length(.69),.74)
			go(guest,"退让",end.clamp(Vector3(-3.6,.45,-1.23),Vector3(3.6,1.3,1.23)),1.16)
			owner.truce=owner.time+(13. if owner.female else 8.)
			guest.truce=guest.time+6.
			owner.next_patrol=owner.time+5.
			break
