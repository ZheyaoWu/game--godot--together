extends RefCounted
var r
var wear
var lamp=SpotLight3D.new()
var label=Label.new()
var breath=28.
var capacity=0.
var air=0.
var return_up=false
var clarity=9.
var effort=0.
var stream=Vector3.ZERO
var warned=false

func setup(host):
	r=host
	wear=r.shop.state.outfit.wear
	preload("res://field_models.gd").kit(r.walker,wear,false)
	capacity=[0.,96.,144.,180.][wear[1]]
	air=capacity
	r.cam.add_child(lamp)
	lamp.position=Vector3(.14,.05,-.16)
	lamp.spot_angle=28.
	lamp.spot_range=[1.,4.,7.,11.][wear[3]]
	lamp.light_energy=[0.,3.,5.,7.][wear[3]]
	lamp.light_color=Color("ffefce")
	lamp.hide()
	r.shop.caption(r.shop.put(r.ui,label,22,74,460,37),"",15,"eafff1")
	label.add_theme_stylebox_override("normal",r.shop.style("0d363ad9","5fa896"))
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE

func light():
	if not wear[3]:
		r.say("在野采装备室装上潜水灯，再按 L 开灯")
		return
	lamp.visible=not lamp.visible

func drift(p,heading,dt):
	stream=r.world.current(p)
	effort=heading.length()*(.16+maxf(0.,-heading.dot(stream))*.56+(.55 if r.fast else 0.))
	return stream*dt*.56 if r.world.submerged else Vector3.ZERO

func tick(dt):
	var wet=r.world.submerged
	var depth=maxf(0.,-r.cam.position.y)
	if wet:
		var use=dt*(1.+depth*.1)*(1.+effort)
		if air>0.:
			air=maxf(0.,air-use)
			if air<=capacity*.18 and not warned:
				r.say("气瓶接近保留量，准备上浮")
				warned=true
			if air<=0.: return_up=true
		else:
			breath=maxf(0.,breath-use)
			if breath<=0.: return_up=true
	else:
		breath=minf(28.,breath+dt*7.)
		if r.cam.position.y>.09 and breath>=24.: return_up=false
	var power=exp(-depth*(.21 if r.local else .36))
	var fog=(.113 if r.local else .208)*(1.+depth*.16)*[1.23,1.06,1.,1.][wear[0]]
	clarity=1.32/fog
	if wet:
		r.world.env.fog_density=fog
		r.world.env.ambient_light_energy=.68*power
		r.world.sun.light_energy=1.10*power
	else:
		r.world.sun.light_energy=1.10
	var gas=("供气 %d%%"%ceili(air*100./capacity)) if air>0. else ("呼吸 %d%%"%ceili(breath*100./28.))
	label.text=gas+("  ·  自动上浮换气" if return_up else "  ·  气瓶已空" if capacity and not air else "")
	if wet and wear[0]>=2: label.text+="  ·  视距约 %.1f m"%clarity
	if wet and wear[0]>=3: label.text+="  ·  流速 %.1f m/s"%stream.length()
	if lamp.visible: label.text+="  ·  灯亮"
	label.modulate=Color("ffb78b") if return_up or (not air and breath<7.) else Color.WHITE
	label.visible=wet or return_up or breath<28. or lamp.visible or capacity>0.
