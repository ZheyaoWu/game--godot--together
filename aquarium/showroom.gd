extends Control

var scene
var cam
var pivot=Vector3.ZERO
var yaw=.43
var pitch=.25

static var last_built=-1
func display(i,item):
	var scroll=get_parent().get_parent().get_parent()
	await get_tree().process_frame
	while is_inside_tree():
		if not is_visible_in_tree() or not scroll.get_global_rect().grow(94.).intersects(get_global_rect()):
			await get_tree().create_timer(.14).timeout
		elif last_built==Engine.get_process_frames():
			await get_tree().process_frame
		else: break
	if not is_inside_tree(): return
	last_built=Engine.get_process_frames()
	scene=SubViewport.new()
	cam=Camera3D.new()
	var surface=SubViewportContainer.new()
	add_child(surface)
	surface.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	surface.mouse_filter=MOUSE_FILTER_IGNORE
	surface.stretch=true
	scene.own_world_3d=true
	scene.transparent_bg=true
	scene.msaa_3d=Viewport.MSAA_4X
	surface.add_child(scene)
	var model=preload("res://joinery.gd").new()
	scene.add_child(model)
	model.build(i,item)
	model.set_process(false)
	for node in model.get_children():
		if node is Light3D: node.hide()
	scene.add_child(cam)
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("fff7e1")
	cam.environment.ambient_light_energy=.69
	for side in [-1,1]:
		var sun=DirectionalLight3D.new()
		scene.add_child(sun)
		sun.rotation_degrees=Vector3(-37,side*48,0)
		sun.light_energy=1.15 if side<0 else .43
	var h=item[4] if i!=4 else 4.1
	pivot=Vector3.UP*h*.5
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=maxf(h*1.17,maxf(item[2],item[3])*.83)+.42
	mouse_default_cursor_shape=CURSOR_DRAG
	mouse_force_pass_scroll_events=true
	frame()

func frame():
	cam.position=pivot+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*28.
	cam.look_at(pivot)
	scene.render_target_update_mode=SubViewport.UPDATE_ONCE

func _gui_input(e):
	if scene and e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		yaw-=e.relative.x*.014
		pitch=clampf(pitch+e.relative.y*.013,-1.49,1.49)
		frame()
		accept_event()
