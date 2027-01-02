extends CanvasLayer

# One lightweight canvas for the boot, a rebuilt room and field journeys.
var panel=Control.new()
var text_line=Label.new()
var hint=Label.new()
var elapsed=0.
var goal=0.
var shown=0.
var painted=-1.
var end_at=-1.
var sea=GradientTexture2D.new()
var emblem=ColorRect.new()

static func show_on(host,title):
	var page=new()
	page.layer=140
	page.process_mode=Node.PROCESS_MODE_ALWAYS
	host.add_child(page)
	page.advance(title,.02)
	return page

func _ready():
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	panel.draw.connect(paint)
	sea.gradient=Gradient.new()
	sea.gradient.offsets=PackedFloat32Array([0.,.48,1.])
	sea.gradient.colors=PackedColorArray([Color("e8f1ec"),Color("fffaf0"),Color("f3efde")])
	sea.fill_from=Vector2(.53,0)
	sea.fill_to=Vector2(.53,1)
	sea.height=256
	sea.width=4
	# Keep the animated shader local to the emblem, independent of the 3D scene.
	emblem.mouse_filter=Control.MOUSE_FILTER_IGNORE
	emblem.material=ShaderMaterial.new()
	emblem.material.shader=preload("res://gilded_pool.gdshader")
	panel.add_child(emblem)
	panel.resized.connect(place_emblem)
	place_emblem()
	for label in [text_line,hint]:
		panel.add_child(label)
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color",Color("214844" if label==text_line else "597976"))
		label.add_theme_font_size_override("font_size",21 if label==text_line else 14)
	hint.text="草 缸 手 记"

func advance(title,fraction):
	text_line.text=title
	goal=maxf(goal,clampf(fraction,0.,1.))

func finish():
	goal=1.
	end_at=elapsed
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(dt):
	var step=minf(dt,.06)
	elapsed+=step
	shown=lerpf(shown,goal,1.-exp(-step*(16. if end_at>=0. else 6.)))
	if end_at>=0.:
		panel.modulate.a=1.-smoothstep(.07,.34,elapsed-end_at)
		if elapsed-end_at>.34:
			queue_free()
			return
	emblem.material.set_shader_parameter("seconds",elapsed)
	if absf(shown-painted)>.0005 or (goal==1. and painted<1. and shown>.9995):
		if shown>.9995: shown=1.
		panel.queue_redraw()

func place_emblem():
	text_line.position.y=panel.size.y*.655
	hint.position.y=panel.size.y*.807
	panel.queue_redraw()
	var size=panel.size
	emblem.size=Vector2.ONE*248.*minf(size.y/680.,size.x/960.)
	emblem.position=Vector2(size.x*.5,size.y*.418)-emblem.size*.5

func paint():
	painted=shown
	var size=panel.size
	var s=minf(size.y/680.,size.x/960.)
	if s<=0.: return
	var c=Vector2(size.x*.5,size.y*.418)
	panel.draw_texture_rect(sea,Rect2(Vector2.ZERO,size),false)
	var jade=Color("236966")
	var brass=Color("be884a")
	for i in 6:
		var radius=size.x*(.94+.013*i)
		for side in [-1.,1.]:
			var origin=Vector2(size.x*(.5+side*.43),size.y*1.025+size.x*.792)
			panel.draw_arc(origin,radius,-2.41,-.72,90,Color("49877812"),1.1,true)
	var begin=Vector2(c.x,size.y*.748)-Vector2.RIGHT*179.*s
	var width=Vector2.RIGHT*358.*s
	panel.draw_line(begin,begin+width,Color("c8d6c6"),2.*s,true)
	panel.draw_line(begin,begin+width*shown,jade,2.*s,true)
	for i in 5:
		var u=i*.25
		panel.draw_set_transform(begin+width*u,PI*.25,Vector2.ONE*s)
		panel.draw_rect(Rect2(-3.,-3.,6.,6.),brass if shown>=u-.005 else Color("a1bab0"))
	panel.draw_set_transform(Vector2.ZERO)

func replace_tank(old,destination="",trip=null,saved_view={}):
	var host=get_parent()
	var scene=get_tree()
	var replace=scene.current_scene==old
	old.process_mode=Node.PROCESS_MODE_DISABLED
	if trip: trip.process_mode=Node.PROCESS_MODE_DISABLED
	await RenderingServer.frame_post_draw
	var path="res://Main.tscn"
	var packed:PackedScene
	if not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path,"PackedScene")==OK:
		while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await scene.process_frame
		packed=ResourceLoader.load_threaded_get(path)
	if not packed: packed=load(path)
	var game=packed.instantiate()
	game.set_meta("staged",true)
	if saved_view: game.set_meta("prepare_room",true)
	game.process_mode=Node.PROCESS_MODE_DISABLED
	old.queue_free()
	if trip: trip.queue_free()
	await scene.process_frame
	advance("整理水草与设备",.24)
	host.add_child(game)
	if replace: scene.current_scene=game
	while not game.get_meta("assembled",false):
		await scene.process_frame
	game.remove_meta("staged")
	if saved_view: game.remove_meta("prepare_room")
	advance("让小鱼安顿下来",.52)
	for node in game.get_children():
		if not (node is CanvasLayer and "journal" in node): continue
		node.journal.shade.hide()
		node.room_return=saved_view
		if saved_view:
			game.set_meta("arrival",self)
			node.return_to_room()
			if node.gallery_cache and not node.gallery_cache.built:
				await node.gallery_cache.assembled
			game.remove_meta("arrival")
		elif destination=="pond":
			node.storage.open(node.storage.Stock.POND)
			node.storage.upgrade()
		elif destination=="ward": node.toggle_pool()
		elif destination=="nursery": node.toggle_nursery()
		node.soundscape.change(int(node.state.vista))
		break
	game.process_mode=Node.PROCESS_MODE_INHERIT
	await RenderingServer.frame_post_draw
	finish()
