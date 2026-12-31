extends Panel
const Art=preload("res://field_models.gd")
const SLOTS=["潜水面罩","空气钢瓶","脚蹼","潜水灯","天然饵","路亚拟饵","浮钓竿","路亚竿","鱼笼","水下抄网"]
const NAMES=[
	["裸眼","浅湾 · 平光","青礁 · 广角","澄海 · 仪表"],
	["自由潜","钢瓶 8 L","钢瓶 12 L","钢瓶 15 L"],
	["轻鞋","短蛙蹼","分水蹼","长叶蹼"],
	["自然光","探石 5 W","寻迹 12 W","远照 25 W"],
	["","麦香饵","红虫束","鲜虾仁"],
	["","金斑亮片","软虾","悬停米诺"],
	["","苇风 Ⅰ","涧青 Ⅱ","赤枫 Ⅲ"],
	["","溪翎 UL","碧鳞 L","绯羽 ML"],
	["","小竹笼","双环笼","潮汐笼"],
	["竹圈网","疾流 · 长柄","月湾 · 宽口","青苔 · 静网"]]
const COST=[[0,25,95,230],[0,145,310,540],[0,45,135,250],[0,50,180,390],[0,0,26,72],[0,0,42,96],[0,0,100,265],[0,40,170,365],[0,32,125,280],[0,45,95,160]]
const EFFECTS=[
	["看不清远处","减少水下模糊","估算可视距离","测距与流速读数"],
	["需浮出水面换气","轻装供气套组","延长水下探索","长续航供气套组"],
	["基础游速","游速 +10%","游速 +20%","游速 +30%"],
	["按 L 控制灯光","近距照明 4 m","中距照明 7 m","远距照明 11 m"],
	["","偏好宽鳍鱲、红绿灯","偏好灯鱼和虾虎","偏好虾虎、宽鳍鱲"],
	["","慢收摆动，停收下沉","轻抽跳底，诱虾虎","抽动悬停，诱鱲和灯鱼"],
	["","抛距 8 m","抛距 11 m · 延长咬口","抛距 14 m · 容错更高"],
	["","抛距 10 m","抛距 13 m · 更易控线","抛距 16 m · 更易控线"],
	["","基础诱捕","扩大诱鱼范围","范围与进笼率提高"],
	["","伸至 2.8 m · 快速出网","宽口拦截 · 伸至 2 m","惊扰减半 · 伸至 2.3 m"]]
const NOTES=["高阶面罩显示估算值，茶色水仍会衰减光线。","含浮力背心、调节器、气压表。回家补气，容量与耗时仅为玩法参数。","水下按 W 沿视线游动，逆流冲刺更耗气。","按 L 开关，高功率可照亮更远的水下目标。","浮钓和鱼笼共用。永久解锁，出发后按 B 换饵。","按 B 切换。收几下再停顿，让追饵的小鱼靠近。","按 2 选竿。按住左键蓄力，松手抛出。等正式咬口再提竿。","按 3 选竿。按住左键快速转身后松手，按住收线，右键短抽。","按 4 持笼。左键放置，鱼入笼后靠近再点左键收笼。","按 1 持网，N 轮换已解锁网具。水下按住右键潜行，跟稳鱼影后左键预判截鱼。"]
var shop
var slots=[]
var offers=[]
var choice=0
var test_level=1
var pivot
var money=Label.new()
var note=Label.new()
var sample
var viewer
var turning=0
var manual_angle=false
var camera=Camera3D.new()
var pitch=.077
var zoom_step=0
var heading=Label.new()

static func initialize(s):
	s.merge({"outfit":{"wear":[0,0,0,0,1,1,1,0,0],"paid":[]}})
	while s.outfit.wear.size()<SLOTS.size(): s.outfit.wear.append(0)
	for i in SLOTS.size(): s.outfit.wear[i]=int(s.outfit.wear[i])

static func has_item(s,i,j):
	return COST[i][j]==0 or ("%d/%d"%[i,j]) in s.outfit.paid

func _ready():
	shop=get_parent()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left=-465
	offset_top=-286
	offset_right=465
	offset_bottom=286
	add_theme_stylebox_override("panel",shop.style("f8efd9","ccad7d",24))
	shop.caption(shop.put(self,Label.new(),18,12,246,48),"寻鱼之旅  /  装备室",21,"214640")
	shop.caption(shop.put(self,money,570,12,201,48),"",18,"935929")
	shop.btn(shop.put(self,Button.new(),788,13,120,45),"返回",close)
	for i in SLOTS.size():
		var left=i<4 or i==9
		var b=shop.btn(shop.put(self,Button.new(),18 if left else 718,78+(4 if i==9 else i if left else i-4)*81,194,73),"",select.bind(i))
		slots.append(b)
	var bg=shop.put(self,Panel.new(),222,73,226,407)
	bg.add_theme_stylebox_override("panel",shop.style("194646","72a391",17))
	viewer=shop.put(self,TextureRect.new(),224,76,222,396)
	viewer.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	viewer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var drag=shop.put(self,Control.new(),224,76,222,396)
	drag.mouse_default_cursor_shape=Control.CURSOR_MOVE
	drag.gui_input.connect(rotate_model)
	drag.mouse_force_pass_scroll_events=false
	var view=SubViewport.new()
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	# Forward+ needs an opaque target to scatter light through skin.
	view.transparent_bg=false
	view.size=Vector2i(666,1188)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	viewer.add_child(view)
	viewer.texture=view.get_texture()
	var studio=Environment.new()
	studio.background_mode=Environment.BG_COLOR
	studio.background_color=Color("194646")
	studio.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	studio.ambient_light_color=Color("ffeedd")
	studio.ambient_light_energy=.37
	camera.environment=studio
	pivot=Node3D.new()
	view.add_child(pivot)
	view.add_child(camera)
	camera.position=Vector3(0,1.16,-3.5)
	camera.look_at(Vector3(0,.89,0))
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.05
	for side in [-1,1]:
		var sun=DirectionalLight3D.new()
		view.add_child(sun)
		sun.rotation_degrees=Vector3(-32,145 if side<0 else -36,0)
		sun.light_color=Color("ffe6cd" if side<0 else "aff5ff")
		sun.light_energy=1.04 if side<0 else 1.29
	var fill=DirectionalLight3D.new()
	view.add_child(fill)
	fill.rotation_degrees=Vector3(-12,-130,0)
	fill.light_energy=.36
	fill.light_color=Color("d5edff")
	shop.caption(shop.put(self,heading,453,77,258,41),"",19,"28493e")
	for j in 3:
		var row=[]
		var x=460
		var y=122+j*119
		row.append(shop.btn(shop.put(self,Button.new(),x,y,244,37),"",inspect.bind(j+1)))
		row.append(shop.caption(shop.put(self,Label.new(),x,y+36,244,35),"",15,"385345"))
		row.append(shop.btn(shop.put(self,Button.new(),x+11,y+72,222,37),"",buy.bind(j+1)))
		offers.append(row)
	shop.caption(shop.put(self,note,18,489,892,35),"",16,"42574a")
	shop.caption(shop.put(self,Label.new(),18,526,892,31),"拖动旋转 · 滚轮近看 · 双击复位 · 每档永久解锁 · 面罩与供气数值仅用于游戏",15,"896943")
	select(0)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func close():
	shop.modal.show()
	queue_free()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: turning=0

func rotate_model(e):
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if not e.pressed: return
		zoom_step=clampi(zoom_step+(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1),0,8)
	elif e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		if e.pressed and e.double_click:
			turning=0
			pivot.rotation.y=0.
			pitch=.077
			zoom_step=0
			manual_angle=true
		else:
			turning=e.button_index if e.pressed else 0
			return
	elif e is InputEventMouseMotion and turning:
		var mask=MOUSE_BUTTON_MASK_LEFT if turning==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
		if not (e.button_mask & mask):
			turning=0
			return
		manual_angle=true
		pivot.rotation.y=wrapf(pivot.rotation.y-e.relative.x*.016,-PI,PI)
		pitch=clampf(pitch+e.relative.y*.007,-.36,.68)
	else: return
	frame_model()

func frame_model():
	var t=zoom_step/8.
	# Focus in model space so the selected piece stays in frame while rotating.
	var focus=Vector3(0.,1.556,.135)
	var size_v=.62
	match choice:
		1:
			focus=Vector3(0,1.242,.322)
			size_v=.87
		2:
			focus=Vector3(0,.11,-.124)
			size_v=1.14
		3: focus=Vector3(-.10,1.573,.055)
		4,5:
			focus=Vector3(.02,.68,-.60)
			size_v=1.43 if choice==4 else 1.28
		6,7: focus=Vector3(.215,.805,-.19)
		8:
			focus=Vector3(.31,.61,-.19)
			size_v=.79
		9:
			focus=Vector3(.255,1.14,-.39)
			size_v=1.17
	camera.size=lerpf(2.05,size_v,t)
	var center=(Vector3.UP*.89).lerp(pivot.basis*focus,t)
	pivot.get_parent().render_target_update_mode=SubViewport.UPDATE_ONCE
	camera.position=center+Vector3(0,sin(pitch),-cos(pitch))*3.5
	camera.look_at(center)

func select(i):
	if i!=choice and i not in [0,3]:
		zoom_step=0
		frame_model()
	choice=i
	var wear=shop.state.outfit.wear
	for k in SLOTS.size():
		var title=NAMES[k][wear[k]]
		slots[k].text=SLOTS[k]+"\n"+(title if title!="" else "未携带")
		shop.paint(slots[k],k==i)
	heading.text=SLOTS[i]+"   /   选择档位"
	money.text="金币   %d"%shop.state.coins
	note.text=NOTES[i]
	for j in range(1,4):
		var row=offers[j-1]
		row[0].text=NAMES[i][j]
		row[1].text=EFFECTS[i][j]
		var owned=has_item(shop.state,i,j)
		row[2].text=("卸下" if i<4 else "已携带") if wear[i]==j else ("装备" if owned else "购入并装备  %d 金"%COST[i][j])
		row[2].disabled=(wear[i]==j and i in [4,5,6,7,8]) or (not owned and shop.state.coins<COST[i][j])
		shop.paint(row[2],wear[i]==j)
	inspect(wear[i])

func buy(j):
	var s=shop.state
	var old=s.duplicate(true)
	var i=choice
	if not has_item(s,i,j):
		if s.coins<COST[i][j]: return
		s.coins-=COST[i][j]
		s.outfit.paid.append("%d/%d"%[i,j])
	s.outfit.wear[i]=0 if s.outfit.wear[i]==j and (i<4 or i==9) else j
	if not shop.save_game():
		shop.state=old
		note.text="保存失败，购买已撤销"
		return
	shop.refresh()
	select(i)

func inspect(j):
	pivot.get_parent().render_target_update_mode=SubViewport.UPDATE_ONCE
	test_level=j
	for k in 3: shop.paint(offers[k][0],k+1==j)
	if sample: sample.free()
	sample=Node3D.new()
	pivot.add_child(sample)
	if not manual_angle:
		pivot.rotation.y=[-.28,2.45,-.67,-.52,-.08,-.15,-.84,-.84,-.31,-.28][choice]
		pitch=.35 if choice==2 else .077
	frame_model()
	var player=preload("res://walker.gd").new()
	sample.add_child(player)
	var wear=shop.state.outfit.wear.duplicate()
	wear[choice]=j
	Art.kit(player,wear,true)
	# A viewport drawn only on input must never freeze midway through a blink.
	for part in player.body.get_children():
		if part.has_meta("eyelids"):
			part.set_instance_shader_parameter("still",true)
	if choice==9:
		var mesh=Node3D.new()
		sample.add_child(mesh)
		preload("res://dip_net.gd").build(mesh,j)
		mesh.scale=Vector3.ONE*.49
		mesh.position=Vector3(.255,1.14,-.39)
		mesh.rotation.y=-.28
		return
	if choice<4 or not j: return
	var gear=Node3D.new()
	sample.add_child(gear)
	gear.position=Vector3(.31,.81,-.19)
	if choice in [6,7]:
		gear.position.x=.215
		Art.rod(gear,choice==7,j)
		gear.rotation=Vector3(1.27,.2,.05)
		gear.scale=Vector3.ONE*.55
	elif choice==8:
		Art.cage(gear,j)
		gear.scale=Vector3.ONE*.59
		gear.position.y=.48
	else:
		gear.position=Vector3(.02,.68,-.6)
		gear.scale=Vector3.ONE*3.45
		Art.bait(gear,choice==5,j)
