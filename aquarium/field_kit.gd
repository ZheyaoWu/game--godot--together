extends Panel
const Art=preload("res://field_models.gd")
const SLOTS=["潜水面罩","空气钢瓶","脚蹼","潜水灯","天然饵","路亚拟饵","浮钓竿","路亚竿","鱼笼"]
const NAMES=[
	["裸眼","浅湾 · 平光","青礁 · 广角","澄海 · 仪表"],
	["自由潜","钢瓶 8 L","钢瓶 12 L","钢瓶 15 L"],
	["轻鞋","短蛙蹼","分水蹼","长叶蹼"],
	["自然光","探石 5 W","寻迹 12 W","远照 25 W"],
	["","麦香饵","红虫束","鲜虾仁"],
	["","金斑亮片","软虾","悬停米诺"],
	["","苇风 Ⅰ","涧青 Ⅱ","赤枫 Ⅲ"],
	["","溪翎 UL","碧鳞 L","绯羽 ML"],
	["","小竹笼","双环笼","潮汐笼"]]
const COST=[[0,25,95,230],[0,145,310,540],[0,45,135,250],[0,50,180,390],[0,0,26,72],[0,0,42,96],[0,0,100,265],[0,40,170,365],[0,32,125,280]]
const EFFECTS=[
	["看不清远处","减少水下模糊","估算可视距离","测距与流速读数"],
	["需浮出水面换气","轻装供气套组","延长水下探索","长续航供气套组"],
	["基础游速","游速 +10%","游速 +20%","游速 +30%"],
	["按 L 控制灯光","近距照明 4 m","中距照明 7 m","远距照明 11 m"],
	["","偏好宽鳍鱲、红绿灯","偏好灯鱼和虾虎","偏好虾虎、宽鳍鱲"],
	["","慢收摆动，停收下沉","轻抽跳底，诱虾虎","抽动悬停，诱鱲和灯鱼"],
	["","抛距 8 m","抛距 11 m · 延长咬口","抛距 14 m · 容错更高"],
	["","抛距 10 m","抛距 13 m · 更易控线","抛距 16 m · 更易控线"],
	["","基础诱捕","扩大诱鱼范围","范围与进笼率提高"]]
const NOTES=["高阶面罩显示估算值，茶色水仍会衰减光线。","含浮力背心、调节器、气压表。回家补气，容量与耗时仅为玩法参数。","水下按 W 沿视线游动，逆流冲刺更耗气。","按 L 开关，高功率可照亮更远的水下目标。","浮钓和鱼笼共用。永久解锁，出发后按 B 换饵。","按 B 切换。收几下再停顿，让追饵的小鱼靠近。","按 2 选竿。按住左键蓄力，松手抛出。等正式咬口再提竿。","按 3 选竿。按住左键快速转身后松手，按住收线，右键短抽。","按 4 持笼。左键放置，鱼入笼后靠近再点左键收笼。"]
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
var turning=false
var zoomed
var heading=Label.new()

static func initialize(s):
	s.merge({"outfit":{"wear":[0,0,0,0,1,1,1,0,0],"paid":[]}})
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
	for i in 9:
		var left=i<4
		var b=shop.btn(shop.put(self,Button.new(),18 if left else 718,78+(i if left else i-4)*(101 if left else 81),194,90 if left else 73),"",select.bind(i))
		slots.append(b)
	var bg=shop.put(self,Panel.new(),222,73,226,407)
	bg.add_theme_stylebox_override("panel",shop.style("194646","72a391",17))
	viewer=shop.put(self,SubViewportContainer.new(),224,76,222,396)
	viewer.stretch=true
	viewer.gui_input.connect(rotate_model)
	var view=SubViewport.new()
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	view.transparent_bg=true
	viewer.add_child(view)
	pivot=Node3D.new()
	view.add_child(pivot)
	var camera=Camera3D.new()
	view.add_child(camera)
	camera.position=Vector3(0,1.16,-3.5)
	camera.look_at(Vector3(0,.89,0))
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.19
	for side in [-1,1]:
		var sun=DirectionalLight3D.new()
		view.add_child(sun)
		sun.rotation_degrees=Vector3(-32,145 if side<0 else -36,0)
		sun.light_energy=1.38 if side<0 else .81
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
	shop.caption(shop.put(self,Label.new(),18,526,892,31),"点击名称预览   ·   右拖人物旋转   ·   每档永久解锁   ·   面罩与供气数值仅用于游戏",15,"896943")
	select(0)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func close():
	shop.modal.show()
	queue_free()

func rotate_model(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT: turning=e.pressed
	if e is InputEventMouseMotion and turning and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		pivot.rotation.y-=e.relative.x*.015

func select(i):
	choice=i
	var wear=shop.state.outfit.wear
	for k in 9:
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
		row[2].disabled=(wear[i]==j and i>=4) or (not owned and shop.state.coins<COST[i][j])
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
	s.outfit.wear[i]=0 if s.outfit.wear[i]==j and i<4 else j
	if not shop.save_game():
		shop.state=old
		note.text="保存失败，购买已撤销"
		return
	shop.refresh()
	select(i)

func inspect(j):
	test_level=j
	for k in 3: shop.paint(offers[k][0],k+1==j)
	if sample: sample.free()
	sample=Node3D.new()
	pivot.add_child(sample)
	pivot.rotation.y=2.45 if choice==1 else -.28
	var player=preload("res://walker.gd").new()
	sample.add_child(player)
	var wear=shop.state.outfit.wear.duplicate()
	wear[choice]=j
	Art.kit(player,wear,true)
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
