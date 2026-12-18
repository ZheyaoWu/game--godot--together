extends Node
var shop
var family
var heart=Button.new()
var shade=ColorRect.new()
var paper=Panel.new()
var scroll=ScrollContainer.new()
var list=VBoxContainer.new()
var summary=Label.new()
var expand=Button.new()
var mode=0
var stats=[]
var previous=""
var last=-1

func _ready():
	shop=get_parent()
	family=shop.family
	family.sync_suite()
	shop.put(shop,heart,22,90,123,46)
	shop.btn(heart,"♥  繁殖",show_tab.bind(1))
	heart.add_theme_color_override("font_color",Color("b34742"))
	shop.add_child(shade)
	shade.z_index=20
	shade.color=Color("10292799")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shop.put(shade,paper,0,0,832,554)
	paper.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	paper.add_theme_stylebox_override("panel",shop.style("995329","592f20",32))
	var gloss=shop.put(paper,Panel.new(),6,5,820,540)
	gloss.add_theme_stylebox_override("panel",shop.style("b97038","ffc481",27))
	for i in 8:
		var stripe=shop.put(gloss,Panel.new(),34+i%3*12,9+i*6,752-i%3*25,3)
		var style=StyleBoxFlat.new()
		style.bg_color=Color("ffcf8244")
		style.set_corner_radius_all(2)
		stripe.add_theme_stylebox_override("panel",style)
	for x in [25,782]:
		for y in [21,507]:
			var pin=shop.put(paper,Panel.new(),x,y,23,23)
			pin.add_theme_stylebox_override("panel",shop.style("f3be63","744225",12))
	shop.caption(shop.put(paper,Label.new(),56,9,177,47),"草 缸 手 记",25,"fff5d0")
	for i in 4:
		var b=shop.btn(shop.put(paper,Button.new(),232+i*137,13,130,40),["更新公告","♥  繁殖","家族血统","定向选育"][i],show_tab.bind(i))
		b.name="Tab"+str(i)
	var bg=shop.put(paper,Panel.new(),19,64,794,426)
	bg.add_theme_stylebox_override("panel",shop.style("fff6df","824822",18))
	shop.put(paper,scroll,34,75,764,402)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",8)
	shop.caption(shop.put(paper,summary,52,497,365,40),"",16,"fff6db")
	shop.btn(shop.put(paper,expand,422,497,204,41),"",upgrade,true)
	shop.btn(shop.put(paper,Button.new(),638,497,134,41),"回到鱼缸",shade.hide,true)
	show_tab(0)

func upgrade():
	family.expand()
	show_tab(1)

func _input(event):
	if shade.visible and event.is_action_pressed("ui_cancel"):
		shade.hide()
		get_viewport().set_input_as_handled()

func line(txt,size=17,color="59422f",h=30):
	var l=Label.new()
	list.add_child(l)
	l.custom_minimum_size=Vector2(726,h)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	shop.caption(l,txt,size,color)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	return l

func heading(txt):
	var l=line(txt,19,"fff9dd",42)
	l.add_theme_stylebox_override("normal",shop.style("397566","346255",10))

func show_tab(i):
	if i!=3 or not shade.visible: confirming=false
	mode=i
	shade.show()
	for j in 4: shop.paint(paper.get_node("Tab"+str(j)),i==j)
	for n in list.get_children():
		list.remove_child(n)
		n.queue_free()
	stats.clear()
	swimmers.clear()
	scroll.scroll_vertical=0
	expand.visible=i==1
	var s=shop.state
	if i==3: selection()
	elif i==0:
		for text in FileAccess.get_file_as_string("res://CHANGELOG.md").split("\n",false):
			if text.begins_with("## "): heading(text.substr(3))
			elif not text.begins_with("#"): line(text)
		summary.text="向下滚动查看往期更新   ·   可直接选择定向选育"
	elif i==1:
		heading("母鱼近况     ·     每窝预留 2 个位置，产后休养 2 分 30 秒")
		for e in s.owned:
			if not e.inside or not e.female: continue
			var title=line("")
			var bar=ProgressBar.new()
			list.add_child(bar)
			bar.custom_minimum_size.y=12
			bar.show_percentage=false
			bar.add_theme_stylebox_override("background",shop.style("eedbc3","dec9a6",6))
			bar.add_theme_stylebox_override("fill",shop.style("ef8d78","ce6458",6))
			stats.append([e.uid,title,bar])
		if stats.is_empty(): line("先让一公一母完成检疫，移入主缸后就能自由择偶。")
		line("鳍型各有一半机会随父母，花色  ·   父系 45%    母系 45%    混合 9%    变异 1%",16)
		update_stats()
	else:
		heading("血统档案    ·    编号永久保留，旧存档中未记录的亲本标为未知")
		var keys=s.book.keys()
		keys.reverse()
		for uid in keys:
			var a=s.book[uid]
			var place="已离缸"
			for e in s.owned:
				if e.uid==uid: place="主缸" if e.inside else "检疫池"
			for e in s.fry:
				if e.uid==uid: place="育苗区"
			if uid in s.suite: place="繁殖缸"
			line("%s     ·     第 %d 代     ·     %s     ·     %s"%[family.label(uid),a.gen,a.origin+" / "+a.get("fin","普通"),place],18,"246452")
			line("父  "+family.label(a.dad)+"      母  "+family.label(a.mom),16)
			if a.dad!="":
				var d=s.book[a.dad]
				var m=s.book[a.mom]
				line("祖父母  "+family.label(d.dad)+" / "+family.label(d.mom)+"      外祖父母  "+family.label(m.dad)+" / "+family.label(m.mom),15)
		summary.text="共记录 %d 条鱼    ·    新成员排在前面"%keys.size()
	previous=signature()

func signature():
	return str(shop.state.serial)+"/"+str(shop.state.owned.size())

func update_stats():
	var s=shop.state
	var stamp=shop.now()
	var space=family.capacity()-s.fry.size()-family.reserved()
	summary.text="育苗 %d/%d   ·   预留 %d   ·   金币 %d"%[s.fry.size(),family.capacity(),family.reserved(),s.coins]
	if family.error!="": summary.text=family.error
	var n=int(s.pools)
	expand.disabled=n>=family.COST.size() or s.coins<family.COST[n]
	expand.text="已达最大容量" if n>=family.COST.size() else "扩容 +6   ·   %d 金币"%family.COST[n]
	for row in stats:
		for e in s.owned:
			if e.uid!=row[0]: continue
			var status="等待择偶" if space>=2 else "育苗区空间不足"
			row[2].value=0
			if e.due>0:
				status="配偶 "+family.label(e.mate)+"     ·     预计生产 "+shop.clock_text(maxi(0,e.due-stamp))
				row[2].value=100*(1.0-float(e.due-stamp)/maxf(1,e.span))
			elif e.rest>stamp: status="产后休养 "+shop.clock_text(e.rest-stamp)
			elif family.busy(e.uid): status="正在求偶"
			row[1].text=family.label(e.uid)+"      ·      "+status

func _process(_dt):
	heart.visible=not shade.visible and shop.page<0 and not shop.garden.editing and shop.elapsed<0 and (not shop.viewing or shop.nursery)
	if shade.visible and mode==3 and swimmers.size()==2 and shop.state.suite.size()==2:
		var t=Time.get_ticks_msec()*.001
		for i in 2:
			var f=swimmers[i]
			if i==1 and last!=shop.now():
				for e in shop.state.owned:
					if e.uid==chosen[i]: f.pregnancy(clampf(1.-float(e.due-shop.now())/maxf(e.span,1),0,1))
			var u=t*.68-i*.48
			f.heading=atan2(.42*sin(u),cos(u))
			f.position=Vector3(2.22*sin(u),.13*sin(2*u)+.59*i-.29,.52*cos(u)-i*.36)
			f.lean=.35*sin(u) if i==0 else 0
	if last==shop.now(): return
	last=shop.now()
	if not shade.visible or mode==0: return
	if previous!=signature():
		confirming=false
		show_tab(mode)
	elif mode==1: update_stats()
	elif mode==3: readiness()

var chosen=["",""]
var swimmers=[]
var status
var start
var confirming=false

func relatives(d,m):
	var book=shop.state.book
	var lines=[]
	for id in [d,m]:
		var branch=[id]
		for depth in 2:
			for uid in branch.duplicate():
				for p in [book[uid].dad,book[uid].mom]:
					if p!="" and not branch.has(p): branch.append(p)
		lines.append(branch)
	for uid in lines[0]:
		if uid in lines[1]: return "近亲提醒   ·   血统交集 "+family.label(uid)
	return ""

func options(i):
	return shop.state.owned.filter(func(e): return e.inside and e.female==(i==1))

func change(i,step):
	var ids=options(i).map(func(e): return e.uid)
	chosen[i]=ids[posmod(ids.find(chosen[i])+step,ids.size())]
	confirming=false
	show_tab(3)

func natural():
	var old=shop.state.duplicate(true)
	shop.state.natural=not shop.state.natural
	family.persist(old)
	show_tab(3)

func selection():
	var s=shop.state
	var active=not s.suite.is_empty()
	var row=Control.new()
	list.add_child(row)
	row.custom_minimum_size.y=390
	shop.caption(shop.put(row,Label.new(),4,0,510,38),"繁殖缸   /   生产后亲鱼自动回缸，鱼苗进入育苗区" if active else "选择一公一母    /    可切换主缸中的成年鱼",18)
	shop.btn(shop.put(row,Button.new(),535,0,210,38),"主缸自由配对  "+("开" if s.natural else "关"),natural,s.natural)
	if active:
		chosen=s.suite.duplicate()
		pool_view(row)
	for i in 2:
		var card=shop.put(row,Panel.new(),4+375*i,218 if active else 49,365,102 if active else 224)
		card.add_theme_stylebox_override("panel",shop.style("edf6e6" if not i else "ffece1","e6c8a0"))
		var fish=options(i)
		if fish.is_empty():
			chosen[i]=""
			shop.caption(shop.put(card,Label.new(),0,75,365,56),"请先移入一条"+("母鱼" if i else "公鱼"))
			continue
		var e=fish[0]
		for entry in fish:
			if entry.uid==chosen[i]: e=entry
		chosen[i]=e.uid
		var a=s.book[e.uid]
		shop.caption(shop.put(card,Label.new(),0,6,365,30),family.label(e.uid)+"   /   F%d   ·   %s"%[a.gen,e.fin],17)
		if not active:
			var art=preload("res://portrait.gd").new()
			art.palette=family.palette(e)
			art.female=e.female
			shop.put(card,art,54,36,257,122)
			for step in [-1,1]:
				shop.btn(shop.put(card,Button.new(),10 if step<0 else 311,74,44,46),"‹" if step<0 else "›",change.bind(i,step)).disabled=fish.size()<2
		shop.caption(shop.put(card,Label.new(),0,38 if active else 159,365,54),"父  "+family.label(a.dad)+"   /   母  "+family.label(a.mom)+"\n"+a.origin+"   ·   "+e.fin,15)
	status=shop.put(row,Label.new(),0,326 if active else 277,750,51)
	shop.caption(status,"",16,"9f3e2e")
	start=shop.btn(shop.put(row,Button.new(),235,334,280,48),"放入繁殖缸",breed,true)
	start.visible=not active
	readiness()

func readiness():
	var s=shop.state
	summary.text="育苗区可用 %d 格    ·    每窝需要 2 格"%(family.capacity()-s.fry.size()-family.reserved())
	start.disabled=true
	if "" in chosen:
		status.text="主缸需要至少一公一母"
		return
	var warning=relatives(chosen[0],chosen[1])
	var reason=""
	for e in s.owned:
		if e.uid not in chosen: continue
		if e.due>0: reason="预计生产 "+shop.clock_text(maxi(e.due-shop.now(),0))
		elif e.rest>shop.now() and s.suite.is_empty(): reason="#"+e.uid+" 休养中 "+shop.clock_text(e.rest-shop.now())
		elif family.busy(e.uid): reason="亲鱼正在求偶"
	if s.suite.is_empty():
		if s.fry.size()+family.reserved()+2>family.capacity(): reason="请先腾出 2 格育苗位置"
		start.disabled=reason!=""
		start.text=("确认近亲配对" if confirming else "仍要配对？") if warning else "放入繁殖缸"
	status.add_theme_color_override("font_color",Color("9f3e2e" if warning else "296558"))
	status.text=(warning+"    "+reason) if warning or reason else "已知两代祖先中未发现重合，未知亲本不参与判断"
	if family.error: status.text=family.error

func breed():
	readiness()
	if start.disabled or shop.state.suite: return
	if relatives(chosen[0],chosen[1]) and not confirming:
		confirming=true
		readiness()
		return
	family.conceive(chosen[0],chosen[1],true)
	confirming=false
	show_tab(3)

func pool_view(row):
	var box=shop.put(row,SubViewportContainer.new(),4,46,740,166)
	var view=SubViewport.new()
	view.size=Vector2i(740,166)
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	box.add_child(view)
	var cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.82
	cam.position.z=6
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("14525c")
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("d2ffff")
	cam.environment.ambient_light_energy=.62
	view.add_child(cam)
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-38,-25,0)
	view.add_child(light)
	var tank=shop.get_parent()
	for y in [-.88,.88]: tank.box(view,Vector3(0,y,0),Vector3(8.2,.05,2),"7dc9bb")
	for i in 2:
		for e in options(i):
			if e.uid!=chosen[i]: continue
			var f=preload("res://guppy.gd").new()
			f.palette=family.palette(e)
			f.female=e.female
			view.add_child(f)
			f.scale=Vector3.ONE*1.05
			f.courting=true
			if i: f.pregnancy(clampf(1.-float(e.due-shop.now())/maxf(e.span,1),0,1))
			swimmers.append(f)
