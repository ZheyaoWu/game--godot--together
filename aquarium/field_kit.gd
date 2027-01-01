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
var wardrobe
var look_tabs=[]
const FIRST_MALE=preload("res://walker.gd").COAST
var walk_button
var walking_preview=false
var walk_speed=0.
const LOOKS=["薄荷潮汐","风帆来信","珊瑚工坊","海风领航员","潮间漫步","林间手记","栗色午后"]
const DETAILS=["双层帽衫 · 抽绳与金属绳尾","海军领 · 领结与双线褶裙","圆领衫 · 背带与小鱼贴袋","旅行披肩 · 罗盘扣","海魂衫 · 撞色袖口","工装夹克 · 立体翻袋","绞花针织 · 衬衫与领带"]

static func initialize(s):
	s.merge({"outfit":{"wear":[0,0,0,0,1,1,1,0,0],"paid":[]}})
	s.outfit.daily=clampi(int(s.outfit.get("daily",0)),0,LOOKS.size()-1)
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
	add_theme_stylebox_override("panel",shop.style("f6f2e6","abc4b7",22))
	var title=shop.caption(shop.put(self,Label.new(),24,10,420,50),"寻鱼之旅   /   装备室",22,"184943")
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var divider=shop.put(self,ColorRect.new(),20,63,890,1)
	divider.color=Color("c6d5c9")
	divider.mouse_filter=Control.MOUSE_FILTER_IGNORE
	money.add_theme_stylebox_override("normal",shop.style("fff4d7","ecdbb7",18))
	shop.caption(shop.put(self,money,592,15,176,39),"",18,"935929")
	shop.btn(shop.put(self,Button.new(),788,13,120,45),"返回",close)
	wardrobe=shop.btn(shop.put(self,Button.new(),427,13,145,44),"日常衣橱",show_looks)
	wardrobe.tooltip_text="试穿房间里的日常服装，野采时自动换回装备"
	walk_button=shop.btn(shop.put(self,Button.new(),281,13,134,44),"走动预览",toggle_walk)
	walk_button.tooltip_text="原地试走，拖动角色查看侧面或背面"
	for i in SLOTS.size():
		var left=i<4 or i==9
		var b=shop.btn(shop.put(self,Button.new(),18 if left else 718,78+(4 if i==9 else i if left else i-4)*81,194,73),"",select.bind(i))
		slots.append(b)
	var bg=shop.put(self,Panel.new(),222,73,226,407)
	bg.add_theme_stylebox_override("panel",shop.style("194646","72a391",17))
	viewer=shop.put(self,TextureRect.new(),224,76,222,396)
	viewer.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	viewer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	drag=shop.put(self,Control.new(),224,76,222,396)
	drag.mouse_default_cursor_shape=Control.CURSOR_DRAG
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
	var backdrop=MeshInstance3D.new()
	var wall=QuadMesh.new()
	wall.size=Vector2(4,4)
	var mat=StandardMaterial3D.new()
	var gradient=GradientTexture2D.new()
	gradient.gradient=Gradient.new()
	gradient.gradient.colors=PackedColorArray([Color("618780"),Color("153938")])
	gradient.fill=GradientTexture2D.FILL_RADIAL
	gradient.fill_from=Vector2(.5,.39)
	gradient.fill_to=Vector2(.5,.71)
	mat.albedo_texture=gradient
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	backdrop.mesh=wall
	backdrop.material_override=mat
	camera.add_child(backdrop)
	backdrop.position.z=-8.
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
	for j in 2:
		look_tabs.append(shop.btn(shop.put(self,Button.new(),460+j*125,78,119,38),["女角色","男角色"][j],browse_looks.bind(j==1)))
	for j in LOOKS.size():
		var row=[]
		var x=460
		var y=122+j*119
		row.append(shop.btn(shop.put(self,Button.new(),x,y,244,37),"",inspect.bind(j+1)))
		row.append(shop.caption(shop.put(self,Label.new(),x,y+36,244,35),"",15,"385345"))
		row.append(shop.btn(shop.put(self,Button.new(),x+11,y+72,222,37),"",buy.bind(j+1)))
		offers.append(row)
	shop.caption(shop.put(self,note,18,489,892,35),"",16,"42574a")
	shop.caption(shop.put(self,Label.new(),18,526,892,31),"拖动旋转  ·  滚轮缩放  ·  双击复位 · 每档永久解锁 · 面罩与供气数值仅用于游戏",15,"896943")
	select(0)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func close():
	shop.modal.show()
	queue_free()

var drag
var player
var gear
var seconds=0.
var ready_tool=0.
var elapsed=0.
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT: turning=0

func _process(dt):
	if not player or not is_visible_in_tree(): return
	drag.mouse_default_cursor_shape=Control.CURSOR_CAN_DROP if turning else Control.CURSOR_DRAG
	elapsed+=dt
	if elapsed<.033 and not turning and choice!=-1: return
	seconds+=elapsed
	ready_tool=maxf(0.,ready_tool-elapsed)
	pose(minf(.08,elapsed))
	elapsed=0.
	pivot.get_parent().render_target_update_mode=SubViewport.UPDATE_ONCE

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
		pivot.rotation.y=wrapf(pivot.rotation.y+e.relative.x*lerpf(.012,.008,zoom_step/8.),-PI,PI)
		pitch=clampf(pitch+e.relative.y*.007,-.36,.68)
	else: return
	frame_model()

func frame_model():
	var t=zoom_step/8.
	# Focus in model space so the selected piece stays in frame while rotating.
	var focus=Vector3(0.,1.556,.135)
	var size_v=.56 if choice==-1 else .62
	match choice:
		1:
			focus=Vector3(0,1.242,.322)
			size_v=.87
		2:
			focus=Vector3(0,.11,-.124)
			size_v=1.31
		3: focus=Vector3(-.10,1.573,.055)
		4,5:
			focus=Vector3(.16,.92,-.34)
			size_v=.48
		6,7: focus=Vector3(.057,1.03,-.23)
		8:
			focus=Vector3(0,.817,-.31)
			size_v=1.38
		9:
			focus=Vector3(.19,1.204,-.50)
			size_v=1.59
	camera.size=lerpf(2.05,size_v,t)
	var center=(Vector3.UP*.89).lerp(pivot.basis*focus,t)
	pivot.get_parent().render_target_update_mode=SubViewport.UPDATE_ONCE
	camera.position=center+Vector3(0,sin(pitch),-cos(pitch))*3.5
	camera.look_at(center)

func toggle_walk():
	if choice!=-1: return
	walking_preview=not walking_preview
	walk_button.text="停下脚步" if walking_preview else "走动预览"
	shop.paint(walk_button,walking_preview)

func browse_looks(male):
	var saved=shop.state.outfit.daily
	var first=FIRST_MALE if male else 0
	layout_offers(true,male)
	var target=saved if (saved>=FIRST_MALE)==male else first
	inspect(target+1)

func layout_offers(looks,male=false):
	heading.visible=not looks
	for t in 2:
		look_tabs[t].visible=looks
		if looks: shop.paint(look_tabs[t],t==int(male))
	for j in offers.size():
		var row=offers[j]
		for k in 3:
			var b=row[k]
			b.visible=((j>=FIRST_MALE)==male) if looks else j<3
			if looks:
				b.position=Vector2([460,460,619][k],123+(j-FIRST_MALE if j>=FIRST_MALE else j)*89+[0,42,0][k])
				b.size=Vector2([154,244,85][k],40)
			else:
				b.position=Vector2(471 if k==2 else 460,122+j*119+k*36)
				b.size=Vector2(222 if k==2 else 244,35 if k==1 else 37)

func show_looks():
	if choice==-1:
		select(0)
		return
	choice=-1
	walk_button.show()
	zoom_step=0
	heading.text="日常衣橱   /   试穿"
	wardrobe.text="返回装备"
	shop.paint(wardrobe,true)
	note.text="选择角色和穿搭，出发野采时自动换回潜水装备。"
	for b in slots: shop.paint(b,false)
	for k in LOOKS.size():
		var row=offers[k]
		row[0].text=LOOKS[k]
		row[1].text=DETAILS[k]
		var active=k==shop.state.outfit.daily
		row[2].text="已选" if active else "换上"
		row[2].disabled=active
		shop.paint(row[2],active)
	browse_looks(shop.state.outfit.daily>=FIRST_MALE)

func select(i):
	if walking_preview: toggle_walk()
	walk_button.hide()
	layout_offers(false)
	walk_speed=0.
	wardrobe.text="日常衣橱"
	shop.paint(wardrobe,false)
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
	if i==-1:
		s.outfit.daily=j-1
		if not shop.save_game():
			shop.state=old
			note.text="保存失败，仍保留原来的穿搭"
			return
		choice=0
		show_looks()
		return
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
	for k in offers.size(): shop.paint(offers[k][0],k+1==j)
	if sample: sample.free()
	sample=Node3D.new()
	pivot.add_child(sample)
	if not manual_angle:
		pivot.rotation.y=-.18 if choice==-1 else [-.23,2.45,-.67,-.52,-.08,-.15,-.56,-.56,-.13,-.12][choice]
		pitch=.35 if choice==2 else .077
	frame_model()
	player=preload("res://walker.gd").new()
	sample.add_child(player)
	gear=null
	if choice==-1:
		player.field_face(null,[0,0,0,0],false)
		player.dress(j-1)
		pose()
		return
	var wear=shop.state.outfit.wear.duplicate()
	wear[choice]=j
	player.field_face(null,wear)
	player.set_navigator(shop.state.outfit.daily>=FIRST_MALE)
	ready_tool=.26
	if choice>=4 and (j or choice==9):
		gear=Node3D.new()
		player.add_child(gear)
		match choice:
			9:
				preload("res://dip_net.gd").build(gear,j)
				gear.scale=Vector3.ONE*.55
				gear.rotation.y=-.29
			6,7:
				Art.rod(gear,choice==7,j)
			8: Art.cage(gear,j)
			4,5:
				Art.bait(gear,choice==5,j)
				var knot=Vector3(.071,.002,0) if choice==5 else Vector3.ZERO
				Art.bar(gear,knot,Vector3(0,.206,0),.0013,"c4d9cb")
				Art.bar(gear,Vector3(0,.206,-.06),Vector3(0,.206,.09),.017,"315958")
	pose()

func pose(dt=0.):
	var breath=sin(seconds*2.13)
	var curious=0.
	if choice==-1:
		walk_speed=move_toward(walk_speed,1.18 if walking_preview else 0.,dt*3.2)
		if walking_preview or walk_speed>0. or player.weight>.004:
			player.preview_walk=true
			player.pose(dt,Vector3.UP*1.55,0.,Vector3.FORWARD*dt*walk_speed,false,false)
			return
		if player.preview_walk:
			player.preview_walk=false
			player.body.rotation=Vector3.ZERO
			player.body.position=Vector3(0,0,.135)
			player.pelvis.rotation=Vector3.ZERO
			for pair in player.limbs:
				pair[1].position=Vector3(.104*pair[3],.88,0.)
				for j in [1,2,4]: pair[j].rotation=Vector3.ZERO
		curious=smoothstep(.18,.66,sin(seconds*.94))
		for pair in player.limbs:
			pair[0].rotation.z=pair[3]*(player.arm_rest()+.011*breath)
			pair[1].rotation.y=pair[3]*.095
	player.neck.rotation=Vector3(.018*breath,.029*sin(seconds*1.31)+.037*curious,.013*breath+.046*curious)
	player.body.rotation.x=.005*breath
	player.body.position.y=.003*breath
	player.follow_hose()
	for pair in player.limbs:
		if not player.grips[int(pair[3]>0)].visible:
			pair[0].rotation.x=.047*pair[3]+.025*breath
			pair[5].rotation.x=.23+.035*breath
	if not gear: return
	var bob=Vector3.UP*(.008*breath-.104*smoothstep(0.,.26,ready_tool))
	var frame=player.global_transform
	match choice:
		9:
			gear.position=Vector3(.19,1.299,-.563)+bob
			preload("res://dip_net.gd").fit_grip(player,gear,player.to_global(Vector3(.227,1.015,-.237)+bob),frame.basis.y)
		6,7:
			var goal=Transform3D(Basis.from_euler(Vector3(.28+.015*breath,-.09,.04)),Vector3(.105,1.132,-.191)+bob)
			gear.global_transform=player.hold(1,frame*goal)
			var knob=gear.get_node("Crank").to_global(Vector3(-.115,-.066,0))
			player.hold(0,Transform3D(gear.global_basis*Basis(Vector3.UP,-PI*.5),knob))
		8:
			var goal=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(.15,1.044,-.325)+bob)
			var hand=player.hold(1,frame*goal)
			gear.global_transform=Transform3D(frame.basis,hand.origin-frame.basis*Vector3(.15,.45,0))
			player.hold(0,Transform3D(hand.basis,gear.to_global(Vector3(-.15,.45,0))))
		4,5:
			var hand=player.hold(1,frame*Transform3D(Basis.IDENTITY,Vector3(.16,1.126,-.34)+bob))
			gear.global_transform=hand.translated_local(Vector3.DOWN*.206)
