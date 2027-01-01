extends "res://river_bank.gd"

const Models=preload("res://fish_models.gd")
const STOCK=[45,51,52,53,21,17,3,5,6,10,11,15]
const SIZES=[1.64,1.91,1.94,1.89,.86,.78,.82,.83,.81,.85,.84,.83]
const START=[5,6,0,3,14,0,5,0,0,0,0,0]
const LIGHTS=["溪谷天光","黑水夕照","月下深潭"]
const TONES=["328993","866231","264677"]
const BEAMS=["e6ffff","ffd58e","97d5ff"]
const LIMIT=48
var room
var shop
var layout
var occupants=[]
var elapsed=0.
var active=false
var saved_cam
var saved_projection
var saved_near
var saved_size
var saved_fov
var resume=false
var selected=-1
var mode=0
var tool=-1
var history=[]
var panel=Panel.new()
var layer=CanvasLayer.new()
var cursor_ring=MeshInstance3D.new()
var controls=[]
var status
var current
var fish_num
var shoal
var lighting
var drag=false
var start_drag
var lamps=[]

func install(host):
	room=host
	shop=host.shop
	position=room.suite.river_center()
	rotation.y=-PI*.5
	scaffold()
	for x in [-8.,8.]:
		var lamp=OmniLight3D.new()
		lamp.position=Vector3(x,23.,3.)
		lamp.omni_range=26.
		lamp.omni_attenuation=.78
		lamp.light_energy=3.4
		add_child(lamp)
		lamps.append(lamp)
	for i in STOCK.size(): occupants.append([])
	layout=shop.state.get("river",{"bed":RIVER,"fish":START,"light":0}).duplicate(true)
	build_ui()
	rebuild()

func adjust(item):
	item[0]=int(item[0])
	var k=item[0]
	var s=clampf(item[3],.32,[1.,1.89,1.88,1.66,2.,2.,1.39][k])
	var rot=Basis(Vector3.UP,deg_to_rad(item[4]))
	var bounds=Transform3D(rot,Vector3.ZERO)*forms[k].get_aabb()
	s=minf(s,minf(33./bounds.size.x,21./bounds.size.z))
	item[3]=s
	item[1]=clampf(item[1],-16.71-s*bounds.position.x,16.71-s*bounds.end.x)
	item[2]=clampf(item[2],-10.73-s*bounds.position.z,10.73-s*bounds.end.z)
	return Transform3D(rot.scaled(Vector3.ONE*s),Vector3(item[1],SAND-.06,item[2]))

func rebuild():
	for node in garden.get_children():
		garden.remove_child(node)
		node.queue_free()
	for item in layout.bed:
		var part=MeshInstance3D.new()
		part.transform=adjust(item)
		part.mesh=forms[item[0]]
		part.material_override=mats[2 if item[0] in [0,6] else 1 if item[0]==1 else 3]
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		garden.add_child(part)
		if item[0] in [0,6]:
			var fern=MeshInstance3D.new()
			fern.mesh=forms[7 if item[0]==0 else 8]
			fern.material_override=mats[3]
			fern.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.add_child(fern)
	for i in STOCK.size():
		var group=occupants[i]
		var count=int(layout.fish[i])
		while group.size()>count: group.pop_back().queue_free()
		while group.size()<count:
			var f=Models.make(shop.STOCK[STOCK[i]][0])
			f.tag_number=100*i+group.size()
			f.palette=shop.family.palette({"id":STOCK[i]})
			f.courting=true
			add_child(f)
			f.scale=Vector3.ONE*SIZES[i]*(1.+.084*sin(f.tag_number*7.3))
			f.rhythm_offset=fposmod(f.tag_number*.618,1.)
			f.phase=f.rhythm_offset*TAU
			group.append(f)
	shade_bed()
	set_light()
	update_panel()
	cruise(.0)

func shade_bed():
	var shades=PackedVector3Array()
	for item in layout.bed:
		shades.append(Vector3(item[1],item[2],[4.4,2.8,2.,1.52,1.6,1.74,3.6][item[0]]*item[3]))
	shades.resize(40)
	mats[0].set_shader_parameter("bases",shades)
	mats[0].set_shader_parameter("count",layout.bed.size())

func set_light():
	var k=int(layout.light)
	var dye=Color(BEAMS[k])
	wash.material_override.set_shader_parameter("tint",Color(TONES[k]))
	for part in [volume,water_top]: part.material_override.set_shader_parameter("water",Color(TONES[k]))
	for m in mats: m.set_shader_parameter("light_dye",dye)
	for lamp in lamps:
		lamp.light_color=dye
		lamp.light_energy=[4.6,3.2,2.7][k]
	for group in occupants:
		for f in group:
			Models.light_skin(f,Vector4(-.47,.9,.31,.87),1.,dye,true)

func _process(dt):
	if not room or not room.built: return
	elapsed+=minf(.08,dt)
	cruise(dt)

func cruise(dt):
	for i in occupants.size():
		var group=occupants[i]
		for j in group.size():
			var f=group[j]
			var pose=f.rhythm_offset*TAU
			var rate=(.19 if i<4 else .256)+.008*cos(pose)
			var a=elapsed*rate+i*2.41+j*(.85 if i<4 else .17)+.11*sin(pose+elapsed*.51)
			var y=7.7+fposmod(i*5.7+j*1.61,12.)+1.61*sin(a*2.16+pose)
			if i>=4: y=16.1+3.18*sin(a*.92+i)+2.03*cos(pose)+.72*sin(a*2.16+pose)
			var span=12.+1.73*sin(pose*3.1)
			var z=3.42+3.68*cos(a)+1.45*sin(pose)
			var x=span*sin(a)
			for item in layout.bed:
				var height=[23.,2.8,3.,11.8,4.,5.,13.][item[0]]*item[3]
				if y>height+SAND+1.1: continue
				var d=absf(x-item[1])
				var gap=(3.8 if item[0] in [0,6] else 2.15)*item[3]+.77
				if d<gap+2. and absf(z-item[2])<gap+2.:
					var side=1. if item[2]<4. else -1.
					var push=gap-(z-item[2])*side
					z+=(1.-smoothstep(height+SAND-1.,height+SAND+1.1,y))*side*maxf(0.,push)*(1.-smoothstep(.5,gap+2.,d))*(1.-smoothstep(gap,gap+2.,absf(z-item[2])))
			var p=Vector3(x,y,clampf(z,-8.9,8.9))
			if dt>0.: p=f.position.move_toward(p,dt*5.4)
			var velocity=p-f.position
			var target=atan2(3.68*sin(a),span*cos(a)) if dt==0. else atan2(-velocity.z,velocity.x)
			var diff=angle_difference(f.heading,target)
			f.heading=target if dt==0. else f.heading+clampf(diff,-3.*dt,3.*dt)
			f.pitch=.135*cos(a*2.16+pose)
			f.steering=clampf(diff*.69,-.84,.84)
			f.speed=.24+.36*absf(cos(a))+.061*sin(pose+elapsed*3.8)
			f.position=p

func hit(p,ray,distance):
	if not room.orbit and (room.feet.z>room.back_z() or room.in_nursery() or room.feet.x< -11.): return false
	var point=AABB(Vector3(-17.,1.,-11.),Vector3(34.,26.,22.)).intersects_ray(to_local(p),global_basis.inverse()*ray)
	return point!=null and point.distance_to(to_local(p))<distance

func open():
	if active or room.locked or room.editor.visible: return
	resume=room.following or room.alt_return
	room.alt_return=false
	saved_cam=room.cam.transform
	saved_fov=room.cam.fov
	saved_size=room.cam.size
	saved_near=room.cam.near
	saved_projection=room.cam.projection
	active=true
	room.follow(false)
	room.ui.hide()
	layer.show()
	history.clear()
	selected=-1
	tool=-1
	view(0)
	update_panel()

func close(save):
	if not active: return
	if save:
		var next=shop.state.duplicate()
		next.river=layout.duplicate(true)
		next.playtime=room.sky_time.playtime
		if not shop.write_state(next):
			status.text="保存失败，请重试或取消"
			return
		shop.state.river=next.river
		shop.state.playtime=next.playtime
	else:
		layout=shop.state.get("river",{"bed":RIVER,"fish":START,"light":0}).duplicate(true)
		selected=-1
		rebuild()
	active=false
	drag=false
	layer.hide()
	cursor_ring.hide()
	toggle_top(false)
	room.cam.h_offset=0.
	room.cam.near=saved_near
	room.cam.projection=saved_projection
	room.cam.size=saved_size
	room.cam.transform=saved_cam
	room.cam.fov=saved_fov
	room.ui.show()
	if resume and not room.orbit: room.follow(true)

func visit():
	for offset in [Vector3(-24.,10.54,39.),Vector3(-21.,10.54,34.),Vector3(0.,10.54,36.),Vector3(-29.,10.54,13.),Vector3(0.,10.54,17.)]:
		var spot=to_global(offset)
		if not room.annex.can_walk(spot): continue
		close(true)
		if active: return
		room.walk_from(spot,to_global(Vector3.UP*13.9))
		room.cam.fov=61.
		return
	status.text="观赏位被挡住了，可选保存返回"

func toggle_top(on):
	water_top.visible=not on
	canopy.visible=not on
	volume.visible=not on

func view(i):
	mode=i
	drag=false
	toggle_top(i==2)
	var cam=room.cam
	var aspect=get_viewport().get_visible_rect().size.aspect()
	var off=.5*panel.size.x*panel.scale.x/get_viewport().get_visible_rect().size.y
	var aim=Vector3(0,13.55,0)
	var eye=[Vector3(0,13.,43.),Vector3(-27.,11.,43.),Vector3(.0,40.,.001)][i]
	if i==2: aim=Vector3(0,SAND,0)
	cam.near=[14.,14.,12.][i]
	cam.position=to_global(eye)
	cam.look_at(to_global(aim))
	cam.fov=clampf(maxf([56.,55.,39.][i],rad_to_deg(2.*atan([19.,23.,19.][i]/((aspect-2.*off)*[32.,32.,38.][i])))),35.,99.)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL if i==2 else Camera3D.PROJECTION_PERSPECTIVE
	cam.size=maxf(25.,36./(aspect-2.*off))
	cam.h_offset=cam.size*off if i==2 else 2.*tan(deg_to_rad(cam.fov*.5))*eye.distance_to(aim)*off
	update_panel()

func words(title,x,y,w,sz=15):
	return shop.caption(shop.put(panel,Label.new(),x,y,w,30),title,sz,"eff9ee")

func action(title,x,y,w,cb):
	var b=shop.btn(shop.put(panel,Button.new(),x,y,w,35),title,cb)
	b.add_theme_font_size_override("font_size",15)
	b.focus_mode=Control.FOCUS_NONE
	return b

func build_ui():
	layer.layer=35
	add_child(layer)
	layer.add_child(panel)
	panel.add_theme_stylebox_override("panel",shop.style("0d3335f7","64958b",16))
	panel.size=Vector2(288,609)
	resize_editor()
	get_viewport().size_changed.connect(resize_editor)
	words("洄游   /   淡水巨缸",15,9,258,20)
	for i in 3: controls.append(action(["正面","斜看","俯视"][i],15+88*i,48,82,view.bind(i)))
	current=words("",12,88,264)
	for i in 8:
		controls.append(action((TYPES+["选择"])[i],15+66*(i%4),122+41*floori(i/4.),60,pick.bind(i if i<7 else -1)))
	for i in 4:
		action(["左转","右转","缩小","放大"][i],15+66*i,210,60,modify.bind(i))
	action("移除",15,252,82,modify.bind(4))
	action("撤销",103,252,82,undo)
	action("原景",191,252,82,restore)
	status=words("",8,292,272,14)
	lighting=action("",15,330,258,cycle)
	fish_num=words("",10,376,268,16)
	shoal=OptionButton.new()
	shop.put(panel,shoal,15,414,258,38)
	for id in STOCK: shoal.add_item(Models.title(shop.STOCK[id][0]))
	shoal.item_selected.connect(func(_i): update_panel())
	action("收回一尾",15,460,126,stock.bind(-1))
	action("放入一尾",147,460,126,stock.bind(1))
	words("展示鱼群独立保存，不占仓库",10,505,268,14)
	action("取消",15,552,60,close.bind(false))
	action("保存返回",81,552,82,close.bind(true))
	shop.paint(action("保存去缸边",169,552,104,visit),true)
	cursor_ring.mesh=TorusMesh.new()
	cursor_ring.mesh.inner_radius=.96
	cursor_ring.mesh.outer_radius=1.
	var gold=StandardMaterial3D.new()
	gold.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color=Color("fff3a1")
	gold.no_depth_test=true
	cursor_ring.material_override=gold
	cursor_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cursor_ring)
	layer.hide()

func resize_editor():
	var dims=get_viewport().get_visible_rect().size
	panel.scale=Vector2.ONE*minf(1.,(dims.y-18.)/panel.size.y)
	panel.position=Vector2(dims.x-panel.size.x*panel.scale.x-10.,(dims.y-panel.size.y*panel.scale.y)*.5)
	if active: view(mode)

func update_panel():
	for i in controls.size(): shop.paint(controls[i],i==mode if i<3 else i==3+(tool if tool>=0 else 7))
	lighting.text="光色     ·     "+LIGHTS[int(layout.light)]+"     ›"
	var n=shoal.selected
	fish_num.text="鱼群  %d / %d     ·     本种 %d 尾"%[total(),LIMIT,layout.fish[n]]
	cursor_ring.visible=selected>=0
	if selected>=0:
		var item=layout.bed[selected]
		cursor_ring.position=Vector3(item[1],SAND+.45,item[2])
		cursor_ring.scale=Vector3.ONE*(1.32*item[3])
		current.text="%s    ·    %d%%    ·    %d°"%[TYPES[int(item[0])],item[3]*100.,item[4]]
	else: current.text="河床造景     %d / 40"%layout.bed.size()
	status.text=("点击沙底添加" if tool>=0 else "拖动金圈移位，滚轮缩放造景") if mode==2 else "选素材进入俯视，点沙底安放"

func pick(index):
	selected=-1
	tool=index
	view(2)

func record():
	history.append(layout.duplicate(true))
	if history.size()>48: history.pop_front()

func undo():
	if history.is_empty(): return
	layout=history.pop_back()
	selected=-1
	tool=-1
	rebuild()

func restore():
	record()
	layout.bed=RIVER.duplicate(true)
	selected=-1
	tool=-1
	rebuild()

func total():
	var count=0
	for v in layout.fish: count+=int(v)
	return count

func stock(delta):
	var k=shoal.selected
	if delta>0 and total()>=LIMIT or delta<0 and layout.fish[k]<=0: return
	record()
	layout.fish[k]+=delta
	rebuild()

func cycle():
	record()
	layout.light=(int(layout.light)+1)%3
	set_light()
	update_panel()

func modify(i):
	if selected<0:
		status.text="先点「选择」，再点击造景根部"
		return
	record()
	var a=layout.bed[selected]
	match i:
		0,1: a[4]=fposmod(a[4]+(-15. if i==0 else 15.),360.)
		2,3: a[3]+=(-.1 if i==2 else .1)
		4:
			layout.bed.remove_at(selected)
			selected=-1
	rebuild()

func event(e):
	if e is InputEventMouseButton and not e.pressed: drag=false
	if mode!=2: return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			modify(3 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 2)
			return
		if e.button_index!=MOUSE_BUTTON_LEFT: return
	elif not (e is InputEventMouseMotion and drag and e.button_mask&MOUSE_BUTTON_MASK_LEFT): return
	var cam=room.cam
	var pos=Plane(Vector3.UP,SAND).intersects_ray(to_local(cam.project_ray_origin(e.position)),global_basis.inverse()*cam.project_ray_normal(e.position))
	if pos==null or absf(pos.x)>17. or absf(pos.z)>11.: return
	if e is InputEventMouseButton:
		if tool>=0:
			if layout.bed.size()>=40:
				status.text="造景已满，请先移除一件"
				return
			record()
			selected=layout.bed.size()
			layout.bed.append([tool,pos.x,pos.z,1.,0.])
			tool=-1
			rebuild()
		else:
			var gap=2.71
			selected=-1
			for j in layout.bed.size():
				var a=layout.bed[j]
				var d=Vector2(pos.x-a[1],pos.z-a[2]).length()
				if d<gap:
					selected=j
					gap=d
			update_panel()
		drag=selected>=0
		start_drag=pos
	elif selected>=0:
		if start_drag!=null:
			if start_drag.distance_to(pos)<.14: return
			start_drag=null
			record()
		var a=layout.bed[selected]
		a[1]=pos.x
		a[2]=pos.z
		garden.get_child(selected).transform=adjust(a)
		shade_bed()
		update_panel()
