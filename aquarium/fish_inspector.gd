extends "res://equipment_inspector.gd"

const Models=preload("res://fish_models.gd")
var palette
var sexes=[]
var hold=Button.new()
var clock=0.
var center=0.
var base_height=1.

func inspect(shop,item,female):
	palette=item.duplicate(true)
	var title=tr(Models.title(item[0]))+("  ·  "+tr("精英") if item[8] else "")
	var body=build_panel(shop,title)
	body.get_child(0).size.x=334
	body.get_child(0).text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	for i in 2:
		var button=shop.btn(shop.put(body,Button.new(),352+84*i,3,80,40),["公鱼","母鱼"][i],change.bind(shop,i==1))
		sexes.append(button)
	shop.btn(shop.put(body,hold,522,3,100,40),"暂停",freeze)
	var backdrop=shop.put(body,ColorRect.new(),16,58,716,364)
	backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body.move_child(backdrop,stage.get_index())
	backdrop.material=ShaderMaterial.new()
	backdrop.material.shader=preload("res://showcase.gdshader")
	stage.material=CanvasItemMaterial.new()
	stage.material.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	view.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.environment=Environment.new()
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("dbf1ff")
	camera.environment.ambient_light_energy=.7
	for pair in [[Vector3(-49,-26,0),"fff1da",1.3],[Vector3(-22,148,0),"86e4ff",1.13]]:
		var lamp=DirectionalLight3D.new()
		view.add_child(lamp)
		lamp.rotation_degrees=pair[0]
		lamp.light_color=Color(pair[1])
		lamp.light_energy=pair[2]
	change(shop,female)
	popup_centered()

func freeze():
	model.set_process(not model.is_processing())
	hold.text="暂停" if model.is_processing() else "继续游动"

func change(shop,female):
	var playing=true
	if model:
		if female==model.female: return
		playing=model.is_processing()
		model.hide()
		model.queue_free()
	for i in 2: shop.paint(sexes[i],i==int(female))
	model=Models.make(palette[0])
	model.palette=palette.duplicate(true)
	model.female=female
	model.courting=true
	view.add_child(model)
	model.scale=Vector3.ONE*1.6/Models.span(model)
	center=.8-(.56 if "kind" in model else .53)*model.scale.x
	base_height=maxf(.965,model.tail.get_child(0).get_aabb().size.y*model.scale.x*1.3)
	if "kind" in model and (model.kind<14 or model.kind>=28):
		# A tall dorsal or a trailing anal fin can extend well beyond the tail.
		for fin in model.get_children():
			if fin is MeshInstance3D and fin.material_override is ShaderMaterial:
				var bounds=fin.get_aabb()
				var reach=maxf(absf(bounds.position.y),absf(bounds.end.y))*model.scale.x
				base_height=maxf(base_height,reach*2.+.19)
	Models.light_skin(model,Vector4(1.2,3.3,2.7,1.04),1.,Color("edf9ff"))
	pose()
	model._process(.016)
	model.set_process(playing)
	frame_model()

func _process(delta):
	if not visible or not model or not model.is_processing(): return
	clock+=minf(.05,delta)
	pose()

# A short swim against a gentle current. Let the same fish scripts as the tank
# articulate fins, delayed body bend and tail while the player controls the eye.
func pose():
	var dragon="flare" in model
	var rate=.63 if dragon else (1.25 if "kind" in model else 1.)
	var t=clock*rate
	var pulse=pow(.5+.5*sin(t*2.16-.7),3.)
	model.speed=(.06 if dragon else .18)+(.36 if dragon else .55)*pulse
	model.heading=.33*sin(t*1.18)+.095*sin(t*2.36)
	model.steering=rate*(.14*cos(t*1.18)+.07*cos(t*2.36))
	model.pitch=.055*cos(t*1.42)+.026*sin(t*2.75)
	model.position=Vector3(center*cos(model.heading)+.067*sin(2.16*t-2.35),.035*sin(t*1.42),-center*sin(model.heading))
	if dragon: model.flare=.12+.6*pulse
	elif not "kind" in model and not model.female: model.lean=.36*pow(.5+.5*sin(.87*t),5.)

func frame_model():
	camera.rotation=Vector3(angle.y,angle.x,0.)
	var vertical=absf(camera.basis.y.x)
	# Allow the wide tail to sweep above the midline at oblique angles.
	var clearance=base_height*absf(cos(angle.y))+1.56*vertical
	camera.size=maxf(maxf(clearance,base_height),.59+vertical*1.48)/zoom
	camera.position=camera.basis*Vector3(-offset.x*camera.size,offset.y*camera.size,4.)
