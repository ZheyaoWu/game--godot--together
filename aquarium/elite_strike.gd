extends Control
const Art=preload("res://field_models.gd")
var camera=Camera3D.new()
var fish
var bait=Node3D.new()
var throat
var left
var right
var elapsed=0.
var anchor

func build(r,e):
	var shop=r.shop
	var palette=shop.family.palette(e)
	var water=ColorRect.new()
	shop.put(self,water,0,0,1152,648)
	water.material=ShaderMaterial.new()
	water.material.shader=preload("res://strike.gdshader")
	var view=SubViewport.new()
	view.size=Vector2i(1360,765)
	view.own_world_3d=true
	view.transparent_bg=true
	view.msaa_3d=Viewport.MSAA_4X
	add_child(view)
	var image=TextureRect.new()
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.texture=view.get_texture()
	shop.put(self,image,0,0,1152,648)
	view.add_child(camera)
	camera.environment=Environment.new()
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color("c0ecff")
	camera.environment.ambient_light_energy=.94
	camera.near=.02
	camera.fov=39.
	var sun=DirectionalLight3D.new()
	view.add_child(sun)
	sun.rotation_degrees=Vector3(-41,-26,0)
	sun.light_color=Color("fff2c3")
	sun.light_energy=1.62
	var rim=DirectionalLight3D.new()
	view.add_child(rim)
	rim.rotation_degrees=Vector3(-24,159,0)
	rim.light_color=Color("84e8ff")
	rim.light_energy=2.45
	fish=shop.Models.make(palette[0])
	fish.palette=palette
	fish.female=e.female
	fish.courting=true
	view.add_child(fish)
	fish.scale=Vector3.ONE
	fish.set_process(false)
	throat=Node3D.new()
	fish.add_child(throat)
	var funnel=SurfaceTool.new()
	funnel.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 40:
		for ring in 3:
			for v in [0,1,2,1,3,2]:
				var a=TAU*(i+v%2)/40.
				var u=(ring+(v>>1))/3.
				var tint=Color("240f18").lerp(Color("ae493f"),u*u*u)
				funnel.set_color(tint)
				funnel.add_vertex(Vector3(-.063*(1.-u*u),cos(a)*u,sin(a)*u))
	var inside=MeshInstance3D.new()
	inside.mesh=funnel.commit()
	var skin=StandardMaterial3D.new()
	skin.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.vertex_color_use_as_albedo=true
	skin.cull_mode=BaseMaterial3D.CULL_DISABLED
	inside.material_override=skin
	throat.add_child(inside)
	var rim_lip=Art.hoop(throat,Vector3.ZERO,1.,.076,"e2955c" if e.id==33 else "99baca")
	rim_lip.rotation.z=PI*.5
	rim_lip.scale.y=.057
	if not fish.has_method("gulp"): fish.jaw.get_child(0).scale=Vector3(.097,.014,.044)
	for lip in fish.lips: lip.hide()
	anchor=Vector3(.545,fish.jaw.position.y,0)
	view.add_child(bait)
	Art.bait(bait,r.fishing.mode==2,r.fishing.bait)
	Art.bar(bait,Vector3(.03,0,0),Vector3(.36,1.,0),.0016,"bae2df")
	for y in [0,596]:
		var strip=shop.put(self,ColorRect.new(),0,y,1152,52)
		strip.color=Color("041721")
		var edge=shop.put(self,ColorRect.new(),0,51 if y==0 else 596,1152,1)
		edge.color=Color("dfbf70")
	left=shop.put(self,Panel.new(),-340,79,325,131)
	right=shop.put(self,Panel.new(),1152,437,350,121)
	for b in [left,right]:
		b.add_theme_stylebox_override("panel",shop.style("082438ea","f7c56f",12))
	var portrait=preload("res://portrait.gd").new()
	portrait.palette=palette
	portrait.female=e.female
	shop.put(left,portrait,38,1,278,130)
	shop.caption(shop.put(right,Label.new(),0,6,313,35),"◆   偶 遇 精 英   ◆",21,"ffcc65")
	shop.caption(shop.put(right,Label.new(),0,40,313,47),palette[0],32,"fff6dc")
	shop.caption(shop.put(right,Label.new(),0,86,313,26),r.Logbook.TAXA.get(e.id,""),14,"9de9e8")
	shop.caption(shop.put(self,Label.new(),0,4,1152,42),"寻 鱼 之 旅      /      "+r.region(),17,"e7cc92")
	shop.caption(shop.put(self,Label.new(),0,599,1152,44),"等它咬住   ·   特写结束后按左键提竿",18,"fff2cb")
	tick(0.)

func tick(dt):
	elapsed+=dt
	var t=elapsed
	var enter=smoothstep(.06,.49,t)
	var exit=smoothstep(2.04,2.34,t)
	left.position.x=lerpf(-350.,-21.,enter-exit)
	right.position.x=lerpf(1160.,833.,smoothstep(.25,.65,t)-exit)
	var open=smoothstep(.68,1.38,t)*(1.-smoothstep(1.61,1.82,t))
	var strike=smoothstep(1.34,1.74,t)
	var approach=smoothstep(0.,.92,t)
	fish.position=Vector3(-1.15+1.01*approach+.195*strike-.085*exit,.024*sin(t*3.1),0.)
	fish.heading=-.27-.41*approach+.25*exit
	fish.pitch=.074*sin(t*4.)+.13*exit
	fish.speed=.42+2.*(1.-approach)+1.35*exit
	fish._process(dt*(.93-.75*approach+.64*exit))
	fish.jaw.rotation.z=(-.34 if fish.has_method("gulp") else -.61)*open
	if fish.has_method("gulp"): fish.gape_pose(open)
	throat.visible=open>.05 and not fish.has_method("gulp")
	throat.position=Vector3(.55,fish.jaw.position.y-.009*open,0.)
	throat.scale=Vector3(1.,.012+.04*open,.00768+.03*open)
	for skin in fish.skins: skin.set_shader_parameter("gape",open)
	bait.position=fish.position+fish.basis*anchor+Vector3(.98*(1.-approach)+.145*(1.-strike),.017*sin(t*5.),0)
	bait.scale=Vector3.ONE*(.91-.39*strike)
	bait.rotation.z=-.18+.26*sin(t*3.5)-.62*strike
	var close=smoothstep(.25,1.5,t)-exit*.71
	var focus=lerpf(-.054,.43,close)
	camera.position=Vector3(focus,.0,lerpf(2.41,1.08,close))
	camera.rotation.z=.045*sin(t*2.2)
	return t>=2.36
