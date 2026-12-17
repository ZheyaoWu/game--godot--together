extends Node
var shop
var tank
var root := Node3D.new()
var overhead := Camera3D.new()
var tool := -1
var editing := false
var toolbar := HBoxContainer.new()
var info := Label.new()
var open := Button.new()
var cursor := Node3D.new()
var moving := -1
var yaw := 0.0
var beds := {}
var models := []
var message := ""
var until := 0
var last_cell := ""
const TOOLS=["铺砂","清砂","青石","沉木","莫丝 20","铁皇冠 40","移动","移除","出售分株","完成"]
const COST=[0,0,0,0,20,40]
const TIME=[0,0,0,0,120,300]
const SALE=[0,0,0,0,8,15]

func _ready():
	shop=get_parent()
	tank=shop.get_parent()
	shop.state.merge({"sand":{},"decor":[]})
	tank.add_child(root)
	tank.add_child(overhead)
	overhead.projection=Camera3D.PROJECTION_ORTHOGONAL
	overhead.keep_aspect=Camera3D.KEEP_WIDTH
	overhead.size=10.0
	overhead.position=Vector3(0,10,0)
	overhead.rotation.x=-PI/2
	overhead.environment=tank.get_viewport().get_camera_3d().environment
	root.add_child(cursor)
	tank.box(cursor,Vector3.ZERO,Vector3(.35,.018,.35),"eaff7eaa")
	cursor.hide()
	shop.add_child(open)
	open.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	open.offset_left=118
	open.offset_right=256
	open.offset_top=-80
	open.offset_bottom=-26
	shop.btn(open,"水草造景",toggle,true)
	shop.add_child(toolbar)
	toolbar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toolbar.offset_left=-512
	toolbar.offset_right=512
	toolbar.offset_top=-78
	toolbar.offset_bottom=-24
	for i in TOOLS.size():
		var b=shop.btn(Button.new(),TOOLS[i],select.bind(i))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		toolbar.add_child(b)
	shop.add_child(info)
	info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	info.offset_left=-510
	info.offset_right=510
	info.offset_top=-130
	info.offset_bottom=-87
	info.add_theme_stylebox_override("normal",shop.style("22443ef5","86ac85"))
	shop.caption(info,"",16,"fff6dd")
	for key in shop.state.sand: sand(key)
	rebuild()
	sync()

func sync():
	root.visible=not shop.viewing
	open.visible=not editing and not shop.viewing and shop.page<0 and shop.elapsed<0
	toolbar.visible=editing
	info.visible=editing
	if editing:
		shop.action.hide()
		shop.icons.hide()
		shop.meter.hide()

func toggle():
	editing=not editing
	if editing:
		overhead.make_current()
		tank.water.hide()
		select(0)
	else:
		overhead.clear_current(false)
		tank.get_child(0).make_current()
		cursor.hide()
		shop.show_page(-1)
	sync()

func select(i):
	if i==9:
		toggle()
		return
	tool=i
	moving=-1
	until=0
	for j in TOOLS.size(): shop.paint(toolbar.get_child(j),i==j)

func part(parent,mesh,pos,sz,color):
	var obj=MeshInstance3D.new()
	obj.mesh=mesh
	obj.scale=sz
	obj.position=pos
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	obj.material_override=mat
	parent.add_child(obj)
	return obj

func branch(parent,a,b,r):
	var c=CylinderMesh.new()
	c.radial_segments=7
	c.top_radius=r*.55
	c.bottom_radius=r
	c.height=a.distance_to(b)
	var obj=part(parent,c,(a+b)*.5,Vector3.ONE,"804326")
	obj.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func sand(key):
	var ij=key.split(",")
	var pos=Vector3((int(ij[0])-11.5)*.345,.21,(int(ij[1])-4)*.326)
	var tile=tank.box(root,pos,Vector3(.347,.13,.328),"dfb681")
	beds[key]=tile
	var rng=RandomNumberGenerator.new()
	rng.seed=key.hash()
	for j in 5:
		var m=SphereMesh.new()
		m.radial_segments=5
		m.rings=2
		part(tile,m,Vector3(rng.randf_range(-.13,.13),.06,rng.randf_range(-.12,.12)),Vector3(.09,.037,.07),["b58352","ffdb98","eee1bf"][j%3])

func cell(p):
	return "%d,%d"%[clampi(floori(p.x/.345)+12,0,23),clampi(floori(p.z/.326+4.5),0,8)]

func rebuild():
	for n in models: n.queue_free()
	models.clear()
	for e in shop.state.decor:
		var obj=Node3D.new()
		root.add_child(obj)
		models.append(obj)
		obj.position=Vector3(e.x,.15,e.z)
		if beds.has(cell(obj.position)): obj.position.y=.275
		obj.rotation.y=e.rot
		var k=int(e.kind)
		if k==2:
			for j in 3:
				var m=SphereMesh.new()
				m.radial_segments=5
				m.rings=2
				var rock=part(obj,m,Vector3(.18*j-.13,.11,.08*j),Vector3(.69-j*.16,.47-j*.14,.58-j*.13),["53686a","829394","657272"][j])
				rock.rotation.z=.32-j*.24
		elif k==3:
			var fork=Vector3(.06,.47,0)
			branch(obj,Vector3(-.53,0,.04),fork,.16)
			branch(obj,fork,Vector3(.48,1.01,-.14),.105)
			branch(obj,fork,Vector3(-.27,.92,.18),.07)
			branch(obj,Vector3(-.22,.26,0),Vector3(.57,.06,.15),.1)
			branch(obj,Vector3(.3,.78,-.08),Vector3(.24,1.2,.07),.048)
		else:
			for j in 17:
				var leaf=PrismMesh.new()
				if k==4:
					var bud=SphereMesh.new()
					bud.radial_segments=6
					bud.rings=3
					part(obj,bud,Vector3(.16*cos(j*2.4),.1+.04*cos(j),.16*sin(j*2.4)),Vector3(.24,.15,.22),["548924","96be29","376425"][j%3])
					continue
				var h=(.26 if k==4 else 1.14)*(.63+.36*sin(j*4.1))
				var v=Vector3(cos(j*2.4),0,sin(j*2.4))
				var blade=part(obj,leaf,v*(.13 if k==4 else .17)+Vector3.UP*h*.48,Vector3(.15,h,.082),["618f29","96c837","306f36","448e43"][j%4])
				blade.rotation=Vector3(.24*v.z,0,-.46*v.x)
				blade.position=v*(.068+.21*h)+Vector3.UP*h*.45

func tell(s):
	message=s
	until=Time.get_ticks_msec()+2200

func nearest(p):
	var best=.43
	var found=-1
	for i in models.size():
		var d=Vector2(p.x-models[i].position.x,p.z-models[i].position.z).length()
		if d<best:
			best=d
			found=i
	return found

func apply(p):
	var state=shop.state
	var key=cell(p)
	var idx=nearest(p)
	if tool<2 and beds.has(key)==(tool==0): return
	var before=state.duplicate(true)
	if tool<2:

		if tool==0:
			state.sand[key]=true
			sand(key)
		else:
			beds[key].queue_free()
			beds.erase(key)
			state.sand.erase(key)
	elif tool==7:
		if idx<0: return
		var k=int(state.decor[idx].kind)
		state.coins+=int(COST[k]*.5)
		state.decor.remove_at(idx)
	elif tool==8:
		if idx<0 or state.decor[idx].kind<4: return
		var e=state.decor[idx]
		var k=int(e.kind)
		if e.ready>shop.now(): return
		state.coins+=SALE[k]
		e.ready=shop.now()+TIME[k]
		tell("已出售分株  +%d 金币   ·   母株继续生长"%SALE[k])
	elif tool==6 and moving<0:
		if idx>=0:
			moving=idx
			yaw=state.decor[idx].rot
		return
	else:
		var k=int(state.decor[moving].kind) if moving>=0 else tool
		var pad=[0,0,.48,.65,.28,.42][k]
		if abs(p.x)>4.15-pad or abs(p.z)>1.48-pad:
			tell("请离玻璃稍远一点")
			return
		for j in models.size():
			if j!=moving and Vector2(p.x-models[j].position.x,p.z-models[j].position.z).length()<.29:
				tell("这里已经有东西了")
				return
		if moving>=0:
			var e=state.decor[moving]
			e.x=p.x
			e.z=p.z
			e.rot=yaw
			moving=-1
		else:
			if k>=4 and not state.wet:
				tell("请先给主缸注水再种植")
				return
			if state.coins<COST[k]:
				tell("金币不足")
				return
			state.coins-=COST[k]
			state.decor.append({"x":p.x,"z":p.z,"rot":yaw,"kind":k,"ready":shop.now()+TIME[k]})
	if not shop.save_game():
		shop.state=before
		for b in beds.values(): b.queue_free()
		beds.clear()
		for id in before.sand: sand(id)
		tell("保存失败，已撤销操作")
	rebuild()
	shop.refresh()
	tank.water.hide()
	sync()

func _process(_dt):
	if not editing: return
	shop.meter.hide()
	var p=overhead.project_ray_origin(overhead.get_viewport().get_mouse_position())
	cursor.visible=abs(p.x)<4.14 and abs(p.z)<1.47
	cursor.position=Vector3(p.x,.32,p.z)
	cursor.rotation.y=yaw
	var idx=nearest(p)
	var tip="拖动铺砂或清砂   ·   点击摆放   ·   R 旋转   ·   右键取消移动   ·   移除水草返还半价"
	if moving>=0: tip="点击新位置移栽或摆放   ·   R 旋转   ·   右键取消"
	elif idx>=0 and shop.state.decor[idx].kind>=4:
		var e=shop.state.decor[idx]
		var k=int(e.kind)
		var left=maxi(0,e.ready-shop.now())
		tip=TOOLS[k].split(" ")[0]+"   ·   "+("分株倒计时 "+shop.clock_text(left) if left else "可出售分株  +%d 金币"%SALE[k])
	info.text=message if Time.get_ticks_msec()<until else tip

func _unhandled_input(event):
	if not editing: return
	if event.is_action_pressed("ui_cancel"):
		toggle()
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_R: yaw+=PI/4
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT: moving=-1
	var click=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	var drag=tool<2 and event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT)
	if click or drag:
		var p=overhead.project_ray_origin(event.position)
		if abs(p.x)<4.14 and abs(p.z)<1.47: apply(p)

