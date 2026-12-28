extends Node3D

var panes := Node3D.new()
var plants := []
var amber:MeshInstance3D
var water := Node3D.new()


func box(parent, pos, dimensions, tint):
	var obj := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = dimensions
	obj.mesh = shape
	obj.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness=.83
	mat.metallic_specular=.16
	if mat.albedo_color.a < 1:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.material_override = mat
	parent.add_child(obj)
	return obj

var coast
var vista_id=-1
var planks=[]
var sky_panel
var sky_mat=ShaderMaterial.new()
var sun=DirectionalLight3D.new()
var env=Environment.new()
var beams=ColorRect.new()

var display_data={}
var sediment
signal portrait_ready
func _ready():
	if not has_node("/root/Preferences"): get_viewport().msaa_3d=Viewport.MSAA_4X
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0,4.48,12)
	camera.look_at(Vector3(0,1.7,0))
	camera.fov = 33

	add_child(sun)
	sun.rotation_degrees = Vector3(-48,-32,0)
	sun.light_color = Color("ffe3b1")
	sun.light_energy = 1.45
	sun.shadow_enabled = true

	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("ffe9b3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff4e7")
	env.ambient_light_energy = 0.64
	camera.environment = env
	# 店内窗格、木台和缸外盆栽
	add_child(panes)
	sky_panel=box(self,Vector3(0,3,-8),Vector3(42,15,.1),"ffffff")
	sky_mat.shader=preload("res://vista.gdshader")
	sky_panel.material_override=sky_mat
	sky_panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beams)
	beams.mouse_filter=Control.MOUSE_FILTER_IGNORE
	beams.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	beams.material=ShaderMaterial.new()
	beams.material.shader=preload("res://rays.gdshader")
	if not has_meta("portrait"): build_interior()
	if not display_data.is_empty():
		for part in get_children():
			if part is Node3D and part!=camera: part.hide()
		beams.hide()
	# 玻璃与水体分层
	box(self,Vector3.ZERO,Vector3(8.5,.16,3.1),"244544")
	box(self,Vector3(0,.11,0),Vector3(8.4,.08,3),"a7dcd4")
	for side in [-1,1]:
		pane(box(self,Vector3(side*4.18,2,0),Vector3(.04,3.8,3),"bdeae887"))
		box(self,Vector3(side*4.18,3.9,0),Vector3(.055,.055,3),"dbfffacf")
		for z in [-1.5,1.5]:
			box(self,Vector3(side*4.18,2,z),Vector3(.045,3.8,.045),"85ded89f")
		box(self,Vector3(0,3.9,side*1.5),Vector3(8.4,.046,.046),"befaf79f")
	pane(box(self,Vector3(0,2,1.5),Vector3(8.36,3.8,.012),"bdfaff03"))
	pane(box(self,Vector3(0,2,-1.505),Vector3(8.36,3.8,.012),"eaffff03"))
	add_child(water)
	var back = box(water,Vector3(0,1.78,-1.48),Vector3(8.34,3.28,.02),"ffffff")
	var fx := ShaderMaterial.new()
	fx.shader = Shader.new()
	fx.shader.code = """
shader_type spatial;
render_mode unshaded;
uniform bool blue=false;
uniform float daylight=1.;
uniform float yellow=0.;
uniform float murk = 0.0;
void fragment(){
	float p=UV.x*40.0+UV.y*7.0+sin(TIME*.55+UV.x*17.0);
	float rays=pow(.5+.5*sin(p+sin(p*2.3)),5.0);
	ALBEDO=mix(vec3(.092,.42,.34),vec3(.006,.062,.08),UV.y)+vec3(.13,.16,.082)*rays*(1.0-UV.y);
	ALBEDO*=.72+.28*cos((UV.x-.5)*4.8);
	if(blue){ALBEDO=mix(ALBEDO,vec3(.015,.13,.42),.66);}
	ALBEDO=mix(ALBEDO,vec3(.28,.27,.09),murk*.75);
	ALBEDO=mix(ALBEDO,vec3(.64,.38,.035)+.08*rays,1.-pow(1.-yellow,1.65));
	ALBEDO*=mix(vec3(.34,.42,.67),vec3(1.),daylight);
}
"""
	back.material_override = fx
	var sheet=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(8.32,2.96)
	plane.subdivide_width=120
	plane.subdivide_depth=46
	sheet.mesh=plane
	sheet.layers=2
	sheet.material_override=ShaderMaterial.new()
	sheet.material_override.shader=preload("res://shimmer.gdshader")
	sheet.position.y=3.42
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.add_child(sheet)
	box(water,Vector3(0,3.42,1.48),Vector3(8.32,.008,.012),"d8fff697")
	surface = water.get_children()
	pool = water.duplicate()
	var clear=box(water,Vector3(0,1.78,0),Vector3(8.3,3.28,2.944),"ffffff")
	clear.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clear.material_override=ShaderMaterial.new()
	clear.material_override.shader=preload("res://water_view.gdshader")
	clear.material_override.render_priority=-5
	clear.layers=2
	clear.name="ClearWater"
	amber=box(water,Vector3(0,1.78,1.46),Vector3(8.28,3.28,.002),"ffb74400")
	amber.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.material_override.render_priority=10
	pool.get_child(0).material_override=fx.duplicate()
	surface[1].material_override=surface[1].material_override.duplicate()
	add_child(pool)
	pool.hide()
	for x in [-1.39,1.39]:
		box(pool,Vector3(x,1.99,0),Vector3(.046,3.75,2.96),"b5efee88")
		box(pool,Vector3(x,2,1.48),Vector3(.028,3.76,.03),"f4fff9")
		box(pool,Vector3(x,3.87,0),Vector3(.056,.05,3),"eeeece")
	add_child(hose)
	hose.hide()
	for part in [[.065,4.8,2.4,"409d99"],[.106,.23,.115,"294e55"],[.113,.035,.24,"e8dca1"],[.11,.025,.04,"86e2cc"]]:
		var piece := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius=part[0]
		tube.bottom_radius=part[0]
		tube.height=part[1]
		piece.mesh=tube
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(part[3])
		piece.material_override=mat
		piece.position.y=part[2]
		hose.add_child(piece)
	if has_meta("staged"): await get_tree().process_frame
	equipment()
	if has_meta("staged"): await get_tree().process_frame
	var shop=preload("res://shop.gd").new()
	if not display_data.is_empty():
		shop.preview=true
		shop.state=display_data
	add_child(shop)
	sediment=shop.garden.terrain.material
	if has_meta("staged"): await shop.assembled
	if shop.preview:
		process_mode=Node.PROCESS_MODE_DISABLED
		for ui in find_children("*","CanvasLayer",true,false): ui.hide()
		beams.hide()
		for fish in shop.previews.values(): fish.process_mode=Node.PROCESS_MODE_INHERIT
		water.process_mode=Node.PROCESS_MODE_ALWAYS
		portrait_ready.emit()
		return
	var lens=preload("res://observe.gd").new()
	lens.shop=shop
	add_child(lens)
	if has_meta("staged"): await get_tree().process_frame
	var photo=preload("res://camera_roll.gd").new()
	photo.lens=lens
	add_child(photo)
	if has_meta("staged"): await get_tree().process_frame
	set_meta("assembled",true)

func build_interior():
	for x in range(-30,31,3):
		box(panes,Vector3(x,3,0),Vector3(.16,32,.2),"98522c")
	for y in range(-4,17,4):
		box(panes,Vector3(0,y,0),Vector3(60,.16,.2),"ad6836")
	for i in range(9):
		planks.append(preload("res://floor_finish.gd").finish(box(self,Vector3(0,-.19,i-4),Vector3(20,.35,.986),"ba8558")))
	box(self,Vector3(0,-2,0),Vector3(18,3.4,8),"784127")
	seed(27)
	for side in [-1,1]:
		var pot=Node3D.new()
		add_child(pot)
		plants.append(pot)
		box(pot,Vector3(0,.61,0),Vector3(1.4,1.22,1.4),"c56540")
		for i in 24:
			var leaf := MeshInstance3D.new()
			var height=randf_range(1.6,3.8)
			var width=randf_range(.22,.45)
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for j in 17:
				var t=j/16.
				for k in 7:
					var u=(k-3)/3.
					var radius=width*(.015+pow(sin(PI*t),.76))
					st.set_color(Color.WHITE*(.76+.19*t+.22*exp(-absf(u)*10.)))
					st.add_vertex(Vector3(u*radius,(t-.5)*height,.44*t*t+radius*(.24*u*u-.17*absf(u))+.05*sin(t*7.+i)*u))
					if j*k:
						var idx=j*7+k
						for v in [idx-8,idx-1,idx,idx,idx-7,idx-8]: st.add_index(v)
			st.generate_normals()
			leaf.mesh=st.commit()
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(["548738","8cab32","2c694b","c2d54d"][i%4])
			mat.roughness=.89
			mat.metallic_specular=.13
			mat.vertex_color_use_as_albedo=true
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			leaf.material_override = mat
			pot.add_child(leaf)
			leaf.rotation = Vector3(randf_range(-.32,.32),randf_range(-.5,.5),side*randf_range(-.65,.17))
			leaf.position = Vector3(0,1,0)+leaf.basis.y*height*.47

func room_size(length):
	var ratio=20.0/length
	panes.position=Vector3(.4,0,-5.0-2.0*ratio)
	panes.scale=Vector3.ONE*pow(ratio,.72)
	for i in plants.size():
		var pot=plants[i]
		pot.scale=Vector3.ONE*ratio
		pot.position=Vector3((2*i-1)*(5.42+.53*ratio),0,.35-1.35*ratio)

var pool: Node3D
var hose := Node3D.new()
var surface: Array

func water_height(fraction):
	var depth = 3.28*fraction
	surface[1].material_override.set_shader_parameter("fill",smoothstep(.13,1.,fraction))
	water.get_node("ClearWater").scale.y=fraction
	water.get_node("ClearWater").position.y=.14+depth*.5
	amber.scale.y=fraction
	amber.position.y=.14+depth*.5
	surface[0].scale.y=fraction
	surface[0].position.y=.14+depth*.5
	for i in range(1,surface.size()):
		surface[i].position.y=.14+depth+(.025 if i>=3 else 0.0)


var refill := Node3D.new()
var bottle := Node3D.new()
var drops := []

func equipment():
	add_child(refill)
	add_child(bottle)
	refill.hide()
	bottle.hide()
	box(refill,Vector3(0,2.4,0),Vector3(.16,4.8,.16),"4279c5")
	box(refill,Vector3(0,.1,0),Vector3(.24,.2,.24),"d9eff9")
	box(refill,Vector3(0,.23,0),Vector3(.22,.06,.22),"285491")
	box(bottle,Vector3.ZERO,Vector3(.63,.82,.32),"ffd21c")
	box(bottle,Vector3(0,.43,0),Vector3(.48,.1,.29),"ffcc09")
	box(bottle,Vector3(0,.55,0),Vector3(.23,.2,.22),"ffb812")
	box(bottle,Vector3(0,.66,0),Vector3(.155,.05,.15),"ffe778")
	box(bottle,Vector3(0,0,.166),Vector3(.585,.44,.018),"204c99")
	var label=Label3D.new()
	bottle.add_child(label)
	label.text="Fefra"
	label.font_size=68
	label.pixel_size=.0032
	label.position=Vector3(0,0,.18)
	label.outline_size=4
	label.modulate=Color("fffae4")
	for i in 3:
		var drop=MeshInstance3D.new()
		var mesh=SphereMesh.new()
		mesh.radial_segments=8
		drop.mesh=mesh
		drop.scale=Vector3(.084,.073,.084)
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color("3185df")
		drop.material_override=mat
		add_child(drop)
		drop.hide()
		drops.append(drop)

var last_drop=-1
func exchange(t):
	if t<8.: last_drop=-1
	hose.visible=t<7.4
	hose.position.y=5.7-4.93*(smoothstep(0.,1.4,t)-smoothstep(6.,7.4,t))
	bottle.visible=t>=7.4 and t<11.8
	bottle.position=Vector3(.55,5.7-2.05*(smoothstep(7.4,8.4,t)-smoothstep(10.9,11.8,t)),.6)
	bottle.rotation.z=2.17*(smoothstep(8.4,9.1,t)-smoothstep(10.2,10.9,t))
	for i in 3:
		var a=(t-9.1-i*.29)/.49
		drops[i].visible=a>=0 and a<1
		if a>=1. and i>last_drop and t<11.8:
			last_drop=i
			preload("res://splash.gd").at(self,Vector3(drops[i].position.x,surface[1].position.y+.022,.6),.44)
		var start=bottle.position+bottle.basis.y*.69
		drops[i].position=start.lerp(Vector3(start.x,surface[1].position.y,start.z),clampf(a,0.,1.)**2)
	refill.visible=t>=11.8 and t<19.8
	refill.position=Vector3(1.86,5.7-3.82*(smoothstep(11.8,13.2,t)-smoothstep(18.4,19.8,t)),-.28)

func illuminate(s,in_gallery=false):
	var phase=fmod(s.playtime,1200.)
	var light=smoothstep(0.,12.,phase)*(1.-smoothstep(708.,720.,phase))
	var glow=maxf(1.-smoothstep(0.,22.,minf(phase,1200.-phase)),1.-smoothstep(0.,20.,absf(phase-716.)))
	var morning=smoothstep(0.,5.,phase)*(1.-smoothstep(96.,120.,phase))
	var rain=preload("res://climate.gd").rain(s)
	if not in_gallery and display_data.is_empty():
		if vista_id!=int(s.vista):
			vista_id=int(s.vista)
			if coast:
				coast.hide()
				coast.queue_free()
				coast=null
			sky_panel.visible=vista_id==0
			panes.visible=vista_id==0
			for plank in planks: plank.material_override.next_pass=null
			if vista_id!=0:
				coast=outlook(vista_id,self,20.,s.cloud_seed,planks)
		if coast: coast.tide(phase,light,glow,rain)
	sky_mat.set_shader_parameter("rainfall",rain)
	sky_mat.set_shader_parameter("lightness",light)
	sky_mat.set_shader_parameter("dusk",glow)
	sky_mat.set_shader_parameter("sun_x",-7.4+14.8*(phase/720. if phase<720. else 1.-(phase-720.)/480.))
	sky_mat.set_shader_parameter("vista",int(s.vista))
	sky_mat.set_shader_parameter("motion",s.playtime)
	sky_mat.set_shader_parameter("seed_offset",s.cloud_seed)
	sun.light_color=Color("94abff").lerp(Color("ffeac6"),light).lerp(Color("ff9658"),glow*.83)
	sun.light_energy=.24+1.21*light
	sun.rotation_degrees=Vector3(-31.-25.*light,-32.*cos(PI*(phase/720. if phase<720. else 1.+(phase-720.)/480.)),0)
	env.ambient_light_color=Color("9caeed").lerp(Color("fff4e7"),light)
	env.ambient_light_energy=.28+.31*light
	env.adjustment_enabled=true
	env.adjustment_saturation=1.1
	var brightness=preload("res://climate.gd").intensity(s) if s.devices[2] else 0.
	surface[0].material_override.set_shader_parameter("daylight",maxf(.72*brightness,light))
	surface[1].material_override.set_shader_parameter("sun",.27+.73*maxf(light,brightness))
	if sediment: sediment.set_shader_parameter("sun",maxf(light*.8,brightness))
	var roam=in_gallery and int(s.vista)==3
	beams.material.set_shader_parameter("roaming",roam)
	if roam:
		var eye=get_viewport().get_camera_3d()
		var direction=Vector3(sky_mat.get_shader_parameter("sun_x")*.8,4.+light*2.,-13.).normalized()
		var facing=-eye.global_basis.z.dot(direction)
		var source=Vector2(.5,-.25)
		if facing>.015:
			source=eye.unproject_position(eye.global_position+direction*40.)/get_viewport().get_visible_rect().size
		beams.material.set_shader_parameter("source",source)
		beams.material.set_shader_parameter("facing",facing)
		morning=light*(1.-rain*.88)
	elif in_gallery: morning=0.
	beams.visible=morning>0. and display_data.is_empty()
	beams.material.set_shader_parameter("intensity",morning)
	beams.material.set_shader_parameter("motion",s.playtime)
func pane(mesh):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://glass.gdshader")
	mat.render_priority=6
	mesh.material_override=mat

func outlook(id,host,span,seed_value,surfaces,terrace=false):
	var scene
	if id==2: scene=preload("res://coast.gd").new()
	else:
		scene=preload("res://inland.gd").new()
		scene.forest=id==3
		scene.receivers=surfaces
	scene.terrace=terrace
	host.add_child(scene)
	scene.install(span,seed_value)
	return scene
