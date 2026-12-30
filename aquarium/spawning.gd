extends Node3D

# Parent poses and the clutch use the same saved wall-clock timestamps.
var shop
var batch=-1
var eggs=[]
var mesh=SphereMesh.new()
var last_stage=-1
var ceiling=[]

func _ready():
	mesh.radial_segments=10
	mesh.rings=5
	process_priority=-2

static func parent_fish(host,uid):
	for i in host.previews:
		if host.state.owned[i].uid==uid: return host.previews[i]
	return null

static func site(host,id,dad):
	var nav=host.clearance
	nav.obstacles()
	nav.habitat.refresh(nav,host.residents())
	var male=parent_fish(host,dad)
	if male==null: return []
	if id==42: return [clampf(male.position.x,-2.,2.),male.ceiling-.16,-.72]
	if id in preload("res://lineage.gd").DRAGONS: return [clampf(male.position.x,-2.,2.),male.ceiling-.16,0.]
	var p=Vector3.ZERO
	if id in [31,32,62,63,64,65]:
		if male.rock_no<0: return []
		p=male.bed
		var stone=nav.habitat.rocks[male.rock_no]
		return [p.x,.69+.2*male.scale.x+maxf(0.,host.garden.height_at(p)-.275),p.z,stone.x,stone.z]
	var best=INF
	var garden=host.garden
	var candidates=[]
	if id==30:
		for key in garden.beds:
			var ij=key.split(",")
			candidates.append(Vector3((int(ij[0])+.5-garden.cols*.5)*garden.dx,.31,(int(ij[1])+.5-garden.rows_z*.5)*garden.dz))
	else:
		for plant in nav.plants: candidates.append(plant[0])
	for q in candidates:
		if id==30: q.y=garden.height_at(q)+.023
		var score=male.position.distance_squared_to(q)
		if score>=best: continue
		var check=q+Vector3.UP*(.3 if id==30 else .13)
		if not nav.habitat.available(nav,male,check): continue
		best=score
		p=q
	return [] if best==INF else [p.x,p.y,p.z]

func oval(parent,at,dims,color):
	var obj=MeshInstance3D.new()
	obj.mesh=mesh
	obj.position=at
	obj.scale=dims
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=.32
	obj.material_override=mat
	parent.add_child(obj)
	return obj

func build(c):
	ceiling.clear()
	var goby=c.id in [31,32,62,63,64,65]
	var a=c.site
	position=Vector3(a[0],a[1],a[2])
	if c.id>=44 and c.id<56:
		# Upright leaf anchored at the selected plant.
		var leaf=oval(self,Vector3(0.,.045,-.019),Vector3(.245,.47,.037),"518643")
		leaf.rotation.z=-.12
	if goby:
		# A low lip joins the selected rock to the nest entrance.
		var toward=Vector3(a[3]-a[0],0,a[4]-a[2])
		var ledge=oval(self,toward*.38+Vector3.UP*.1,Vector3(toward.length()+.6,.23,.49),"66645d")
		ledge.rotation.y=atan2(-toward.z,toward.x)
		ledge.material_override.roughness=.94
		for i in 24:
			var loc=Vector3((i%8-3.5)*.04,0,(floori(i/8.)-1.)*.044)
			var uv=ledge.transform.affine_inverse()*loc
			loc.y=ledge.position.y-.115*sqrt(maxf(0.,1.-4.*(uv.x*uv.x+uv.z*uv.z)))-.023
			ceiling.append(loc)
	for i in 24:
		var egg=oval(self,Vector3.ZERO,Vector3(.026,.054 if goby else .026,.026),"f4d98b")
		oval(egg,Vector3(.06,.15,.32),Vector3.ONE*.38,"fffbe2")
		var eye=oval(egg,Vector3(-.17,-.12,.4),Vector3.ONE*.21,"2a2933")
		eye.hide()
		eggs.append(egg)

func direct(f,label,at,fan=false):
	if not f or f.servicing: return
	if not f.spawning:
		f.finish_activity()
		f.meal_target=null
		f.spawning=true
	f.fanning=fan
	f.activity=label
	f.destination=at.clamp(Vector3(-3.88,.38,-1.26),Vector3(3.88,f.ceiling-.16,1.26))
	f.remaining=1.

func release(f):
	if f and f.spawning:
		f.spawning=false
		f.fanning=false
		f.finish_activity()

func _process(_dt):
	var c=shop.state.clutch
	var now=Time.get_unix_time_from_system()
	if not c.get("main",false) or now>=c.end:
		if batch!=-1:
			for f in shop.previews.values(): release(f)
			for n in get_children(): n.queue_free()
			eggs.clear()
			batch=-1
		return
	if batch!=c.end:
		for n in get_children(): n.queue_free()
		eggs.clear()
		last_stage=-1
		batch=c.end
		build(c)
	var t=now-c.spawn
	var dad=parent_fish(shop,c.dad)
	var mom=parent_fish(shop,c.mom)
	var goby=c.id in [31,32,62,63,64,65]
	var gravel=c.id==30
	if c.id in preload("res://lineage.gd").DRAGONS: position.y=shop.feeding.surface_y()-.16
	if now>=c.hatch or (c.id==42 and t>=12.):
		release(dad)
		release(mom)
	elif c.id>=44 and c.id<56:
		var sweep=sin(t*.78)
		var guard=t>=12.
		var dad_near=sweep>.0 if guard else t>=6.
		var near=position+Vector3(.16,.1+.116*sweep,.27)
		var far=position+Vector3(-.52,.2-.11*sweep,.19)
		direct(dad,"扇卵" if guard and dad_near else ("守护" if guard else "跟随"),near if dad_near else far,guard and dad_near)
		direct(mom,"守护" if guard and dad_near else ("扇卵" if guard else "贴叶产卵"),far if dad_near else near,guard and not dad_near)
	elif c.id==42:
		var lane=Vector3(.68*sin(t),-.28,.15)
		direct(dad,"并游",position+lane)
		direct(mom,"近岸撒卵",position+lane-Vector3(0,.16,.25))
	elif c.id in preload("res://lineage.gd").DRAGONS:
		var arc=Vector3(.63*cos(t*.93),-.29,.39*sin(t*.93))
		direct(dad,"环抱" if t<0. else ("口孵" if c.id in preload("res://lineage.gd").BROOD else "守卵"),position+arc,true)
		direct(mom,"环抱" if t<0. else "巡护",position-arc-Vector3.UP*.58)
	elif t<12.:
		if goby:
			var lean=Vector3(.19*sin(t*.9),-.24,.04)
			direct(mom,"入穴" if t<0. else "石下黏卵",position+lean)
			direct(dad,"引巢" if t<0. else "巢口守候",position+Vector3(.43,-.21,.16))
		else:
			var chasing=t< -2.
			var extent=.65 if chasing else (.17 if gravel else .32)
			var motion=Vector3(extent*sin(t*1.38),(.25 if gravel else .16)+.07*sin(t*2.76),.17*cos(t*1.38))
			var label="逐偶" if chasing else ("摆尾翻砂" if gravel else "并游撒卵")
			direct(mom,label,position+motion)
			var offset=Vector3(-.31*cos(t*1.38),.11,-.13) if chasing else Vector3(.025*sin(t*21.),.02,-.32*mom.scale.x if mom else -.1)
			direct(dad,label,position+motion+offset)
	else:
		release(mom)
		if goby:
			direct(dad,"守巢扇卵",position+Vector3(.14*sin(t*.65),-.24,.15),true)
		else: release(dad)
	var stage=2 if not c.ok and t>(c.hatch-c.spawn)*.4 else (1 if t>(c.hatch-c.spawn)*.48 else 0)
	if c.ok and now>=c.hatch: stage=3
	for i in eggs.size():
		var egg=eggs[i]
		var drop=t-i*.37
		egg.visible=drop>=0. and not (c.id in preload("res://lineage.gd").BROOD and drop>1. and now<c.hatch)
		if stage!=last_stage:
			egg.get_child(1).visible=stage in [1,3]
			egg.material_override.albedo_color=Color("e9e8e0" if stage==2 else "f4d98b")
		if not egg.visible: continue
		if stage==3:
			var age=now-c.hatch
			var u=age*.65+i*3.72
			var swim=smoothstep(0.,45.,age)
			egg.scale=Vector3(.069,.021,.022)
			egg.position=Vector3((.18+.19*swim)*sin(u),(-.13 if goby else .04)+swim*(.18+.11*sin(i+age)),.16*cos(u))
			if c.id in preload("res://lineage.gd").DRAGONS:
				egg.position.y-=.31*swim
				if c.id in preload("res://lineage.gd").BROOD and dad: egg.position=egg.position.lerp(dad.mouth()-position,1.-smoothstep(0.,6.,age))
			egg.rotation.y=u+PI+.1*sin(u*17.)
		elif c.id in preload("res://lineage.gd").DRAGONS:
			egg.position=Vector3(.24*sin(i*2.4),.085+.009*sin(i+t),.17*cos(i*3.6))
			if c.id in preload("res://lineage.gd").BROOD and dad:
				egg.position=egg.position.lerp(dad.mouth()-position,smoothstep(.24,1.,drop))
				if drop>.67: dad.bite=.12
		elif c.id>=44 and c.id<56:
			var row=(i%6-2.5)*.042
			egg.position=Vector3((floori(i/6.)-1.5)*.041+.12*row,.045+row,.006)
		elif goby:
			egg.position=ceiling[i]
			egg.rotation.x=.055*sin(t*11.+i*.21)
		else:
			var from=Vector3(.32*sin(i*.37*1.38),.14,.17*cos(i*.37*1.38))
			var target=Vector3(.38*sin(i*3.72),(.006 if gravel else -.04-.27*absf(sin(i*1.9))),.23*cos(i*1.71))
			egg.position=from.lerp(target,smoothstep(0.,1.55,drop))
	last_stage=stage
