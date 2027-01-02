extends Node3D

const FULL_DEPTH=3.60
const SURFACE_Y=.14+FULL_DEPTH
var optics=[]
var panes=[]
var pane_size=Vector3.ZERO
# Nearest visual references: ADA Cube Garden and UNS standard tanks.
const GLASS_MM={20:5.,40:5.,60:6.,80:8.,120:12.,180:15.,250:19.}
var optical_key=[]
var plants := []
const Sill=preload("res://sill.gd")
var light_preview=-1
var wind_preview=-1
var wind_strength=0.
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
var sun=DirectionalLight3D.new()
var tank_sun_specular=sun.light_specular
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
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance=42.
	sun.directional_shadow_split_1=.39
	if display_data.is_empty(): sun.add_to_group("aquarium_sun")

	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("ffe9b3")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff4e7")
	env.ambient_light_energy = 0.64
	camera.environment = env
	add_child(beams)
	beams.mouse_filter=Control.MOUSE_FILTER_IGNORE
	beams.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	beams.material=ShaderMaterial.new()
	beams.material.shader=preload("res://rays.gdshader")
	if display_data.is_empty() and not has_meta("portrait"): build_interior()
	if not display_data.is_empty():
		for part in get_children():
			if part is Node3D and part!=camera: part.hide()
		beams.hide()
	# 玻璃与水体分层
	box(self,Vector3.ZERO,Vector3(8.5,.16,3.1),"244544")
	box(self,Vector3(0,.11,0),Vector3(8.4,.08,3),"a7dcd4")
	for side in [-1,1]:
		pane(box(self,Vector3(side*4.18,2,0),Vector3(.04,3.8,3),"bdeae887"))
		pane(box(self,Vector3(0,2,1.5*side),Vector3(8.36,3.8,.012),"bdfaff03"))
	size_glass(Vector3(.2,.16,.14))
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
	if(blue){
		float sky=pow(1.-UV.y,1.8)*(.68+.32*cos((UV.x-.5)*5.));
		ALBEDO=mix(vec3(.002,.012,.019),vec3(.065,.252,.38),sky);
		float sheen=pow(max(0.,sin(9.*UV.x+2.4*UV.y+.16*sin(TIME*.37))),8.);
		float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))))-.5;
		ALBEDO+=vec3(.012,.021,.028)*(rays+.42*sheen)*sky;
		ALBEDO*=.94+.08*grain+.07*sin(3.14*UV.y);
	}
	ALBEDO=mix(ALBEDO,vec3(.28,.27,.09),murk*.75);
	ALBEDO=mix(ALBEDO,vec3(.64,.38,.035)+.08*rays,1.-pow(1.-yellow,1.65));
	ALBEDO*=mix(vec3(.34,.42,.67),vec3(1.),daylight);
}
"""
	back.material_override = fx
	var sheet=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(8.32,2.96)
	plane.subdivide_width=196
	plane.subdivide_depth=78
	sheet.mesh=plane
	sheet.layers=2
	sheet.material_override=ShaderMaterial.new()
	sheet.material_override.shader=preload("res://shimmer.gdshader")
	sheet.position.y=SURFACE_Y
	sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.add_child(sheet)

	surface = water.get_children()
	pool = water.duplicate()
	# Nursery retains its original waterline and divider heights.
	pool.get_child(1).position.y=3.42
	var clear=box(water,Vector3(0,1.94,0),Vector3(8.3,FULL_DEPTH,2.944),"ffffff")
	clear.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clear.material_override=ShaderMaterial.new()
	clear.material_override.shader=preload("res://water_view.gdshader")
	clear.material_override.render_priority=-5
	clear.layers=2
	clear.name="ClearWater"
	amber=box(water,Vector3(0,1.94,1.46),Vector3(8.28,FULL_DEPTH,.002),"ffb74400")
	amber.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.material_override.render_priority=10
	pool.get_child(0).material_override=fx.duplicate()
	surface[1].material_override=surface[1].material_override.duplicate()
	optics.append(surface[1].material_override)
	back.mesh=back.mesh.duplicate()
	back.mesh.size.y=FULL_DEPTH
	back.position.y=.14+FULL_DEPTH*.5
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
	if has_meta("staged"): await shop.assembled
	sediment=shop.garden.terrain.material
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
	shop.drawer.setup(shop,lens,photo)
	if has_meta("staged"): await get_tree().process_frame
	set_meta("assembled",true)

func build_interior():
	for i in range(9):
		planks.append(preload("res://floor_finish.gd").finish(box(self,Vector3(0,-.19,i-4),Vector3(20,.35,.986),"ba8558")))
	box(self,Vector3(0,-2,0),Vector3(18,3.4,8),"784127")
	for side in 2:
		var pot=Node3D.new()
		add_child(pot)
		plants.append(pot)

func room_size(length,options={}):
	var ratio=20.0/length
	for i in plants.size():
		var pot=plants[i]
		Sill.apply(pot,options,i)
		pot.scale=Vector3.ONE*ratio
		var p=Sill.location(Sill.options(options).sides[i],i,ratio)
		pot.position=Vector3(p.x,-.013,p.y)

var pool: Node3D
var hose := Node3D.new()
var surface: Array

func water_height(fraction):
	var depth = FULL_DEPTH*fraction
	for mat in optics: mat.set_shader_parameter("water_y",.14+depth)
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
	var morning=smoothstep(0.,22.,phase)*(1.-smoothstep(52.,143.,phase))
	var main_view=not in_gallery and display_data.is_empty()
	var tone=light_preview if light_preview>=0 else int(s.get("sill",{}).get("tone",1))
	tone=clampi(tone,0,2)
	var rain=preload("res://climate.gd").rain(s)
	if not in_gallery and display_data.is_empty():
		if vista_id!=int(s.vista):
			vista_id=int(s.vista)
			if coast:
				coast.hide()
				coast.queue_free()
				coast=null
			for plank in planks: plank.material_override.next_pass=null
			coast=outlook(vista_id,self,20.,s.cloud_seed,planks)
		if coast: coast.tide(phase,light,glow,rain)
	sun.light_color=Color("94abff").lerp(Color("ffeac6"),light).lerp(Color("ff9658"),glow*.83)
	sun.light_energy=.24+1.21*light
	sun.rotation_degrees=Vector3(-31.-25.*light,-32.*cos(PI*(phase/720. if phase<720. else 1.+(phase-720.)/480.)),0)
	env.ambient_light_color=Color("9caeed").lerp(Color("fff4e7"),light)
	env.ambient_light_energy=.28+.31*light
	env.adjustment_enabled=true
	env.adjustment_saturation=.94 if in_gallery else .97
	if main_view:
		var open=bool(wind_preview) if wind_preview>=0 else s.get("window_ajar",false)
		wind_strength=move_toward(wind_strength,1. if open else 0.,get_process_delta_time()*.91)
		if coast: coast.breeze(smoothstep(0.,1.,wind_strength))
		for plant in plants: Sill.breeze(plant,smoothstep(0.,1.,wind_strength))
		# Diffuse fill preserves detail in shaded foliage. Lamp and biology
		# still use their actual programme, independent of this viewing preset.
		sun.shadow_blur=1.65
		sun.light_energy-=light*([.38,.29,.18][tone]+.38*rain)
		sun.light_color=sun.light_color.lerp(Color("fff5ea") if tone!=2 else Color("ffdeb3"),.56*light)
		env.ambient_light_energy-=light*(.159-.121*rain)
		env.ambient_light_color=env.ambient_light_color.lerp(Color("e4f2ff"),light*.66)
		morning*=[0.,.79,1.36][tone]*(1.-.95*rain)
		if get_viewport().get_camera_3d()!=get_child(0): morning=0.
	var brightness=preload("res://climate.gd").intensity(s) if s.devices[2] else 0.
	surface[0].material_override.set_shader_parameter("daylight",maxf(.72*brightness,light))

	if sediment: sediment.set_shader_parameter("sun",maxf(light*.8,brightness))
	# The window faces -Z. Use the full room depth for the shadow cascade.
	var quality=get_viewport().get_meta("lighting_quality",get_viewport().msaa_3d!=Viewport.MSAA_DISABLED)
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.01 if in_gallery else .97
	env.tonemap_white=5.
	# A reflected depth discontinuity under the cursor can light up both
	# the foreground bench and distant floor. Use local lights only.
	env.ssr_enabled=false
	env.ssao_enabled=quality and (main_view or in_gallery)
	env.ssao_radius=1.14 if in_gallery else .17
	env.ssao_intensity=1.92 if in_gallery else 1.47
	env.ssao_power=1.24
	env.ssao_light_affect=.38
	sun.shadow_enabled=quality
	sun.directional_shadow_max_distance=87. if in_gallery else 42.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if in_gallery else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1=.15 if in_gallery else .39
	sun.light_angular_distance=1.38 if in_gallery and quality else 0.
	# The shared sun skims polished floors in the walkable rooms. Soften
	# only its specular lobe, and restore the tank view on leaving the room.
	sun.light_specular=.14 if in_gallery else tank_sun_specular
	if in_gallery:
		sun.shadow_blur=2.1
		sun.rotation_degrees=Vector3(-12.-20.*sin(PI*minf(1.,phase/720.)),180.+43.*cos(PI*minf(1.,phase/720.)),0)
		sun.light_energy=(.065+1.96*light)*(1.-.84*rain)*(1. if quality else .28)
		sun.light_color=Color("b2ceff").lerp(Color("fff4de"),light).lerp(Color("ffad70"),glow)
		env.ambient_light_color=Color("a4b7d5").lerp(Color("d5e2f3"),light)
		env.ambient_light_energy=.118+light*(.227+.056*rain)
	var roam=in_gallery and int(s.vista)==3
	beams.material.set_shader_parameter("roaming",roam)
	if roam:
		var eye=get_viewport().get_camera_3d()
		var sun_x=-7.4+14.8*(phase/720. if phase<720. else 1.-(phase-720.)/480.)
		var direction=Vector3(sun_x*.8,4.+light*2.,-13.).normalized()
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
	return Vector4(phase,light,glow,rain)

func pane(mesh):
	panes.append(mesh)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://glass.gdshader")
	mat.render_priority=6
	mat.set_shader_parameter("pane_center",mesh.position)
	optics.append(mat)
	mesh.material_override=mat

# Rounded, polished cuts. Duplicate each facet's UV seam while sharing its
# analytic edge normals with the neighbouring face. No change to tank volume.
static var glass_profiles={}
static func polished(dim):
	if glass_profiles.has(dim):return glass_profiles[dim]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_size=dim*.5
	var r=minf(.009,dim[dim.min_axis_index()]*.19)
	var inside=half_size-Vector3.ONE*r
	for j in 3:
		var u=(j+1)%3
		var v=(j+2)%3
		for side in [-1.,1.]:
			var start=j*72+(36 if side>0 else 0)
			for y in 6:
				for x in 6:
					var p=Vector3.ZERO
					p[j]=side*half_size[j]
					p[u]=signf(x-2.5)*(inside[u]+r*floorf(absf(x-2.5))*.5)
					p[v]=signf(y-2.5)*(inside[v]+r*floorf(absf(y-2.5))*.5)
					var closest=p.clamp(-inside,inside)
					var n=(p-closest).normalized()
					st.set_uv(Vector2(.5+p[u]/dim[u],.5+p[v]/dim[v]))
					st.set_normal(n)
					st.add_vertex(closest+n*r)
					if x*y:
						var k=start+y*6+x
						for offset in ([-7,-1,0,-7,0,-6] if side>0 else [-7,0,-1,-7,-6,0]):
							st.add_index(k+offset)
	var mesh=st.commit()
	glass_profiles[dim]=mesh
	return mesh

func size_glass(sizes):
	if sizes==pane_size: return
	pane_size=sizes
	var mm=GLASS_MM.get(roundi(sizes.x*100.),10.)
	# Keep the existing inner water/collision envelope, compensate for the
	# different display scales along the length and depth of each room tank.
	var dx=.00836*mm/sizes.x
	var dz=.003*mm/sizes.z
	for panel in panes:
		if panel.position.x!=0.:
			panel.position.x=signf(panel.position.x)*(4.16+dx*.5)
			panel.mesh=polished(Vector3(dx,3.76,2.96))
		else:
			panel.position.z=signf(panel.position.z)*(1.48+dz*.5)
			panel.mesh=polished(Vector3(8.32+dx*2.,3.76,dz))
		panel.position.y=2.02
		panel.material_override.set_shader_parameter("pane_center",panel.position)
		panel.material_override.set_shader_parameter("thickness_mm",mm)

# All ray calculations share the tank's local frame. Room tanks may be
# rotated, moved onto a rack and scaled differently on all three axes.
func current(centimetres,at,axis,strength):
	var sizes=Vector3(float(centimetres[0]),float(centimetres[2]),float(centimetres[1]))*.01
	size_glass(sizes)
	for mat in optics:
		mat.set_shader_parameter("basin",sizes)
		mat.set_shader_parameter("jet",Vector4(at.x,at.z,axis.x,axis.z))
		mat.set_shader_parameter("flow",strength)
		mat.set_shader_parameter("outlet_y",at.y)

func light_path(a,b,tint,gain,day):
	var key=[a,b,tint,gain,day]
	if key==optical_key: return
	optical_key=key
	var rgb=Vector3(tint.r,tint.g,tint.b)*minf(gain,2.4)
	for mat in optics:
		mat.set_shader_parameter("led_start",a)
		mat.set_shader_parameter("led_end",b)
		mat.set_shader_parameter("lamp_rgb",rgb)
		mat.set_shader_parameter("daylight",day)
	surface[1].material_override.set_shader_parameter("sun",.19+.81*maxf(day,minf(gain,1.)))

func outlook(id,host,span,seed_value,surfaces,terrace=false,window_head=9.88):
	var scene=scenery(id,surfaces,terrace,window_head)
	host.add_child(scene)
	scene.install(span,seed_value)
	return scene

func scenery(id,surfaces,terrace,window_head):
	var scene
	if id==2: scene=preload("res://coast.gd").new()
	else:
		scene=preload("res://inland.gd").new()
		scene.forest=id==3
		scene.meadow=id==0
		scene.receivers=surfaces
	scene.terrace=terrace
	scene.window_head=window_head
	return scene
