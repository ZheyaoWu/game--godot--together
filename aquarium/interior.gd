extends Control

# Furniture uses 6.8 units per metre, matching the first-person camera. A unit purchased once is available in each vista.
# name, cost, width, depth, top height, kg, finish, trim
const ITEMS=[
	["橡木 · 林下小桌",65,5.,3.,4.6,38,"d4975e","805033"],
	["奶油 · 藤编边柜",115,7.,3.8,5.7,90,"f3dfba","bb8752"],
	["墨青 · 黄铜水族柜",240,9.4,5.,6.,210,"245053","d6a14c"],
	["胡桃 · 铁艺长桌",140,9.,4.6,5.,95,"8c5034","303837"],
	["苔绿 · 双人沙发",120,8.,4.,4.62,0,"668975","eab97e"],
	["海盐 · 藏书架",95,5.,2.,8.2,0,"91b8bf","ffe7bc"],
	["原木 · 窗前长台",0,29.6,5.6,5.,600,"ce8d51","71412b"],
	["原木 · 扩展台",0,9.6,5.6,5.,200,"ce8d51","71412b"],
	["胡桃 · 通顶书墙",180,6.4,2.3,14.8,0,"593727","be9148"],
	["白蜡木 · 格栅缸柜",260,9.6,5.2,6.4,220,"f3dbb4","c5874f"],
	["银翼 · 铝型材三层架",390,10.,5.6,11.2,380,"b6c8d0","455f69"],
	["山毛榉 · 三层木架",325,10.,5.6,11.2,260,"c5874f","724633"],
	["暮色 · 复古木吊灯",125,6.,1.6,3.1,0,"814431","674135"],
	["南风 · 五叶木吊扇",160,9.7,9.7,2.1,0,"ba7644","4d372e"],
	["星轨 · 三联射灯",95,4.6,1.1,1.67,0,"405154","263942"],
	["锦绣 · 红梅三折屏",230,9.5,2.1,9.5,0,"814431","be8641"],
	["四季 · 风景画",85,5.8,.52,3.6,0,"593727","cf9949"],
	["云白 · 壁挂空调",155,7.8,1.9,2.7,0,"dddcd2","9bb6b8"],
	["雾蓝 · 立式空调",185,2.9,2.9,10.1,0,"cadfd9","547985"],
	["窗边 · 软垫沙发",0,6.2,7.7,5.66,0],
	["烛光 · 小茶几",0,3.45,2.2,4.,0],
	["暖杏 · 落地灯",0,3.1,3.1,7.,0],
	["暮橙 · 圆毯",0,10.,10.,.07,0],
	["月白 · 龟背竹",86,5.6,5.6,7.3,0,"f0e4cd","a68464"],
	["青釉 · 斑叶竹芋",68,4.6,4.6,4.9,0,"53958c","e5c489"],
	["陶土 · 四季柠檬",126,6.,6.,9.3,0,"ca7551","f8d4a0"],
	["雾银 · 120 底柜",390,12.6,6.,5.,450,"79868f","333e49"],
	["曜石 · 180 底柜",635,18.6,7.5,5.,980,"394758","192128"],
	["云白 · 250 底柜",960,25.6,9.5,5.,2100,"dce4e6","637078"],
	["砂陶 · 金边虎尾兰",38,2.7,2.7,5.,0,"c5714b","e6ca91"],
	["青瓷 · 羽纹竹芋",46,3.7,3.7,4.3,0,"68aba0","e6ca91"],
	["月白 · 花叶绿萝",36,3.1,3.1,3.,0,"ecdec1","e6ca91"],
	["海青 · 龟背竹",66,4.,4.,4.6,0,"68aba0","e6ca91"],
	["素瓷 · 琴叶榕",78,3.5,3.5,5.4,0,"ecdec1","e6ca91"],
	["黛蓝 · 鸟巢蕨",52,3.6,3.6,3.9,0,"345875","e6ca91"],
	["落地 · 天堂鸟",152,6.4,6.4,12.7,0,"ecdec1","e6ca91"],
	["落地 · 散尾葵",168,6.4,6.4,12.,0,"c5714b","e6ca91"],
	["落地 · 红鞘橡皮树",145,5.5,5.5,13.,0,"345875","e6ca91"],
	["垂吊 · 金边吊兰",72,4.,4.,5.8,0,"ecdec1","e6ca91"],
	["垂吊 · 爱之蔓",88,3.1,3.1,6.7,0,"c5714b","e6ca91"],
	["垂吊 · 银斑葛",98,3.6,3.6,6.3,0,"68aba0","e6ca91"],
	["云朵 · 奶油组合沙发",245,11.4,5.2,5.38,0,"e9d6b7","57392f"],
	["月蚀 · 双圆几",108,6.6,3.9,2.7,0,"473732","c79a61"],
	["琥珀 · 玻璃壁龛柜",186,6.2,2.6,10.8,0,"563927","c99a62"],
	["枯木生辉 · 石座灯",188,4.9,3.,12.4,0,"593727","daa260"],
	["露华 · 五珠弧灯",169,5.,3.1,12.2,0,"b68a54","e7d4ae"],
	["荷影 · 伴读灯几",176,5.5,3.6,11.6,0,"563927","998653"],
	["蓝调 · 深海绒沙发",318,16.,6.3,5.78,0,"273855","392924"],
	["澄砚 · 岩板茶台",147,9.,4.8,2.45,0,"473e3a","b88e57"],
	["翠微 · 碧玉花吧",298,15.5,6.,11.,0,"eadfce","b29159"],
	["松影 · 丝绒高椅",69,2.9,3.,6.55,0,"204437","b39964"],
	["月湾 · 弧形绒沙发",326,19.,10.,5.9,0,"b9a181","503527"],
	["涟漪 · 玄石茶几",136,7.,4.4,2.94,0,"293937","c29759"],
	["听竹 · 苔石庭",206,12.,7.,15.8,0,"58824d","676452"],
	["长汀 · 六人餐席",372,20.,14.,6.5,0,"af7851","493024"],
	["拾光 · 藏品长柜",184,14.,4.,8.3,0,"724832","d9b477"],
	["余烬 · 石壁炉",258,18.,4.,10.,0,"353231","d3a565"],
	["浮岛 · 临窗榻",183,12.,7.,5.1,0,"e6d5ad","79533a"]
]
# Cabinet load and usable tank footprints retain the aquarium catalog scale.
# Furniture height, art and walking distances share the player's eye scale.
const UNITS_PER_M=6.8
static func cm(length):
	return roundi(length*100./UNITS_PER_M)

static func dimensions(i):
	var v=ITEMS[i]
	if i in RACK:
		return "层内 %d × %d cm · 架高 %d cm"%[floori((v[2]-.84)*10),floori((v[3]-.78)*10),cm(v[4])]
	if v[5]:
		return "适配缸底 %d × %d cm · 高 %d cm"%[roundi(v[2]*10),roundi(v[3]*10),cm(v[4])]
	return "%d × %d × %d cm"%[cm(v[2]),cm(v[3]),cm(v[4])]

const MASS=[8,30,80,160,390,880,1860]
var room
var shop
var data={}
var nodes={}
var kinds={}
var original={}
var undo_steps=[]
var redo_steps=[]
var drag_checkpoint=false

func checkpoint():
	if undo_steps.is_empty() or undo_steps.back()!=data:
		undo_steps.append(data.duplicate(true))
		if undo_steps.size()>50: undo_steps.pop_front()
	redo_steps.clear()

func restore(forward):
	var history=redo_steps if forward else undo_steps
	if history.is_empty(): return
	var other=undo_steps if forward else redo_steps
	other.append(data.duplicate(true))
	data=history.pop_back()
	dragging=false
	apply()
	choose(active if data.has(active) else "B")

func _input(e):
	if not visible or not e is InputEventKey or not e.pressed: return
	if e.ctrl_pressed and e.keycode in [KEY_Z,KEY_Y]:
		if not e.echo: restore(e.keycode==KEY_Y or e.shift_pressed)
	elif e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] and active in data and not active.begins_with("T"):
		var right=Vector2(room.cam.basis.x.x,room.cam.basis.x.z).normalized()
		if kinds[active] in WALL: right=Vector2.RIGHT
		var step={KEY_LEFT:-right,KEY_RIGHT:right,KEY_UP:right.orthogonal(),KEY_DOWN:-right.orthogonal()}[e.keycode]
		var prior=data[active].duplicate()
		var q=step*(.5 if e.shift_pressed else .1)
		data[active][0]+=q.x
		if kinds[active] in WALL:
			data[active][3]=clampf(prior[3]-q.y,-4.2,10.15+room.taller-ITEMS[kinds[active]][4])
		else: data[active][1]+=q.y
		var issue=valid(active)
		var target=data[active]
		data[active]=prior
		if issue: info.text=issue
		else:
			checkpoint()
			data[active]=target
			apply()
			describe()
	else: return
	get_viewport().set_input_as_handled()

var fixtures={}
var menu=OptionButton.new()
var info=Label.new()
var remove
var active=""
var dragging=false
var offset=Vector2.ZERO
var vista

const RACK=[10,11]
const WALL=[16,17]
const HANG=[12,13,14,38,39,40]
static func listings():
	return range(29,ITEMS.size())+range(8,19)+range(6)+range(23,29)
const HEIGHTS=[1.,5.9,10.8]
const LIMITS=[180,110]
var level=0
var shelf_button
var transfer=MenuButton.new()
var overhead_button
var ceiling_visible=true
var pan=Vector3.ZERO
var yaw=0.
var pitch=PI*.5
var zoom=32.
var drag_y=0.
var start_y=0.

static func catalog(host):
	host.notice.text="在模型上按住右键拖动，旋转查看  ·  购买后在鱼缸房间点「布置」"
	for i in listings():
		var p=Panel.new()
		host.grid.add_child(p)
		p.custom_minimum_size=Vector2(278,263)
		furniture_card(host,p,i)

static func furniture_card(host,p,i):
	var scroll=host.grid.get_parent()
	await host.get_tree().process_frame
	while is_instance_valid(p) and p.is_inside_tree():
		if not p.is_visible_in_tree() or not scroll.get_global_rect().grow(200.).intersects(p.get_global_rect()):
			await host.get_tree().create_timer(.12).timeout
		else: break
	if not is_instance_valid(p) or not p.is_inside_tree(): return
	var v=ITEMS[i]
	var caption="承重 %d kg"%v[5] if v[5] else ("落地 · 随风摆叶" if i>=29 and i<=40 else "落地")
	if i in RACK: caption="每层 %d kg · 总计 %d kg"%[LIMITS[i-10],v[5]]
	elif i in HANG: caption="天花板 · 随风摆叶" if i>=38 else "天花板"
	elif i in WALL: caption="背墙"
	p.add_theme_stylebox_override("panel",host.style("f1f5e8","9db995",15))
	host.caption(host.put(p,Label.new(),3,4,272,30),v[0],18)
	var view=host.put(p,preload("res://showroom.gd").new(),5,34,268,132)
	view.display(i,v)
	host.caption(host.put(p,Label.new(),3,166,272,43),"%s\n%s   ·   已购 %d"%[dimensions(i),caption,host.state.furnishings.count(i)],14)
	host.btn(host.put(p,Button.new(),13,212,252,40),"购买   %d 金币"%v[1],purchase.bind(host,i),true)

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
	var idx=listings().find(i)
	if host.page==7 and idx>=0:
		host.update_hint()
		host.grid.set_meta("version",[TranslationServer.get_locale(),null,s.furnishings.duplicate()])
		var card=host.grid.get_child(idx)
		if card.get_child_count()<3:
			host.notice.text="已购买 "+ITEMS[i][0]+"，请回房间布置"
			return
		var desc=card.get_child(2)
		desc.text=desc.text.replace("已购 %d"%(s.furnishings.count(i)-1),"已购 %d"%s.furnishings.count(i))
	host.notice.text="已购买 "+ITEMS[i][0]+"，进入鱼缸房间 → 布置，选择家具放下。"

const Plan=preload("res://home_plan.gd")

static func stand_kind(s,id):
	if id=="B": return 6
	if id=="X": return 7
	if id.begins_with("D"): return 22+int(id.substr(1,1))
	if id.begins_with("F") and id!="Frame":
		var idx=int(id.substr(1))
		if idx>=0 and idx<s.furnishings.size(): return int(s.furnishings[idx])
	return {"Coffee":20,"Seat":19,"Light":21,"Frame":16,"Rug":22}.get(id,-1)

static func outline_for(kind,pose):
	var poly=PackedVector2Array()
	var v=ITEMS[kind]
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		poly.append(Vector2(pose[0],pose[1])+(corner*Vector2(v[2],v[3])*.5).rotated(-deg_to_rad(pose[2])))
	return poly

static func clear_site(s,d,id,pose):
	var poly=outline_for(stand_kind(s,id),pose)
	for other in d:
		if other==id or other.begins_with("T") or other=="Rug": continue
		var kind=stand_kind(s,other)
		if kind<0 or kind in WALL: continue
		if Geometry2D.intersect_polygons(poly,outline_for(kind,d[other])).size(): return false
	return true

static func locate(s,d,tier,sizes):
	var preferred=Plan.preferred(int(s.finish),tier)
	var best=[]
	var score=INF
	for desk in d:
		var kind=stand_kind(s,desk)
		if kind<0 or not ITEMS[kind][5]: continue
		for slot in (3 if desk=="B" or kind in RACK else 1):
			if fit(tier,desk,kind,slot,d,sizes)!="": continue
			if preferred==[desk,slot]: return preferred
			# Fill the smallest compatible stand first. Keep broad cabinets free.
			var cost=9.6 if desk=="B" else ITEMS[kind][2]
			if cost<score:
				best=[desk,slot]
				score=cost
	return best

static func plan(s,sizes):
	var style=int(s.finish)
	var key=Plan.key(s)
	var d=s.layouts[key].duplicate(true) if key in s.layouts else Plan.template(s)
	d.merge({"B":Plan.TABLES[style].duplicate()})
	# Recognise the old factory angles, leaving custom edits alone.
	for id in ["B","X"]:
		if not id in d: continue
		var old=Plan.OLD_TABLES[style] if id=="B" else Plan.OLD_WINGS[style]
		var straight=Plan.TABLES[style] if id=="B" else Plan.WINGS[style]
		if d[id]==old and clear_site(s,d,id,straight): d[id]=straight.duplicate()
	# Make room for the wall return only at the previous factory hearth position.
	if int(s.home)==2 and key in s.layouts and key not in s.old_shells and s.get("room_screens",{}).get(key,true):
		for id in d:
			if d[id]==[110.,94.,180.] and stand_kind(s,id)==56 and clear_site(s,d,id,[114.,94.,180.]):
				d[id]=[114.,94.,180.]
	# Existing tanks must remain usable when visiting a different home or
	# migrating an old layout. This fallback never runs for a prospective sale.
	var tiers=s.order.duplicate()
	tiers.sort()
	tiers.reverse()
	for tier in tiers:
		var id="T"+str(int(tier))
		if id in d and d.has(d[id][0]): continue
		var berth=locate(s,d,int(tier),sizes)
		if not berth:
			var extra=maxi(3,tier)
			for j in range(extra,7):
				var desk=Plan.preferred(style,j)[0]
				if d.has(desk): continue
				var pose=Plan.stand(style,j)
				for x in range(0,100):
					var p=[pose[0] if x==0 else 12.+x,pose[1],0.]
					if clear_site(s,d,desk,p):
						d[desk]=p
						berth=[desk,0]
						break
				if berth: break
		if not berth:
			# A stored layout may have every large cabinet reassigned. On
			# entry only, supply an extra stand in the clear window strip.
			var desk="D"+str(maxi(4,tier))+"_"+str(tier)
			var pose=Plan.stand(style,maxi(4,tier))
			for z in [pose[1],15.,21.]:
				for x in range(13,102):
					var p=[float(x),z,0.]
					if clear_site(s,d,desk,p):
						d[desk]=p
						berth=[desk,0]
						break
				if berth: break
		if berth: d[id]=berth
	return d

var occupied:Array[Rect2]=[]
const ScreenPlan=preload("res://room_screen.gd")
var sites=[]

# Reserve a gate's head only for overhead fixtures, keeping the floor walkable.
func wall_fits(site):
	var safe=perimeter(site.grow(.7))
	for id in data:
		if not kinds.has(id) or id.begins_with("T"): continue
		if Geometry2D.intersect_polygons(safe,corners(id)).size(): return false
	return true

func plan_walls():
	occupied.clear()
	var s=shop.state
	var key=preload("res://home_plan.gd").key(s)
	sites=[] if key in s.old_shells else ScreenPlan.panels(int(s.home))
	if not s.get("room_screens",{}).get(key,true): return
	for site in sites:
		if wall_fits(site): occupied.append_array(ScreenPlan.bases(site))

static func perimeter(box):
	return PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])

func setup(host):
	hide()
	room=host
	shop=room.shop
	vista=preload("res://home_plan.gd").key(shop.state)
	data=plan(shop.state,shop.gear.SIZE)
	for id in data:
		if id in ["B","X"] or id.begins_with("D"): kinds[id]=stand_kind(shop.state,id)
	if room.coast:
		for id in room.coast.movable:
			var n=room.coast.movable[id]
			n.reparent(room)
			nodes[id]=n
			kinds[id]={"Seat":19,"Coffee":20,"Light":21,"Rug":22}[id]
			if not shop.state.get("movable_views",[]).has(vista):
				var layout={"Seat":[room.extent-1.,room.back_z()-11.,0.],"Coffee":[room.extent-7.,room.back_z()-11.,0.],"Light":[room.extent-2.,room.back_z()-5.,0.],"Rug":[room.extent-5.,room.back_z()-11.,0.]}
				data.merge({id:layout[id]})
	kinds["Frame"]=16
	if not shop.state.get("movable_views",[]).has(vista):
		data.merge({"Frame":[room.extent*.5,wall_z(16),180.,3.4]})
	for j in shop.state.furnishings.size():
		kinds["F"+str(j)]=int(shop.state.furnishings[j])
	# Wall anchors are derived from the room even for pre-expansion saves.
	for id in kinds:
		if kinds[id] in WALL and id in data: data[id][1]=wall_z(kinds[id])
	for k in room.tanks:
		data["T"+str(k)][1]=int(data["T"+str(k)][1])
	plan_walls()
	# Build detached pieces in one job, keeping scene ownership on this thread.
	var jobs=[]
	for id in kinds:
		if id in data and not nodes.has(id):
			var part=make_part(id)
			jobs.append([part,build_part(part,kinds[id])])
	await preload("res://scene_work.gd").run(room,assemble_suite.bind(jobs))
	var deadline=Time.get_ticks_usec()+3300
	for job in jobs:
		room.add_child(job[0])
		if Time.get_ticks_usec()>=deadline:
			await room.get_tree().process_frame
			deadline=Time.get_ticks_usec()+3300
	apply()
	room.ui.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	shop.put(self,menu,22,16,303,46)
	shop.paint(menu,false)
	for id in kinds:
		menu.add_item(("赠送 · " if id=="Frame" else "")+ITEMS[kinds[id]][0]+("  #%d"%(int(id.substr(1))+1) if id.begins_with("F") else ""))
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
	room.button(bar,"俯视复位",reset_camera)
	shelf_button=room.button(bar,"目标层 · 下",cycle_level)
	overhead_button=room.button(bar,"隐藏吊饰",toggle_overhead)
	bar.add_child(transfer)
	transfer.text="移到…"
	shop.paint(transfer,true)
	transfer.custom_minimum_size=Vector2(103,49)
	transfer.get_popup().index_pressed.connect(place_on)
	room.button(bar,"左转 15°",turn.bind(-15))
	room.button(bar,"右转 15°",turn.bind(15))
	remove=room.button(bar,"收起",pack)
	room.button(bar,"取消",finish.bind(false))
	room.button(bar,"保存布置",finish.bind(true),true)
	draw.connect(outline)
	var guide=shop.caption(shop.put(self,Label.new(),249,69,654,33),"方向键微调 · Shift 加速 · Ctrl Z / Y 撤销重做 · 右拖环绕 · 中键平移 · 滚轮缩放",15,"fff3d9")
	guide.mouse_filter=MOUSE_FILTER_IGNORE
	guide.add_theme_stylebox_override("normal",shop.style("173e3bcf","74af96"))

static func assemble_suite(jobs):
	for job in jobs: job[1].call()

func make_part(id):
	var n=preload("res://joinery.gd").new()
	nodes[id]=n
	if kinds[id]==16:
		n.print_id=[0,3,2,0,1,3,1][int(shop.state.finish)]
		for key in kinds:
			if key==id: break
			if kinds[key]==16: n.print_id=(n.print_id+1)%4
	n.finish_index=int(shop.state.finish)
	return n

func build_part(part,kind):
	return part.build.bind(kind,ITEMS[kind],room.coast.flecks if int(shop.state.vista)==3 else null)

func model(id):
	var part=make_part(id)
	build_part(part,kinds[id]).call()
	room.add_child(part)

func point(id):
	return Vector2(data[id][0],data[id][1])

func angle(id):
	return deg_to_rad(data[id][2])

func anchor(id):
	var desk=data[id][0]
	return point(desk)+Vector2((data[id][1]-1)*10. if desk=="B" else 0.,0.).rotated(-angle(desk))

func wall_z(kind):
	return room.back_z()-.1-ITEMS[kind][3]*.5

func bottom(id):
	var i=kinds[id]
	if i in WALL: return data[id][3]
	if i in HANG: return 10.86+room.taller-ITEMS[i][4]
	return -5.08

func top(id):
	var i=kinds[id]
	return bottom(id)+ITEMS[i][4]

func apply():
	for id in nodes:
		var n=nodes[id]
		n.visible=id in data and (ceiling_visible or not kinds[id] in HANG)
		if not n.visible: continue
		n.position=Vector3(data[id][0],0 if kinds[id] in [6,7] else bottom(id),data[id][1])
		n.rotation.y=angle(id)
		if kinds[id] in [23,24,25] or kinds[id] in range(29,41):
			preload("res://sill.gd").clear_walls(n,room.extent,room.back_z())
	for k in room.tanks:
		var id="T"+str(k)
		var desk=data[id][0]
		var p=anchor(id)
		var rack=kinds[desk] in RACK
		var lift=(HEIGHTS[data[id][1]] if rack else ITEMS[kinds[desk]][4])-5.
		var pivot=fixtures[k]
		pivot.position=Vector3(p.x,lift,p.y)
		pivot.rotation.y=angle(desk)
		var cable=(10.8+room.taller-room.tanks[k].scale.y*3.9-1.48)
		for pair in room.lamps:
			if pair[0]!=k: continue
			pair[1].set_meta("shelved",rack)
			if pair[1].mesh.size.x<.04:
				pair[1].mesh.size.y=cable-lift
				pair[1].position.y=10.8+room.taller-(cable+lift)*.5
		room.centers[k]=pivot.position+Vector3.UP*(room.tanks[k].scale.y*1.95)
	update_wall()
	queue_redraw()

func support(id,desk):
	return fit(int(id.substr(1)),desk,kinds[desk],data[id][1],data,shop.gear.SIZE)

static func fit(k,desk,kind,slot,layout,sizes):
	var v=ITEMS[kind]
	if not v[5]: return "请选择桌子或水族柜"
	var dims=sizes[k].split("×")
	var width=9.6 if desk=="B" else v[2]
	if float(dims[0])>width*10 or float(dims[1])>v[3]*10: return "桌面太小，鱼缸底部必须完整受托"
	if kind in RACK:
		var clear=HEIGHTS[slot+1]-.44-HEIGHTS[slot] if slot<2 else 15.9-HEIGHTS[slot]
		if float(dims[0])>10.*(v[2]-.84) or float(dims[1])>10.*(v[3]-.78): return "缸底超过架内可用面积"
		if float(dims[2])*.1+.4>clear: return "层高不足，需预留设备净空"
		if MASS[k]>LIMITS[kind-10]: return "超过本层承重 %d kg"%LIMITS[kind-10]
	var kg=MASS[k]
	for id in layout:
		if not id.begins_with("T") or id=="T"+str(k) or layout[id][0]!=desk: continue
		if int(layout[id][1])==int(slot): return "这个位置已有鱼缸"
		kg+=MASS[int(id.substr(1))]
	if kg>v[5]: return "满载约 %d kg，超过承重 %d kg"%[kg,v[5]]
	return ""

func corners(id):
	return outline_for(kinds[id],data[id])

func valid(id):
	if id.begins_with("T"): return support(id,data[id][0])
	var poly=corners(id)
	var i=kinds[id]
	if occupied:
		for site in sites:
			if ScreenPlan.bases(site)[0] in occupied and Geometry2D.intersect_polygons(poly,perimeter(site.grow(.7))).size(): return "请给通顶隔断和门洞留出空间"
	if int(shop.state.finish)==2 and bottom(id)<10.:
		var length=room.back_z()-16.
		var step=(length-room.corner)/maxi(2,roundi(length/10.))
		var edge=room.extent+7.84
		var strip=PackedVector2Array([Vector2(edge,16.+step),Vector2(edge+4.,16.+step),Vector2(edge+4.,16.+2.*step),Vector2(edge,16.+2.*step)])
		if not Geometry2D.intersect_polygons(poly,strip).is_empty(): return "请留出绿墙的种植槽"
	if room.suite and room.suite.reserved(poly,top(id)>13.): return "请留出楼梯、巨缸、支柱和书房的空间"
	for p in poly:
		if room.corner>0. and room.extent+11.-p.x+room.back_z()-p.y<room.corner+.64: return "请避开转角墙面"
		if p.x< -9.5 or p.x>room.extent+10.45 or p.y< -4. or p.y>room.back_z()-(.09 if i in WALL else .8): return "请留在房间内，避开窗台与墙壁"

	if room.annex.is_inside_tree() and i not in HANG and id!="Rug" and (data[id]!=original.get(id) or ITEMS[i][5]>0):
		var x=room.annex.opening
		for path in [Rect2(x-5.35,room.back_z()-4.,10.7,4.2),Rect2(-11.,4.2,12.,7.6),Rect2(room.extent+6.,8.,5.,6.9)]:
			var passage=PackedVector2Array([path.position,Vector2(path.end.x,path.position.y),path.end,Vector2(path.position.x,path.end.y)])
			if not Geometry2D.intersect_polygons(poly,passage).is_empty(): return "请留出房门通道"
	for other in kinds:
		if other==id or not other in data or id=="Rug" or other=="Rug": continue
		if not Geometry2D.intersect_polygons(poly,corners(other)).size(): continue
		var overhead=(i in HANG or kinds[other] in HANG)
		if overhead and (ITEMS[i][5] or ITEMS[kinds[other]][5]):
			return "请避开缸柜上方的灯具和检修空间"
		if bottom(id)>=top(other)+.08 or bottom(other)>=top(id)+.08: continue
		return "与 "+ITEMS[kinds[other]][0]+" 重叠了"
	return ""

func cycle_level():
	level=(level+1)%3
	shelf_button.text="目标层 · "+["下","中","上"][level]
	info.text="将鱼缸拖到架子上  ·  目标为"+["下","中","上"][level]+"层"

func reset_camera():
	pan=Vector3(room.extent*.5,0,4.+room.deeper*.5)
	yaw=0.
	pitch=PI*.5
	zoom=maxf(32.+room.deeper,(room.extent+23.)/get_viewport_rect().size.aspect())
	frame()

func frame():
	room.cam.set_orthogonal(zoom,.05,4000.)
	room.cam.rotation=Vector3(-pitch,yaw,0)
	room.cam.position=pan+room.cam.basis.z*65.
	update_wall()
	queue_redraw()

func update_wall():
	if is_visible_in_tree():
		for node in room.rear_wall: node.visible=room.cam.basis.z.z<-.15
		if room.coast: room.coast.visible=room.cam.basis.z.z>.25 and pitch<.92
	for id in nodes:
		if kinds[id] in WALL:
			nodes[id].visible=id in data and (not visible or room.cam.basis.z.z<.01)

func face_wall():
	yaw=PI
	pitch=.22
	zoom=23.
	pan=Vector3(point(active).x,3.,room.back_z()-2.)
	frame()

func toggle_overhead():
	ceiling_visible=not ceiling_visible
	overhead_button.text="隐藏吊饰" if ceiling_visible else "显示吊饰"
	apply()

func place_on(index):
	if not active.begins_with("T"): return
	checkpoint()
	var old=data[active]
	data[active]=transfer.get_popup().get_item_metadata(index)
	var err=valid(active)
	if err:
		data[active]=old
		info.text=err
		return
	apply()
	choose(active)

func begin():
	room.walker.hide()
	room.climate.hide()
	room.climate.tab.hide()
	room.meter.hide()
	room.meter.tab.hide()
	original=data.duplicate(true)
	undo_steps.clear()
	redo_steps.clear()
	room.orbit=false
	room.row.hide()
	room.label.hide()
	room.shortcuts.hide()
	show()
	for node in room.shell: node.hide()
	reset_camera()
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
		var views=state.get("movable_views",[]).duplicate()
		state.merge({"movable_views":[]})
		if not state.movable_views.has(vista): state.movable_views.append(vista)
		state.layouts[vista]=data.duplicate(true)
		if not shop.write_state(state):
			state.layouts=prior
			state.movable_views=views
			info.text="保存失败，请重试"
			return
	else:
		data=original
	ceiling_visible=true
	overhead_button.text="隐藏吊饰"
	apply()
	dragging=false
	hide()
	for node in room.shell: node.show()
	room.salon.align_shades()
	for node in room.rear_wall: node.show()
	if room.coast: room.coast.show()
	update_wall()
	room.climate.refresh()
	room.meter.tab.show()
	room.row.show()
	room.label.show()
	room.shortcuts.show()
	room.cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	room.overview()

func choose(id):
	active=id
	for i in menu.item_count:
		if menu.get_item_metadata(i)==id: menu.select(i)
	transfer.visible=id.begins_with("T")
	if transfer.visible:
		var popup=transfer.get_popup()
		popup.clear()
		for desk in kinds:
			var i=kinds[desk]
			if not desk in data or not ITEMS[i][5]: continue
			for slot in (3 if i in RACK or desk=="B" else 1):
				var label=ITEMS[i][0]+(" #"+str(int(desk.substr(1))+1) if desk.begins_with("F") else "")
				if i in RACK: label+=" · "+["下层","中层","上层"][slot]
				if desk=="B": label+=" · "+["左","中","右"][slot]
				for tier in 7:
					if Plan.preferred(int(shop.state.finish),tier)==[desk,slot]: label+=" · 预留 %d cm"%shop.gear.LENGTH[tier]
				popup.add_item(label)
				popup.set_item_metadata(popup.item_count-1,[desk,slot])
	elif kinds[id] in HANG and not ceiling_visible: toggle_overhead()
	remove.disabled=id.begins_with("D") or id in ["B","X"] or id.begins_with("T")
	if not data.has(id):
		checkpoint()
		if not nodes.has(id): model(id)
		for z in range(floori(room.back_z()-1.) if kinds[id]>=29 else 10,-4,-1):
			for x in range(-8,int(room.extent)+9):
				var i=kinds[id]
				data[id]=[float(x),wall_z(i),180.,5.8 if i==17 else 3.4] if i in WALL else [float(x),float(z),0.]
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
		info.text="拖到桌柜或点「移到…」选层  ·  满载约 %d kg  ·  随承托家具旋转"%MASS[int(active.substr(1))]
	else:
		var v=ITEMS[kinds[active]]
		if kinds[active] in WALL:
			if not dragging: face_wall()
			if kinds[active]==16:
				var center=cm(bottom(active)+v[4]*.5+5.08)
				info.text="画心离地 %d cm   ·   站立视线 155 cm   ·   拖动或方向键微调   ·   俯视复位返回"%center
			else:
				info.text="背墙安装   ·   左拖调整高度和左右位置   ·   俯视复位返回全景"
			return
		info.text="Shift + 滚轮旋转  ·  %s  ·  %s  ·  %d°"%[dimensions(kinds[active]),"承重 %d kg"%v[5] if v[5] else ("悬挂绿植" if kinds[active] in [38,39,40] else "落地绿植" if kinds[active]>=29 and kinds[active]<=40 else "休闲家具"),data[active][2]]

func pack():
	if remove.disabled: return
	for k in room.tanks:
		if data["T"+str(k)][0]==active:
			info.text="请先移走上面的鱼缸"
			return
	checkpoint()
	data.erase(active)
	apply()
	choose("B")

func turn(degrees):
	if not data.has(active): return
	if active.begins_with("T"): choose(data[active][0])
	if kinds[active] in WALL:
		info.text="挂件固定朝向室内，拖动调节横向位置与高度"
		return
	checkpoint()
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
		if data.has(id) and ITEMS[kinds[id]][5] and Geometry2D.is_point_in_polygon(p,corners(id)): return id
	return ""

func local_point(p):
	var q=room.cam.project_ray_origin(p)
	var ray=room.cam.project_ray_normal(p)
	q+=ray*((drag_y-q.y)/ray.y)
	return Vector2(q.x,q.z)

func move_to(p):
	if not drag_checkpoint:
		checkpoint()
		drag_checkpoint=true
	var old=data[active]
	if active.begins_with("T"):
		var desk=desk_at(p)
		if desk=="":
			info.text="鱼缸需要完整的支撑面，请拖到桌柜上"
			return
		var x=(p-point(desk)).rotated(angle(desk)).x
		data[active]=[desk,clampi(roundi(x/10.)+1,0,2) if desk=="B" else (level if kinds[desk] in RACK else 0)]
	else:
		var q=(p-offset).snapped(Vector2(.1,.1))
		if kinds[active] in WALL:
			data[active]=[q.x,old[1],180.,clampf(start_y-q.y,-4.2,10.15+room.taller-ITEMS[kinds[active]][4])]
		else: data[active]=[q.x,q.y,old[2]]
	var problem=valid(active)
	if problem:
		data[active]=old
		info.text=problem
	else:
		apply()
		describe()

func hit_test(screen,only_support=false):
	var origin=room.cam.project_ray_origin(screen)
	var ray=room.cam.project_ray_normal(screen)
	var best=INF
	var picked=""
	for id in data:
		var center
		var half
		var spin
		if id.begins_with("T"):
			if only_support: continue
			var k=int(id.substr(1))
			half=room.tanks[k].scale*Vector3(4.25,1.95,1.55)
			center=room.centers[k]
			spin=angle(data[id][0])
		else:
			var v=ITEMS[kinds[id]]
			if not nodes[id].visible: continue
			if only_support and not v[5]: continue
			center=Vector3(point(id).x,(bottom(id)+top(id))*.5,point(id).y)
			half=Vector3(v[2],top(id)-bottom(id),v[3])*.5
			spin=angle(id)
		var inv=Basis(Vector3.UP,-spin)
		var local=inv*(origin-center)
		var pt=AABB(-half,2.*half).intersects_ray(local,inv*ray)
		if pt==null: continue
		var dist=pt.distance_to(local)
		if id.begins_with("T") and kinds[data[id][0]] in RACK: dist-=12.
		if dist<best:
			picked=id
			best=dist
	return picked

func _gui_input(e):
	if e is InputEventMouseMotion:
		if e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
			yaw-=e.relative.x*.009
			pitch=clampf(pitch+e.relative.y*.009,.12,PI*.5)
			frame()
		elif e.button_mask&MOUSE_BUTTON_MASK_MIDDLE:
			pan+=(-room.cam.basis.x*e.relative.x+room.cam.basis.y*e.relative.y)*zoom/size.y
			pan=pan.clamp(Vector3(-10,-5,-8),Vector3(room.extent+10,11+room.taller,room.back_z()))
			frame()
		elif dragging and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
			var p=local_point(e.position)
			if active.begins_with("T"):
				var desk=hit_test(e.position,true)
				if not desk: return
				drag_y=top(desk)
				p=local_point(e.position)
				if desk_at(p)!=desk: p=point(desk)
			elif kinds[active] in WALL:
				var ray=room.cam.project_ray_normal(e.position)
				if absf(ray.z)<.1: return
				var origin=room.cam.project_ray_origin(e.position)
				var plane_hit=origin+ray*((point(active).y-origin.z)/ray.z)
				p.x=plane_hit.x
				offset.y=p.y-(e.position.y-start_mouse)*zoom/size.y
			move_to(p)
		else: dragging=false
	if not e is InputEventMouseButton: return
	if e.button_index==MOUSE_BUTTON_LEFT:
		dragging=false
		if not e.pressed: return
		var hit=hit_test(e.position)
		if not hit: return
		dragging=true
		drag_checkpoint=false
		choose(hit)
		if hit.begins_with("T"): drag_y=room.centers[int(hit.substr(1))].y
		else:
			drag_y=top(hit)
			offset=local_point(e.position)-point(hit)
			start_y=bottom(hit)
			if kinds[hit] in WALL:
				var ray=room.cam.project_ray_normal(e.position)
				var origin=room.cam.project_ray_origin(e.position)
				if absf(ray.z)>.1: offset.x=origin.x+ray.x*(point(hit).y-origin.z)/ray.z-point(hit).x
			start_mouse=e.position.y
		dragging=true
	elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var up=e.button_index==MOUSE_BUTTON_WHEEL_UP
		if e.shift_pressed: turn(5 if up else -5)
		else:
			var delta=(e.position-size*.5)/size.y
			var old=zoom
			zoom=clampf(zoom*(.87 if up else 1./.87),5.,maxf(52.,room.extent+23.))
			pan+=(room.cam.basis.x*delta.x-room.cam.basis.y*delta.y)*(old-zoom)
			frame()

var start_mouse=0.
func outline():
	if room.suite:
		var a=room.suite
		var high=active in data and top(active)>13.
		for rect in a.footprints(high)+occupied:
			var boundary=PackedVector2Array()
			for point2 in [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]:
				boundary.append(room.cam.unproject_position(Vector3(point2.x,-5.04,point2.y)))
			draw_colored_polygon(boundary,Color("bd794963"))
	if not active in data: return
	var pts=PackedVector2Array()
	var id=data[active][0] if active.begins_with("T") else active
	if not nodes[id].visible: return
	if kinds[id] in WALL:
		for p in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			pts.append(room.cam.unproject_position(Vector3(point(id).x+p.x*ITEMS[kinds[id]][2]*.5,top(id) if p.y>0 else bottom(id),point(id).y)))
	else:
		for p in corners(id):
			pts.append(room.cam.unproject_position(Vector3(p.x,top(id),p.y)))
	pts.append(pts[0])
	draw_polyline(pts,Color("f5df88"),3.,true)
	for k in room.tanks:
		var text_pos=room.cam.unproject_position(room.centers[k])
		draw_circle(text_pos,15,Color("ffaf48" if active=="T"+str(k) else "143e3b"))
		draw_string(ThemeDB.fallback_font,text_pos+Vector2(-5,6),str(shop.state.order.find(k)+1),HORIZONTAL_ALIGNMENT_LEFT,-1,17)

func obstructs(p,walking=false):
	for wall in occupied:
		if wall.grow(1.17 if walking else .35).has_point(Vector2(p.x,p.z)): return true
	if room.corner>0. and room.extent+11.-p.x+room.back_z()-p.z<room.corner+2.1: return true
	for id in kinds:
		if id not in data or id=="Rug": continue
		var v=ITEMS[kinds[id]]
		var delta=(Vector2(p.x,p.z)-point(id)).rotated(angle(id)).abs()
		var margin=1.17 if walking else .35
		if delta.x<v[2]*.5+margin and delta.y<v[3]*.5+margin and (walking or p.y<top(id)+.48) and p.y>bottom(id)-.38: return true
	return false
