extends Node
var shop
var films=[]
var drops=[]
var buttons=[]
func _ready():
	shop=get_parent()
	var tank=shop.get_parent()
	for i in 3:
		var film=MeshInstance3D.new()
		film.mesh=QuadMesh.new()
		film.mesh.size=Vector2(2.74,3.27)
		film.position=Vector3((i-1)*2.78,1.78,1.43)
		film.material_override=ShaderMaterial.new()
		film.material_override.shader=preload("res://blue.gdshader")
		film.material_override.render_priority=4
		film.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tank.pool.add_child(film)
		films.append(film)
		var drop=MeshInstance3D.new()
		drop.mesh=SphereMesh.new()
		drop.scale=Vector3(.104,.16,.104)
		drop.material_override=StandardMaterial3D.new()
		drop.material_override.albedo_color=Color("086fff")
		drop.material_override.metallic=.3
		drop.material_override.roughness=.12
		tank.pool.add_child(drop)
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

func assign():
	var free=range(int(shop.state.bays))
	var waiting=[]
	for e in shop.state.owned:
		if e.inside: continue
		var k=int(e.get("bay_id",-1))
		if k in free: free.erase(k)
		else: waiting.append(e)
	for e in waiting:
		if free: e.bay_id=free.pop_front()

func patient(i):
	for e in shop.state.owned:
		if not e.inside and e.get("bay_id",-1)==shop.quarantine_page*3+i: return e
	return null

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
	var now=Time.get_unix_time_from_system()
	for i in 3:
		var e=patient(i) if visible else null
		var t=now-e.get("blue_at",0) if e else 100.
		var b=buttons[i]
		b.visible=e!=null
		b.disabled=not e or e.until<=now or t<90
		if e: b.text="检疫完成" if e.until<=now else ("加速中 ×1.5 · %d 秒"%ceili(90.-t) if t<90 else "滴入亚甲基蓝  × %d"%shop.state.blue)
		drops[i].visible=t>=0 and t<.5
		if drops[i].visible: drops[i].position=Vector3((i-1)*2.78,4.66-4.96*t*t,1.42)
		films[i].visible=t>=.5 and t<90
		if films[i].visible: films[i].material_override.set_shader_parameter("age",t)
