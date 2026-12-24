extends Control
const Art=preload("res://field_models.gd")
const Size=preload("res://measure.gd")
var room
var shop
var lens=Camera3D.new()
var world=Node3D.new()
var swimmers=[]
var azimuth=0.
var elevation=.91
var distance=4.85
var elapsed=0.
var follow=-1
var info=Label.new()
var court=preload("res://pond_court.gd").new()
var large
var stock

func _ready():
	shop=room.shop
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var container=SubViewportContainer.new()
	add_child(container)
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var view=SubViewport.new()
	view.own_world_3d=true
	view.size=Vector2i(1152,648)
	view.msaa_3d=Viewport.MSAA_2X
	container.add_child(view)
	container.stretch=true
	view.add_child(world)
	world.add_child(lens)
	lens.fov=49
	lens.near=.008
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("ffe5bd")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("dcecff")
	env.ambient_light_energy=.43
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.fog_enabled=true
	env.fog_density=.0015
	env.fog_light_color=Color("ffe4ba")
	lens.environment=env
	var sun=DirectionalLight3D.new()
	world.add_child(sun)
	sun.rotation_degrees=Vector3(-51,36,0)
	sun.light_color=Color("ffe2b5")
	sun.light_energy=.97
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=14.
	large=room.src==room.Stock.LOTUS
	stock=room.db.records(room.src)
	court.build(world,large)
	for e in stock:
		var f=shop.Models.make(shop.STOCK[int(e.id)][0])
		f.palette=shop.family.palette(e)
		f.female=e.female
		f.courting=true
		world.add_child(f)
		f.scale=Vector3.ONE*e.cm/(100.*shop.Models.span(f))
		f.speed=.35
		shop.Models.light_skin(f,Vector4(.42,.84,.4,1.),shop.Models.saved_glow(shop.state))
		swimmers.append(f)
	var ribbon=shop.put(self,Panel.new(),20,18,868,54)
	ribbon.add_theme_stylebox_override("panel",shop.style("15342fdf","77a697",16))
	shop.caption(shop.put(ribbon,info,8,0,852,54),"",18,"fff3d7")
	shop.btn(shop.put(self,Button.new(),964,18,166,52),"管理鱼池",finish)
	shop.btn(shop.put(self,Button.new(),380,578,120,48),"全景",select.bind(-1))
	var menu=shop.put(self,OptionButton.new(),512,578,260,48)
	shop.paint(menu,false)
	for e in stock: menu.add_item(shop.family.label(e.uid))
	menu.selected=-1
	menu.text="跟随一条鱼"
	menu.disabled=swimmers.is_empty()
	menu.item_selected.connect(select)
	menu.item_selected.connect(func(_i): menu.selected=-1;menu.text="跟随一条鱼")
	select(-1)
	_process(0.)

func select(i):
	follow=i
	if i<0:
		distance=9.42 if large else 4.95
		elevation=.69 if large else .91
		info.text=("听荷池  ·  深 2.2 米" if large else "庭院圆池  ·  深 0.8 米")+"   ·   %d 尾    |    "%swimmers.size()+("从检疫池或主缸转入小鱼" if not swimmers else "右键环绕    滚轮缩放    点击跟随")
	else:
		var e=stock[i]
		info.text=shop.family.label(e.uid)+"    /    "+Size.label(e)+"    ·    右键环绕    滚轮缩放"
		distance=maxf(.14,e.cm*.014)
		elevation=.76

func finish():
	room.board.show()
	queue_free()

func _gui_input(event):
	if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		azimuth-=event.relative.x*.006
		elevation=clampf(elevation+event.relative.y*.005,.31,1.53)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: distance=maxf(.09 if follow>=0 else 1.,distance*.9)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: distance=minf(11. if large else 7.,distance*1.11)
		if event.button_index==MOUSE_BUTTON_LEFT:
			var closest=42.
			for i in swimmers.size():
				var d=lens.unproject_position(swimmers[i].position).distance_to(event.position)
				if d<closest:
					closest=d
					select(i)

func _process(delta):
	elapsed+=delta
	for i in swimmers.size():
		var f=swimmers[i]
		var t=1.03+i*2.4+elapsed*(.17+.023*(i%5))*(1 if i%3!=1 else -1)
		var a=1.64-.21*(i%5)
		var b=.84-.105*(i%4)
		f.position=Vector3(a*cos(t),-.235-.125*(i%3)+.04*sin(t*2.),b*sin(t))
		if large:
			var angle=1.04+i*2.39996+(t-1.03-i*2.4)*.59
			var radius=.75-.045*((i*7)%12)
			f.position=court.bank(angle)*radius
			f.position.y=-.25-.17*((i*3)%10)+.075*sin(t*1.3)
			var dir=court.bank(angle+.01)-court.bank(angle-.01)
			f.heading=atan2(-dir.z,dir.x)+(PI if i%3==1 else 0.)
			continue
		f.heading=atan2(-b*cos(t),-a*sin(t))+(PI if i%3==1 else 0.)
	var center=Vector3(0,.13 if large else -.15,0) if follow<0 else swimmers[follow].position
	# Keep the entire sightline above the rim whenever it crosses the bank.
	var bearing=Vector3(sin(azimuth),0,cos(azimuth))
	var slope=elevation
	var p=Vector2(center.x/2.21,center.z/1.39)
	var v=Vector2(bearing.x/2.21,bearing.z/1.39)
	if large:
		p*=.63
		v*=.63
	var b=p.dot(v)
	var clearance=(sqrt(maxf(0.,b*b+v.length_squared()*(1.-p.length_squared())))-b)/v.length_squared()
	if large:
		for j in range(1,33):
			var q=center+bearing*distance*j/32.
			var angle=atan2(q.z/2.67,q.x/4.43)
			if Vector2(q.x,q.z).length()>court.bank(angle).length()-.32:
				clearance=maxf(.1,distance*(j-1)/32.)
				break
			clearance=distance
	if distance>clearance:
		slope=maxf(slope,minf(acos(clearance/distance),atan2(.25-center.y,clearance))+.015)
	lens.position=center+(bearing*cos(slope)+Vector3.UP*sin(slope))*distance
	lens.look_at(center)
