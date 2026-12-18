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
	for i in 3:
		var b=shop.btn(shop.put(paper,Button.new(),252+i*178,13,165,40),["更新公告","♥  繁殖","家族血统"][i],show_tab.bind(i))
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
	mode=i
	shade.show()
	for j in 3: shop.paint(paper.get_node("Tab"+str(j)),i==j)
	for n in list.get_children():
		list.remove_child(n)
		n.queue_free()
	stats.clear()
	scroll.scroll_vertical=0
	expand.visible=i==1
	var s=shop.state
	if i==0:
		for text in FileAccess.get_file_as_string("res://CHANGELOG.md").split("\n",false):
			if text.begins_with("## "): heading(text.substr(3))
			elif not text.begins_with("#"): line(text)
		summary.text="每次启动显示   ·   向下滚动查看往期更新"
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
		line("遗传规则   ·   父系 45%    母系 45%    混合 9%    变异 1%",16)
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
			line("%s     ·     第 %d 代     ·     %s     ·     %s"%[family.label(uid),a.gen,a.origin,place],18,"246452")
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
	if last==shop.now(): return
	last=shop.now()
	if not shade.visible or mode==0: return
	if previous!=signature(): show_tab(mode)
	elif mode==1: update_stats()
