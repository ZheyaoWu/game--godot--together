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
var rng=RandomNumberGenerator.new()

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
	rng.seed=4711
	build()
	for e in shop.state.outdoor:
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
	for e in shop.state.outdoor: menu.add_item(shop.family.label(e.uid))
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
		distance=4.85
		elevation=.91
		info.text="庭院   /   室外鱼池     ·     5 × 3.2 米     ·     %d 尾     |     "%swimmers.size()+("从检疫池或主缸转入小鱼" if not swimmers else "右键环绕    滚轮缩放    点击跟随")
	else:
		var e=shop.state.outdoor[i]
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
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: distance=minf(7.,distance*1.11)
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
		f.heading=atan2(-b*cos(t),-a*sin(t))+(PI if i%3==1 else 0.)
	var center=Vector3(0,-.15,0) if follow<0 else swimmers[follow].position
	# Keep the entire sightline above the rim whenever it crosses the bank.
	var bearing=Vector3(sin(azimuth),0,cos(azimuth))
	var slope=elevation
	var p=Vector2(center.x/2.21,center.z/1.39)
	var v=Vector2(bearing.x/2.21,bearing.z/1.39)
	var b=p.dot(v)
	var clearance=(sqrt(b*b+v.length_squared()*(1.-p.length_squared()))-b)/v.length_squared()
	if distance>clearance:
		slope=maxf(slope,minf(acos(clearance/distance),atan2(.25-center.y,clearance))+.015)
	lens.position=center+(bearing*cos(slope)+Vector3.UP*sin(slope))*distance
	lens.look_at(center)

func box(p,size,color):
	return Art.shape(world,BoxMesh.new(),p,size,color)

func build():
	# The deck surrounds a recessed basin. The open centre is below the rim.
	box(Vector3(0,-.85,0),Vector3(36,.1,36),"204e48")
	var surface=CylinderMesh.new()
	surface.radial_segments=100
	surface.height=.005
	var water=Art.shape(world,surface,Vector3.ZERO,Vector3(5.15,1,3.36),"57adad")
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.material_override=ShaderMaterial.new()
	water.material_override.shader=preload("res://garden_water.gdshader")
	for i in 52:
		var t=TAU*i/52.
		var p=Vector3(2.59*cos(t),-.34,1.73*sin(t))
		var edge=Art.oval(world,p,Vector3(rng.randf_range(.54,.72),rng.randf_range(.83,1.09),rng.randf_range(.45,.63)),["797568","938d79","716f64","656961"][i%4])
		edge.rotation.y=-t+rng.randf_range(-.25,.25)
		edge.material_override.roughness=.92
		for j in 2:
			var pebble=p*rng.randf_range(.67,.96)
			pebble.y=-.79
			var stone=Art.oval(world,pebble,Vector3(.22,.15,.17)*rng.randf_range(.35,1.7),["38565a","486660"][j])
			stone.material_override.roughness=.95
	for i in range(-24,25):
		var x=i*.195
		var gap=sqrt(maxf(0.,1.-pow(minf(absf(x)+.1,2.5)/2.5,2)))*1.64
		for side in [-1,1]:
			box(Vector3(x,-.09,side*(4.+gap)*.5),Vector3(.192,.12,4.-gap),["ac714a","b98056","c38c5e"][abs(i)%3])
	for side in [-1,1]:
		for z in [-1.43,1.43]:
			var p=Vector3(side*2.47,0,z)
			box(p+Vector3.UP*.16,Vector3(.17,.41,.17),"553c2f")
			box(p+Vector3.UP*.37,Vector3(.34,.06,.34),"432e2a")
			var lantern=box(p+Vector3.UP*.51,Vector3(.22,.26,.22),"ffbd5b")
			lantern.material_override.emission_enabled=true
			lantern.material_override.emission=Color("ffb13d")*2.
			Art.bar(world,p+Vector3.UP*.64,p+Vector3.UP*.81,.3,"343b3a",.05)
			Art.oval(world,p+Vector3.UP*.82,Vector3.ONE*.09,"bc7e3a")
	for i in 20:
		var t=i*2.4
		var p=Vector3(5.9*cos(t),-.8,5.2*sin(t))
		Art.bar(world,p,p+Vector3.UP*3.,.2,"583d31",.09)
		for j in 6:
			var leaf=p+Vector3(rng.randf_range(-.85,.85),rng.randf_range(2.,4.4),rng.randf_range(-.85,.85))
			Art.oval(world,leaf,Vector3(2.4,1.9,2.1),["71884c","537552","385e49","b7af5d","cf7044"][i%5])
		Art.oval(world,p*.79,Vector3(2.,3.,2.),"527451")
	for i in 45:
		var t=rng.randf_range(0.,TAU)
		if sin(t)>.35 and absf(cos(t))<.76: continue
		var p=Vector3(2.89*cos(t),-.05,2.01*sin(t))
		for j in 7:
			var leaf=Art.oval(world,p+Vector3.UP*.17,Vector3(.075,rng.randf_range(.43,.94),.046),["66843c","9aac46","487549"][j%3])
			leaf.rotation=Vector3(rng.randf_range(-.65,.65),t,rng.randf_range(-.91,.91))
	for i in 19:
		var t=2.41*i
		var p=Vector3(2.05*cos(t),.008,1.32*sin(t))*rng.randf_range(.85,1.)
		if absf(p.x)<1. and p.z>0.: continue
		Art.oval(world,p,Vector3(.29,.019,.25),["507942","71963c","86a856"][i%3])
		if i%4: continue
		for j in 9:
			var angle=TAU*j/9.
			var petal=Art.oval(world,p+Vector3(.048*sin(angle),.058,.048*cos(angle)),Vector3(.054,.14,.053),"ffa8aa" if j%2 else "fff2d7")
			petal.rotation=Vector3(.86,angle,0.)
		Art.oval(world,p+Vector3.UP*.094,Vector3.ONE*.066,"ffb629")
