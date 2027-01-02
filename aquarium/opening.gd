extends Node3D
var camera=Camera3D.new()
var overlay=CanvasLayer.new()
var foam=preload("res://foam.gd").new()
var prompt=Label.new()
var world=Node3D.new()
var clock=0.
enum Phase { BOOT, TITLE, DIVE, LOADING, READY, BUBBLES, NEWS, ARRIVAL, PLAY, ERROR }
var phase=Phase.BOOT
var dive=0.
var travel=0.
var eye:Transform3D
var normal_fov:float
var start=Vector3.ZERO
var focus=Vector3.ZERO
var game
var stage=SubViewportContainer.new()
var inside=SubViewport.new()
var requested=false
var glow=ColorRect.new()
const WALL=.10 # 10 mm, 1 scene unit = 10 cm
const INNER=Vector2(10.-2.*WALL,6.6-2.*WALL)
const MAIN="res://Main.tscn"
var page
var grove
var book
var lounge
var news=CanvasLayer.new()
var bgm=AudioStreamPlayer.new()

func _ready():
	page=preload("res://passage.gd").show_on(self,"唤醒水草与鱼群")
	prepare_title()

func setup_title():
	add_child(overlay)
	overlay.layer=120
	overlay.add_child(stage)
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.stretch=true
	stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	inside.own_world_3d=true
	inside.use_taa=get_viewport().use_taa
	inside.msaa_3d=get_viewport().msaa_3d
	inside.screen_space_aa=get_viewport().screen_space_aa
	inside.scaling_3d_scale=get_viewport().scaling_3d_scale
	stage.add_child(inside)
	inside.add_child(world)
	world.add_child(camera)
	camera.fov=47
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("123f4a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d6f8ff")
	env.ambient_light_energy=.78
	env.fog_enabled=true
	env.fog_density=.017
	env.fog_sky_affect=.13
	env.fog_light_color=Color("216473")
	camera.environment=env
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-62,24,0)
	light.light_energy=1.35
	light.shadow_enabled=true
	world.add_child(light)
	var rim=DirectionalLight3D.new()
	rim.rotation_degrees=Vector3(-28,-118,0)
	rim.light_color=Color("a6efef")
	rim.light_energy=.48
	world.add_child(rim)
	world.add_child(grove)
	await get_tree().process_frame
	var surface=MeshInstance3D.new()
	surface.mesh=PlaneMesh.new()
	surface.mesh.size=INNER
	surface.mesh.subdivide_width=150
	surface.mesh.subdivide_depth=100
	surface.material_override=ShaderMaterial.new()
	surface.material_override.shader=preload("res://pool_surface.gdshader")
	surface.material_override.render_priority=3
	surface.position.y=3.548
	world.add_child(surface)
	await get_tree().process_frame
	box(Vector3(0,-.04,0),Vector3(10,.1,6.6),"23575c")
	box(Vector3(0,.029,0),Vector3(INNER.x,.042,INNER.y),"41362b")
	for side in [-1,1]:
		wall(Vector3(side*(5.-WALL*.5),1.795,0),Vector3(WALL,3.57,INNER.y))
		wall(Vector3(0,1.795,side*(3.3-WALL*.5)),Vector3(10,3.57,WALL))
	overlay.add_child(glow)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.material=ShaderMaterial.new()
	glow.material.shader=preload("res://lagoon.gdshader")
	overlay.add_child(foam)
	overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.text="按下任意按钮开始游戏"
	prompt.add_theme_font_size_override("font_size",29)
	prompt.add_theme_color_override("font_color",Color("fff7df"))
	prompt.add_theme_color_override("font_shadow_color",Color("06242d"))
	prompt.add_theme_constant_override("shadow_offset_y",3)
	prompt.add_theme_constant_override("shadow_outline_size",6)
	add_child(bgm)
	bgm.stream=preload("res://soundscape.gd").recording("res://view0.ogg")
	if bgm.stream:
		bgm.stream.loop=true
		bgm.bus="Music"
		bgm.volume_db=-40
		bgm.play()
		var intro=create_tween()
		bgm.set_meta("intro",intro)
		intro.tween_property(bgm,"volume_linear",db_to_linear(-12.),1.35)
	orbit()

var loader=Thread.new()

func prepare_title():
	await RenderingServer.frame_post_draw
	page.advance("铺好河床，种下水草",.25)
	var status=loader.start(func(): return load("res://shoal.gd"))
	while loader.is_alive(): await get_tree().process_frame
	var shoal=loader.wait_to_finish() if status==OK else load("res://shoal.gd")
	if not shoal:
		load_error()
		return
	grove=shoal.new()
	await preload("res://scene_work.gd").run(self,grove.plant)
	page.advance("小鱼游进来了",.64)
	await setup_title()
	await grove.stock()
	for i in 3: await RenderingServer.frame_post_draw
	page.finish()
	await page.tree_exited
	phase=Phase.TITLE

# Start expensive work only once the title camera has finished its dive.
func prepare_room():
	phase=Phase.LOADING
	page=preload("res://passage.gd").show_on(self,"布置鱼缸房间")
	page.panel.modulate.a=0.
	var fade=create_tween()
	fade.tween_property(page.panel,"modulate:a",1.,.32)
	await fade.finished
	stage.queue_free()
	glow.queue_free()
	prompt.queue_free()
	get_viewport().disable_3d=true
	await RenderingServer.frame_post_draw
	# The script graph loads on its own thread. Use idle frames here for
	# shared shader creation, so the first tank doesn't request all at once.
	var common=["water_view","tank_back","shimmer","rays","sediment","daywear",
		"wood","house_surface","kilim","contact","garden_leaves","garden_water"]
	var warm:Array[ShaderMaterial]=[]
	var status=loader.start(func(): return load(MAIN))
	page.advance("准备房间与光影",.1)
	while loader.is_alive():
		if warm.size()<common.size():
			var surface=ShaderMaterial.new()
			surface.shader=load("res://%s.gdshader"%common[warm.size()])
			surface.get_rid()
			warm.append(surface)
		await get_tree().process_frame
	var room_scene=loader.wait_to_finish() if status==OK else load(MAIN)
	if not room_scene:
		load_error()
		return
	page.advance("整理水草与设备",.11)
	game=room_scene.instantiate()
	game.set_meta("staged",true)
	game.set_meta("prepare_room",true)
	game.set_meta("arrival",page)
	game.process_mode=Node.PROCESS_MODE_DISABLED
	add_child(game)
	while not game.get_meta("assembled",false): await get_tree().process_frame
	for node in game.get_children():
		if node is CanvasLayer and "journal" in node:
			book=node.journal
			book.shade.hide()
	if not book:
		load_error()
		return
	page.advance("布置鱼缸房间",.26)
	book.shop.enter_room()
	lounge=book.shop.gallery_cache
	game.remove_meta("staged")
	game.remove_meta("prepare_room")
	if not lounge:
		load_error()
		return
	while not lounge.built: await get_tree().process_frame
	game.remove_meta("arrival")
	page.advance("点亮房间",.96)
	news.layer=75
	add_child(news)
	book.shade.reparent(news,false)
	book.process_mode=Node.PROCESS_MODE_ALWAYS
	# Resolve the real walking pose and camera before warming either view.
	lounge.prime_arrival()
	eye=lounge.cam.transform
	normal_fov=lounge.cam.fov
	await book.shop.photos.capture_room(lounge)
	get_viewport().disable_3d=false
	for i in 3: await RenderingServer.frame_post_draw
	arrival_view(0.)
	for i in 4: await RenderingServer.frame_post_draw
	# The waiting page needs only the lightweight canvas.
	get_viewport().disable_3d=true
	page.advance("房间已就绪",1.)
	while page.shown<.995: await get_tree().process_frame
	page.hint.text="点击或按任意键进入"
	page.hint.add_theme_font_size_override("font_size",19)
	phase=Phase.READY

func load_error():
	phase=Phase.ERROR
	page.advance("房间资源读取失败",0.)
	page.hint.text="请检查游戏文件后重新启动"

func _exit_tree():
	if loader.is_started(): loader.wait_to_finish()
	if phase!=Phase.PLAY: get_viewport().disable_3d=false

func wall(p,s):
	var panel=box(p,s,"65dee30b")
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://glass.gdshader")
	mat.set_shader_parameter("pane_center",p)
	mat.render_priority=6
	panel.material_override=mat

func box(p,s,c):
	var m=MeshInstance3D.new()
	m.mesh=BoxMesh.new()
	m.mesh.size=s
	m.position=p
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(c)
	if mat.albedo_color.a<1: mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	if mat.albedo_color.a<1:
		mat.roughness=.12
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override=mat
	world.add_child(m)
	return m

func orbit():
	# One continuous track, including the change between overhead and side views.
	var angle=clock*.135-.66+.085*sin(clock*.37)
	var high=.5+.5*cos(clock*.213)
	var dir=Vector3(sin(angle),0,cos(angle))
	camera.position=dir*lerpf(8.7,5.85,high)+Vector3.UP*(3.56+3.54*high+.18*sin(clock*.34))
	focus=Vector3(.28*sin(clock*.36),1.96-.09*high,.17*cos(clock*.31))
	camera.look_at(focus)
	prompt.position.y=foam.size.y*.305
	prompt.modulate.a=.92+.08*cos(clock*1.75)

func _input(event):
	if event is InputEventKey and event.keycode==KEY_F10: return
	if phase==Phase.NEWS or phase==Phase.PLAY: return
	var button=event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch
	if button and event.is_pressed() and not event.is_echo():
		if phase in [Phase.BOOT,Phase.TITLE]: requested=true
		elif phase==Phase.READY: begin_bubbles()
		elif phase==Phase.ARRIVAL and travel>.25: finish_arrival()
	elif phase==Phase.TITLE and event is InputEventMouseMotion and stage.size.x>0 and stage.size.y>0:
		var pixel=event.position*Vector2(inside.size)/stage.size
		grove.entice(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel))
	get_viewport().set_input_as_handled()

func begin_bubbles():
	phase=Phase.BUBBLES
	overlay.layer=150
	get_viewport().disable_3d=false
	foam.time=.48
	for i in 24:
		get_tree().create_timer(.18+i*.036).timeout.connect(blip.bind(220.+fmod(i*317.,738.),.14+i*.004,-20.))
	if bgm.has_meta("intro"): bgm.get_meta("intro").kill()
	create_tween().tween_property(bgm,"volume_linear",0.,.72)

func show_news():
	phase=Phase.NEWS
	book.back_button.text="进入房间"
	overlay.queue_free()
	bgm.queue_free()
	book.shade.show()
	book.shade.visibility_changed.connect(start_arrival,CONNECT_ONE_SHOT)
	book.paper.pivot_offset=book.paper.size*.5
	book.paper.scale=Vector2.ONE*.72
	book.shade.modulate.a=0.
	var anim=book.create_tween()
	anim.tween_property(book.shade,"modulate:a",1.,.18)
	anim.parallel().tween_property(book.paper,"scale",Vector2.ONE,.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	blip(575.,.22,-8.)

func start_arrival():
	book.back_button.text="回到鱼缸"
	book.shade.reparent.call_deferred(book.shop,false)
	book.process_mode=Node.PROCESS_MODE_INHERIT
	news.queue_free()
	phase=Phase.ARRIVAL
	arrival_view(0.)

# Swing from a high three-quarter view down past the shoulder. Level the
# gaze before crossing eye height so the avatar exits below the frame.
func arrival_view(t:float):
	var cam=lounge.cam
	var u=smoothstep(0.,1.,t)
	var remaining=1.-u
	var yaw=eye.basis.get_euler().y
	var right=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var back=Vector3.BACK.rotated(Vector3.UP,yaw)
	var rise=maxf(3.,lounge.taller+8.-eye.origin.y)
	var arc=1.12-.74*u
	var radius=10.*remaining*remaining
	var side=-1. if eye.origin.x<24. else 1.
	var swing=back*cos(arc)+right*side*sin(arc)
	cam.position=eye.origin+swing*radius+Vector3.UP*(rise*remaining)
	var center=eye.origin-Vector3.UP*(3.7*remaining)-back*lerpf(1.8,15.,u*u)
	var view=Basis.looking_at(center-cam.position,Vector3.UP)
	cam.basis=view.slerp(eye.basis,smoothstep(.32,.96,u))
	cam.fov=lerpf(42.,normal_fov,u)
	cam.set_cull_mask_value(18,u<.84)

func finish_arrival():
	phase=Phase.PLAY
	lounge.cam.set_cull_mask_value(18,false)
	lounge.cam.transform=eye
	lounge.cam.fov=normal_fov
	lounge.cam.make_current()
	lounge.locked=false
	lounge.ui.show()
	lounge.follow(true,true)
	set_process_input(false)
	set_process(false)

func _process(dt):
	var step=minf(.05,dt)
	match phase:
		Phase.TITLE:
			clock+=step
			orbit()
			if requested:
				phase=Phase.DIVE
				start=camera.position
				prompt.hide()
		Phase.DIVE:
			dive+=step
			var u=smoothstep(0.,1.22,dive)
			var dir=Vector3(start.x,0,start.z).normalized()
			camera.position=start.lerp(Vector3.UP*2.32-dir*.74,u)+Vector3.UP*sin(u*PI)*lerpf(2.35,.67,smoothstep(3.6,7.,start.y))
			camera.look_at(focus-dir*(u*2.2))
			camera.fov=47.+23.*u
			if dive>=1.22: prepare_room()
		Phase.BUBBLES:
			foam.time+=step
			if foam.time>=1.2:
				if is_instance_valid(page):
					page.queue_free()
					game.process_mode=Node.PROCESS_MODE_INHERIT
					book.shop.soundscape.process_mode=Node.PROCESS_MODE_ALWAYS
					book.shop.soundscape.change(int(book.shop.state.vista))
				foam.reveal+=step
			foam.animate()
			if foam.reveal>=1.39: show_news()
		Phase.ARRIVAL:
			travel+=step
			arrival_view(minf(1.,travel/2.8))
			if travel>=2.8: finish_arrival()

func blip(hz,duration,volume):
	var cue=AudioStreamPlayer.new()
	var wav=AudioStreamWAV.new()
	wav.mix_rate=24000
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var pcm=PackedByteArray()
	var count=int(duration*wav.mix_rate)
	pcm.resize(2*count)
	for i in count:
		var t=float(i)/count
		var wave=sin(TAU*hz*duration*t*(.65+.64*t))
		pcm.encode_s16(2*i,int(29800*wave*minf(1.,t*24.)*pow(1.-t,4)))
	wav.data=pcm
	cue.stream=wav
	cue.volume_db=volume
	add_child(cue)
	cue.finished.connect(cue.queue_free)
	cue.play()
