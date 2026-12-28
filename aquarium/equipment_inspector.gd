extends PopupPanel

var stage=TextureRect.new()
var view=SubViewport.new()
var camera=Camera3D.new()
var model
var initial: Vector2
var angle: Vector2
var zoom=1.
var offset=Vector2.ZERO
var span=0.

func build_panel(shop,product):
	name="Inspector"
	var shade=ColorRect.new()
	shop.modal.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color=Color("0928298a")
	tree_exiting.connect(shade.queue_free)
	add_theme_stylebox_override("panel",shop.style("fff9e9","87ab91",20))
	var body=Control.new()
	body.custom_minimum_size=Vector2(748,488)
	add_child(body)
	var title_label=shop.caption(shop.put(body,Label.new(),14,0,540,47),product,22)
	title_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var close_button=shop.btn(shop.put(body,Button.new(),632,3,106,40),"关闭",hide)
	var escape=InputEventKey.new()
	escape.keycode=KEY_ESCAPE
	close_button.shortcut=Shortcut.new()
	close_button.shortcut.events=[escape]
	var frame=shop.put(body,Panel.new(),9,51,730,378)
	frame.add_theme_stylebox_override("panel",shop.style("d7ece2","9dbfab",14))
	shop.put(body,stage,16,58,716,364)
	stage.name="Turntable"
	stage.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	stage.mouse_default_cursor_shape=Control.CURSOR_DRAG
	stage.gui_input.connect(handle)
	shop.caption(shop.put(body,Label.new(),4,435,591,45),"右键拖动旋转   ·   滚轮缩放   ·   左键平移",16)
	shop.btn(shop.put(body,Button.new(),600,436,138,42),"还原视角",reset,true)
	popup_hide.connect(queue_free)
	view.own_world_3d=true
	view.gui_disable_input=true
	view.transparent_bg=true
	view.size=Vector2i(1432,728)
	view.msaa_3d=Viewport.MSAA_2X
	add_child(view)
	stage.texture=view.get_texture()
	return body

func open(shop,product,source,preview_camera):
	build_panel(shop,product)
	model=source.duplicate(0)
	view.add_child(model)
	view.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.environment=preview_camera.environment
	initial=Vector2(preview_camera.rotation.y,preview_camera.rotation.x)
	for m in model.get_children():
		var a=m.transform*m.get_aabb()
		span=maxf(span,a.size.length())
	# Studio lighting follows the eye so the reverse side stays readable.
	for pair in [[Vector3(-42,-34,0),1.55],[Vector3(15,130,0),.85]]:
		var light=DirectionalLight3D.new()
		camera.add_child(light)
		light.rotation_degrees=pair[0]
		light.light_energy=pair[1]
	reset()
	popup_centered()

func reset():
	angle=initial
	zoom=1.
	offset=Vector2.ZERO
	frame_model()

func handle(event):
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT and event.double_click:
			reset()
			return
		if event.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: return
		zoom=clampf(zoom*(1.15 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.15),.72,4.)
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			angle.x=wrapf(angle.x-event.relative.x*.012,-PI,PI)
			angle.y=clampf(angle.y-event.relative.y*.012,-1.54,1.54)
		elif event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			offset=(offset+event.relative/364.).clamp(Vector2(-.88,-.44),Vector2(.88,.44))
		else: return
	else: return
	frame_model()

func frame_model():
	camera.rotation=Vector3(angle.y,angle.x,0.)
	var eye=Transform3D(camera.basis.inverse(),Vector3.ZERO)
	var bounds=AABB()
	for m in model.get_children():
		var local=(eye*m.transform)*m.get_aabb()
		bounds=local if m.get_index()==0 else bounds.merge(local)
	var aspect=float(view.size.x)/view.size.y
	camera.size=maxf(span*.2,maxf(bounds.size.y,bounds.size.x/aspect))*1.16/zoom
	camera.position=camera.basis*(bounds.get_center()+Vector3(-offset.x*camera.size,offset.y*camera.size,16.))
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
