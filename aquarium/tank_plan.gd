extends Node

# One transient world at a time. Buttons share the finished image, never a live tank.
static var cache={}
var pending=[]
var busy=false

func insert(button,tank,x,y,w,h):
	var shop=get_parent()
	var frame=shop.put(button,Panel.new(),x,y,w,h)
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var border=shop.style("163d40","81ada0",7)
	border.shadow_size=0
	frame.add_theme_stylebox_override("panel",border)
	var photo=shop.put(frame,TextureRect.new(),3,2,w-6,h-4)
	photo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var tier=int(tank.tier)
	var key=signature(tank)
	if cache.has(tier):
		photo.texture=cache[tier][1]
		if cache[tier][0]==key: return
	if DisplayServer.get_name()!="headless":
		pending.append([tier,key,photo])
		if not busy:
			busy=true
			render_next.call_deferred()

func signature(tank):
	var details=[]
	for field in ["decor","sand","strata","wet","devices","extras","back_removed","mounts","concealed","hide_gear","filter_type","diffuser","gas_rate","gas_auto","daily_feed","lamp_type","programs","lid","ato","dividers"]:
		details.append(tank.get(field))
	details.append(roundi(tank.get("level",1.)*100.))
	for mass in tank.get("film",{}).get("mass",[]): details.append(roundi(mass*10.))
	var now=get_parent().now()
	for entry in tank.get("decor",[]):
		if entry.get("ready",0)>now:
			details.append(floori(now/60.))
			break
	for fish in tank.owned:
		if fish.inside: details.append([fish.get("uid"),fish.id,fish.get("female"),fish.get("palette")])
	# Racks cross a JSON save/load boundary when leaving the room.
	return hash(JSON.stringify(details))

func photograph(tank,tier,key):
	var view=SubViewport.new()
	view.size=Vector2i(496,224)
	view.gui_disable_input=true
	view.msaa_3d=Viewport.MSAA_2X
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	view.own_world_3d=tank==null
	add_child(view)
	var cam
	if tank==null:
		# An unseen rack (e.g. entering quarantine directly) needs an isolated copy.
		tank=load("res://Main.tscn").instantiate()
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		tank.process_mode=Node.PROCESS_MODE_DISABLED
		tank.set_meta("portrait",true)
		tank.set_meta("staged",true)
		tank.display_data=get_parent().snapshot(tier)
		tank.display_data.racks={}
		view.add_child(tank)
		await tank.portrait_ready
		if not is_inside_tree(): return
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
		tank.sun.show()
		tank.sun.shadow_enabled=false
		cam=tank.get_child(0)
	else:
		# Use the already rendered models. Clip the surrounding room and other tanks.
		view.world_3d=tank.get_world_3d()
		cam=Camera3D.new()
		view.add_child(cam)
	var scale3=tank.global_basis.get_scale()
	var distance=32.*maxf(scale3.x,scale3.y)
	cam.basis=tank.global_basis.orthonormalized()
	cam.position=tank.to_global(Vector3(0,2.05,0))+cam.basis.z*distance
	cam.near=distance-2.25*scale3.z
	cam.far=distance+2.25*scale3.z
	cam.fov=8.3
	cam.environment=tank.env.duplicate()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("29595c")
	cam.environment.ambient_light_energy=maxf(.68,cam.environment.ambient_light_energy)
	cam.make_current()
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var image=view.get_texture().get_image()
	view.queue_free()
	if image and not image.is_empty():
		image.generate_mipmaps()
		cache[tier]=[key,ImageTexture.create_from_image(image)]

func capture_room(room):
	if DisplayServer.get_name()=="headless": return
	var shop=get_parent()
	for tier in shop.state.order:
		await get_tree().process_frame
		if not is_instance_valid(room) or room.leaving or not room.is_inside_tree(): return
		var data=shop.state if tier==shop.state.tier else shop.state.racks[str(tier)]
		var key=signature(data)
		if cache.has(tier) and cache[tier][0]==key: continue
		await photograph(room.tanks[tier],tier,key)

func render_next():
	var shop=get_parent()
	while not pending.is_empty():
		var job=pending.pop_front()
		var tier=job[0]
		if not is_instance_valid(job[2]) or not job[2].is_visible_in_tree(): continue
		if not cache.has(tier) or cache[tier][0]!=job[1]:
			var live=tier==shop.state.tier and not shop.viewing and not shop.walking
			await photograph(shop.get_parent() if live else null,tier,job[1])
			if not is_inside_tree(): return
			await get_tree().process_frame
		if is_instance_valid(job[2]) and cache.has(tier):
			job[2].texture=cache[tier][1]
	busy=false
