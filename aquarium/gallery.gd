extends Node3D
var walker=preload("res://walker.gd").new()
var feet=Vector3.ZERO
var meter=preload("res://power_panel.gd").new()
var climate=preload("res://console.gd").new()
var bars={}
var editor=preload("res://interior.gd").new()
var row=HBoxContainer.new()
var shop
var focus
var cam=Camera3D.new()
var ui=CanvasLayer.new()
var label=Label.new()
var tanks={}
var centers={}
var radius=10.
var yaw=0.
var tilt=.18
var orbit=false
var leaving=false
var error=""
var schools=[]
var skin_keys={}
var sky_time={}
var coast
var receivers=[]
var extent=0.
var buttons={}
var origin=Vector3.ZERO


func block(p,size,color):
	return shop.get_parent().box(self,p,size,color)

var bases={}
func _ready():
	var main=get_parent()
	for part in main.get_children():
		if part==self: continue
		part.process_mode=Node.PROCESS_MODE_DISABLED
		if part==shop: shop.soundscape.process_mode=Node.PROCESS_MODE_ALWAYS
		if part is Node3D or part is CanvasLayer or part is Control: part.hide()
	for layer in main.find_children("*","CanvasLayer",true,false): layer.hide()
	add_child(cam)
	add_child(walker)
	walker.scale=Vector3.ONE*6.8
	cam.environment=main.env
	cam.fov=55
	cam.make_current()
	process_priority=4
	main.sun.show()
	sky_time={"climates":shop.state.climates,"tier":shop.state.tier,"playtime":shop.state.playtime,"devices":shop.state.devices,"vista":shop.state.vista,"cloud_seed":shop.state.cloud_seed,"rain_end":shop.state.rain_end}
	var x=4.
	for tier in shop.state.order:
		var dims=shop.gear.SIZE[tier].split("×")
		var width=float(dims[0])*.1
		var depth=float(dims[1])*.1
		var height=float(dims[2])*.1

		var tank=load("res://Main.tscn").instantiate()
		tank.display_data=shop.snapshot(tier)
		add_child(tank)
		tank.position.x=x
		tank.scale=Vector3(width/8.36,height/3.9,depth/3.)
		tanks[tier]=tank
		centers[tier]=Vector3(x,height*.5,0)
		# Counteract the aspect correction of the glass on each turning fish.
		for fish in tank.water.get_children():
			if not "heading" in fish: continue
			var visual=Node3D.new()
			for child in fish.get_children():
				fish.remove_child(child)
				visual.add_child(child)
			fish.add_child(visual)
			schools.append([fish,visual,Basis.from_scale(Vector3.ONE*tank.scale.x/tank.scale)])
		for layer in tank.get_children():
			if layer is CanvasLayer and "garden" in layer:
				for plant in layer.garden.models:
					if not plant.has_meta("points") and not plant.has_meta("sheet"):
						plant.scale*=Vector3(1.,tank.scale.x/tank.scale.y,tank.scale.x/tank.scale.z)
		tank.position.y=.08*(tank.scale.y-1.)
		var first=get_child_count()
		var top=height+1.48
		for side in [-1,1]:
			block(Vector3(x+side*width*.32,(top+10.8)*.5,0),Vector3(.028,10.8-top,.028),"423f32")
		block(Vector3(x,top,0),Vector3(width*.86,.22,.65),"224140")
		block(Vector3(x,top-.11,0),Vector3(width*.82,.065,.56),"ffedbb").material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		for n in range(first,get_child_count()): lamps.append([tier,get_child(n)])
		var key=OmniLight3D.new()
		add_child(key)
		key.position=Vector3(x,top-.3,1.)
		key.omni_range=height+5.
		bars[tier]=[key,get_child(first+3)]
		key.light_energy=2.4
		key.light_color=Color("fff4da")
		var pivot=Node3D.new()
		add_child(pivot)
		pivot.position.x=x
		editor.fixtures[tier]=pivot
		tank.reparent(pivot)
		for lamp in lamps:
			if lamp[0]==tier: lamp[1].reparent(pivot)
		key.reparent(pivot)
		x+=10.
	extent=28. if tanks.size()<=3 else 38.
	for k in shop.state.order:
		if k<4: continue
		var width=shop.gear.LENGTH[k]*.1
		extent=maxf(extent,46.)
		bases[k]=extent+width*.5+3.
		extent+=width+4.
	bench(14.,3)
	if tanks.size()>3: bench(34.,1)
	build_room()
	add_child(ui)
	ui.layer=30
	shop.caption(shop.put(ui,label,20,15,1112,44),"",17,"fff2ce")
	label.add_theme_stylebox_override("normal",shop.style("143837eb","699a87"))
	ui.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal=Control.GROW_DIRECTION_BOTH
	row.grow_vertical=Control.GROW_DIRECTION_BEGIN
	row.offset_bottom=-23
	row.add_theme_constant_override("separation",9)
	for tier in shop.state.order:
		buttons[tier]=button(row,"%d cm"%shop.gear.LENGTH[tier],look.bind(tier))
	editor.setup(self)
	climate.setup(self)
	meter.setup(self)
	button(row,"布置",editor.begin,true)
	button(row,"全景",overview)
	button(row,"环绕 / 行走",toggle)
	button(row,"管理选中缸",manage,true)
	button(row,"返回",back)
	look(focus)
	overview()

var lamps=[]

func walnut(p,size,tint):
	var part=block(p,size,tint)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://wood.gdshader")
	mat.set_shader_parameter("honey",Color(tint))
	part.material_override=mat
	receivers.append(part)

func bench(mid,seats):
	var first_part=get_child_count()
	var span=seats*10.-.4
	for j in 5:
		walnut(Vector3(mid,-.24,(j-2)*1.12),Vector3(span,.32,1.115),["df995d","e2a164","d69257","dc955d","e6a666"][j])
	walnut(Vector3(mid,-.51,0),Vector3(span-.22,.22,5.38),"a85328")
	block(Vector3(mid,-.41,2.72),Vector3(span-.19,.045,.07),"f7c374")
	for i in seats+1:
		var px=mid+(i-seats*.5)*(span-1.36)/seats
		for z in [-2.15,2.15]:
			walnut(Vector3(px,-2.8,z),Vector3(.53,4.48,.53),"bf733e")
			block(Vector3(px,-4.92,z),Vector3(.56,.33,.56),"775136")
		walnut(Vector3(px,-4,0),Vector3(.45,.37,4.31),"a85d35")
	var light=OmniLight3D.new()
	add_child(light)
	light.position=Vector3(mid,4,8)
	light.omni_range=23.
	light.light_color=Color("ffe3bf")
	light.light_energy=3.
	for i in seats:
		var x=mid+(i-(seats-1)*.5)*10.
		walnut(Vector3(x,-1,0),Vector3(9.38,1.,4.74),"8f4728")
		for side in [-1,1]:
			walnut(Vector3(x+side*2.13,-1.02,2.42),Vector3(4.18,.9,.17),"cc7940")
			block(Vector3(x+side*2.13,-.99,2.57),Vector3(.92,.091,.18),"ffd287")
	walnut(Vector3(mid,-4.,-2.15),Vector3(span-1.3,.44,.36),"a65d34")

	var desk=Node3D.new()
	var pieces=get_children().slice(first_part)
	add_child(desk)
	desk.position.x=mid
	for piece in pieces: piece.reparent(desk)
	editor.nodes["B" if seats==3 else "X"]=desk

var shell=[]
var rear_wall=[]
func build_room():
	var mid=extent*.5
	var w=extent+22
	var panorama=int(sky_time.vista)!=0
	var city=int(sky_time.vista)==1
	for j in range(7 if panorama else 0,33):
		receivers.append(preload("res://floor_finish.gd").finish(block(Vector3(mid,-5.17,j-15),Vector3(w,.15,1.),"ba8558")))
	var start_shell=get_child_count()
	block(Vector3(mid,11,4),Vector3(w,.25,24.2),"fcead0").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1,1]:
		if city and side==1:
			block(Vector3(mid+w*.5,3,11),Vector3(.24,16.5,11),"aebbc9")
		else: block(Vector3(mid+side*w*.5,3,1),Vector3(.24,16.5,33),"b8cabb")
		if side<0 and panorama: continue
		var wall=block(Vector3(mid,2.96,(16 if side>0 else -8)),Vector3(w,16.5,.2),"e7d8b9")
		if side>0: rear_wall.append(wall)
		block(Vector3(mid,-4.68,(15.8 if side>0 else -7.8)),Vector3(w,.66,.21),"73472c")
	if panorama:
		coast=get_parent().outlook(int(sky_time.vista),self,w,sky_time.cloud_seed,receivers)
		coast.position.x=mid
	else:
		var sky=block(Vector3(mid,4,-7.82),Vector3(w-3,10,.08),"ffffff")
		sky.material_override=shop.get_parent().sky_mat
		sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for y in [-1,4,9]:
			block(Vector3(mid,y,-7.59),Vector3(w-2.5,.21,.36),"8b5434")
		for i in range(-9,int(extent)+11,4):
			block(Vector3(i,4,-7.58),Vector3(.17,10,.35),"98613f")
		block(Vector3(mid,-1.26,-7.23),Vector3(w-2,.28,1.32),"cb9057")
	for i in range(-6,int(extent)+8,5):
		block(Vector3(i,10.7,4),Vector3(.24,.42,24.),"674632")
		block(Vector3(i,10.46,1),Vector3(.12,.05,7),"fff6cb")
		if panorama and absf(i-mid)<w*.29: continue
		var plant=shop.get_parent().plants[0].duplicate()
		add_child(plant)
		plant.show()
		plant.position=Vector3(i,-5.08,-5.9)
		plant.scale=Vector3.ONE*.92
	shell=get_children().slice(start_shell)

func button(row,title,cb,on=false):
	var b=shop.btn(Button.new(),title,cb,on)
	b.custom_minimum_size=Vector2(68 if title.ends_with("cm") else 106,49)
	row.add_child(b)
	return b

var following=false

func follow(on):
	following=on
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _exit_tree():
	if following: follow(false)

func look(tier):
	follow(false)
	focus=tier
	cam.fov=79 if tier==6 else (64 if tier==5 else 55)
	for k in buttons: shop.paint(buttons[k],k==focus)
	origin=centers[tier]
	radius=shop.gear.LENGTH[tier]*.067+1.6
	yaw=editor.fixtures[tier].rotation.y
	tilt=.19
	walker.reset()
	orbit=true
	frame()

func overview():
	follow(true)
	walker.reset()
	orbit=false
	cam.fov=maxf(62.,rad_to_deg(2.*atan((extent*.5+1.)/(12.6*cam.get_viewport().get_visible_rect().size.aspect()))))
	cam.position=Vector3(extent*.5,5.5,minf(14.8,extent*.59+3.3))
	feet=cam.position
	feet.y=-5.08+1.55*walker.scale.x
	if editor.obstructs(feet,true):
		for z in range(15,-7,-1):
			for x in range(-9,int(extent)+10):
				var spot=Vector3(x,feet.y,z)
				if not editor.obstructs(spot,true):
					feet=spot
					break
			if not editor.obstructs(feet,true): break
	cam.position=feet
	cam.look_at(Vector3(extent*.5,2.54 if coast else 1.05,0))

func toggle():
	if orbit:
		follow(true)
		orbit=false
		cam.position=feet
		cam.rotation.x=-.18
	else: look(focus)

func frame():
	cam.position=origin+Vector3(sin(yaw)*cos(tilt),sin(tilt),cos(yaw)*cos(tilt))*radius
	cam.position=cam.position.clamp(Vector3(-9.6,-3.,-6.5),Vector3(extent+9.6,9.9,15.3))
	cam.look_at(origin)

func _process(dt):
	if leaving: return
	for lamp in lamps: lamp[1].visible=not lamp[1].get_meta("shelved",false) and not (orbit and focus==lamp[0] and tilt>.63)
	sky_time.playtime+=dt
	for tank in tanks.values(): tank.display_data.playtime=sky_time.playtime
	climate.tick()
	meter.tick()
	get_parent().illuminate(sky_time,true)
	if coast:
		var sky=get_parent().sky_mat
		coast.tide(fmod(sky_time.playtime,1200.),sky.get_shader_parameter("lightness"),sky.get_shader_parameter("dusk"),sky.get_shader_parameter("rainfall"))
	for tier in bars:
		var lamp=bars[tier][0]
		var light_pos=lamp.global_position
		var key=Vector4(light_pos.x,light_pos.y,light_pos.z,lamp.light_energy*.49 if lamp.is_visible_in_tree() else 0.)
		var tint=lamp.light_color
		if skin_keys.get(tier)==[key,tint]: continue
		skin_keys[tier]=[key,tint]
		for fish in tanks[tier].water.get_children():
			if "skins" in fish: shop.Models.light_skin(fish,key,shop.Models.saved_glow(shop.state),tint)
	for pair in schools:
		var basis_f=pair[0].basis
		pair[1].basis=basis_f.inverse()*pair[2]*basis_f
	if following and (editor.visible or climate.visible or meter.visible): follow(false)
	if editor.visible:
		get_parent().beams.hide()
		for lamp in lamps: lamp[1].hide()
		return
	var v=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if v.length_squared()>0 and orbit: toggle()
	if not orbit:
		var fast=Input.is_key_pressed(KEY_SHIFT)
		var start=feet
		if Input.is_key_pressed(KEY_CTRL): fast=false
		dt=minf(.06,dt)
		var motion=Basis(Vector3.UP,cam.rotation.y)*v.normalized()*dt*(15. if fast else 7.8-4.*walker.crouch)
		for axis in [0,2]:
			var p=feet
			p[axis]+=motion[axis]
			p=p.clamp(Vector3(-9,-2,-6.5),Vector3(extent+9,8.5,15))
			if not editor.obstructs(p,true): feet=p
		cam.position=feet+Vector3.UP*walker.pose(dt,feet,cam.rotation.y,feet.distance_to(start),false,fast)
	label.text=error if error else "%d 号缸 · %s cm  |  %s  ·  WASD  Ctrl 蹲  Shift 跑  空格跳   %s   滚轮缩放   双击管理"%[shop.state.order.find(focus)+1,shop.gear.SIZE[focus],"环绕" if orbit else "行走","右拖转向" if orbit else ("Tab 释放鼠标" if following else "Tab 跟随视角")]

func _input(e):
	if leaving: return
	if not orbit and not editor.visible and not climate.visible and not meter.visible:
		if e is InputEventKey and e.keycode==KEY_TAB and e.pressed and not e.echo:
			follow(not following)
			get_viewport().set_input_as_handled()
			return
		if following and e is InputEventMouseMotion:
			cam.rotation.y-=e.relative.x*.003*cam.fov/65.
			cam.rotation.x=clampf(cam.rotation.x-e.relative.y*.003*cam.fov/65.,-1.52,1.52)
			get_viewport().set_input_as_handled()
			return
	if not editor.visible and e is InputEventKey and e.keycode==KEY_SPACE:
		get_viewport().set_input_as_handled()

func _unhandled_input(e):
	if leaving: return
	if editor.visible:
		if e.is_action_pressed("ui_cancel"): editor.finish(false)
		return
	if e.is_action_pressed("ui_cancel"):
		if meter.visible:
			meter.hide()
			return
		if climate.visible:
			climate.hide()
			return
		back()
		return
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		if orbit:
			yaw-=e.relative.x*.007
			tilt=clampf(tilt+e.relative.y*.007,-.28,1.52)
			frame()
		else:
			cam.rotation.y-=e.relative.x*.005
			cam.rotation.x=clampf(cam.rotation.x-e.relative.y*.005,-1.52,1.52)
	if not e is InputEventMouseButton or not e.pressed: return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		cam.fov=clampf(cam.fov+(4 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -4),15.,79.)
	if e.button_index==MOUSE_BUTTON_LEFT:
		var near=INF
		var hit=-1
		var ray=cam.project_ray_normal(e.position)
		for k in tanks:
			var half=tanks[k].scale*Vector3(4.2,1.95,1.5)
			var pt=AABB(centers[k]-half,2.*half).intersects_ray(centers[k]+editor.fixtures[k].basis.inverse()*(cam.position-centers[k]),editor.fixtures[k].basis.inverse()*ray)
			if pt!=null: pt=centers[k]+editor.fixtures[k].basis*(pt-centers[k])
			if pt!=null and pt.distance_to(cam.position)<near:
				hit=k
				near=pt.distance_to(cam.position)
		if hit>=0:
			look(hit)
			if e.double_click: manage()
		elif e.double_click and orbit: manage()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and following: follow(false)
	if what==NOTIFICATION_WM_CLOSE_REQUEST and not leaving and shop:
		shop.write_state(shop.state)

func back():
	focus=int(shop.state.tier)
	manage()

func manage():
	if leaving: return
	if not shop.write_state(shop.state) or not shop.switch_to(focus):
		error="保存失败，原缸已保留"
		return
	follow(false)
	leaving=true
	reopen.call_deferred()

func reopen():
	var old=get_parent()
	var host=old.get_parent()
	var scene=get_tree()
	var replace=scene.current_scene==old
	host.remove_child(old)
	old.queue_free()
	var game=load("res://Main.tscn").instantiate()
	host.add_child(game)
	if replace: scene.current_scene=game
	for node in game.get_children():
		if node is CanvasLayer and "journal" in node: node.journal.shade.hide()
