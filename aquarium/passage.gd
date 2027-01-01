extends CanvasLayer

# One lightweight canvas for the boot, a rebuilt room and field journeys.
var panel=Control.new()
var text_line=Label.new()
var hint=Label.new()
var elapsed=0.
var goal=0.
var shown=0.
var end_at=-1.
var sea=GradientTexture2D.new()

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
	text_line.position.y=panel.size.y*.655
	hint.position.y=panel.size.y*.807
	panel.queue_redraw()

# Cubic ink contours. Local +Y runs towards the nose, +X points out of the pool.
func curve(a,b,c,d):
	var line=PackedVector2Array()
	for j in 19: line.append(a.bezier_interpolate(b,c,d,j/18.))
	return line

func wash(path,ink):
	panel.draw_colored_polygon(path,ink)
	path.append(path[0])
	panel.draw_polyline(path,ink,.9,true)

func koi(c,angle,s,ink):
	panel.draw_set_transform(c,angle,Vector2.ONE*s)
	var paper=Color("fff8e1")
	var glint=ink.lerp(paper,.66)
	var beat=sin(elapsed*3.1+angle*.4)
	var wrist=Vector2(44.+3.2*beat,-30.)
	var fin=ink.lerp(paper,.28)
	for side in [-1.,1.]:
		var tip=Vector2(38.+side*14.+8.*beat,-54.+side*4.)
		var fan=curve(wrist,wrist+Vector2(side*8.,-4.),tip+Vector2(-side*2.,11.),tip)
		fan.append_array(curve(tip,tip+Vector2(-side*9.,5.),Vector2(40.+6.*beat,-49.),wrist+Vector2(-side*1.1,-2.)).slice(1))
		wash(fan,fin)
		panel.draw_polyline(curve(wrist,wrist+Vector2(2.*side,-8.),tip+Vector2(-5.*side,8.),tip),glint,.78,true)
		var root=Vector2(53.+side*8.,14.)
		var edge=root+Vector2(side*13.,-13.+beat*2.)
		var wing=curve(root,root+Vector2(side*11.,0.),edge+Vector2(-side,5.),edge)
		wing.append_array(curve(edge,edge+Vector2(-side*9.,2.),root+Vector2(0,-8.),root+Vector2(0,-3.)).slice(1))
		wash(wing,fin)
	var nose=Vector2(41.,41.)
	var body=curve(nose,Vector2(53.,45.),Vector2(72.,18.),Vector2(63.,-3.))
	body.append_array(curve(Vector2(63.,-3.),Vector2(58.,-16.),wrist+Vector2(5.,8.),wrist+Vector2(2.,-4.)).slice(1))
	body.append_array(curve(wrist+Vector2(-2.,-4.),Vector2(41.,-16.),Vector2(44.,-10.),Vector2(42.,7.)))
	body.append_array(curve(Vector2(42.,7.),Vector2(41.,18.),Vector2(32.,37.),nose).slice(1,18))
	wash(body,ink)
	panel.draw_polyline(curve(Vector2(40.,19.),Vector2(44.,14.),Vector2(53.,11.),Vector2(60.,18.)),paper,1.28,true)
	panel.draw_polyline(curve(Vector2(48.,10.),Vector2(56.,-6.),Vector2(47.,-11.),wrist),fin,1.5,true)
	for eye in [Vector2(39.6,31.),Vector2(51.8,35.)]:
		panel.draw_circle(eye,1.95,paper,true,-1,true)
		panel.draw_circle(eye+Vector2(.1,.22),1.18,Color("163c38"),true,-1,true)
	for row in 4:
		for j in 2:
			var q=Vector2(52.+j*5.+(row%2)*2.-row*.51,10.-row*4.)
			panel.draw_arc(q,2.22,.15,PI-.15,9,glint,.76,true)
	panel.draw_set_transform(Vector2.ZERO)

func spring(c,s,brass):
	var t=fposmod(elapsed*.46+.16,1.)
	panel.draw_set_transform(c,0.,Vector2.ONE*s)
	var y=-14.+21.*pow(clampf(t/.39,0.,1.),2.)
	var drop=Vector2(0,y)
	var size=1.-smoothstep(.35,.46,t)
	if size>.015:
		var tip=drop+Vector2.UP*14.*size
		var bulb=curve(tip,drop+Vector2(3,-8)*size,drop+Vector2(13,5)*size,drop+Vector2(0,7)*size)
		bulb.append_array(curve(drop+Vector2(0,7)*size,drop+Vector2(-13,5)*size,drop+Vector2(-3,-8)*size,tip).slice(1,18))
		wash(bulb,brass)
		panel.draw_arc(drop,3.95*size,.61,1.43,10,Color.WHITE,size,true)
	panel.draw_set_transform(c+Vector2.DOWN*9.*s,0.,Vector2(1.,.39)*s)
	for i in 3:
		var u=fposmod(t-.38-i*.135,1.)
		var r=3.+28.*(1.-pow(1.-u,2.))
		panel.draw_arc(Vector2.ZERO,r,0,TAU,72,Color(.12,.41,.39,.76*(1.-u)*smoothstep(0.,.08,u)),2.65,true)
	panel.draw_set_transform(Vector2.ZERO)

func paint():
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
			panel.draw_arc(origin,radius,-2.41,-.72,90,Color("49877819"),1.1,true)
	for i in 2:
		var a=elapsed*.33+PI*i
		panel.draw_arc(c,s*82.,a+.73,a+2.48,58,Color("518f8960"),1.1*s,true)
		koi(c,a,s,jade if i==0 else brass)
		for j in 3:
			var u=fposmod(elapsed*.42+j*.33,1.)
			var p=c+Vector2(34.-u*37.,50.+u*18.).rotated(a)*s
			panel.draw_arc(p,(2.+2.*u)*s,0,TAU,20,Color(.18,.45,.43,.72*sin(u*PI)),s,true)
	spring(c,s,brass)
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
