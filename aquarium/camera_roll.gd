extends CanvasLayer
var lens
var shop
var cam
var enter=Button.new()
var panel=Panel.new()
var note=Label.new()
var dropdown=OptionButton.new()
var sliders=[]
var values=[]
var grade=ColorRect.new()
var lamp=OmniLight3D.new()
var mirror=SubViewport.new()
var reflected=Camera3D.new()
var active=false
var taking=false
var drag=0
var orbit=Vector2.ZERO
var aim=Vector3(0,1.8,0)
var zoom=1.
var focus_delta=0.
var macro_enabled=false
var prior_attributes
var macro_lens=CameraAttributesPractical.new()
var folder=""
var message_until=0
var last_key=Vector4.ZERO
var last_tint=Color.WHITE
var dirty=true
const LABELS=["亮度","对比度","暗部","色温","饱和度","柔光","鱼体荧光","灯位 · 左右","灯位 · 高低","灯位 · 前后","补光强度"]
const PARAMS=["exposure","contrast","shadow","warmth","saturation","haze"]
const LO=[-100,50,-100,-100,0,0,0,-55,0,-35,0]
const HI=[100,160,100,100,180,100,250,55,65,55,200]
const PRESETS=[[0,100,0,0,100,0,85],[0,111,5,-13,113,8,105],[4,96,12,27,106,32,106],[-13,119,-7,-26,121,46,160]]
const DEFAULT=[-20,40,29,75]

var side_views=[]
var next_side=0
var side_clock=0.
var last_pose=Transform3D.IDENTITY
var last_fov=0.
var last_size=Vector2.ZERO
var last_height=-1.

func install_sides():
	for side in [-1.,1.]:
		var view=SubViewport.new()
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(view)
		view.world_3d=get_viewport().world_3d
		var eye=Camera3D.new()
		eye.cull_mask=1
		view.add_child(eye)
		var wall=MeshInstance3D.new()
		wall.mesh=QuadMesh.new()
		wall.mesh.size=Vector2(2.94,1.)
		wall.rotation.y=-side*PI*.5
		wall.position.x=side*4.15
		wall.layers=2
		wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall.material_override=ShaderMaterial.new()
		wall.material_override.shader=preload("res://side_mirror.gdshader")
		wall.material_override.set_shader_parameter("image",view.get_texture())
		wall.material_override.render_priority=1
		get_parent().water.add_child(wall)
		side_views.append([view,eye,wall])

func side_reflections(height,enabled,dt):
	# Each pane looks into the whole 3D world. Reproject both immediately on
	# camera changes. When still, interleave the two low-coverage reflections.
	var size=get_viewport().get_visible_rect().size
	var moving=cam.global_transform!=last_pose or cam.fov!=last_fov or size!=last_size or height!=last_height
	last_pose=cam.global_transform
	last_fov=cam.fov
	last_size=size
	last_height=height if enabled else -1.
	var period=1./72.
	side_clock+=dt
	var due=side_clock>=period
	if due:
		next_side=1-next_side
		side_clock=fmod(side_clock,period)
	var full=moving or active or taking or dt>=.030
	var flip=Basis(Vector3.LEFT,Vector3.UP,Vector3.BACK)
	for i in side_views.size():
		var item=side_views[i]
		var view=item[0]
		var eye=item[1]
		var wall=item[2]
		var x=wall.position.x
		wall.position.y=(height+.15)*.5
		wall.scale.y=maxf(.001,height-.15)
		var visible_side=enabled and height>.18 and (cam.position.x-x)*x<0.
		if visible_side and not cam.is_position_behind(wall.position):
			var center=cam.unproject_position(wall.position)
			visible_side=center.x>-.19*size.x and center.x<1.19*size.x
		else: visible_side=false
		var refresh=visible_side and (full or not wall.visible or (due and i==next_side))
		wall.visible=visible_side
		if not refresh:
			view.render_target_update_mode=SubViewport.UPDATE_DISABLED
			continue
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
		view.size=Vector2i(size*minf(.48,720./size.x))
		var t=cam.global_transform
		t.origin.x=2.*x-t.origin.x
		t.basis=flip*t.basis*flip
		eye.global_transform=t
		eye.fov=cam.fov
		eye.environment=cam.environment

func _ready():
	shop=lens.shop
	cam=lens.camera
	layer=lens.layer+1
	folder=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("草缸相册")
	get_parent().add_child(grade)
	grade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grade.material=ShaderMaterial.new()
	grade.material.shader=preload("res://print.gdshader")
	get_parent().add_child(lamp)
	lamp.omni_range=10.
	lamp.omni_attenuation=1.5
	lamp.hide()
	add_child(mirror)
	mirror.world_3d=get_viewport().world_3d
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	mirror.add_child(reflected)
	reflected.cull_mask=1
	install_sides()
	get_parent().surface[1].material_override.set_shader_parameter("reflection",mirror.get_texture())
	add_child(enter)
	enter.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	enter.offset_left=-405
	enter.offset_right=-276
	enter.offset_top=-80
	enter.offset_bottom=-26
	shop.btn(enter,"水下相机",begin)
	enter.hide()
	shop.put(self,panel,0,0,290,572)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT,Control.PRESET_MODE_KEEP_SIZE)
	panel.position.x-=18
	panel.add_theme_stylebox_override("panel",shop.style("103638ee","96b297",19))
	shop.caption(shop.put(panel,Label.new(),12,6,266,38),"浮光相馆   /   调色与灯光",19,"ffe6ae")
	shop.put(panel,dropdown,15,47,260,38)
	shop.paint(dropdown,false)
	for title in ["清水原色","薄荷晴昼","杏色晨雾","蓝调夜游","自定义"]: dropdown.add_item(title)
	dropdown.item_selected.connect(preset)
	for i in LABELS.size():
		var y=94+33*i
		shop.caption(shop.put(panel,Label.new(),8,y,94,30),LABELS[i],15,"f7efd4")
		var bar=shop.put(panel,HSlider.new(),105,y+6,112,25)
		bar.min_value=LO[i]
		bar.max_value=HI[i]
		bar.step=1
		bar.value_changed.connect(change.bind(i))
		sliders.append(bar)
		values.append(shop.caption(shop.put(panel,Label.new(),220,y,60,30),"",14,"b3f1cd"))
	shop.btn(shop.put(panel,Button.new(),14,463,124,42),"复位",reset)
	shop.btn(shop.put(panel,Button.new(),148,463,128,42),"打开相册",album)
	shop.btn(shop.put(panel,Button.new(),14,514,124,44),"拍摄",snap,true)
	shop.btn(shop.put(panel,Button.new(),148,514,128,44),"保存并退出",leave)
	shop.put(self,note,0,0,636,44)
	note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_KEEP_SIZE)
	note.position+=Vector2(-142,-18)
	note.add_theme_stylebox_override("normal",shop.style("143f40ec","80b799"))
	shop.caption(note,"",15,"fff4d3")
	note.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var saved=shop.state.get("photo",PRESETS[0]+DEFAULT)
	for i in sliders.size(): sliders[i].set_value_no_signal(saved[i])
	dropdown.select(int(shop.state.get("look",0)))
	update_color()
	panel.hide()
	note.hide()

func preset(i):
	dropdown.select(i)
	if i==4: return
	for j in 7: sliders[j].set_value_no_signal(PRESETS[i][j])
	update_color()

func change(_v,i):
	if i<7: dropdown.select(4)
	update_color()

func reset():
	for i in 4: sliders[7+i].set_value_no_signal(DEFAULT[i])
	dropdown.select(0)
	preset(0)
	frame_default()

func update_color():
	for i in sliders.size():
		values[i].text=("%.1f"%(sliders[i].value*.1) if i in [7,8,9] else "%d%%"%sliders[i].value)
		if i<6: grade.material.set_shader_parameter(PARAMS[i],sliders[i].value*.01)
	lamp.position=Vector3(sliders[7].value,sliders[8].value,sliders[9].value)*.1
	lamp.light_energy=sliders[10].value*.007
	dirty=true

func frame_default():
	orbit=Vector2(.08,-.034)
	aim=Vector3(0,1.78,0)
	zoom=1.18
	focus_delta=0.
	frame()

func begin():
	prior_attributes=cam.attributes
	macro_enabled=get_viewport().get_meta("lighting_quality",get_viewport().msaa_3d!=Viewport.MSAA_DISABLED)
	active=true
	shop.hide()
	lens.hide()
	enter.hide()
	lamp.show()
	panel.show()
	note.show()
	frame_default()
	update_color()

func frame():
	cam.position=aim+Vector3(0,0,11.).rotated(Vector3.RIGHT,-orbit.y).rotated(Vector3.UP,orbit.x)
	cam.look_at(aim)
	cam.fov=34./zoom
	focus()

func focus():
	# The optical axis passes through aim, even when orbiting off-centre.
	var gain=smoothstep(2.,5.8,zoom)
	if gain<=.001 or not macro_enabled:
		cam.attributes=prior_attributes
		return
	var target=cam.position.distance_to(aim)+focus_delta
	macro_lens.dof_blur_near_enabled=true
	macro_lens.dof_blur_far_enabled=true
	macro_lens.dof_blur_near_distance=target-.23
	macro_lens.dof_blur_far_distance=target+.23
	macro_lens.dof_blur_near_transition=1.46
	macro_lens.dof_blur_far_transition=1.28
	macro_lens.dof_blur_amount=.127*gain
	cam.attributes=macro_lens

func leave():
	if taking: return
	var old=shop.state.duplicate(true)
	shop.state.photo=sliders.map(func(b):return b.value)
	shop.state.look=dropdown.selected
	if not shop.family.persist(old):
		message("调色保存失败，请重试或按 Esc 退出")
		return
	close()

func close():
	cam.attributes=prior_attributes
	active=false
	drag=0
	lamp.hide()
	panel.hide()
	note.hide()
	shop.show()
	lens.show()
	cam.transform=lens.home
	cam.fov=lens.base_fov
	dirty=true

func _process(_dt):
	enter.visible=not active and shop.visible and not lens.observing and not shop.viewing and shop.page<0 and shop.elapsed<0 and not shop.garden.editing and not shop.journal.shade.visible and shop.state.wet and not shop.feeding.death_layer.visible
	var surface=get_parent().surface[1]
	var enabled=surface.is_visible_in_tree() and cam.current and not shop.walking and not shop.garden.editing
	side_reflections(surface.position.y,enabled,_dt)
	var below=enabled and cam.position.y<surface.position.y-.03
	if below:
		var size=get_viewport().get_visible_rect().size
		mirror.size=Vector2i(size*.66)
		var t=cam.global_transform
		t.origin.y=2.*surface.position.y-t.origin.y
		t.basis=Basis(Vector3.RIGHT,Vector3.DOWN,Vector3.BACK)*t.basis*Basis(Vector3.RIGHT,Vector3.DOWN,Vector3.BACK)
		reflected.global_transform=t
		reflected.fov=cam.fov
		reflected.environment=cam.environment
	mirror.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE if below else SubViewport.UPDATE_DISABLED
	surface.material_override.set_shader_parameter("mirror_on",below)
	if active and Time.get_ticks_msec()>message_until:
		note.text="左拖转动 · 右拖平移 · 滚轮缩放 · F 景深 · Shift+滚轮对焦 · Tab 隐藏 · 空格拍摄"
	var tank=get_parent()
	var fixture=shop.gear.lamp
	var mounted=not active and fixture.is_visible_in_tree() and fixture.light_energy>.001
	var phase=fmod(shop.state.playtime,1200.)
	var daylight=smoothstep(0.,12.,phase)*(1.-smoothstep(708.,720.,phase))
	if enabled:
		if active:
			tank.light_path(lamp.position-Vector3.RIGHT*.06,lamp.position+Vector3.RIGHT*.06,lamp.light_color,lamp.light_energy,daylight)
		else:
			var strip=shop.gear.devices[2].transform
			tank.light_path(strip*Vector3(-3.47,4.2,.18),strip*Vector3(3.47,4.2,.18),fixture.light_color,fixture.light_energy if mounted else 0.,daylight)
	else:
		tank.light_path(Vector3.ZERO,Vector3.ZERO,Color.BLACK,0.,daylight)
	var p=lamp.global_position if active else (fixture.global_position if mounted else tank.sun.global_basis.z)
	var strength=sliders[10].value*.016 if active else (.34+tank.sun.light_energy*.54+(.58*fixture.light_energy if mounted else 0.))
	var key=Vector4(p.x,p.y,p.z,strength)
	var tint=fixture.light_color if mounted else Color.WHITE
	var changed=dirty or key.distance_to(last_key)>.035 or tint!=last_tint
	last_tint=tint
	dirty=false
	if changed: last_key=key
	for f in shop.previews.values():
		if changed or not f.has_meta("lit"):
			f.set_meta("lit",true)
			shop.Models.light_skin(f,key,sliders[6].value*.01,tint,not active and not mounted)

func _input(e):
	if not active: return
	if taking:
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_ESCAPE:
				var saved=shop.state.get("photo",PRESETS[0]+DEFAULT)
				for i in sliders.size(): sliders[i].set_value_no_signal(saved[i])
				dropdown.select(int(shop.state.get("look",0)))
				update_color()
				close()
			KEY_TAB:
				panel.visible=not panel.visible
				note.visible=panel.visible
			KEY_F:
				macro_enabled=not macro_enabled
				focus()
				message("景深已关闭" if not macro_enabled else "微距景深已开启，放大到 2 倍以上生效")
			KEY_SPACE: snap()
			_: return
		get_viewport().set_input_as_handled()
	if e is InputEventMouseButton and not e.pressed: drag=0
	if e is InputEventMouseMotion and drag!=0:
		if drag==1:
			orbit.x=clampf(orbit.x-e.relative.x*.006,-1.28,1.28)
			orbit.y=clampf(orbit.y+e.relative.y*.005,-.11,1.37)
		else:
			aim+=(-e.relative.x*cam.basis.x+e.relative.y*cam.basis.y)*.01/zoom
			aim=aim.clamp(Vector3(-4.,.3,-1.4),Vector3(4.,3.48,1.4))
		frame()
		get_viewport().set_input_as_handled()

func _unhandled_input(e):
	if not active or not e is InputEventMouseButton or not e.pressed: return
	if e.button_index in [1,2]: drag=e.button_index
	elif e.button_index in [4,5] and e.shift_pressed:
		focus_delta=clampf(focus_delta+(-.1 if e.button_index==4 else .1),-4.,4.)
		macro_enabled=true
		focus()
		message("对焦偏移  %+.1f"%focus_delta if zoom>2. else "放大到 2 倍以上后可查看景深")
	elif e.button_index in [4,5]:
		zoom=clampf(zoom*(1.15 if e.button_index==4 else 1./1.15),.8,9.)
		frame()
	get_viewport().set_input_as_handled()

func message(text):
	note.text=text
	message_until=Time.get_ticks_msec()+3500

func album():
	if DirAccess.make_dir_recursive_absolute(folder)==OK: OS.shell_open(folder)
	else: message("无法打开图片目录")

func snap():
	if taking: return
	taking=true
	var restore=panel.visible
	panel.hide()
	note.hide()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path=folder.path_join("涟漪_"+Time.get_datetime_string_from_system(false).replace(":","-")+"_"+str(Time.get_ticks_usec())+".png")
	var ok=DirAccess.make_dir_recursive_absolute(folder)==OK and get_viewport().get_texture().get_image().save_png(path)==OK
	taking=false
	panel.visible=restore
	note.visible=restore
	message("已保存至 图片 / 草缸相册" if ok else "保存失败，请检查图片目录权限")
