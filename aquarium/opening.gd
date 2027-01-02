extends Node3D
var camera=Camera3D.new()
var overlay=CanvasLayer.new()
var foam=preload("res://foam.gd").new()
var prompt=Label.new()
var world=Node3D.new()
var clock=0.
var dive=-1.
var start=Vector3.ZERO
var focus=Vector3.ZERO
var game
var stage=SubViewportContainer.new()
var inside=SubViewport.new()
var requested=false
var warmed=false
var progress=ColorRect.new()
var handed_over=false
const WALL=.10 # 10 mm, 1 scene unit = 10 cm
const INNER=Vector2(10.-2.*WALL,6.6-2.*WALL)
const MAIN="res://Main.tscn"
var page
var swimming=false
var grove
var book
var lounge
var news=CanvasLayer.new()
var bgm=AudioStreamPlayer.new()

func _ready():
	page=preload("res://passage.gd").show_on(self,"唤醒水草与鱼群")
	page.hint.text="按任意键，准备好后自动入缸"
	prepare_room()

func setup_title():
	# Separate worlds let us draw the room behind the title for two warm-up
	# frames without leaking its lights, cameras or controls into the orbit.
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
	var glow=ColorRect.new()
	overlay.add_child(glow)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.material=ShaderMaterial.new()
	glow.material.shader=preload("res://lagoon.gdshader")
	overlay.add_child(foam)
	overlay.add_child(prompt)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	prompt.text="即将入缸…" if requested else "正在布置鱼缸房间…"
	prompt.add_theme_font_size_override("font_size",21)
	prompt.add_theme_color_override("font_color",Color("fff7df"))
	prompt.add_theme_color_override("font_shadow_color",Color("06242d"))
	prompt.add_theme_constant_override("shadow_offset_y",3)
	prompt.add_theme_constant_override("shadow_outline_size",6)
	var track=ColorRect.new()
	prompt.add_child(track)
	track.mouse_filter=Control.MOUSE_FILTER_IGNORE
	track.color=Color("b8e4d850")
	track.set_anchors_preset(Control.PRESET_CENTER)
	track.position=prompt.size*.5+Vector2(-100.,28.)
	track.size=Vector2(200.,2.)
	track.add_child(progress)
	progress.mouse_filter=Control.MOUSE_FILTER_IGNORE
	progress.color=Color("ffdc9c")
	progress.size=Vector2(4.,2.)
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
	swimming=true

var loader=Thread.new()

func prepare_room():
	await RenderingServer.frame_post_draw
	var status=loader.start(func(): return load(MAIN))
	while loader.is_alive(): await get_tree().process_frame
	var room_scene=loader.wait_to_finish() if status==OK else load(MAIN)
	if not room_scene:
		page.advance("房间资源读取失败",0.)
		page.hint.text="请检查游戏文件后重新启动"
		return
	page.advance("铺好河床，种下水草",.25)
	grove=load("res://shoal.gd").new()
	await preload("res://scene_work.gd").run(self,grove.plant)
	page.advance("小鱼游进来了",.64)
	await setup_title()
	await grove.stock()
	for i in 2: await RenderingServer.frame_post_draw
	page.finish()
	game=room_scene.instantiate()
	game.set_meta("staged",true)
	game.set_meta("prepare_room",true)
	game.process_mode=Node.PROCESS_MODE_DISABLED
	get_viewport().disable_3d=true
	add_child(game)
	while not game.get_meta("assembled",false): await get_tree().process_frame
	for node in game.get_children():
		if node is CanvasLayer and "journal" in node:
			book=node.journal
			book.shade.hide()
	book.shop.enter_room()
	lounge=book.shop.gallery_cache
	game.remove_meta("staged")
	game.remove_meta("prepare_room")
	if lounge:
		await lounge.assembled
		news.layer=75
		add_child(news)
		book.shade.reparent(news,false)
		book.process_mode=Node.PROCESS_MODE_ALWAYS
	get_viewport().disable_3d=false
	for i in 2: await RenderingServer.frame_post_draw
	warmed=true
	get_viewport().disable_3d=not requested
	progress.get_parent().hide()
	prompt.add_theme_font_size_override("font_size",29)
	prompt.text="按下任意按钮开始游戏"

func _exit_tree():
	if loader.is_started(): loader.wait_to_finish()
	if not handed_over: get_viewport().disable_3d=false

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
	if event is InputEventMouseMotion and swimming and dive<0 and stage.size.x>0 and stage.size.y>0:
		var pixel=event.position*Vector2(inside.size)/stage.size
		grove.entice(camera.project_ray_origin(pixel),camera.project_ray_normal(pixel))
	if event is InputEventKey and event.keycode==KEY_F10: return
	if not requested and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch) and event.is_pressed() and not event.is_echo():
		requested=true
		if not warmed:
			prompt.text="即将入缸…"
			if is_instance_valid(page): page.hint.text="准备好后自动入缸"
	if requested: get_viewport().set_input_as_handled()

func begin_dive():
	dive=0.
	get_viewport().disable_3d=false
	start=camera.position
	prompt.hide()
	for i in 24:
		get_tree().create_timer(.81+i*.036).timeout.connect(blip.bind(220.+fmod(i*317.,738.),.14+i*.004,-20.))
	if bgm.has_meta("intro"): bgm.get_meta("intro").kill()
	create_tween().tween_property(bgm,"volume_linear",0.,1.35)

func _process(dt):
	# Keep the opening composition steady through first-use pipeline compilation.
	# A press during this establishing shot is remembered, never replayed to the room.
	if not swimming: return
	clock+=minf(.05,dt)
	if not warmed:
		orbit()
		foam.animate()
		var fraction=.02
		var task="安顿水草和小鱼"
		if game: fraction=.08+.29*minf(1.,game.get_child_count()/48.)
		if lounge:
			task="点亮房间里的鱼缸"
			fraction=.4+.29*lounge.tanks.size()/maxi(1,book.shop.state.order.size())
			if lounge.coast:
				task="等一阵海风"
				fraction=.74
			if lounge.annex.is_inside_tree(): fraction=.83
			if lounge.built:
				task="准备入缸"
				fraction=.96
		prompt.text=task+("   ·   准备好后自动进入" if requested else "   ·   按任意键开始")
		progress.size.x=lerpf(progress.size.x,maxf(progress.size.x,200.*fraction),1.-exp(-dt*6.))
		return
	if requested and dive<0: begin_dive()
	if dive<0:
		orbit()
	else:
		dive+=minf(dt,.05)
		foam.time=dive
		foam.fade=maxf(0.,foam.fade-dt*4.)
		if not handed_over:
			var u=smoothstep(0.,1.22,dive)
			var dir=Vector3(start.x,0,start.z).normalized()
			camera.position=start.lerp(Vector3.UP*2.32-dir*.74,u)+Vector3.UP*sin(u*PI)*lerpf(2.35,.67,smoothstep(3.6,7.,start.y))
			camera.look_at(focus-dir*(u*2.2))
			camera.fov=47.+23.*u
			if dive>=1.21:
				handed_over=true
				get_viewport().disable_3d=false
				stage.hide()
				overlay.get_child(1).hide()
				bgm.stop()
				game.process_mode=Node.PROCESS_MODE_INHERIT
				book.shop.soundscape.process_mode=Node.PROCESS_MODE_ALWAYS
				book.shop.soundscape.change(int(book.shop.state.vista))
		if handed_over: foam.reveal+=minf(dt,.04)
		if handed_over and foam.reveal>=1.46 and dive>=3.05:
			book.shade.show()
			book.shade.visibility_changed.connect(func():
				if not book.shade.visible and lounge:
					book.shade.reparent.call_deferred(book.shop,false)
					book.process_mode=Node.PROCESS_MODE_INHERIT
					news.queue_free()
					lounge.locked=false
					lounge.ui.show()
					lounge.follow(true,true)
			,CONNECT_ONE_SHOT)
			book.paper.pivot_offset=book.paper.size*.5
			book.paper.scale=Vector2.ONE*.55
			book.shade.modulate.a=0.
			var anim=book.create_tween()
			anim.tween_property(book.shade,"modulate:a",1.,.18)
			anim.parallel().tween_property(book.paper,"scale",Vector2.ONE,.39).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			blip(575.,.22,-8.)
			overlay.queue_free()
			bgm.queue_free()
			set_process_input(false)
			set_process(false)
			return
	foam.animate()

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
