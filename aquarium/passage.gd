extends CanvasLayer

# One lightweight canvas for the boot, a rebuilt room and field journeys.
var panel=Control.new()
var text_line=Label.new()
var hint=Label.new()
var elapsed=0.
var goal=0.
var shown=0.
var focus=Vector2.ZERO
var ripple=-1.
var glint=Vector2.ZERO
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
	sea.gradient.colors=PackedColorArray([Color("216a74"),Color("104957"),Color("071f32")])
	sea.fill_from=Vector2(.53,0)
	sea.fill_to=Vector2(.53,1)
	sea.height=256
	sea.width=4
	for label in [text_line,hint]:
		panel.add_child(label)
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color",Color("fff2d5" if label==text_line else "a8d8cc"))
		label.add_theme_font_size_override("font_size",23 if label==text_line else 15)
	hint.text="移动鼠标，逗逗小鱼"

func advance(title,fraction):
	text_line.text=title
	goal=maxf(goal,clampf(fraction,0.,1.))

func finish():
	goal=1.
	end_at=elapsed
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(dt):
	var step=minf(dt,.05)
	elapsed+=step
	shown=lerpf(shown,goal,1.-exp(-step*7.))
	if end_at>=0.:
		panel.modulate.a=1.-smoothstep(.08,.46,elapsed-end_at)
		if elapsed-end_at>.46:
			queue_free()
			return
	var h=panel.size.y
	var at=panel.get_local_mouse_position()
	var offset=at-panel.size*.5
	if offset.distance_to(focus)>60. and elapsed-ripple>1.2:
		ripple=elapsed
		glint=at
	focus=focus.lerp(offset,1.-exp(-step*3.))
	text_line.position.y=h*.67
	hint.position.y=h*.80
	panel.queue_redraw()

func paint():
	var size=panel.size
	var s=minf(size.y/648.,size.x/860.)
	if s<=0.: return
	var t=elapsed
	var c=size*.5
	panel.draw_texture_rect(sea,Rect2(Vector2.ZERO,size),false)
	for j in 9:
		var a=size.x*(.08+j*.108+.024*sin(t*.41+j))
		var b=a-.28*size.y
		panel.draw_colored_polygon(PackedVector2Array([Vector2(a,0),Vector2(a+22+j*3,0),Vector2(b+88,size.y),Vector2(b,size.y)]),Color("99ffe006"))
	for i in 65:
		var x=fposmod(i*127.31+16.*sin(t*.43+i),size.x)
		var y=size.y-fposmod(i*61.3+t*(7.+i%16),size.y)
		var r=(1.+i%5)*s
		if i%4==0: panel.draw_arc(Vector2(x,y),r+.7,.36,5.84,18,Color("acf5e452"),1.3,true)
		else: panel.draw_circle(Vector2(x,y),r*.35,Color("e0ffdc59"))
	for side in [-1,1]:
		for j in 15:
			var root=Vector2(c.x+side*(c.x-j*18.*s),size.y)
			var height=(72.+123.*(.5+.5*cos(j*8.35)))*s*(1.-j*.041)
			var leaf=PackedVector2Array()
			for k in 21:
				var u=k*.05
				var p=root+Vector2(side*height*u*(.28*sin(j*2.8+t*.44)+.17*u),-height*u)
				var w=Vector2.RIGHT*height*.089*sin(PI*u)
				leaf.append(p+w)
				if k>0 and k<20: leaf.insert(0,p-w)
			panel.draw_colored_polygon(leaf,Color("196568" if j%3==0 else "092e39")*.95)
	for j in 7:
		var p=Vector2(fposmod(t*(26.+j%3*3.)+j*179.,size.x+170.)-80.,(.18+.056*sin(j*2.45+t*.75))*size.y)
		swimmer(p,s*(.105+.023*(j%3)),t*3.+j,false)
	var pos=c+Vector2(64.*sin(t*.73),-53.+12.*sin(t*1.6))*s+Vector2(focus.x*.19,focus.y*.16)
	for i in 9:
		var u=fposmod(.34*t+i*.113,1.)
		var pt=pos+Vector2(-108.-u*219.,23.*sin(i*1.25+u*4.)-u*37.)*s
		panel.draw_circle(pt,(1.+i%3)*s,Color(1.,.91,.68,.56*sin(PI*u)))
	swimmer(pos,s,t*3.4,true)
	if t-ripple<1.1 and ripple>=0.:
		var age=(t-ripple)/1.1
		panel.draw_arc(glint,s*(6.+36.*age),0,TAU,36,Color(.84,1.,.87,.46*(1.-age)),1.5,true)
	var a=Vector2(c.x-144*s,size.y*.751)
	var b=a+Vector2.RIGHT*288.*s
	panel.draw_line(a,b,Color("76bcb94d"),3.,true)
	var tip=a.lerp(b,shown)
	panel.draw_line(a,tip,Color("ffce84"),3.,true)
	panel.draw_circle(tip,8.*s,Color(1.,.87,.49,.19+.09*sin(4.*t)))
	panel.draw_circle(tip,4.*s,Color("fff6da"))

func fin_rays(a,b,c,d,tint):
	# Between two quadratic arcs. Rays follow the same flex as the membrane.
	var rim=PackedVector2Array()
	for j in 21:
		var t=j*.05
		var edge=a.lerp(b,t).lerp(b.lerp(d,t),t)
		var bottom=a.lerp(c,t).lerp(c.lerp(d,t),t)
		rim.append(edge)
		if j>0 and j<20: rim.insert(0,bottom)
	panel.draw_colored_polygon(rim,tint)
	for j in range(1,6):
		var k=j*.16
		var mid=c.lerp(b,k)
		var line=PackedVector2Array()
		for n in 13:
			var t=n/12.
			line.append(a.lerp(mid,t).lerp(mid.lerp(d,t),t))
		panel.draw_polyline(line,Color("ffe8b75a"),1.,true)

func swimmer(p,s,beat,hero):
	panel.draw_set_transform(p,.044*sin(beat*.53),Vector2.ONE*s)
	var tail=sin(beat)*15.
	var gold=Color("ffb05c" if hero else "509396")
	var fin=Color("e46a39" if hero else "447e86")
	for side in [-1.,1.]:
		if hero:
			var wave=side*(47.+6.*cos(beat-.63))+tail
			fin_rays(Vector2(-63,tail*.18),Vector2(-115,wave*1.22),Vector2(-111,-side*13.+tail*.17),Vector2(-157.+side*tail*.34,wave),fin)
			fin_rays(Vector2(44,side*27),Vector2(4,side*68+tail*.32),Vector2(-13,side*12),Vector2(-54,side*48+tail*.38),fin)
			continue
		var points=PackedVector2Array()
		for k in 25:
			var u=k/24.
			var q=Vector2(-69.-78.*u+11.*sin(u*PI),tail*u+side*(42.*u+11.*sin(beat+3.*u)*u))
			points.append(q+Vector2.UP*side*13.*sin(PI*u))
			if k>0 and k<24: points.insert(0,q+Vector2.DOWN*side*15.*sin(PI*u))
		panel.draw_colored_polygon(points,fin)
		panel.draw_colored_polygon(PackedVector2Array([Vector2(31,side*31),Vector2(-31,side*57+tail*.23),Vector2(-54,side*18)]),fin)
	var outline=PackedVector2Array()
	for i in 60:
		var a=i*TAU/60.
		outline.append(Vector2(94.*cos(a),sin(a)*(36.+12.*cos(a))+tail*.39*pow(maxf(0.,-cos(a)),3.)))
	if hero:
		var colors=PackedColorArray()
		for q in outline:
			colors.append(Color("ee7635").lerp(Color("fff0ac"),smoothstep(-42.,39.,q.y)))
		panel.draw_polygon(outline,colors)
		panel.draw_polyline(outline,Color("fff0a95e"),1.4,true)
	else:
		panel.draw_colored_polygon(outline,gold)
	if hero:
		for i in 6:
			for j in 3:
				var q=Vector2(-51.+i*14.+j%2*6.,j*13.-15.)
				panel.draw_arc(q,8.,1.81,4.49,9,Color("fff1b893"),1.6,true)
		panel.draw_arc(Vector2(64,-7),30.,2.02,3.98,18,Color("cf622f"),2.,true)
		panel.draw_arc(Vector2(61,2),33.,4.31,5.11,16,Color("fff3bfba"),2.7,true)
		panel.draw_circle(Vector2(65,-8),9.,Color("fff0c1"))
		panel.draw_circle(Vector2(66,-8),6.,Color("12303a"))
		panel.draw_circle(Vector2(68,-10),2.,Color.WHITE)
		fin_rays(Vector2(36,6),Vector2(25,33.+tail*.4),Vector2(8.,5.),Vector2(-5,29.+tail*.64),Color("ef7839"))
		panel.draw_arc(Vector2(89,4),5.,.4,1.86,9,Color("9a4035"),1.6,true)
		for j in 4:
			var u=fposmod(beat*.14+j*.25,1.)
			panel.draw_arc(Vector2(103.+22.*u+6.*sin(beat*.4+j),-4.-u*92.),3.+7.*u,0,TAU,24,Color(.75,1.,.92,.75*(1.-u)),1.8,true)
	panel.draw_set_transform(Vector2.ZERO)

# Own the replacement here: both the previous tank and the trip are freed
# while their successor is yielding between the stages of construction.
func replace_tank(old,destination="",trip=null,saved_view={}):
	var host=get_parent()
	var scene=get_tree()
	var replace=scene.current_scene==old
	old.process_mode=Node.PROCESS_MODE_DISABLED
	if trip: trip.process_mode=Node.PROCESS_MODE_DISABLED
	await RenderingServer.frame_post_draw
	var game=load("res://Main.tscn").instantiate()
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
