extends TextureRect

var live=false
var closeup=false
var orbit=0.
var auto_turn=true
var lens
var zoom=1.
var focus=Vector2.ZERO
var home
var extent
func _gui_input(event):
	if not closeup: return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var before=zoom
			zoom=clampf(zoom*(1.17 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.17),1.,3.)
			focus+=(event.position-size*.5)/size.y*extent*(1./before-1./zoom)
			if zoom==1.: focus=Vector2.ZERO
			accept_event()
	if event is InputEventMouseMotion:
		if event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			auto_turn=false
			orbit+=event.relative.x*.009
		if event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
			focus-=event.relative/size.y*extent/zoom
	focus=focus.clamp(Vector2(-.65,-.32),Vector2(.65,.32))
	lens.size=extent/zoom
	lens.position=home+Vector3(focus.x,-focus.y,0)

var specimen
var palette=[]
var female=false
var locked=false
static var cache={}

func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP if closeup else Control.MOUSE_FILTER_IGNORE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if locked: self_modulate=Color.BLACK
	var blend=CanvasItemMaterial.new()
	blend.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	material=blend
	set_process(live)
	render()

func preview(value):
	if female==value or not is_inside_tree(): return
	female=value
	render()

# The physical length does not affect a fitted portrait. Limit concurrent
# offscreen renders so a full pond doesn't exhaust D3D12 sampler descriptors.
static var batch_frame=-1
static var batch_count=0

func appearance():
	return str([palette.slice(0,9),palette.slice(10),female])

func render():
	var key=appearance()
	var scroll=get_parent()
	while scroll and not scroll is ScrollContainer: scroll=scroll.get_parent()
	if scroll and not live and not cache.has(key):
		# Positions are all (0,0) until the container finishes its first sort.
		await get_tree().process_frame
		if not is_inside_tree() or key!=appearance(): return
	while not live and not cache.has(key):
		if scroll and (not is_visible_in_tree() or not scroll.get_global_rect().grow(126.).intersects(get_global_rect())):
			await get_tree().create_timer(.17).timeout
			if not is_inside_tree() or key!=appearance(): return
			continue
		if Engine.get_process_frames()!=batch_frame:
			batch_frame=Engine.get_process_frames()
			batch_count=0
		if batch_count<(1 if scroll else 4):
			batch_count+=1
			break
		await get_tree().process_frame
		if not is_inside_tree() or key!=appearance(): return
	if not live and cache.has(key):
		texture=cache[key]
		return
	var view=SubViewport.new()
	view.size=Vector2i(432,210)
	view.transparent_bg=true
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(view)
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=.99
	cam.position=Vector3(-.17 if female else -.29,0,4)
	cam.environment=Environment.new()
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("fff4e7")
	cam.environment.ambient_light_energy=.64
	view.add_child(cam)
	var sun=DirectionalLight3D.new()
	view.add_child(sun)
	sun.rotation_degrees=Vector3(-48,-32,0)
	sun.light_color=Color("ffe3b1")
	sun.light_energy=1.45
	var fish=preload("res://fish_models.gd").make(palette[0])
	fish.palette=palette
	fish.female=female
	view.add_child(fish)
	fish.position=Vector3.ZERO
	fish.scale=Vector3.ONE*(.86 if "kind" in fish else 1.04)
	fish.courting=true
	if palette[0]=="紫蓝" and not female: cam.size=1.47
	if fish.has_method("filament"):
		cam.size=2.39 if fish.kind==33 else (1.92 if fish.kind<34 else 1.32)
		cam.position.x=-.15
	if palette.size()>10:
		fish.flare=1.
		fish.spread=1.
		cam.size=.813
		cam.position=Vector3(-.24,.035,4)
	if live:
		specimen=fish
		view.size=Vector2i(1024,480)
		if closeup:
			view.size=Vector2i(2048,1024)
			lens=cam
			home=cam.position
			extent=cam.size
			cam.environment.ambient_light_color=Color("dbf1ff")
			cam.environment.ambient_light_energy=.74
			sun.light_color=Color("fff5ea")
			sun.light_energy=1.23
			var rim=DirectionalLight3D.new()
			rim.light_color=Color("81dfff")
			rim.light_energy=1.05
			rim.rotation_degrees=Vector3(-28,146,0)
			view.add_child(rim)
		view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
		texture=view.get_texture()
		return
	fish._process(.02)
	fish.set_process(false)
	texture=view.get_texture()
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	if not is_inside_tree(): return
	var img=view.get_texture().get_image()
	if img and not img.is_empty():
		var shot=ImageTexture.create_from_image(img)
		if key==appearance(): texture=shot
		if cache.size()>=196: cache.erase(cache.keys()[0])
		cache[key]=shot
		view.queue_free()

func _process(_dt):
	if not live or not is_visible_in_tree(): return
	var t=specimen.time
	if auto_turn: orbit=.72*sin(t*(.64 if closeup else 1.13))
	specimen.heading=orbit
	if "flare" in specimen: specimen.flare=1. if closeup else smoothstep(-.5,.32,cos(t*1.13))
