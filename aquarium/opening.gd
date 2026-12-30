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
const MAIN=preload("res://Main.tscn")
var book
var lounge
var news=CanvasLayer.new()
var bgm=AudioStreamPlayer.new()

func _ready():
	add_child(world)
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
	world.add_child(preload("res://shoal.gd").new())
	var surface=MeshInstance3D.new()
	surface.mesh=PlaneMesh.new()
	surface.mesh.size=Vector2(10,6.6)
	surface.mesh.subdivide_width=150
	surface.mesh.subdivide_depth=100
	surface.material_override=ShaderMaterial.new()
	surface.material_override.shader=preload("res://pool_surface.gdshader")
	surface.material_override.render_priority=3
	surface.position.y=3.548
	world.add_child(surface)
	box(Vector3.ZERO,Vector3(10,.1,6.6),"41362b")
	for side in [-1,1]:
		box(Vector3(side*5,3.58,0),Vector3(.023,.011,6.6),"bbfff873")
		box(Vector3(0,3.58,side*3.3),Vector3(10,.011,.023),"bbfff873")
		box(Vector3(side*5,1.78,0),Vector3(.027,3.6,6.6),"65dee30b")
		box(Vector3(0,1.78,side*3.3),Vector3(10,3.6,.027),"65dee30b")
		for z in [-3.3,3.3]:
			box(Vector3(5*side,1.79,z),Vector3(.021,3.6,.021),"9fe8e69c")
	add_child(overlay)
	overlay.layer=120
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
	prompt.text="按下任意按钮开始游戏"
	prompt.add_theme_font_size_override("font_size",29)
	prompt.add_theme_color_override("font_shadow_color",Color("06242d"))
	prompt.add_theme_constant_override("shadow_offset_y",3)
	prompt.add_theme_constant_override("shadow_outline_size",6)
	add_child(bgm)
	bgm.stream=preload("res://soundscape.gd").recording("res://view0.ogg")
	if bgm.stream:
		bgm.stream.loop=true
		bgm.bus="Music"
		bgm.volume_db=-12
		bgm.play()
	orbit()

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

func orbit():
	var u=fmod(clock,21.)/21.
	var top=int(clock/21.)%2==0
	var angle=PI*u-.66+(0. if top else PI)
	var dir=Vector3(sin(angle),0,cos(angle))
	camera.position=dir*(5.85 if top else 8.7)+Vector3.UP*((7.1 if top else 3.56)+.28*sin(clock*.32))
	focus=Vector3(0,1.87 if top else 1.96,0)
	camera.look_at(focus)
	foam.fade=maxf(smoothstep(.94,1.,u),1.-smoothstep(0.,.06,u) if clock>=21. else 0.)
	prompt.position.y=foam.size.y*.227
	prompt.modulate.a=.72+.28*cos(clock*1.75)

func _input(event):
	if event is InputEventKey and event.keycode==KEY_F10: return
	if dive<0 and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton or event is InputEventScreenTouch) and event.is_pressed() and not event.is_echo():
		dive=0.
		start=camera.position
		prompt.hide()
		for i in 24:
			get_tree().create_timer(.81+i*.036).timeout.connect(blip.bind(220.+fmod(i*317.,738.),.14+i*.004,-20.))
		create_tween().tween_property(bgm,"volume_db",-55.,1.2)
	if dive>=0: get_viewport().set_input_as_handled()

func _process(dt):
	clock+=dt
	if dive<0:
		orbit()
	else:
		dive+=minf(dt,.05)
		foam.time=dive
		foam.fade=maxf(0.,foam.fade-dt*4.)
		if not game:
			var u=minf(1.,dive/1.22)
			var dir=Vector3(start.x,0,start.z).normalized()
			camera.position=start.lerp(Vector3.UP*2.32-dir*.74,u*u)+Vector3.UP*sin(u*PI)*(2.3 if start.y<4. else .67)
			camera.look_at(focus-dir*(u*2.2))
			camera.fov=47.+23.*u*u
			if dive>=1.21:
				overlay.get_child(0).hide()
				world.hide()
				world.process_mode=Node.PROCESS_MODE_DISABLED
				bgm.stop()
				game=MAIN.instantiate()
				game.set_meta("staged",true)
				game.process_mode=Node.PROCESS_MODE_DISABLED
				add_child(game)
				game.get_child(0).make_current()
		elif not book and game.get_meta("assembled",false):
			for node in game.get_children():
				if node is CanvasLayer and "journal" in node:
					book=node.journal
					book.shade.hide()
			game.process_mode=Node.PROCESS_MODE_INHERIT
			world.queue_free()
			book.shop.enter_room()
			lounge=book.shop.gallery_cache
			game.remove_meta("staged")
			if lounge:
				news.layer=75
				add_child(news)
				book.shade.reparent(news,false)
				book.process_mode=Node.PROCESS_MODE_ALWAYS
		if book and (not lounge or lounge.built): foam.reveal+=minf(dt,.04)
		if book and foam.reveal>=1.46 and dive>=3.05:
			book.shade.show()
			book.shade.visibility_changed.connect(func():
				if not book.shade.visible and lounge:
					book.shade.reparent.call_deferred(book.shop,false)
					book.process_mode=Node.PROCESS_MODE_INHERIT
					news.queue_free()
					lounge.locked=false
					lounge.ui.show()
					lounge.follow(true)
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
