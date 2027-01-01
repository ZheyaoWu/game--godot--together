extends RefCounted
const FILTERS=["挂壁过滤","静音外置桶","大流量底滤"]
const LIGHTS=["标准水草灯","晨昏定时灯","全光谱调光灯"]

static var built_frame=-1
static func insert(gear,panel):
	var title=panel.get_meta("product","")
	var id=gear.FIT.find(title)
	var model=-1
	if title in LIGHTS:
		id=2
		model=LIGHTS.find(title)
	elif title in FILTERS:
		id=0
		model=FILTERS.find(title)
	elif title in ["水质检测仪","CO₂ 浓度监测仪","CO₂ 供气套装"]: id=4+["水质检测仪","CO₂ 浓度监测仪","CO₂ 供气套装"].find(title)
	elif title=="赤珠 · 逗鱼棒": id=12
	elif title=="深海蓝背景板": id=11
	if id<0: return
	if model<0: model=int(gear.shop.state.lamp_type if id==2 else gear.shop.state.filter_type)
	panel.custom_minimum_size.y+=90
	for node in panel.get_children():
		if node.get_index()>0: node.position.y+=90
	var backing=gear.shop.put(panel,Panel.new(),12,40,254,87)
	backing.add_theme_stylebox_override("panel",gear.shop.style("d7ece2","bed8c9",10))
	backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# Let the scroll container lay out its cards before allocating 3D previews.
	var scroll=panel.get_parent().get_parent()
	await gear.get_tree().process_frame
	while is_instance_valid(panel) and panel.is_inside_tree() and is_instance_valid(gear) and gear.is_inside_tree():
		if not panel.is_visible_in_tree() or not scroll.get_global_rect().grow(72.).intersects(backing.get_global_rect()):
			await gear.get_tree().create_timer(.15).timeout
		elif built_frame==Engine.get_process_frames():
			await gear.get_tree().process_frame
		else: break
	if not is_instance_valid(panel) or not panel.is_inside_tree() or not is_instance_valid(gear) or not gear.is_inside_tree(): return
	built_frame=Engine.get_process_frames()
	var view=SubViewport.new()
	view.size=Vector2i(504,168)
	view.transparent_bg=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	view.msaa_3d=Viewport.MSAA_2X
	panel.add_child(view)
	var scene=Node3D.new()
	view.add_child(scene)
	var source=gear.devices[id] if id<9 else [gear.guard.rim,gear.pump,gear.tank.surface[0],gear.guard.stick][id-9]
	copy_meshes(gear,source,scene,Transform3D.IDENTITY,id,model)
	if id==11:
		var plate=scene.get_child(0)
		plate.material_override=plate.material_override.duplicate()
		plate.material_override.set_shader_parameter("blue",true)
		plate.material_override.set_shader_parameter("daylight",1.)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.position=Vector3(.56,.43,1.).normalized()*14.
	if id==2 or id==9: cam.position=Vector3(.44,.65,1.).normalized()*14.
	cam.look_at(Vector3.ZERO)
	var bounds=AABB()
	for m in scene.get_children():
		var local=(Transform3D(cam.basis.inverse(),Vector3.ZERO)*m.transform)*m.get_aabb()
		bounds=local if m.get_index()==0 else bounds.merge(local)
	cam.position+=cam.basis*bounds.get_center()
	cam.size=maxf(.01,maxf(bounds.size.y,bounds.size.x/3.)*1.12)
	var env=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("dcefff")
	env.ambient_light_energy=.88
	cam.environment=env
	var light=DirectionalLight3D.new()
	view.add_child(light)
	light.rotation_degrees=Vector3(-44,-27,0)
	light.light_energy=1.7
	var icon=gear.shop.put(panel,TextureRect.new(),13,41,252,84)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.texture=view.get_texture()
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var hit=gear.shop.put(panel,Button.new(),12,40,254,87)
	decorate(hit,title,"查看设备模型")
	hit.pressed.connect(func():
		var popup=preload("res://equipment_inspector.gd").new()
		panel.add_child(popup)
		popup.open(gear.shop,title,scene,cam))

static func decorate(hit,title,tip):
	hit.name="Enlarge"
	hit.flat=true
	hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	hit.tooltip_text=tip
	hit.accessibility_name=title+" · "+hit.tooltip_text
	hit.draw.connect(func():
		var c=Vector2(hit.size.x-19,17)
		hit.draw_circle(c,13.,Color("23605a" if hit.is_hovered() else "3b6a64cc"))
		hit.draw_arc(c-Vector2.ONE,5.,0.,TAU,24,Color.WHITE,1.6,true)
		hit.draw_line(c+Vector2(2,2),c+Vector2(6,6),Color.WHITE,2.,true)
		for d in [Vector2.RIGHT,Vector2.UP]:
			hit.draw_line(c-Vector2.ONE-d*2.5,c-Vector2.ONE+d*2.5,Color.WHITE,1.,true))

# Share immutable mesh resources only. Never run the installed controllers here.
static func copy_meshes(gear,node,parent,pose,id,model):
	if id==6 and node in gear.instruments.diffusion.heads and not node.visible: return
	if id==0 and node in gear.filter_box and model!=0: return
	if id==0 and node in gear.filter_heads and gear.filter_heads.find(node)+1!=model: return
	if node is Label3D:
		var label=node.duplicate(0)
		label.transform=pose
		parent.add_child(label)
	if node is MeshInstance3D and node.mesh:
		var m=MeshInstance3D.new()
		m.mesh=node.mesh
		m.transform=pose
		m.material_override=node.material_override
		if node in gear.lamp_caps or node==gear.diode:
			m.material_override=m.material_override.duplicate()
			m.material_override.albedo_color=Color(["23404b","bd8449","65b8bd"][model] if node!=gear.diode else ["fff4dd","ffda9d","c3f7ff"][model])
		parent.add_child(m)
	for child in node.get_children():
		if child is Node3D: copy_meshes(gear,child,parent,pose*child.transform,id,model)
