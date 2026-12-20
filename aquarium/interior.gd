extends Control

# Dimensions are in decimetres. A unit purchased once is available in each vista.
# name, cost, width, depth, top height, kg, finish, trim
const ITEMS=[
	["橡木 · 林下小桌",65,5.,3.,4.6,38,"d4975e","805033"],
	["奶油 · 藤编边柜",115,7.,3.8,5.7,90,"f3dfba","bb8752"],
	["墨青 · 黄铜水族柜",240,9.4,5.,6.,210,"245053","d6a14c"],
	["胡桃 · 铁艺长桌",140,9.,4.6,5.,95,"8c5034","303837"],
	["苔绿 · 双人沙发",120,8.,4.,2.,0,"668975","eab97e"],
	["海盐 · 藏书架",95,5.,2.,8.2,0,"91b8bf","ffe7bc"],
	["原木 · 窗前长台",0,29.6,5.6,5.,600,"ce8d51","71412b"],
	["原木 · 扩展台",0,9.6,5.6,5.,200,"ce8d51","71412b"]
]
const MASS=[8,30,80,160]
var room
var shop
var data={}
var nodes={}
var kinds={}
var original={}
var fixtures={}
var menu=OptionButton.new()
var info=Label.new()
var remove
var active=""
var dragging=false
var offset=Vector2.ZERO
var vista

static func catalog(host):
	for i in 6:
		var v=ITEMS[i]
		var caption="承重 %d kg"%v[5] if v[5] else "休闲家具"
		var desc="%d × %d × %d cm  ·  %s\n已购 %d 件   /   鱼缸房间内布置"%[v[2]*10,v[3]*10,v[4]*10,caption,host.state.furnishings.count(i)]
		host.gear.offer(v[0],desc,v[1],"",purchase.bind(host,i))

static func purchase(host,i):
	var s=host.state
	if s.coins<ITEMS[i][1]:
		host.notice.text="金币不足"
		return
	var old=s.duplicate(true)
	s.coins-=ITEMS[i][1]
	s.furnishings.append(i)
	if not host.family.persist(old):
		host.notice.text=host.family.error
		return
	host.show_page(7,"已购买 "+ITEMS[i][0]+"，进入鱼缸房间 → 布置，选择家具放下。")

func setup(host):
	room=host
	shop=room.shop
	vista=str(int(shop.state.vista))
	data=shop.state.layouts.get(vista,{}).duplicate(true)
	for id in ["B","X"]:
		if id=="X" and room.tanks.size()<4: continue
		kinds[id]=6 if id=="B" else 7
		data.merge({id:[14. if id=="B" else 34.,0.,0.]})
	for j in shop.state.furnishings.size():
		kinds["F"+str(j)]=int(shop.state.furnishings[j])
	for k in room.tanks:
		var id="T"+str(k)
		var index=shop.state.order.find(k)
		data.merge({id:["B" if index<3 else "X",index%3]})
		data[id][1]=int(data[id][1])
		if conflict(id):
			for slot in 3:
				data[id]=["B",slot]
				if not conflict(id): break
	for id in kinds:
		if id in data and not nodes.has(id): model(id)
	apply()
	room.ui.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	hide()
	shop.put(self,menu,22,16,303,46)
	shop.paint(menu,false)
	for id in kinds:
		menu.add_item(ITEMS[kinds[id]][0]+("  #%d"%(int(id.substr(1))+1) if id.begins_with("F") else ""))
		menu.set_item_metadata(menu.item_count-1,id)
	for k in room.tanks:
		menu.add_item("%d 号鱼缸 · %d cm · 满载约 %d kg"%[shop.state.order.find(k)+1,shop.gear.LENGTH[k],MASS[k]])
		menu.set_item_metadata(menu.item_count-1,"T"+str(k))
	menu.item_selected.connect(func(i): choose(menu.get_item_metadata(i)))
	shop.caption(shop.put(self,info,334,16,795,46),"",16,"fff3d9")
	info.add_theme_stylebox_override("normal",shop.style("173e3bf2","74af96"))
	var bar=HBoxContainer.new()
	add_child(bar)
	bar.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	bar.grow_horizontal=GROW_DIRECTION_BOTH
	bar.grow_vertical=GROW_DIRECTION_BEGIN
	bar.offset_bottom=-14
	bar.add_theme_constant_override("separation",10)
	room.button(bar,"左转 15°",turn.bind(-15))
	room.button(bar,"右转 15°",turn.bind(15))
	remove=room.button(bar,"收起",pack)
	room.button(bar,"取消",finish.bind(false))
	room.button(bar,"保存布置",finish.bind(true),true)
	draw.connect(outline)

func part(parent,x,y,z,w,h,d,c):
	var m=room.get_parent().box(parent,Vector3(x,y,z),Vector3(w,h,d),c)
	if vista=="3": m.material_override.next_pass=room.coast.flecks
	return m

func model(id):
	var i=kinds[id]
	var v=ITEMS[i]
	var w=v[2]
	var d=v[3]
	var h=v[4]
	var a=v[6]
	var b=v[7]
	var n=Node3D.new()
	room.add_child(n)
	nodes[id]=n
	for x in [-1,1]:
		for z in [-1,1]:
			part(n,x*(w*.5-.33),h*.5,z*(d*.5-.33),.35,h,.35,b)
	part(n,0,h-.16,0,w,.32,d,a)
	if i in [0,3]:
		part(n,0,h-.53,0,w-.55,.45,d-.45,b)
		part(n,0,.82,-d*.5+.33,w-.5,.23,.23,b)
	elif i in [1,2]:
		part(n,0,h*.5,0,w-.2,h-.76,d-.31,a)
		for side in [-1,1]:
			part(n,side*w*.245,h*.5,d*.5-.13,w*.48,h-.92,.16,b)
			part(n,side*w*.245,h*.5,d*.5-.05,w*.48-.13,h-1.1,.06,a)
			for j in 9:
				part(n,side*(.52+j*(w*.5-.9)/9.),h*.5,d*.5-.01,.042,h-1.45,.02,b if i==1 else "396664")
			part(n,side*.31,h*.52,d*.5,.1,.84,.11,b)
	elif i==4:
		part(n,0,2.74,-1.58,w,2.62,.75,a)
		for side in [-1,1]:
			part(n,side*3.6,2.,0,.8,1.9,d,a)
			part(n,side*1.61,2.2,.35,3.16,.46,3.17,"8aac8a")
			part(n,side*2.4,3.,-.68,1.26,1.26,.55,b).rotation.z=-side*.21
	else:
		part(n,0,h*.5,-.91,w,h,.17,a)
		for side in [-1,1]: part(n,side*2.41,h*.5,0,.18,h,d,a)
		for row in 4:
			var y=.44+row*1.87
			part(n,0,y,0,w,.15,d,b)
			for j in 11:
				var bh=1.+.13*((row+j*3)%5)
				part(n,-2.+j*.39,y+.08+bh*.5,.13,.345,bh,1.18,["517981","c77448","e5c781","865b49","93a66c"][(j+row)%5])
				part(n,-2.+j*.39,y+.41,.73,.31,.044,.022,b)

func point(id):
	return Vector2(data[id][0],data[id][1])

func angle(id):
	return deg_to_rad(data[id][2])

func anchor(id):
	var desk=data[id][0]
	return point(desk)+Vector2((data[id][1]-1)*10. if desk=="B" else 0.,0.).rotated(-angle(desk))

func apply():
	for id in nodes:
		var n=nodes[id]
		n.visible=id in data
		if not n.visible: continue
		n.position=Vector3(data[id][0],0 if kinds[id]>=6 else -5.08,data[id][1])
		n.rotation.y=angle(id)
	for k in room.tanks:
		var id="T"+str(k)
		var desk=data[id][0]
		var p=anchor(id)
		var lift=ITEMS[kinds[desk]][4]-5.
		var pivot=fixtures[k]
		pivot.position=Vector3(p.x,lift,p.y)
		pivot.rotation.y=angle(desk)
		var cable=(10.8-room.tanks[k].scale.y*3.9-1.48)
		for pair in room.lamps:
			if pair[0]==k and pair[1].mesh.size.x<.04:
				pair[1].mesh.size.y=cable-lift
				pair[1].position.y=10.8-(cable+lift)*.5
		room.centers[k]=pivot.position+Vector3.UP*(room.tanks[k].scale.y*1.95)
	queue_redraw()

func conflict(id):
	for k in room.tanks:
		var other="T"+str(k)
		if other!=id and data.has(other) and data[other]==data[id]: return "这个位置已有鱼缸"
	return ""

func support(id,desk):
	var k=int(id.substr(1))
	var v=ITEMS[kinds[desk]]
	if not v[5]: return "请选择桌子或水族柜"
	var dims=shop.gear.SIZE[k].split("×")
	if float(dims[0])>v[2]*10 or float(dims[1])>v[3]*10: return "桌面太小，鱼缸底部必须完整受托"
	var kg=MASS[k]
	for t in room.tanks:
		var other="T"+str(t)
		if other!=id and data[other][0]==desk: kg+=MASS[t]
	if kg>v[5]: return "满载约 %d kg，超过承重 %d kg"%[kg,v[5]]
	return conflict(id)

func corners(id):
	var v=ITEMS[kinds[id]]
	var poly=PackedVector2Array()
	for q in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		poly.append(point(id)+(q*Vector2(v[2],v[3])*.5).rotated(-angle(id)))
	return poly

func valid(id):
	if id.begins_with("T"): return support(id,data[id][0])
	var poly=corners(id)
	for p in poly:
		if p.x< -3.8 or p.x>(39. if id=="X" else 28.85) or p.y< -4. or p.y>15.1: return "请留在可布置区内，避开窗台与两侧家具"
	for other in kinds:
		if other!=id and other in data and Geometry2D.intersect_polygons(poly,corners(other)).size():
			return "与 "+ITEMS[kinds[other]][0]+" 重叠了"
	return ""

func begin():
	original=data.duplicate(true)
	room.orbit=false
	room.row.hide()
	room.label.hide()
	show()
	room.cam.set_orthogonal(maxf(32.,(room.extent+23.)/get_viewport_rect().size.aspect()),.05,500.)
	room.cam.position=Vector3(room.extent*.5,10.1,5.)
	room.cam.rotation=Vector3(-PI*.5,0,0)
	for lamp in room.lamps: lamp[1].hide()
	room.get_parent().beams.hide()
	choose("B")

func finish(save):
	if save:
		for id in data:
			var err=valid(id)
			if err:
				info.text=err
				return
		var state=shop.state
		var prior=state.layouts.duplicate(true)
		state.layouts[vista]=data.duplicate(true)
		if not shop.write_state(state):
			state.layouts=prior
			info.text="保存失败，请重试"
			return
	else:
		data=original
	apply()
	dragging=false
	hide()
	room.row.show()
	room.label.show()
	room.cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	room.overview()

func choose(id):
	active=id
	for i in menu.item_count:
		if menu.get_item_metadata(i)==id: menu.select(i)
	remove.disabled=not id.begins_with("F")
	if not data.has(id):
		if not nodes.has(id): model(id)
		for z in range(10,-3,-1):
			for x in range(0,28):
				data[id]=[float(x),float(z),0.]
				if not valid(id):
					apply()
					describe()
					return
		data.erase(id)
		apply()
		info.text="可用空间不足，请先收起其他家具"
		return
	describe()
	queue_redraw()

func describe():
	if active.begins_with("T"):
		info.text="拖动鱼缸到桌面或柜面  ·  满载约 %d kg  ·  随承托家具旋转"%MASS[int(active.substr(1))]
	else:
		var v=ITEMS[kinds[active]]
		info.text="拖动摆放  ·  滚轮旋转  ·  %d × %d cm  ·  %s  ·  %d°"%[v[2]*10,v[3]*10,"承重 %d kg"%v[5] if v[5] else "休闲家具",data[active][2]]

func pack():
	if not active.begins_with("F"): return
	for k in room.tanks:
		if data["T"+str(k)][0]==active:
			info.text="请先移走上面的鱼缸"
			return
	data.erase(active)
	apply()
	choose("B")

func turn(degrees):
	if not data.has(active): return
	if active.begins_with("T"): choose(data[active][0])
	var old=data[active][2]
	data[active][2]=fposmod(old+degrees,360.)
	var problem=valid(active)
	if problem:
		data[active][2]=old
		info.text=problem
	else:
		apply()
		describe()

func desk_at(p):
	for id in kinds:
		if data.has(id) and Geometry2D.is_point_in_polygon(p,corners(id)): return id
	return ""

func local_point(p):
	var q=room.cam.project_ray_origin(p)
	return Vector2(q.x,q.z)

func move_to(p):
	var old=data[active]
	if active.begins_with("T"):
		var desk=desk_at(p)
		if desk=="":
			info.text="鱼缸需要完整的支撑面，请拖到桌柜上"
			return
		var x=(p-point(desk)).rotated(angle(desk)).x
		data[active]=[desk,clampi(roundi(x/10.)+1,0,2) if desk=="B" else 0]
	else:
		var q=(p-offset).snapped(Vector2(.1,.1))
		data[active]=[q.x,q.y,old[2]]
	var problem=valid(active)
	if problem:
		data[active]=old
		info.text=problem
	else:
		apply()
		describe()

func _gui_input(e):
	if e is InputEventMouseMotion and dragging:
		if e.button_mask&MOUSE_BUTTON_MASK_LEFT: move_to(local_point(e.position))
		else: dragging=false
	if not e is InputEventMouseButton: return
	if e.button_index==MOUSE_BUTTON_LEFT:
		dragging=false
		if not e.pressed: return
		var p=local_point(e.position)
		var desk=desk_at(p)
		if desk=="": return
		var hit=desk
		for k in room.tanks:
			var id="T"+str(k)
			var d=(p-anchor(id)).rotated(angle(data[id][0])).abs()
			if d.x<room.tanks[k].scale.x*4.25 and d.y<room.tanks[k].scale.z*1.55: hit=id
		choose(hit)
		offset=p-point(desk)
		dragging=true
	elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		turn(5 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -5)

func outline():
	if not active in data: return
	var pts=PackedVector2Array()
	var id=data[active][0] if active.begins_with("T") else active
	for p in corners(id):
		pts.append(room.cam.unproject_position(Vector3(p.x,0.,p.y)))
	pts.append(pts[0])
	draw_polyline(pts,Color("f5df88"),3.,true)
	for k in room.tanks:
		var text_pos=room.cam.unproject_position(room.centers[k])
		draw_circle(text_pos,15,Color("ffaf48" if active=="T"+str(k) else "143e3b"))
		draw_string(ThemeDB.fallback_font,text_pos+Vector2(-5,6),str(shop.state.order.find(k)+1),HORIZONTAL_ALIGNMENT_LEFT,-1,17)

func obstructs(p):
	for id in kinds:
		if id not in data: continue
		var v=ITEMS[kinds[id]]
		var delta=(Vector2(p.x,p.z)-point(id)).rotated(angle(id)).abs()
		if delta.x<v[2]*.5+.35 and delta.y<v[3]*.5+.35 and p.y<v[4]-4.55: return true
	return false
