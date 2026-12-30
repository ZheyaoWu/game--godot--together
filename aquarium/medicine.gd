extends Node
var shop
var films=[]
var drops=[]
var buttons=[]
var room=preload("res://ward.gd").new()
var layout=[]
var overview=Button.new()
var walk=Button.new()
var splashed={}
func _ready():
	shop=get_parent()
	add_child(room)
	room.setup(shop)
	room.hide()
	shop.btn(shop.put(shop,overview,18,172,118,40),"鱼房全景",toggle)
	overview.hide()
	shop.btn(shop.put(shop,walk,18,223,118,40),"走进鱼房",func():
		var fry=shop.nursery
		shop.enter_room()
		if shop.walking:
			var gallery=shop.gallery_cache
			if not gallery.built: await gallery.assembled
			if fry: gallery.visit_nursery()
			else: gallery.visit_ward())
	walk.hide()
	for i in 3:
		var film=MeshInstance3D.new()
		film.mesh=QuadMesh.new()
		film.mesh.size=Vector2(2.74,3.27)
		film.position=Vector3((i-1)*2.78,1.78,1.43)
		film.material_override=ShaderMaterial.new()
		film.material_override.shader=preload("res://blue.gdshader")
		film.material_override.render_priority=4
		film.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		room.add_child(film)
		film.set_meta("persistent",true)
		films.append(film)
		var drop=MeshInstance3D.new()
		drop.mesh=SphereMesh.new()
		drop.scale=Vector3(.104,.16,.104)
		drop.material_override=StandardMaterial3D.new()
		drop.material_override.albedo_color=Color("086fff")
		drop.material_override.metallic=.3
		drop.material_override.roughness=.12
		room.add_child(drop)
		drop.set_meta("persistent",true)
		drops.append(drop)
		var b=shop.btn(shop.put(shop,Button.new(),0,0,222,38),"滴入亚甲基蓝",dose.bind(i))
		b.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
		b.position+=Vector2((i-1)*285,-194)
		buttons.append(b)
		b.hide()
		drop.hide()
		film.hide()

func offer():
	var b=shop.gear.offer("亚甲基蓝","单格检疫速度 +50%% · 持续 90 秒\n每瓶 1 次 · 持有 %d 份"%shop.state.blue,20,"",buy)
	b.tooltip_text="进入检疫池，在对应小缸上方滴入"

func buy():
	if shop.state.coins<20:
		shop.notice.text="金币不足"
		return
	var old=shop.state.duplicate(true)
	shop.state.coins-=20
	shop.state.blue+=1
	if shop.family.persist(old):
		shop.soundscape.purchase()
		shop.show_page(3,"已购入，请到检疫池选择单格滴入。")

func toggle():
	room.wide=not room.wide
	overview.text="当前缸架" if room.wide else "鱼房全景"
	room.zoom=1.
	room.frame()

func fits(id,female,elite):
	var next={"id":id,"female":female,"elite":elite,"uid":str(int(shop.state.serial)+1)}
	preload("res://measure.gd").ensure(next,shop.STOCK)
	return fits_batch([next])

func fits_batch(extra):
	# Small fish may use an empty larger tank, never the other way around.
	var available=[0,0,0]
	for k in shop.state.wards: available[int(k)]+=room.COUNT[int(k)]
	for e in shop.state.owned.filter(func(v):return not v.inside)+extra:
		preload("res://measure.gd").ensure(e,shop.STOCK)
		available[0 if e.cm<=12. else (1 if e.cm<=32. else 2)]-=1
	return available[2]>=0 and available[2]+available[1]>=0 and available[2]+available[1]+available[0]>=0

func assign():
	layout=shop.state.wards.duplicate()
	var free=[]
	for i in layout.size():
		for j in room.COUNT[int(layout[i])]: free.append(i*3+j)
	var waiting=shop.state.owned.filter(func(e):return not e.inside)
	for e in waiting: preload("res://measure.gd").ensure(e,shop.STOCK)
	waiting.sort_custom(func(a,b):return a.cm>b.cm)
	for e in waiting:
		var grade=0 if e.cm<=12. else (1 if e.cm<=32. else 2)
		var slot=-1
		for k in range(grade,3):
			for n in free:
				if int(layout[floori(n/3.)])!=k: continue
				if slot<0: slot=n
				if n==e.get("bay_id",-1):
					slot=n
					break
			if slot>=0: break
		# Old saves, mail and returning expeditions must never lose a fish.
		if slot<0:
			slot=layout.size()*3
			layout.append(grade)
		free.erase(slot)
		e.bay_id=slot

func by_slot(id):
	for e in shop.state.owned:
		if not e.inside and e.get("bay_id",-1)==id: return e
	return null

func patient(i):
	return by_slot(shop.quarantine_page*3+i)

func dose(i):
	var e=patient(i)
	var now=Time.get_unix_time_from_system()
	if not e or not shop.viewing or shop.nursery or shop.page>=0 or e.until<=now or now-e.get("blue_at",0)<90: return
	if shop.state.blue<1:
		shop.note.text="请在商店的设备页购买亚甲基蓝"
		return
	var old=shop.state.duplicate(true)
	shop.state.blue-=1
	e.blue_at=now
	# 90 s at 1.5x covers up to 135 s of normal work, even offline.
	e.until-=minf(45.,(e.until-now)/3.)
	if not shop.family.persist(old): shop.note.text=shop.family.error
	shop.update_pool()

func _process(_dt):
	var visible=shop.viewing and not shop.nursery and shop.page<0
	walk.visible=shop.viewing and shop.page<0
	walk.text="走进育苗室" if shop.nursery else "走进检疫室"
	var now=Time.get_unix_time_from_system()
	for i in 3:
		overview.visible=visible
		overview.text="当前缸架" if room.wide else "鱼房全景"
		var id=shop.quarantine_page*3+i
		var e=patient(i) if visible and room.places.has(id) else null
		var t=now-e.get("blue_at",0) if e else 100.
		var b=buttons[i]
		b.visible=e!=null and not room.wide
		if b.visible: b.offset_left=(i-(room.COUNT[int(layout[shop.quarantine_page])]-1)*.5)*285-111
		b.offset_right=b.offset_left+222
		b.disabled=not e or e.until<=now or t<90
		if e: b.text="检疫完成" if e.until<=now else (tr("加速中")+" ×1.5 · %d s"%ceili(90.-t) if t<90 else tr("滴入亚甲基蓝")+"  × %d"%shop.state.blue)
		drops[i].visible=e!=null and t>=0 and t<.5
		films[i].visible=e!=null and t>=.5 and t<14.
		if not e: continue
		var q=room.places[id]
		var top=q[0]+Vector3.UP*q[2]*.46
		if drops[i].visible:
			drops[i].scale=Vector3(.029,.046,.029)*q[2]
			drops[i].position=top+Vector3.UP*.39*(1.-4.*t*t)
		if films[i].visible:
			if t<1. and splashed.get(e.uid)!=e.blue_at:
				splashed[e.uid]=e.blue_at
				preload("res://splash.gd").at(room,top+Vector3.UP*.02,q[1]*.23)
			films[i].position=q[0]+Vector3.BACK*q[3]*.48
			films[i].mesh.size=Vector2(q[1],q[2]*.92)
			films[i].material_override.set_shader_parameter("age",t)
