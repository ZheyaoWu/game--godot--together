extends Node
var studio=preload("res://studio.gd").new()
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
var care=Button.new()
var shade=ColorRect.new()
var brush=0
var tick=0.0
var rows=[]
const SANDS=[
	["河岸砂",0,"dfb681","b58352","ffdb98","eee1bf"],
	["雨林砂",45,"89543d","422d28","bc7952","73452f"],
	["黄金砂",60,"edaa39","c37a20","ffda68","fff2ae"],
	["黑金砂",85,"2e3035","17191e","dca952","525256"],
	["化妆沙",55,"f8ebd4","e0cbb3","fffaf1","f4dac4"]]
const TOOLS=["底砂 ▾","擦除砂","石景 ▾","沉木 ▾","莫丝 20","铁皇冠 40","移动","移除","打理水草","完成","绿宫廷 30"]
const COST=[0,0,0,0,20,40,0,0,0,0,30]
const TIME=[0,0,0,0,120,300,0,0,0,0,180]
const SALE=[0,0,0,0,8,15,0,0,0,0,12]

func _ready():
	shop=get_parent()
	tank=shop.get_parent()
	shop.state.merge({"sand":{},"decor":[],"sands":[0],"shoots":{}})
	for i in shop.state.sands.size(): shop.state.sands[i]=int(shop.state.sands[i])
	tank.add_child(root)
	tank.add_child(overhead)
	overhead.projection=Camera3D.PROJECTION_ORTHOGONAL
	overhead.keep_aspect=Camera3D.KEEP_WIDTH
	overhead.size=10.0
	overhead.position=Vector3(0,10,0)
	overhead.rotation.x=-PI/2
	overhead.environment=tank.get_viewport().get_camera_3d().environment
	root.add_child(cursor)
	setup_shape()
	add_child(studio)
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
	toolbar.move_child(toolbar.get_child(10),6)
	for i in TOOLS.size():
		toolbar.get_child(i).name="T"+str([0,1,2,3,4,5,10,6,7,8,9][i])
		toolbar.get_child(i).add_theme_font_size_override("font_size",15)
	shop.add_child(care)
	care.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	care.offset_left=268
	care.offset_right=400
	care.offset_top=-80
	care.offset_bottom=-26
	shop.btn(care,"打理水草",show_care)
	shop.add_child(info)
	info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	info.offset_left=-510
	info.offset_right=510
	info.offset_top=-130
	info.offset_bottom=-87
	info.add_theme_stylebox_override("normal",shop.style("22443ef5","86ac85"))
	shop.caption(info,"",16,"fff6dd")
	shop.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color=Color("10282188")
	shade.hide()
	for key in shop.state.sand:
		if typeof(shop.state.sand[key])==TYPE_BOOL: shop.state.sand[key]=0
		sand(key)
	rebuild()
	sync()

func sync():
	root.visible=not shop.viewing
	open.visible=not editing and not shop.viewing and shop.page<0 and shop.elapsed<0
	care.visible=open.visible
	toolbar.visible=editing and studio.mount<0
	info.visible=editing
	backstep.visible=editing
	if editing:
		shop.hud.hide()
		shop.action.hide()
		shop.icons.hide()


func toggle():
	transactions.clear()
	shade.hide()
	editing=not editing
	shop.guide.update()
	shop.gear.sync()
	if editing:
		overhead.make_current()
		tank.water.hide()
		select(6)
	else:
		close_shape()
		overhead.clear_current(false)
		tank.get_child(0).make_current()
		cursor.hide()
		shop.show_page(-1)
	studio.show_tools(editing)
	sync()

func select(i):
	close_shape()
	if i==9:
		toggle()
		return
	shade.hide()
	if i==0:
		sand_menu()
		return
	if i==8:
		show_care()
		return
	tool=i
	moving=-1
	if i in [2,3]: open_shape(i)
	until=0
	for j in TOOLS.size(): shop.paint(toolbar.get_node("T"+str(j)),i==j)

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

func sand(key):
	var ij=key.split(",")
	var pos=Vector3((int(ij[0])-11.5)*.345,.21,(int(ij[1])-4)*.326)
	var colors=SANDS[int(shop.state.sand[key])]
	var tile=tank.box(root,pos,Vector3(.347,.13,.328),colors[2])
	beds[key]=tile
	var rng=RandomNumberGenerator.new()
	rng.seed=key.hash()
	for j in 5:
		var m=SphereMesh.new()
		m.radial_segments=5
		m.rings=2
		part(tile,m,Vector3(rng.randf_range(-.13,.13),.06,rng.randf_range(-.12,.12)),Vector3(.09,.037,.07),colors[3+j%3])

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
		if k in [2,3]:
			obj.position.y=e.get("height",obj.position.y)
			obj.rotation=Vector3(e.get("tilt",0.),e.rot,e.get("roll",0.))
			Hard.new().build(obj,k,int(e.get("model",0)))
			obj.scale=Vector3.ONE*e.get("factor",1.)
		elif k==10:
			stems(obj)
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

		if k in [4,5]:
			var child=Node3D.new()
			child.name="Shoot"
			for j in 9: child.add_child(obj.get_child(j).duplicate())
			obj.add_child(child)
			child.position=Vector3(.31,0,.06)
	update_growth()

func tell(s):
	message=s
	until=Time.get_ticks_msec()+2200

func nearest(p):
	var best=.43
	var found=-1
	for i in models.size():
		var obj=models[i]
		var d=Vector2(p.x-obj.position.x,p.z-obj.position.z).length()
		for cap in obj.get_meta("caps",[]):
			var a=obj.transform*cap[0]
			var b=obj.transform*cap[1]
			var point=Vector2(p.x,p.z)
			var dist=point.distance_to(Geometry2D.get_closest_point_to_segment(point,Vector2(a.x,a.z),Vector2(b.x,b.z)))
			d=minf(d,maxf(0.,dist-cap[2]*obj.scale.x)+.19)
		if d<best:
			best=d
			found=i
	return found

func apply(p):
	if tool in [2,3] or bar.visible: return
	var state=shop.state
	var key=cell(p)
	var idx=picked if picked>=0 else nearest(p)
	picked=-1
	if tool==1 and not beds.has(key): return
	if tool==0 and state.sand.get(key,-1)==brush: return
	var before=state.duplicate(true)
	if tool<2:
		if protected_bed(key): return
		transactions.clear()
		if tool==0:
			if beds.has(key): beds[key].queue_free()
			state.sand[key]=brush
			sand(key)
		else:
			beds[key].queue_free()
			beds.erase(key)
			state.sand.erase(key)
	elif tool==7:
		if idx<0: return
		if studio.holds(idx):
			tell("请先移开上方的木石")
			return
		var k=int(state.decor[idx].kind)
		state.coins+=int(state.decor[idx].get("paid",COST[k])*.5)
		state.decor.remove_at(idx)
	elif tool==6 and moving<0:
		if idx>=0:
			if state.decor[idx].kind in [2,3]:
				open_shape(int(state.decor[idx].kind),idx)
				return
			moving=idx
			yaw=state.decor[idx].rot
		return
	else:
		var k=int(state.decor[moving].kind) if moving>=0 else tool
		var pad=[0,0,.48,.65,.28,.42,0,0,0,0,.31][k]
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
			if state.shoots.get(str(k),0)>0:
				state.shoots[str(k)]-=1
			elif state.coins<COST[k]:
				tell("金币不足")
				return
			else: state.coins-=COST[k]
			state.decor.append({"x":p.x,"z":p.z,"rot":yaw,"kind":k,"ready":shop.now()+TIME[k]})
	commit(before,tool>=2,tool==7 and idx>=0 and before.decor[idx].kind in [2,3])

func commit(before,full=true,wood_edit=false):
	if not shop.save_game():
		full=true
		shop.state=before
		for b in beds.values(): b.queue_free()
		beds.clear()
		for id in before.sand: sand(id)
		tell("保存失败，已撤销操作")
	elif wood_edit:
		transactions.append([before.decor.duplicate(true),before.coins-shop.state.coins])
	elif before.decor!=shop.state.decor:
		transactions.clear()
	if full: rebuild()
	else:
		for n in models:
			if not n.has_meta("points"): n.position.y=.275 if beds.has(cell(n.position)) else .15
	shop.refresh()
	tank.water.hide()
	sync()

func _process(_dt):
	tick+=_dt
	if tick>=.5:
		tick=0
		update_growth()
	if shade.visible:
		cursor.hide()
		return
	if not editing: return
	if studio.mount>=0:
		cursor.hide()
		backstep.disabled=studio.history.is_empty()
		return
	backstep.disabled=drafts.is_empty() if bar.visible else transactions.is_empty()
	if held>=0 and Time.get_ticks_msec()-held>=460:
		var idx=picked
		held=-1
		if idx>=0:
			open_shape(int(shop.state.decor[idx].kind),idx)
			begin_turn(overhead.get_viewport().get_mouse_position(),true)
	if bar.visible:
		cursor.hide()
		info.text=message if Time.get_ticks_msec()<until else studio.reason+"   /   左拖移动 · 长按拖动旋转 · Shift 拖动侧倾 · 右拖环绕 · 滚轮缩放"
		return

	var p=studio.ray(overhead.get_viewport().get_mouse_position())
	cursor.visible=abs(p.x)<4.14 and abs(p.z)<1.47
	cursor.position=studio.snap(p)+Vector3.UP*.32
	cursor.rotation.y=yaw
	var idx=nearest(p)
	var tip="点木石编辑   ·   右拖环绕   ·   滚轮缩放   ·   R 旋转   ·   移除返还半价"
	if tool==0: tip=SANDS[brush][0]+"   ·   按住左键铺砂   ·   选择「擦除砂」局部移除"
	elif tool==1: tip="按住左键擦除底砂   ·   打开「底砂」可整缸清砂"
	elif moving>=0: tip="点击新位置移栽或摆放   ·   R 旋转   ·   右键取消"
	elif idx>=0 and shop.state.decor[idx].kind>=4:
		var e=shop.state.decor[idx]
		var k=int(e.kind)
		var left=maxi(0,ceili(e.ready-shop.now()))
		tip=TOOLS[k].split(" ")[0]+"   ·   "+(method(k)+"倒计时 "+shop.clock_text(left) if left else "打开「打理水草」可"+method(k)+"或出售")
	info.text=message if Time.get_ticks_msec()<until else tip

func _unhandled_input(event):
	if shade.visible:
		if event.is_action_pressed("ui_cancel"): shade.hide()
		return
	if not editing: return
	if studio.unhandled(event): return
	if bar.visible:
		if event.is_action_pressed("ui_cancel"):
			select(6)
		elif event is InputEventKey and event.pressed and event.keycode==KEY_R:
			remember()
			angle.value=fmod(angle.value+15,360)
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			begin_turn(event.position,false)
		return
	if event.is_action_pressed("ui_cancel"):
		toggle()
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_R: yaw+=PI/4
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT: moving=-1
	var click=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	var drag=tool<2 and event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT)
	if click or drag:
		var p=studio.ray(event.position)
		picked=studio.pick(event.position) if click and tool in [6,7] and moving<0 else -1
		if picked>=0 or (abs(p.x)<4.14 and abs(p.z)<1.47):
			var hit=picked if picked>=0 else nearest(p)
			if click and tool>=2 and moving<0 and hit>=0 and shop.state.decor[hit].kind in [2,3]:
				picked=hit
				held=Time.get_ticks_msec()
				press=p
			else: apply(p if tool in [6,7] and moving<0 else studio.snap(p))



func _input(event):
	if not editing: return
	if held>=0 and event is InputEventMouseMotion and Time.get_ticks_msec()-held<460 and studio.ray(event.position).distance_to(press)>.09:
		var idx=picked
		held=-1
		if tool==6 and idx>=0:
			open_shape(int(shop.state.decor[idx].kind),idx)
			if ghost:
				begin_turn(event.position,false)
				remember()
				rotated=true
				spinning=false
				locate(event.position)
		return
	if studio.input(event):
		get_viewport().set_input_as_handled()
		return
	if bar.visible and turning:
		if event is InputEventMouseMotion:
			if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				turning=false
				return
			var delta=event.position-anchor
			if delta.length()>3 or rotated:
				if not rotated:
					remember()
					spinning=Time.get_ticks_msec()>=deadline or event.shift_pressed
				rotated=true
				if spinning:
					angle.set_value_no_signal(fposmod(initial_angle+delta.x*.75,360.))
					var axis=2 if event.shift_pressed else 0
					ghost.rotation[axis]=initial_rot[axis]+delta.y*.009
					adjust(0)
				else: locate(event.position)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
			turning=false
			if not rotated and Time.get_ticks_msec()<deadline:
				remember()
				locate(event.position)
			get_viewport().set_input_as_handled()
		return
	if held>=0 and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		held=-1
		if editing and not bar.visible: apply(press)

func stems(obj):
	for i in 5:
		var h=.58+.11*i
		var base=Vector3(.15*cos(i*2.4),0,.15*sin(i*2.4))
		var stalk=CylinderMesh.new()
		stalk.height=h
		stalk.top_radius=.009
		stalk.bottom_radius=.014
		part(obj,stalk,base+Vector3.UP*h*.5,Vector3.ONE,"649933")
		for j in 12:
			var a=j*2.4
			var leaf=part(obj,PrismMesh.new(),base+Vector3(.065*cos(a),h*(.16+j*.078),.065*sin(a)),Vector3(.078,.17,.048),["499540","78bf38","9ed544","cce955"][j>>2])
			leaf.rotation=Vector3(.95*sin(a),0,-.95*cos(a))

func method(k):
	return "打头" if k==10 else "分株"

func update_growth():
	var now=shop.now()
	for i in models.size():
		var e=shop.state.decor[i]
		var k=int(e.kind)
		if k<4: continue
		var progress=clampf(1.0-float(e.ready-now)/TIME[k],0,1)
		var obj=models[i]
		if k==10:
			obj.scale.y=.45+progress*1.28
		else:
			obj.scale=Vector3.ONE*(.83+.22*progress)
			var shoot=obj.get_node("Shoot")
			shoot.visible=progress>.2
			shoot.scale=Vector3.ONE*maxf(.01,progress-.2)
	if shade.visible:
		for row in rows:
			var left=maxi(0,ceili(shop.state.decor[row[0]].ready-now))
			row[1].text=shop.clock_text(left) if left else "已成熟"
			row[2].disabled=left>0
			row[3].disabled=left>0

func dialog(title,h):
	rows.clear()
	for n in shade.get_children():
		shade.remove_child(n)
		n.queue_free()
	shade.show()
	var box=shop.put(shade,Panel.new(),0,0,710,h)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	box.add_theme_stylebox_override("panel",shop.style("fff9e9","9abf96",22))
	shop.caption(shop.put(box,Label.new(),20,12,670,42),title+"     ·     %d 金币"%shop.state.coins,22)
	shop.btn(shop.put(box,Button.new(),626,14,64,40),"关闭",shade.hide)
	return box

func sand_menu(confirm=false):
	var box=dialog("底砂工坊",318)
	shop.caption(shop.put(box,Label.new(),12,53,686,32),"购买一次即可反复铺设，拖动可覆盖原有底砂",16)
	for i in SANDS.size():
		var data=SANDS[i]
		var x=21+i*135
		var swatch=shop.put(box,Panel.new(),x,96,126,68)
		swatch.add_theme_stylebox_override("panel",shop.style(data[2],"fffefa"))
		for j in 32:
			var dot=shop.put(swatch,Panel.new(),8+(j*31)%107,7+(j*17)%49,9,7)
			var st=StyleBoxFlat.new()
			st.bg_color=Color(data[3+j%3])
			st.set_corner_radius_all(4)
			dot.add_theme_stylebox_override("panel",st)
		shop.caption(shop.put(box,Label.new(),x,164,126,32),data[0])
		var owned=i in shop.state.sands
		var b=shop.btn(shop.put(box,Button.new(),x,198,126,44),"使用" if owned else "解锁 %d 金币"%data[1],choose.bind(i),owned)
		b.disabled=not owned and shop.state.coins<data[1]
	if confirm:
		shop.caption(shop.put(box,Label.new(),15,256,380,42),"清除全部底砂？保留水草、摆件和解锁记录",16)
		shop.btn(shop.put(box,Button.new(),410,256,126,42),"取消",sand_menu)
		shop.btn(shop.put(box,Button.new(),548,256,126,42),"确认清砂",clear_sand)
	else:
		shop.btn(shop.put(box,Button.new(),22,256,322,42),"局部擦除   ·   拖动清砂",select.bind(1))
		shop.btn(shop.put(box,Button.new(),361,256,322,42),"整缸清砂",sand_menu.bind(true)).disabled=beds.is_empty()

func choose(i):
	var s=shop.state
	if i not in s.sands:
		if s.coins<SANDS[i][1]: return
		var before=s.duplicate(true)
		s.coins-=SANDS[i][1]
		s.sands.append(i)
		if not shop.save_game():
			shop.state=before
			shade.hide()
			tell("保存失败，已撤销购买")
			return
		shop.refresh()
	brush=i
	select(1)
	tool=0
	shop.paint(toolbar.get_node("T1"),false)
	shop.paint(toolbar.get_node("T0"),true)

func protected_bed(key):
	for obj in models:
		if not obj.has_meta("points"): continue
		for v in obj.get_meta("points"):
			var p=obj.transform*v
			if p.y<.28 and cell(p)==key:
				tell("请先移开这格上方的木石")
				return true
	return false

func clear_sand():
	for key in beds:
		if protected_bed(key):
			shade.hide()
			return
	var before=shop.state.duplicate(true)
	for b in beds.values(): b.queue_free()
	beds.clear()
	transactions.clear()
	shop.state.sand.clear()
	select(1)
	commit(before,false)

func show_care():
	if not editing: toggle()
	moving=-1
	var box=dialog("打理水草",430)
	shop.caption(shop.put(box,Label.new(),10,58,690,30),"分株或打头保留母株，幼苗下次种植时优先使用。出售只卖新苗。",16)
	var list=shop.put(box,ScrollContainer.new(),20,101,670,246)
	var col=VBoxContainer.new()
	list.add_child(col)
	for i in models.size():
		var e=shop.state.decor[i]
		var k=int(e.kind)
		if k<4: continue
		var line=Control.new()
		line.custom_minimum_size=Vector2(644,53)
		col.add_child(line)
		var zone=("左" if e.x<-1 else ("右" if e.x>1 else "中"))+("前" if e.z>0 else "后")
		shop.caption(shop.put(line,Label.new(),0,3,180,45),"%02d   %s · %s"%[i+1,TOOLS[k].split(" ")[0],zone])
		var clock=shop.caption(shop.put(line,Label.new(),183,3,112,45),"")
		var cut=shop.btn(shop.put(line,Button.new(),310,3,148,45),method(k)+"留苗",harvest.bind(i,false),true)
		var sell=shop.btn(shop.put(line,Button.new(),470,3,166,45),"出售 +%d 金币"%SALE[k],harvest.bind(i,true))
		rows.append([i,clock,cut,sell])
	if rows.is_empty():
		shop.caption(shop.put(box,Label.new(),10,148,690,100),"还没有水草。先注水，再点击下方品种，选个位置种下吧。")
	for j in 3:
		var k=[4,5,10][j]
		var count=shop.state.shoots.get(str(k),0)
		shop.btn(shop.put(box,Button.new(),24+j*222,362,214,46),"种"+TOOLS[k].split(" ")[0]+(" · 幼苗 ×%d"%count if count else " · %d 金币"%COST[k]),select.bind(k),true)
	update_growth()

func harvest(i,sell):
	var e=shop.state.decor[i]
	if e.ready>shop.now(): return
	var before=shop.state.duplicate(true)
	var k=int(e.kind)
	if sell: shop.state.coins+=SALE[k]
	else: shop.state.shoots[str(k)]=shop.state.shoots.get(str(k),0)+1
	e.ready=shop.now()+TIME[k]
	shade.hide()
	commit(before)
	show_care()

const Hard=preload("res://hardscape.gd")
var bar=Panel.new()
var menu=OptionButton.new()
var angle=HSlider.new()
var factor=HSlider.new()
var quote=Label.new()
var ghost
var kind=2
var target=-1
var picked=-1
var held=-1
var press=Vector3.ZERO

func setup_shape():
	shop.put(shop,backstep,0,0,158,43)
	backstep.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT,Control.PRESET_MODE_KEEP_SIZE)
	backstep.offset_left=-190
	backstep.offset_right=-32
	backstep.position.y=24
	shop.btn(backstep,"撤销上一步",undo)
	backstep.hide()
	for slider in [angle,factor]:
		slider.drag_started.connect(remember)
		slider.gui_input.connect(func(event):
			if event is InputEventKey and event.pressed: remember())
	shop.put(shop,bar,0,0,952,78)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP,Control.PRESET_MODE_KEEP_SIZE)
	bar.position.y=83
	bar.add_theme_stylebox_override("panel",shop.style("183e39","83b799"))
	shop.put(bar,menu,13,16,169,45)
	shop.paint(menu,false)
	menu.item_selected.connect(func(id):
		remember()
		replace_shape(id))
	shop.put(bar,angle,203,43,178,25)
	angle.max_value=360
	shop.put(bar,factor,409,43,175,25)
	factor.min_value=50
	factor.max_value=165
	factor.step=5
	shop.caption(shop.put(bar,quote,192,5,554,31),"",16,"fff1cf")
	angle.value_changed.connect(adjust)
	factor.value_changed.connect(adjust)
	shop.btn(shop.put(bar,Button.new(),750,16,97,45),"确认",purchase,true)
	shop.btn(shop.put(bar,Button.new(),853,16,86,45),"取消",select.bind(6))
	bar.hide()

func close_shape():
	turning=false
	drafts.clear()
	studio.marker.hide()
	picked=-1
	studio.diagram.queue_redraw()
	if tool in [2,3]: tool=6
	held=-1
	if target>=0 and target<models.size(): models[target].show()
	target=-1
	bar.hide()
	if ghost:
		ghost.queue_free()
		ghost=null

func open_shape(k,index=-1):
	if index>=0 and studio.holds(index):
		tell("请先移开上方的木石")
		return
	close_shape()
	tool=k if index<0 else 6
	moving=-1
	kind=k
	target=index
	menu.clear()
	for item in Hard.TYPES[k]: menu.add_item("%s · %d 金币"%item)
	menu.disabled=index>=0
	var e=shop.state.decor[index] if index>=0 else {}
	angle.set_value_no_signal(fposmod(rad_to_deg(e.get("rot",0)),360))
	factor.set_value_no_signal(e.get("factor",1.)*100)
	menu.select(int(e.get("model",0)))
	if index>=0: models[index].hide()
	bar.show()
	studio.survey()
	replace_shape(menu.selected)
	ghost.rotation=Vector3(e.get("tilt",0.),deg_to_rad(angle.value),e.get("roll",0.))
	adjust(0)

func replace_shape(id):
	current_model=id
	var pos=models[target].position if target>=0 else Vector3(.1725,.15,0)
	if ghost:
		pos=ghost.position
		ghost.queue_free()
	ghost=Node3D.new()
	root.add_child(ghost)
	ghost.position=pos
	Hard.new().build(ghost,kind,id)
	adjust(0)

func price():
	var cost=Hard.price(kind,menu.selected,factor.value*.01)
	if target<0: return cost
	var e=shop.state.decor[target]
	return maxi(0,cost-Hard.price(kind,menu.selected,e.get("limit",e.get("factor",1.))))

func adjust(_v):
	ghost.rotation.y=deg_to_rad(angle.value)
	ghost.scale=Vector3.ONE*factor.value*.01
	studio.balance()
	quote.text="角度 %d°                       大小 %d%%                 %s %d 金币"%[angle.value,factor.value,"补差" if target>=0 else "售价",price()]

func purchase():
	studio.balance()
	if not studio.valid: return
	var state=shop.state
	var cost=price()
	if state.coins<cost:
		tell("金币不足，可以试试更小的尺寸")
		return
	var before=state.duplicate(true)
	var e=state.decor[target] if target>=0 else {"kind":kind,"ready":0}
	studio.stack_data(e)
	e.x=ghost.position.x
	e.z=ghost.position.z
	e.rot=deg_to_rad(angle.value)
	e.model=menu.selected
	e.factor=factor.value*.01
	e.limit=maxf(e.get("limit",1. if target>=0 else 0.),e.factor)
	e.paid=e.get("paid",0)+cost
	state.coins-=cost
	if target<0: state.decor.append(e)
	select(6)
	commit(before,true,true)

var backstep=Button.new()
var drafts=[]
var transactions=[]
var current_model=0
var turning=false
var rotated=false
var deadline=0
var initial_angle=0.
var initial_view=0.
var anchor=Vector2.ZERO
var elevation=90.

func set_view(degrees):
	elevation=degrees
	studio.camera()

var initial_rot=Vector3.ZERO
var spinning=false
func locate(point):
	var p=studio.snap(studio.ray(point))
	ghost.position=p.clamp(Vector3(-3.9675,0,-1.304),Vector3(3.9675,0,1.304))
	studio.balance()

func begin_turn(point,from_hold):
	if not ghost: return
	initial_rot=ghost.rotation
	turning=true
	rotated=false
	deadline=Time.get_ticks_msec()+(0 if from_hold else 320)
	anchor=point
	initial_angle=angle.value
	initial_view=elevation

func remember():
	if not ghost: return
	var data=[current_model,ghost.position,angle.value,factor.value,elevation,ghost.rotation]
	if drafts.is_empty() or drafts.back()!=data: drafts.append(data)

func undo():
	if studio.mount>=0:
		if studio.history:
			studio.draft=studio.history.pop_back()
			studio.preview_mount()
		return
	turning=false
	if bar.visible:
		if drafts.is_empty(): return
		var data=drafts.pop_back()
		menu.select(data[0])
		if current_model!=data[0]: replace_shape(data[0])
		ghost.position=data[1]
		angle.value=data[2]
		factor.value=data[3]
		ghost.rotation=data[5]
		adjust(0)
		return
	if transactions.is_empty(): return
	var action=transactions.back()
	var s=shop.state
	if s.coins+action[1]<0:
		tell("金币不足，无法退回移除款项")
		return
	var before=s.duplicate(true)
	var plants=s.decor.filter(func(e):return e.kind>=4)
	s.decor=action[0].duplicate(true)
	for i in s.decor.size():
		if s.decor[i].kind>=4: s.decor[i]=plants.pop_front()
	s.coins+=action[1]
	if not shop.save_game():
		shop.state=before
		tell("保存失败，未撤销")
		return
	transactions.pop_back()
	select(6)
	rebuild()
	shop.refresh()
	tell("已撤销木石改动并恢复差价")
