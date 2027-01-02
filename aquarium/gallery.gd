extends Node3D
signal assembled
var nav=preload("res://room_drawer.gd").new()
var surf=AudioStreamPlayer.new()
var walker=preload("res://walker.gd").new()
var feet=Vector3.ZERO
var suite
var river
var folio
var meter=preload("res://power_panel.gd").new()
var climate=preload("res://console.gd").new()
var bars={}
var editor=preload("res://interior.gd").new()
var row=HBoxContainer.new()
var shortcuts=Control.new()
var gate=Button.new()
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

var corner=0.
var salon=preload("res://salon.gd").new()
var hidden_main=[]
var awake=[]
var previews=[]
var visibility_timer=0.

# Only the room's display copies can sleep. Leave husbandry and timers alone.
# Use a padded sphere, so fish wake before their glass reaches the frame.
func refresh_previews(dt):
	visibility_timer-=dt
	if visibility_timer>0.: return
	visibility_timer=.065
	var planes=cam.get_frustum()
	for entry in previews:
		var tank=entry[0]
		var center=tank.to_global(Vector3(0,1.95,0))
		var padding=entry[2]+(7. if tank.water.can_process() else 4.)
		var visible_now=true
		if not editor.visible and cam.global_position.distance_squared_to(center)>784.:
			for plane:Plane in planes:
				if plane.distance_to(center)>padding:
					visible_now=false
					break
		var mode=Node.PROCESS_MODE_ALWAYS if visible_now else Node.PROCESS_MODE_DISABLED
		if tank.water.process_mode!=mode:
			tank.water.process_mode=mode
			entry[1].process_mode=mode

var displays=[]
var built=false
var locked=false
var hud_time=0.

func suspend_main():
	var main=get_parent()
	hidden_main.clear()
	var parts=main.get_children()
	for child in main.get_children():
		if child!=self and not child.is_queued_for_deletion():
			parts.append_array(child.find_children("*","CanvasLayer",true,false))
	for part in parts:
		if part==self or is_ancestor_of(part) or part.is_queued_for_deletion(): continue
		var shown=part.visible if "visible" in part else false
		if not shown and part.get_parent()!=main: continue
		hidden_main.append([part,part.process_mode,shown])
		if part.get_parent()==main: part.process_mode=Node.PROCESS_MODE_DISABLED
		if shown: part.hide()
	if not main.has_meta("staged"): shop.soundscape.process_mode=Node.PROCESS_MODE_ALWAYS
	main.sun.show()

func refit():
	# The saved plan changes the room footprint, windows and connected wings.
	# Discard only this display instance. Keep the live tank and shop.
	park()
	shop.walking=true
	shop.room_return={}
	var replacement=get_script().new()
	replacement.shop=shop
	replacement.focus=focus
	shop.gallery_cache=replacement
	queue_free()
	get_parent().add_child(replacement)

var waiting_patients=[]

func patients():
	var ids=[]
	for e in shop.state.owned:
		if not e.inside: ids.append([e.uid,e.get("bay_id",-1)])
	return ids

func resume(selected):
	walker.dress(int(shop.state.outfit.get("daily",0)))
	if surf.stream: surf.stream_paused=false
	opened=shop.state.get("window_ajar",false)
	leaving=false
	destination=""
	alt_return=false
	error=""
	suspend_main()
	process_mode=Node.PROCESS_MODE_INHERIT
	for item in awake: item.process_mode=Node.PROCESS_MODE_ALWAYS
	sky_time.playtime=shop.state.playtime
	sky_time.rain_end=shop.state.rain_end
	show()
	ui.show()
	cam.make_current()
	# A purchase changes the quarantine rack, not the entire furnished home.
	if patients()!=waiting_patients: annex.rack.rebuild()
	if river: river.sync_stock()
	restore_view(selected,true)

func restore_view(selected,capture):
	var saved=shop.room_return
	shop.room_return={}
	look(selected)
	if saved.is_empty() or saved.focus!=selected or saved.get("vista",shop.state.vista)!=shop.state.vista:
		overview(capture)
		return
	feet=saved.feet
	orbit=saved.orbit
	radius=saved.radius
	yaw=saved.yaw
	tilt=saved.tilt
	origin=saved.origin
	cam.transform=saved.camera
	cam.fov=saved.fov
	if saved.get("river",false) and river:
		river.open.call_deferred()
	elif not orbit and saved.capture:
		follow(true)

func park():
	if shop.room_return.is_empty(): MouseLook.reset()
	following=false
	if annex.shore.pools: annex.shore.pools.swash.stop()
	if surf.stream: surf.stream_paused=true
	nav.dismiss()
	hide()
	ui.hide()
	process_mode=Node.PROCESS_MODE_DISABLED
	for item in awake: item.process_mode=Node.PROCESS_MODE_DISABLED
	for entry in hidden_main:
		if not is_instance_valid(entry[0]): continue
		entry[0].process_mode=entry[1]
		if "visible" in entry[0]: entry[0].visible=entry[2]
	shop.soundscape.process_mode=Node.PROCESS_MODE_INHERIT
	var main=get_parent()
	main.get_child(0).make_current()
	shop.walking=false
	main.illuminate(shop.state)
	shop.refresh()
	waiting_patients=patients()
	shop.room_key=shop.gallery_key()
	match destination:
		"river","river_in":
			shop.storage.open(shop.storage.Stock.RIVER if destination=="river" else shop.storage.Stock.MAIN)
		"store": shop.show_page(0)
		"views": shop.show_page(4)
		"alerts": shop.alerts.open_log()
		"ward_list": shop.storage.open(shop.storage.Stock.CHECK)
		"fry_list": shop.storage.open(shop.storage.Stock.FRY)
		"warehouse": shop.show_page(2)
		"field": shop.show_page(8)
		"pond":
			shop.storage.open(shop.storage.Stock.POND)
			shop.storage.upgrade()
		"ward": shop.toggle_pool()
		"nursery": shop.toggle_nursery()

var garden_job
var river_cache={}
var river_job
var furnishings_job
var view_job
var coast_job
var drapes=preload("res://drapery.gd").new()
var window_view

# Compute the footprint from the save. No live room nodes are needed for these jobs.
var walker_job
func prepare(s):
	shop=s
	var dims=preload("res://home_plan.gd").shape(shop.state)
	extent=dims.x-11.
	deeper=dims.y-16.
	taller=dims.z
	corner=dims.w
	suite=preload("res://loft.gd").new().layout(dims.x,dims.y,int(shop.state.home)==2,corner)
	annex.shore=preload("res://headland.gd").new()
	# Start these independent jobs while the ordinary tanks are assembled.
	if suite.has_river:
		var snapshot=shop.state.river.bed.duplicate(true)
		river_job=preload("res://scene_work.gd").start(shop,preload("res://river_bank.gd").bake_bed.bind(snapshot,river_cache))
	walker_job=preload("res://scene_work.gd").start(shop,walker.assemble)
	var kinds=[]
	var plan=preload("res://home_plan.gd")
	var layout=shop.state.layouts.get(plan.key(shop.state),{})
	if layout.is_empty(): layout=plan.template(shop.state)
	for id in layout:
		if not id.begins_with("F") or id=="Frame": continue
		var slot=int(id.substr(1))
		if slot>=shop.state.furnishings.size(): continue
		var kind=int(shop.state.furnishings[slot])
		if (kind>=51 or kind in [47,48]) and kind not in kinds: kinds.append(kind)
	furnishings_job=preload("res://scene_work.gd").start(shop,preload("res://house_collection.gd").prepare.bind(kinds,int(shop.state.finish)))

# Offline hatching can add a column even with no change to the pool capacity.
func prepare_shore():
	if int(shop.state.vista)==2:
		annex.brood.plan(shop)
		var nursery_end=extent+11.+annex.brood.length
		coast_job=preload("res://scene_work.gd").start(shop,annex.shore.prepare_sea.bind(extent,back_z(),nursery_end))

# Stagger first-use shader creation across planting, lighting and tank setup.
# Launching the three workers in the same frame can block the render thread.
func prepare_view():
	var theme=int(shop.state.vista)
	window_view=shop.get_parent().scenery(theme,[],false,10.17+taller)
	view_job=preload("res://scene_work.gd").start(shop,window_view.install.bind(extent+22.,shop.state.cloud_seed))

func _ready():
	if not view_job:
		prepare(shop)
		prepare_shore()
		prepare_view()
	annex.court.linked=true
	garden_job=preload("res://scene_work.gd").start(shop,annex.court.build.bind(annex.pond,false,int(shop.state.vista)))
	opened=shop.state.get("window_ajar",false)
	var main=get_parent()
	var opening=main.has_meta("staged")
	var curtain
	if main.has_meta("arrival"):
		curtain=main.get_meta("arrival")
	elif not opening:
		curtain=preload("res://passage.gd").show_on(self,"布置鱼缸房间")
		await RenderingServer.frame_post_draw
	suspend_main()
	add_child(cam)
	await walker_job.finish()
	add_child(walker)
	if curtain: await get_tree().process_frame
	walker.field_face(cam,[0,0,0,0],false)
	walker.dress(int(shop.state.outfit.get("daily",0)))
	walker.scale=Vector3.ONE*6.8
	cam.environment=main.env
	cam.fov=50
	cam.near=.19
	cam.make_current()
	process_priority=4
	main.sun.show()
	add_child(surf)
	if int(shop.state.vista)==2:
		surf.stream=preload("res://soundscape.gd").recording("res://cove.ogg")
		if surf.stream:
			surf.stream.loop=true
			surf.volume_db=-65.
			surf.play()
	sky_time={"finish":int(shop.state.finish),"climates":shop.state.climates,"tier":shop.state.tier,"playtime":shop.state.playtime,"devices":shop.state.devices,"vista":shop.state.vista,"cloud_seed":shop.state.cloud_seed,"rain_end":shop.state.rain_end}
	var x=4.
	for tier in shop.state.order:
		var dims=shop.gear.SIZE[tier].split("×")
		var width=float(dims[0])*.1
		var depth=float(dims[1])*.1
		var height=float(dims[2])*.1

		var tank=load("res://Main.tscn").instantiate()
		tank.display_data=shop.snapshot(tier,true)
		if curtain: curtain.advance("布置鱼缸   ·   %d / %d"%[tanks.size()+1,shop.state.order.size()],(.28+.26*tanks.size()/shop.state.order.size() if opening else .04+.5*tanks.size()/shop.state.order.size()))
		tank.set_meta("staged",true)
		if main.has_meta("arrival"): tank.set_meta("bake_fish",true)
		tank.process_mode=Node.PROCESS_MODE_DISABLED
		add_child(tank)
		await tank.portrait_ready
		awake.append(tank.water)
		tank.position.x=x
		tank.scale=Vector3(width/8.36,height/3.9,depth/3.)
		tanks[tier]=tank
		centers[tier]=Vector3(x,height*.5,0)
		# Counteract the aspect correction of the glass on each turning fish.
		for fish in tank.water.get_children():
			if not "heading" in fish: continue
			wrap_fish(tank,fish)
		for layer in tank.get_children():
			if layer is CanvasLayer and "garden" in layer:
				awake.append(layer.clearance)
				previews.append([tank,layer.clearance,Vector3(width,height,depth).length()*.5])
				tank.water.process_mode=Node.PROCESS_MODE_DISABLED
				layer.clearance.process_mode=Node.PROCESS_MODE_DISABLED
				displays.append(layer.gear)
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
		key.light_specular=.12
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
		if curtain: await get_tree().process_frame
	bench(14.,3)
	if editor.plan(shop.state,shop.gear.SIZE).has("X"): bench(34.,1)
	await get_tree().process_frame
	if curtain: curtain.advance("推开窗，迎接清风",.56)
	await build_room()
	await get_tree().process_frame
	add_child(ui)
	ui.layer=30
	shop.caption(shop.put(ui,label,20,15,1112,44),"",17,"fff2ce")
	label.add_theme_stylebox_override("normal",shop.style("143837eb","699a87"))
	ui.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.grow_horizontal=Control.GROW_DIRECTION_BOTH
	row.grow_vertical=Control.GROW_DIRECTION_BEGIN
	row.offset_bottom=-23
	row.add_theme_constant_override("separation",4 if shop.state.order.size()>5 else 9)
	for tier in shop.state.order:
		buttons[tier]=button(row,"%d cm"%shop.gear.LENGTH[tier],look.bind(tier))
	if suite:
		folio=preload("res://fish_folio.gd").new()
		add_child(folio)
		shell.append(folio)
		folio.prepare(self)
	await furnishings_job.finish()
	await editor.setup(self)
	add_child(annex)
	await get_tree().process_frame
	if curtain: curtain.advance("打理庭院与池塘",.72)
	annex.brood.set_process(false)
	await annex.setup(self)
	shell.append(annex)
	salon.setup(self)
	if curtain: curtain.advance("安顿育苗室的小鱼",.84)
	await annex.brood.grow(true)
	annex.brood.set_process(true)
	await get_tree().process_frame
	climate.setup(self)
	await get_tree().process_frame
	meter.setup(self)
	if curtain: curtain.advance("点亮房间",.91)
	while not salon.decorated: await get_tree().process_frame
	if folio:
		await folio.install(self)
		if curtain: await get_tree().process_frame
	if suite.has_river:
		await river_job.finish()
		river=preload("res://river.gd").new()
		river.adopt_bed(river_cache)
		var center=suite.river_center()
		await preload("res://scene_work.gd").run(self,river.scaffold.bind(to_global(center),11.+taller-center.y))
		add_child(river)
		shell.append(river)
		await river.install(self)
	button(row,"装潢",salon.open).custom_minimum_size.x=66
	button(row,"布置",editor.begin,true)
	button(row,"全景",overview)
	button(row,"环绕 / 行走",toggle)
	button(row,"管理选中缸",manage,true)
	button(row,"返回",back)
	ui.add_child(shortcuts)
	shortcuts.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shop.btn(shop.put(shortcuts,gate,385,68,110,40),"",enter_yard,true)
	gate.tooltip_text="左侧玻璃推拉门或按 G"
	shop.btn(shop.put(shortcuts,ward_button,500,68,94,40),"",visit_ward)
	shop.btn(shop.put(shortcuts,brood_button,599,68,94,40),"",visit_nursery)
	shop.btn(shop.put(shortcuts,window_button,698,68,81,40),"开窗",toggle_window)
	if has_node("/root/Preferences"): shop.gear_button(shortcuts,851,67)
	var tip=shop.caption(shop.put(shortcuts,Label.new(),783,68,64,40),"Tab 切换\nAlt 按住",12,"25473c")
	tip.tooltip_text="Tab 切换光标 · 按住 Alt 临时操作"
	tip.add_theme_stylebox_override("normal",shop.style("fff9ddeb","dfc49a"))
	restore_view(focus,not opening)
	refresh_previews(0.)
	await get_tree().process_frame
	ui.add_child(nav)
	nav.setup(self)
	climate.visibility_changed.connect(panel_mode)
	meter.visibility_changed.connect(panel_mode)
	built=true
	assembled.emit()
	if curtain and not main.has_meta("arrival"): curtain.finish()
	if opening:
		locked=true
		follow(false)
		ui.hide()
	else:
		shop.photos.capture_room(self)

func prime_arrival():
	# Reassert the walk camera after loading the individual tank cameras.
	cam.make_current()
	walker.preview_walk=true
	move_player(Vector3.ZERO,false,.016)
	walker.preview_walk=false
	refresh_room(0.)

var lamps=[]

static var routed={}
static func bevel(part,r):
	var key=Vector4(part.mesh.size.x,part.mesh.size.y,part.mesh.size.z,r)
	if not routed.has(key):
		preload("res://upholstery.gd").soften(part,r)
		routed[key]=part.mesh
	else:
		part.mesh=routed[key]
	return part

func walnut(p,size,tint):
	var part=bevel(block(p,size,tint),.064)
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
			bevel(block(Vector3(px,-4.92,z),Vector3(.56,.33,.56),"524039"),.052)
			var collar=bevel(block(Vector3(px,-4.702,z),Vector3(.551,.102,.551),"c89e67"),.027)
			collar.material_override.metallic=.57
			collar.material_override.roughness=.42
		walnut(Vector3(px,-4,0),Vector3(.45,.37,4.31),"a85d35")
	var light=OmniLight3D.new()
	add_child(light)
	light.position=Vector3(mid,4,8)
	light.omni_range=23.
	light.light_color=Color("ffe3bf")
	light.light_energy=3.
	light.light_specular=.09
	for i in seats:
		var x=mid+(i-(seats-1)*.5)*10.
		walnut(Vector3(x,-1,0),Vector3(9.38,1.,4.74),"8f4728")
		for side in [-1,1]:
			walnut(Vector3(x+side*2.13,-1.02,2.42),Vector3(4.18,.9,.17),"cc7940")
			var pull=Vector3(x+side*2.13,-.99,2.658)
			for offset in [-.46,.46]:
				bevel(block(pull+Vector3(offset,0,-.088),Vector3(.105,.125,.19),"946338"),.034)
			var hardware=bevel(block(pull,Vector3(1.32,.123,.13),"edbd7c"),.06)
			hardware.material_override.metallic=.61
			hardware.material_override.roughness=.37
	walnut(Vector3(mid,-4.,-2.15),Vector3(span-1.3,.44,.36),"a65d34")

	var desk=Node3D.new()
	var pieces=get_children().slice(first_part)
	add_child(desk)
	desk.position.x=mid
	for piece in pieces: piece.reparent(desk)
	editor.nodes["B" if seats==3 else "X"]=desk

var window_plants=[]
var shell=[]
var rear_wall=[]
func back_z(): return 16.+deeper

func build_room():
	var mid=extent*.5
	var w=extent+22
	var boards=block(Vector3(mid,-5.17,4.+deeper*.5),Vector3(w,.15,24.+deeper),"ba8558")
	if int(shop.state.finish)>=5:
		var mat=preload("res://mineral.gd").apply(boards,int(shop.state.finish)-5)
		mat.set_shader_parameter("pavement",true)
		receivers.append(boards)
	else:
		receivers.append(preload("res://floor_finish.gd").finish(boards,.91,"a47859"))
	# Keep the angled rear wall visible from above while placing furniture.
	if corner>0.:
		var height=16.1+taller
		var cut=block(Vector3(extent+11.-corner*.5,height*.5-5.1,back_z()-corner*.5),Vector3(corner*sqrt(2.)+.12,height,.24),"94795d")
		cut.rotation.y=PI*.25
	var start_shell=get_child_count()
	var ceiling=11.+taller
	if int(shop.state.finish)==4:
		preload("res://loft.gd").roof(self,ceiling)
	elif int(shop.state.finish)==2:
		# Glazed lantern over the planted gallery, beyond the upper suite.
		for piece in [Vector4(-11.,-8.,17.,back_z()),Vector4(35.,-8.,extent+11.,back_z()),Vector4(17.,-8.,35.,16.),Vector4(17.,38.,35.,back_z())]:
			block(Vector3((piece.x+piece.z)*.5,ceiling,(piece.y+piece.w)*.5),Vector3(piece.z-piece.x,.25,piece.w-piece.y),"f1e8cf")
		var lantern=block(Vector3(26.,ceiling+.38,27.),Vector3(18.24,.12,22.24),"94cbcc42")
		lantern.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lantern.material_override.roughness=.15
	else:
		block(Vector3(mid,ceiling,4+deeper*.5),Vector3(w,.25,24.2+deeper),"fcead0")
	await view_job.finish()
	var view=window_view
	if "receivers" in view:
		view.receivers=receivers
		if view.flecks:
			for part in receivers: part.material_override.next_pass=view.flecks
	add_child(view)
	coast=view
	coast.position.x=mid
	await get_tree().process_frame
	for i in range(-6,int(extent)+8,5):
		if absf(i-mid)<w*.29: continue
		var plant=Node3D.new()
		preload("res://sill.gd").apply(plant,shop.state.get("sill",{}),0 if i<mid else 1)
		add_child(plant)
		window_plants.append(plant)
		plant.show()
		plant.position=Vector3(i,-5.08,-5.9)
		preload("res://sill.gd").clear_walls(plant,extent,back_z(),.92)
	windows(mid,w)
	drapes.install(self,mid,w)
	shell=get_children().slice(start_shell)

func windows(mid,w):
	# One low timber rail, with top-hung lights above. Keep the centre free of mullions.
	var rail=-.92
	var z=-7.28
	block(Vector3(mid,rail,z),Vector3(w,.31,.38),"a37246")
	block(Vector3(mid,rail+.17,z),Vector3(w,.045,.42),"efc28a")
	hinge=Node3D.new()
	hinge.rotation.x=1.36 if opened else 0.
	add_child(hinge)
	hinge.position=Vector3(mid,coast.window_head,z)
	var drop=coast.window_head-rail-.12
	var count=ceili(w/18.)
	var span=w/count
	for i in count:
		var x=(i+.5-count*.5)*span
		var glass=get_parent().box(hinge,Vector3(x,-drop*.5,0),Vector3(span-.04,drop,.015),"cbefff03")
		glass.material_override.roughness=.12
		get_parent().box(hinge,Vector3(x,-drop,0),Vector3(span,.038,.055),"adced430")
		if i>0:
			get_parent().box(hinge,Vector3(x-span*.5,-drop*.5,0),Vector3(.026,drop,.055),"b2ccc760")
		block(Vector3(mid+x,-2.59,z),Vector3(span-.04,3.22,.015),"cbefff04")

var hinge
var opened=false
var window_button=Button.new()
var ward_button=Button.new()
var brood_button=Button.new()

func in_nursery():
	return not orbit and feet.x>annex.right_edge and feet.z<back_z()

func visit_study():
	var base=Vector3(suite.left,suite.LEVEL+10.54,suite.edge)
	if not orbit and feet.y>19. and feet.x>suite.left:
		walk_from(Vector3(suite.right-6.,5.46,suite.first-3.),base+Vector3(50.,-7.,0.))
	else:
		walk_from(base+Vector3(48.,0.,4.),folio.global_position)

func visit_nursery():
	if in_nursery():
		destination="nursery"
		back()
		return
	walk_from(Vector3(annex.right_edge+3.,5.46,annex.brood.DOOR),Vector3(annex.right_edge+annex.brood.length,2.8,5.))
var annex=preload("res://annex.gd").new()

func toggle_window():
	if feet.x< -11. and not orbit:
		destination="pond"
		back()
		return
	opened=not opened
	shop.state.window_ajar=opened
	window_button.text="关窗" if opened else "开窗"

func gate_direction(destination):
	var d=(destination-cam.position).rotated(Vector3.UP,-cam.rotation.y)
	var sector=roundi(atan2(d.x,-d.z)*4./PI)
	return ["↑","↗","→","↘","↓","↙","←","↖"][posmod(sector,8)]

func direction_buttons():
	var outside=feet.x< -11. and not orbit
	var in_ward=feet.z>back_z() and not orbit and not outside
	gate.text="%s %s G"%[gate_direction(door),tr("回屋" if outside else "去小院")]
	window_button.text="管理鱼池" if outside else ("关窗" if opened else "开窗")
	brood_button.text=tr("育苗区") if in_nursery() else gate_direction(Vector3(annex.right_edge,0,annex.brood.DOOR))+" "+tr("育苗室")
	ward_button.text=tr("检疫池") if in_ward else gate_direction(Vector3(annex.opening,0,back_z()))+" "+tr("检疫室")

func visit_ward():
	if feet.z>back_z() and feet.x> -11. and not orbit:
		destination="ward"
		back()
		return
	walk_from(Vector3(annex.opening,5.46,back_z()+3.),annex.rack.position+Vector3.UP*7.)

func walk_from(pos,target):
	orbit=false
	walker.reset()
	feet=pos
	cam.position=feet
	cam.fov=50.
	cam.look_at(target)
	climate.hide()
	meter.hide()
	follow(true)

func button(row,title,cb,on=false):
	var b=shop.btn(Button.new(),title,cb,on)
	b.custom_minimum_size=Vector2(68 if title.ends_with("cm") else 106,49)
	if shop.state.order.size()>5:
		b.add_theme_font_size_override("font_size",15)
		b.custom_minimum_size.x=60 if title.ends_with("cm") else 95
	row.add_child(b)
	return b

var alt_return=false
var resume_look=false

func panel_mode():
	if leaving or orbit or locked or not built or not visible: return
	if climate.visible or meter.visible:
		resume_look=resume_look or following or alt_return
		follow(false)
	elif resume_look:
		resume_look=false
		if not nav.menu.visible and not editor.visible and not salon.panel.visible and not Input.is_key_pressed(KEY_ALT): follow(true)

var following=false
var deeper=0.
var taller=0.
var destination=""
var door=Vector3(-11.,0.,8.)

func enter_yard():
	if leaving or not built or locked: return
	if feet.x< -11. and not orbit:
		overview()
	else:
		walk_from(Vector3(-16.,5.46,8.),annex.pond.position)
		annex.slide=1.

const MouseLook=preload("res://mouse_look.gd")
var view_input=MouseLook.new()

func follow(on,arm=false):
	view_input.clear()
	following=MouseLook.set_look(self,on,arm)

func _exit_tree():
	if MouseLook.player_id==get_instance_id():MouseLook.reset()

func look(tier):
	follow(false)
	focus=tier
	cam.fov=50
	for k in buttons: shop.paint(buttons[k],k==focus)
	origin=centers[tier]
	radius=shop.gear.LENGTH[tier]*.067+1.6
	yaw=editor.fixtures[tier].rotation.y
	tilt=.19
	walker.reset()
	orbit=true
	frame()

func overview(capture=true):
	follow(capture)
	walker.reset()
	orbit=false
	cam.fov=50
	var target=centers[focus]
	cam.position=Vector3(target.x,5.5,minf(14.8+deeper,target.z+15.+shop.gear.LENGTH[focus]*.066))
	feet=cam.position
	feet.y=-5.08+1.55*walker.scale.x
	if editor.obstructs(feet,true) or (suite and (suite.on_run(feet) or not suite.allowed(feet))):
		var best=INF
		for z in range(-6,floori(back_z())):
			for x in range(-9,int(extent)+10):
				var spot=Vector3(x,feet.y,z)
				var score=spot.distance_squared_to(cam.position)+absf(x-target.x)*2.
				if z<target.z+6.: score+=400.
				if score<best and not editor.obstructs(spot,true) and (not suite or (not suite.on_run(spot) and suite.allowed(spot))):
					best=score
					feet=spot
	cam.position=feet
	cam.look_at(target)

func toggle():
	if orbit:
		follow(true)
		orbit=false
		cam.position=feet
		cam.rotation.x=-.18
	else: look(focus)

func frame():
	cam.position=origin+Vector3(sin(yaw)*cos(tilt),sin(tilt),cos(yaw)*cos(tilt))*radius
	cam.position=cam.position.clamp(Vector3(-9.6,-3.,-5.97),Vector3(extent+9.6,9.9+taller,back_z()-.7))
	cam.look_at(origin)

func floor_at(p):
	if suite and suite.on_run(p): return "stairs"
	if suite and p.y>15. and p.x> -11.: return "oak"
	if p.x< -11.:
		if annex.shore.sea and p.z>30.: return annex.shore.ground(p)
		return "deck"
	if p.z>back_z(): return "rock"
	if editor.data.has("Rug") and editor.point("Rug").distance_squared_to(Vector2(p.x,p.z))<25.: return "rug"
	return "rock" if int(shop.state.finish)>=5 else "oak"

func move_player(v,fast,dt):
	var start=feet
	var motion=walker.travel(v,cam.rotation.y,fast,dt)
	if annex.shore.sea and feet.x< -11. and feet.z>32.:
		motion*=.69 if walker.ground=="wade" else .88
		if walker.ground=="stairs":
			# Limit vertical speed without slowing a sidestep across a landing.
			var limit=(9.1 if fast else 5.62)*dt
			motion*=minf(1.,limit/maxf(.00001,absf(motion.z)))
	if suite and suite.on_run(feet):
		var limit=(12.1 if fast else 7.8)*dt
		motion.z=clampf(motion.z,-limit,limit)
	# Keep diagonal sliding stable at doorways even on a slow frame.
	var steps=maxi(1,ceili(motion.length()/.32))
	var stride=motion/steps
	for step in steps:
		for axis in [0,2]:
			if stride[axis]==0.: continue
			var p=feet
			p[axis]+=stride[axis]
			if annex.can_walk(p): feet=p
			else:
				walker.velocity[axis]=0.
				stride[axis]=0.
	feet.y=suite.height(feet)+10.54 if suite and feet.x> -11. else 5.46
	if annex.shore.sea and feet.x< -11. and feet.z>=29.2:
		feet.y=annex.shore.floor_height(feet)+10.54
	start.y=feet.y
	walker.ground=floor_at(feet)
	walker.flight=(suite if suite and suite.on_run(feet) else annex.shore) if walker.ground=="stairs" else null
	var height=walker.pose(dt,feet,cam.rotation.y,feet-start,false,fast)
	cam.position=feet+Vector3.UP*height+cam.basis.x*walker.sway

func wrap_fish(tank,fish):
	var visual=Node3D.new()
	for child in fish.get_children():
		fish.remove_child(child)
		visual.add_child(child)
	fish.add_child(visual)
	schools.append([fish,visual,Basis.from_scale(Vector3.ONE*tank.scale.x/tank.scale)])

func arrived(dest,group):
	if dest==shop.SalePrice.RIVER:
		if river:
			var tracked=river.tracking
			river.sync_stock()
			if tracked>=0: river.watch(tracked+1)
			if river.active: river.refresh_care()
	elif dest==shop.SalePrice.POND:
		for e in group: annex.add_resident(e)
	elif tanks.has(dest):
		var tank=tanks[dest]
		for device in displays:
			var view=device.shop
			if view.state.tier!=dest: continue
			for e in group:
				var i=view.state.owned.size()
				view.state.owned.append(e.duplicate(true))
				view.state.book[e.uid]=shop.state.book[e.uid].duplicate(true)
				view.spawn(i)
				wrap_fish(tank,view.previews[i])
			skin_keys.erase(dest)
			break

var visiting={}
var visit_timer=0.
func greet_tanks(dt):
	visit_timer-=dt
	if visit_timer>0.: return
	visit_timer=.21
	for k in tanks:
		var tank=tanks[k]
		var local=tank.to_local(cam.global_position)
		var gap=(local-Vector3(clampf(local.x,-4.1,4.1),clampf(local.y,0.,3.65),clampf(local.z,-1.5,1.5)))*tank.scale
		var distance=gap.length()
		if distance>8.:
			visiting.erase(k)
		elif distance<5.6 and not visiting.has(k):
			visiting[k]=true
			for f in tank.water.get_children():
				if f.has_method("greet"): f.greet(local.x,.68)

func refresh_room(dt):
	hinge.rotation.x=move_toward(hinge.rotation.x,1.36 if opened else 0.,dt*1.25)
	var wind=smoothstep(0.,1.36,hinge.rotation.x)
	if coast: coast.breeze(wind)
	if surf.stream:
		var outside=1.-smoothstep(-15.,-8.,cam.position.x)
		var air=maxf(wind*(1.-smoothstep(-7.,13.,cam.position.z)),annex.slide*(1.-smoothstep(-11.,4.,cam.position.x)))
		var volume=lerpf(lerpf(-46.,-29.,air),-22.,outside)
		volume-=drapes.cover*(1.-outside)*13.
		surf.volume_db=lerpf(surf.volume_db,volume,1.-exp(-dt*2.6))
	for plant in window_plants:
		preload("res://sill.gd").breeze(plant,wind)
	for id in editor.nodes:
		if editor.kinds[id]<29 or editor.kinds[id]>40: continue
		var piece=editor.nodes[id]
		if piece.visible:
			var shelter=lerpf(1.,.28,smoothstep(-4.,14.,piece.position.z))
			preload("res://sill.gd").breeze(piece.foliage,wind*shelter)
	for lamp in lamps: lamp[1].visible=not lamp[1].get_meta("shelved",false) and not (orbit and focus==lamp[0] and tilt>.63)
	sky_time.playtime+=dt
	for tank in tanks.values(): tank.display_data.playtime=sky_time.playtime
	for gear in displays:
		if not gear.tank.water.can_process(): continue
		if gear.devices[6].visible:
			gear.instruments.diffusion.update(gear.shop.state,dt,gear.tank.surface[1].position.y,gear)
	climate.tick()
	meter.tick()
	var weather=get_parent().illuminate(sky_time,true)
	drapes.advance(dt,weather.y)
	if coast:
		coast.tide(weather.x,weather.y,weather.z,weather.w)
		if int(shop.state.vista)==3 and drapes.cover>0.:
			coast.flecks.set_shader_parameter("sun",weather.y*(1.-weather.w*.89)*(1.-drapes.cover))
			get_parent().beams.visible=get_parent().beams.visible and drapes.cover<.998
			get_parent().beams.material.set_shader_parameter("intensity",weather.y*(1.-weather.w*.88)*(1.-drapes.cover))
	annex.court.sunlight(weather.y)
	for tier in bars:
		var data=tanks[tier].display_data
		if built and not tanks[tier].water.can_process(): continue
		if data.get("hide_gear",false) or 2 in data.get("concealed",[]):
			for part in lamps:
				if part[0]==tier: part[1].hide()
		var lamp=bars[tier][0]
		var light_pos=lamp.global_position
		var display=tanks[tier]
		var bar=display.to_local(bars[tier][1].global_position)
		var extent_x=Vector3.RIGHT*3.37
		display.light_path(bar-extent_x,bar+extent_x,lamp.light_color,lamp.light_energy/2.4 if data.wet and lamp.is_visible_in_tree() and bars[tier][1].is_visible_in_tree() else 0.,weather.y)
		var key=Vector4(light_pos.x,light_pos.y,light_pos.z,lamp.light_energy*.49 if lamp.is_visible_in_tree() else 0.)
		var tint=lamp.light_color
		if skin_keys.get(tier)==[key,tint]: continue
		skin_keys[tier]=[key,tint]
		for fish in tanks[tier].water.get_children():
			if "skins" in fish: shop.Models.light_skin(fish,key,shop.Models.saved_glow(shop.state),tint)
	for pair in schools:
		if not pair[0].can_process(): continue
		if not orbit and pair[0].has_method("notice_player"):
			var water=pair[0].get_parent()
			var observer=water.to_local(cam.global_position)
			# Test distance to the front pane in room units, even for a nano tank.
			observer.z=1.5+(observer.z-1.5)*water.global_basis.z.length()*.5
			pair[0].notice_player(observer)
		var basis_f=pair[0].basis
		pair[1].basis=basis_f.inverse()*pair[2]*basis_f

func _process(dt):
	if leaving or not built or locked: return
	if river and river.active: sky_time.playtime+=dt
	shop.RiverLife.tick(shop,sky_time.playtime)
	shop.alerts.tick(self)
	if salon.panel.visible or (river and river.active): return
	# Accumulate raw screen pixels, independent of render scale and mouse
	# polling rate. Integrate once before calculating player movement.
	if nav.menu.visible or editor.visible or climate.visible or meter.visible:
		view_input.clear()
	elif orbit:
		var drag=view_input.consume(dt)
		if drag!=Vector2.ZERO:
			yaw-=drag.x
			tilt=clampf(tilt+drag.y,-.28,1.52)
			frame()
	else:
		view_input.turn_camera(cam,dt,1.52)
	if alt_return and not Input.is_key_pressed(KEY_ALT):
		alt_return=false
		if not orbit and not editor.visible and not climate.visible and not meter.visible and not nav.menu.visible: follow(true)
	refresh_previews(dt)
	greet_tanks(dt)
	hud_time-=dt
	if hud_time<=0.: direction_buttons()
	annex.tick(dt,feet)
	if folio: folio.tick(dt,not orbit and not editor.visible and feet.y>17. and feet.x>suite.left+21. and feet.z>suite.edge-11.)
	refresh_room(dt)
	if following and (editor.visible or climate.visible or meter.visible): follow(false)
	if editor.visible:
		get_parent().beams.hide()
		for lamp in lamps: lamp[1].hide()
		return
	const P=preload("res://preferences.gd")
	var v=Vector3(int(P.held(KEY_D))-int(P.held(KEY_A)),0,int(P.held(KEY_S))-int(P.held(KEY_W)))
	if not orbit:
		v.x+=int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT))
		v.z+=int(Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_UP))
		v=v.sign()
	if nav.menu.visible or (orbit and (climate.visible or meter.visible)): v=Vector3.ZERO
	if v.length_squared()>0 and orbit: toggle()
	if not orbit:
		var fast=preload("res://preferences.gd").held(KEY_SHIFT)
		if P.held(KEY_CTRL): fast=false
		move_player(v,fast,minf(.06,dt))
	if annex.shore.pools:
		annex.shore.pools.tick(dt,not orbit and not nav.menu.visible and not climate.visible and not meter.visible)
	if hud_time>0.: return
	hud_time=.12
	label.text=error if error else "#%d   ·   %s cm   |   %s   %s   ·   %s %s   %s %s   %s %s    ·    %s    ·    %s"%[shop.state.order.find(focus)+1,shop.gear.SIZE[focus],tr("环绕") if orbit else tr("行走"),P.movement(),P.key_name(KEY_CTRL),tr("下蹲"),P.key_name(KEY_SHIFT),tr("快跑"),P.key_name(KEY_SPACE),tr("跳跃"),tr("滚轮缩放"),tr("双击管理")]

func _input(e):
	if leaving or not built or locked: return
	if river and river.active:
		if e.is_action_pressed("ui_cancel"):
			river.close(false)
			get_viewport().set_input_as_handled()
		return
	if salon.panel.visible:
		if e.is_action_pressed("ui_cancel"):
			salon.close()
			get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and not editor.visible:
		if not orbit and e.keycode in [KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT] and not nav.menu.visible:
			get_viewport().set_input_as_handled()
			return
		if (climate.visible or meter.visible) and MouseLook.toggle_key(e):
			climate.hide()
			meter.hide()
			if not orbit: follow(true,true)
			get_viewport().set_input_as_handled()
			return
		if (not orbit or e.keycode in [KEY_G,KEY_R,nav.keys[5],nav.keys[9]]) and nav.shortcut(e):
			get_viewport().set_input_as_handled()
			return
	if nav.menu.visible: return
	if not orbit and not editor.visible and not climate.visible and not meter.visible:
		if e is InputEventKey and e.keycode==KEY_ALT and not e.echo:
			if e.pressed:
				alt_return=following
				follow(false)
			elif alt_return:
				alt_return=false
				follow(true)
			get_viewport().set_input_as_handled()
			return
		if MouseLook.toggle_key(e):
			follow(not following,true)
			get_viewport().set_input_as_handled()
			return
		if following and e is InputEventMouseMotion:
			view_input.sample(e.screen_relative*.003*cam.fov/65.)
			get_viewport().set_input_as_handled()
			return
	if not editor.visible and e is InputEventKey and e.keycode==preload("res://preferences.gd").keys.get(KEY_SPACE,KEY_SPACE):
		get_viewport().set_input_as_handled()

func _unhandled_input(e):
	if nav.menu.visible: return
	if salon.panel.visible or leaving or not built or locked: return
	if river and river.active:
		river.event(e)
		get_viewport().set_input_as_handled()
		return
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
	if not orbit and (climate.visible or meter.visible):return
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		view_input.sample(e.screen_relative*(.007 if orbit else .005))
	if not e is InputEventMouseButton or not e.pressed: return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		cam.fov=clampf(cam.fov+(4 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -4),15.,70.)
	if annex.shore.pools and not orbit and feet.x< -11. and feet.z>=137. and following:
		if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			annex.shore.pools.collect(e.button_index==MOUSE_BUTTON_RIGHT)
			get_viewport().set_input_as_handled()
			return
	if e.button_index==MOUSE_BUTTON_LEFT:
		var near=INF
		var hit=-1
		var ray=cam.project_ray_normal(e.position)
		if folio and not orbit and feet.y>18. and feet.x>suite.left+31. and e.double_click and folio.turn(cam.position,ray):
			get_viewport().set_input_as_handled()
			return
		for k in tanks:
			var half=tanks[k].scale*Vector3(4.2,1.95,1.5)
			var pt=AABB(centers[k]-half,2.*half).intersects_ray(centers[k]+editor.fixtures[k].basis.inverse()*(cam.position-centers[k]),editor.fixtures[k].basis.inverse()*ray)
			if pt!=null: pt=centers[k]+editor.fixtures[k].basis*(pt-centers[k])
			if pt!=null and pt.distance_to(cam.position)<near:
				hit=k
				near=pt.distance_to(cam.position)
		if in_nursery():
			if e.double_click and (ray.x>0. or ray.z<0.): visit_nursery()
			return
		if not orbit and feet.z>back_z() and feet.x> -11. and ray.z>0. and e.double_click:
			visit_ward()
			return
		if not orbit and feet.x< -11. and e.double_click and ray.y<-.001:
			var point=cam.position+ray*((annex.pond.position.y-cam.position.y)/ray.y)
			if point.distance_to(annex.pond.position)>18.: return
			destination="pond"
			back()
			return
		if not orbit and (feet.x< -11. or feet.z>back_z()): return
		if river and e.double_click and river.hit(cam.position,ray,near):
			river.open()
			get_viewport().set_input_as_handled()
			return
		if hit>=0:
			look(hit)
			if e.double_click: manage()
		elif e.double_click and orbit: manage()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		alt_return=false
		resume_look=false
		following=false
		MouseLook.reset()
	if what==NOTIFICATION_WM_CLOSE_REQUEST and not leaving and shop and is_instance_valid(shop):
		if built:
			shop.state.playtime=sky_time.playtime
			shop.state.saved_at=shop.now()
		shop.write_state(shop.state)

func back():
	if destination.is_empty(): focus=int(shop.state.tier)
	manage()

func manage():
	if leaving or not built or locked: return
	shop.state.playtime=sky_time.playtime
	shop.state.saved_at=shop.now()
	var temporary=not destination.is_empty()
	if not shop.write_state(shop.state) or (not temporary and not shop.switch_to(focus)):
		error="保存失败，原缸已保留"
		return
	if temporary:
		shop.room_return={"vista":shop.state.vista,"river":destination in ["river","river_in"],"focus":focus,"feet":feet,"camera":cam.transform,"fov":cam.fov,
			"orbit":orbit,"origin":origin,"radius":radius,"yaw":yaw,"tilt":tilt,
			"capture":following or alt_return or nav.return_to_look}
	follow(false)
	leaving=true
	if temporary or focus==int(shop.state.tier): park.call_deferred()
	else: shop.reload_view.call_deferred(destination)
