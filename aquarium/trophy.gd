extends RefCounted
const Art=preload("res://field_models.gd")
const Size=preload("res://measure.gd")

func record(records,e,page):
	var key=str(int(e.id))
	var best=records.get(key,{})
	var changed=false
	for metric in ["cm","grams"]:
		if not best.has(metric) or page[metric]>best[metric][metric]:
			best[metric]=page.duplicate()
			changed=true
	records[key]=best
	return changed

func hands(parent,fish,x,side):
	var y=-fish.profile(x) if fish.has_method("profile") else -.15
	# Palms cradle the ventral line. Fingers extend inwards below the fish.
	var p=Vector3(x,y-.042,.015)
	var wrist=p+Vector3(side*.104,-.065,.052)
	var elbow=wrist+Vector3(side*.38,-.43,.47)
	Art.bar(parent,elbow,wrist,.15,"204449",.082)
	Art.bar(parent,wrist.lerp(elbow,.13),wrist,.098,"367675",.089)
	Art.bar(parent,wrist.lerp(elbow,.05),wrist.lerp(elbow,.023),.094,"f1bd64")
	Art.bar(parent,wrist,p,.07,"df9d70",.063)
	var palm=Art.oval(parent,p,Vector3(.24,.117,.185),"f4b686")
	palm.rotation.z=-side*.13
	for i in 4:
		var root=p+Vector3(-side*.054,-.004,(i-1.5)*.043)
		var reach=[.135,.158,.146,.111][i]
		var tip=root+Vector3(-side*reach,.026+.011*sin(i),.012*(i-1))
		var mid=root.lerp(tip,.61)-Vector3.UP*.01
		Art.bar(parent,root,mid,.026,"efad7e",.022)
		Art.bar(parent,mid,tip,.022,"f7bb8a",.018)
		Art.oval(parent,tip,Vector3(.041,.036,.036),"ffca97")
	var base=p+Vector3(side*.045,.002,.064)
	var thumb=p+Vector3(-side*.078,.042,.099)
	Art.oval(parent,base,Vector3(.114,.077,.077),"edaa77")
	Art.bar(parent,base,thumb,.034,"f2b380",.024)
	Art.oval(parent,thumb,Vector3(.061,.049,.049),"ffc38c")
	Art.oval(parent,thumb+Vector3(.002,.008,.021),Vector3(.032,.023,.008),"ffdab1")

func capture(r,e):
	var shop=r.shop
	var view=SubViewport.new()
	view.size=Vector2i(1280,720)
	view.msaa_3d=Viewport.MSAA_2X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	r.add_child(view)
	var lens=Camera3D.new()
	view.add_child(lens)
	var z=r.cam.position.z
	var dz=-1 if z>0 else 1
	lens.position=Vector3(r.world.bend(z),1.18,z)
	lens.look_at(Vector3(r.world.bend(z+dz*8),-.22,z+dz*8))
	lens.environment=r.world.env.duplicate()
	lens.environment.background_mode=Environment.BG_SKY
	lens.environment.fog_density=.003
	lens.environment.tonemap_exposure=.68
	lens.fov=43
	var pose=Node3D.new()
	lens.add_child(pose)
	pose.position=Vector3(.104,.015,-.79)
	pose.scale=Vector3.ONE*.51
	var fish=shop.Models.make(shop.STOCK[int(e.id)][0])
	fish.palette=shop.family.palette(e)
	fish.female=e.female
	fish.courting=true
	pose.add_child(fish)
	fish.scale=Vector3.ONE
	fish.set_process(false)
	shop.Models.light_skin(fish,Vector4(.35,.78,.51,1.),shop.Models.saved_glow(shop.state))
	hands(pose,fish,-.36,-1)
	hands(pose,fish,.267,1)
	var mask=r.cam.cull_mask
	r.cam.set_cull_mask_value(19,false)
	for mesh in pose.find_children("*","MeshInstance3D",true,false):
		if mesh.material_override is StandardMaterial3D: mesh.material_override.roughness=.74
		mesh.layers=1<<18
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bar=shop.put(view,ColorRect.new(),0,630,1280,90)
	bar.color=Color("102f32dd")
	shop.caption(shop.put(bar,Label.new(),18,0,390,90),("精英  ·  " if e.get("elite",false) else "")+shop.STOCK[int(e.id)][0],32,"fff2c8")
	shop.caption(shop.put(bar,Label.new(),408,0,380,90),Size.label(e),30,"ffdb8b")
	shop.caption(shop.put(bar,Label.new(),804,0,456,90),r.region()+"   /   "+r.Logbook.stamp(),19,"fff8e6")
	await RenderingServer.frame_post_draw
	var image=view.get_texture().get_image()
	pose.hide()
	r.cam.cull_mask=mask
	view.queue_free()
	var folder=shop.diary.scraps
	var path=folder.path_join("catch_%s_%d.jpg"%[str(Time.get_unix_time_from_system()).replace(".","_"),Time.get_ticks_usec()])
	if image==null or image.is_empty() or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK or image.save_jpg(path,.92)!=OK: return ""
	var preview=TextureRect.new()
	preview.texture=ImageTexture.create_from_image(image)
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shop.put(r.ui,preview,256,110,640,360)
	var tween=preview.create_tween()
	tween.tween_interval(1.65)
	tween.tween_property(preview,"modulate:a",0.,.45)
	tween.tween_callback(preview.queue_free)
	return path
