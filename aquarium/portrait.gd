extends TextureRect

var live=false
var specimen
var palette=[]
var female=false
var locked=false
static var cache={}

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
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
	while not live and not cache.has(key):
		if Engine.get_process_frames()!=batch_frame:
			batch_frame=Engine.get_process_frames()
			batch_count=0
		if batch_count<4:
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
	if palette.size()>10:
		fish.flare=1.
		fish.spread=1.
		cam.size=.813
		cam.position=Vector3(-.24,.035,4)
	if live:
		specimen=fish
		view.size=Vector2i(768,360)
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
		if cache.size()>=64: cache.erase(cache.keys()[0])
		cache[key]=shot
		view.queue_free()

func _process(_dt):
	if not live or not is_visible_in_tree(): return
	var t=specimen.time
	specimen.heading=.72*sin(t*1.13)
	specimen.flare=smoothstep(-.5,.32,cos(t*1.13))
