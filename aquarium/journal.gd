extends Node
var shop
var family
var take_all=Button.new()
var inbox=Button.new()
var lottery=RandomNumberGenerator.new()
var heart=Button.new()
var shade=ColorRect.new()
var back_button=Button.new()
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
	shop.state.merge({"letters":[],"gifts":{}})
	lottery.randomize()
	shop.btn(shop.put(shop,inbox,155,90,155,46),"生涯邮箱",show_tab.bind(4))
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
	for i in 5:
		var b=shop.btn(shop.put(paper,Button.new(),226+i*111,13,105,40),["更新公告","♥  繁殖","家族血统","定向选育","生涯邮箱"][i],show_tab.bind(i))
		b.name="Tab"+str(i)
	var bg=shop.put(paper,Panel.new(),19,64,794,426)
	bg.add_theme_stylebox_override("panel",shop.style("fff6df","824822",18))
	shop.put(paper,scroll,34,75,764,402)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",8)
	shop.caption(shop.put(paper,summary,52,497,365,40),"",16,"fff6db")
	shop.btn(shop.put(paper,take_all,422,497,204,41),"一键领取补给",collect.bind(0),true)
	shop.btn(shop.put(paper,expand,422,497,204,41),"",upgrade,true)
	shop.btn(shop.put(paper,back_button,638,497,134,41),"回到鱼缸",shade.hide,true)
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

var previous_notes=PackedStringArray()

func more_notes():
	for j in mini(15,previous_notes.size()):
		var text=previous_notes[j]
		if text.begins_with("## "): heading(text.substr(3))
		elif not text.begins_with("#"): line(text)
	previous_notes=previous_notes.slice(mini(15,previous_notes.size()))

var tab_scroll={}
var scroll_version=0

func return_scroll(id,y):
	await get_tree().process_frame
	if scroll_version==id and shade.visible: scroll.scroll_vertical=y

func show_tab(i):
	if shade.visible: tab_scroll[mode]=scroll.scroll_vertical
	scroll_version+=1
	return_scroll.call_deferred(scroll_version,tab_scroll.get(i,0))
	if i!=3 or not shade.visible: confirming=false
	mode=i
	shade.show()
	for j in 5: shop.paint(paper.get_node("Tab"+str(j)),i==j)
	for n in list.get_children():
		list.remove_child(n)
		n.queue_free()
	stats.clear()
	swimmers.clear()
	scroll.scroll_vertical=0
	expand.visible=i==1
	take_all.visible=i==4 and gift_count()>0
	var s=shop.state
	if i==5: shop.hatch.display(self)
	elif i==4: mailbox()
	elif i==3:
		if s.clutch: shop.hatch.display(self)
		else: selection()
	elif i==0:
		if s.amazon: heading("成就  ·  亚马逊的第一场雨")
		if shop.hatch.returned: line("离线新增 %d 条鱼苗，已进入育苗区"%shop.hatch.returned)
		if s.report: line(s.report)
		previous_notes=FileAccess.get_file_as_string("res://CHANGELOG.md").split("\n",false)
		more_notes()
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
		line("孔雀鱼鳍型各有一半机会随父母，花色  ·   父系 45%    母系 45%    混合 9%    变异 1%",16)
		line("雷龙五项品相独立遗传，每尾有 2.5% 机会出现额外变异。仓库详情可查看选育家谱。",16)
		update_stats()
	else:
		heading("血统档案    ·    编号永久保留，旧存档中未记录的亲本标为未知")
		var in_batches={}
		for fish in s.batch_fish: in_batches[fish.uid]=fish.batch_id
		var keys=s.book.keys()
		keys.reverse()
		for uid in keys:
			var a=s.book[uid]
			var place="污染阵亡" if a.get("lost",false) else "已离缸"
			for e in s.owned:
				if e.uid==uid: place="主缸" if e.inside else "检疫池"
			for e in s.fry:
				if e.uid==uid: place="育苗区"
			for e in s.get("holding",[]):
				if e.uid==uid: place="仓库鱼池"
			for e in s.outdoor:
				if e.uid==uid: place="室外鱼池"
			for e in s.river.owned:
				if e.uid==uid: place="洄游巨缸"
			for e in s.lotus_pool:
				if e.uid==uid: place="听荷池"
			for other in s.racks.values():
				for e in other.owned+other.get("fry",[]):
					if e.uid==uid: place="%d cm 缸"%shop.gear.LENGTH[int(other.tier)]
			if uid in in_batches: place="批量检疫 · 第 %d 批"%in_batches[uid]
			if uid in s.suite: place="繁殖缸"
			line("%s     ·     第 %d 代     ·     %s     ·     %s"%[family.label(uid),a.gen,a.origin+" / "+a.get("fin","普通")+" · "+a.get("nature","未记录"),place],18,"246452")
			if a.has("plumage"): line(preload("res://lineage.gd").label(a,shop.Models.SHAPE[shop.STOCK[int(a.id)][0]]),15)
			line("父  "+family.label(a.dad)+"      母  "+family.label(a.mom),16)
			if a.dad!="":
				var d=s.book[a.dad]
				var m=s.book[a.mom]
				line("祖父母  "+family.label(d.dad)+" / "+family.label(d.mom)+"      外祖父母  "+family.label(m.dad)+" / "+family.label(m.mom),15)
		summary.text="共记录 %d 条鱼    ·    新成员排在前面"%keys.size()
	previous=signature()

func signature():
	return str(shop.state.serial)+"/"+str(shop.state.owned.size())+"/"+str(shop.level())

func update_stats():
	var s=shop.state
	var stamp=shop.now()
	var space=family.capacity()-s.fry.size()-family.reserved()
	summary.text="育苗 %d/%d   ·   预留 %d   ·   金币 %d"%[s.fry.size(),family.capacity(),family.reserved(),s.coins]
	if family.error!="": summary.text=family.error
	var price=family.expansion_price()
	expand.disabled=price==0 or s.coins<price
	expand.text="已达最大容量" if price==0 else "扩容 +6   ·   %d 金币"%price
	for row in stats:
		for e in s.owned:
			if e.uid!=row[0]: continue
			var status="等待择偶" if space>=2 else "育苗区空间不足"
			if e.id>=16: status="定向选育 › 设置卵生鱼繁殖缸"
			if e.uid in s.suite and s.clutch: status="等待撒卵"
			row[2].value=0
			if e.due>0:
				status="配偶 "+family.label(e.mate)+"     ·     预计生产 "+shop.clock_text(maxi(0,e.due-stamp))
				row[2].value=100*(1.0-float(e.due-stamp)/maxf(1,e.span))
			elif e.rest>stamp: status="产后休养 "+shop.clock_text(e.rest-stamp)
			elif family.busy(e.uid): status="正在求偶"
			row[1].text=family.label(e.uid)+"      ·      "+status

func _process(_dt):
	if shade.visible and mode==0 and not previous_notes.is_empty() and scroll.scroll_vertical+scroll.size.y+160.>=list.size.y: more_notes()
	heart.visible=not shade.visible and shop.page<0 and not shop.garden.editing and shop.elapsed<0 and (not shop.viewing or shop.nursery)
	inbox.visible=heart.visible and not shop.viewing
	if inbox.visible:
		var pending=remaining()+gift_count()+shop.state.letters.filter(func(e):return not e.claimed).size()
		inbox.text=tr("生涯邮箱")+("  ·  %d"%pending if pending else "")
	if shade.visible and mode in [3,5] and swimmers.size()==2 and (shop.state.suite.size()==2 or mode==5 and not shop.state.clutch):
		var t=Time.get_ticks_msec()*.001
		for i in 2:
			var f=swimmers[i]
			if i==1 and last!=shop.now():
				for e in shop.state.owned:
					if e.uid==chosen[i]: f.pregnancy(clampf(1.-float(e.due-shop.now())/maxf(e.span,1),0,1))
			var u=t*.68-i*.48
			if shop.state.clutch:
				var when=Time.get_unix_time_from_system()-shop.state.clutch.spawn
				u=when*.95-i*.25+.11*sin(when*4.)
			f.heading=atan2(.42*sin(u),cos(u))
			f.position=Vector3(2.22*sin(u),.13*sin(2*u)+.59*i-.29,.52*cos(u)-i*.36)
			f.lean=.35*sin(u) if i==0 else 0
			if shop.state.clutch: f.position.y*=.53
	if last==shop.now(): return
	last=shop.now()
	if not shade.visible or mode==0: return
	if mode==5 or (mode==3 and shop.state.clutch): return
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
		if e.has("plumage") and not active:
			var stats=preload("res://lineage.gd").label(e,shop.Models.SHAPE[shop.STOCK[int(e.id)][0]])
			shop.caption(shop.put(card,Label.new(),0,159,365,54),stats+"\n"+("亲本未记录" if not a.dad else "父 #"+a.dad+"   /   母 #"+a.mom),14)
			continue
		shop.caption(shop.put(card,Label.new(),0,38 if active else 159,365,54),"父  "+family.label(a.dad)+"   /   母  "+family.label(a.mom)+"\n"+a.origin+"   ·   "+e.fin+"   ·   "+a.get("nature",""),15)
	status=shop.put(row,Label.new(),0,326 if active else 277,750,51)
	shop.caption(status,"",16,"9f3e2e")
	start=shop.btn(shop.put(row,Button.new(),235,334,280,48),"放入繁殖缸",breed,true)
	start.visible=not active
	readiness()

func readiness():
	if shop.state.clutch: return
	var s=shop.state
	summary.text="育苗区可用 %d 格    ·    每窝需要 2 格"%(family.capacity()-s.fry.size()-family.reserved())
	start.disabled=true
	if "" in chosen:
		status.text="主缸需要至少一公一母"
		return
	if not family.compatible(chosen[0],chosen[1]):
		status.text="卵生鱼只能选择同种亲鱼"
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
		start.text=("确认近亲配对" if confirming else "仍要配对？") if warning else ("选择主缸或繁殖缸" if s.book[chosen[1]].id>=16 else "放入繁殖缸")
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
	if shop.state.book[chosen[1]].id>=16:
		shop.hatch.notice=""
		show_tab(5)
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
			var f=shop.Models.make(shop.STOCK[int(e.id)][0])
			f.palette=family.palette(e)
			f.female=e.female
			view.add_child(f)
			f.scale=shop.Models.size_for(f,28.)
			f.courting=true
			if i: f.pregnancy(clampf(1.-float(e.due-shop.now())/maxf(e.span,1),0,1))
			swimmers.append(f)

func remaining():
	return maxi(0,floori(shop.level()/5.)-shop.state.letters.size())

func draw_reward(milestone):
	var s=shop.state
	if remaining()==0 or milestone!=5*(s.letters.size()+1): return
	var old=s.duplicate(true)
	var pool=shop.market_ids()
	s.letters.append({"id":pool[lottery.randi_range(0,pool.size()-1)],"female":lottery.randi_range(0,1)==1,"claimed":false,"level":milestone})
	if not family.persist(old):
		summary.text="保存失败，抽奖机会已保留"
		return
	show_tab(4)

func claim_reward(index):
	var s=shop.state
	if index<0 or index>=s.letters.size() or s.letters[index].claimed: return
	if shop.quarantine_count()>=s.bays:
		summary.text="检疫缸没有空位，奖励仍保留在邮箱"
		return
	var old=s.duplicate(true)
	var letter=s.letters[index]
	var fish={"id":int(letter.id),"female":letter.female,"inside":false,"until":shop.now()+300}
	family.register(fish,"生涯奖励 Lv.%d"%letter.level)
	s.owned.append(fish)
	letter.claimed=true
	letter.uid=fish.uid
	if not family.persist(old):
		summary.text="保存失败，奖励仍保留在邮箱"
		return
	shop.refresh()
	show_tab(4)
	summary.text="已送入检疫缸，5 分钟后可移入主缸"

func mailbox():
	var s=shop.state
	var earned=floori(shop.level()/5.)
	heading("生涯奖励     ·     Lv.%d      下次解锁 Lv.%d      可抽 %d 次"%[shop.level(),5*(earned+1),remaining()])
	var row=Control.new()
	row.custom_minimum_size.y=57
	list.add_child(row)
	shop.caption(shop.put(row,Label.new(),0,0,494,55),"每 5 级抽一次   /   %d 个商店品种等概率，公母各半"%shop.market_ids().size(),16)
	var milestone=5*(s.letters.size()+1)
	shop.btn(shop.put(row,Button.new(),510,4,215,46),"Lv.%d   ·   "%milestone+("抽取一条" if remaining() else "尚未解锁"),draw_reward.bind(milestone),true).disabled=remaining()==0
	var n=shop.quarantine_count()
	summary.text="检疫缸没有空位，奖励仍保留在邮箱" if n>=s.bays else "检疫缸  %d / %d    ·    邮件长期保留"%[n,s.bays]
	if s.letters.is_empty() and not gift_count():
		line("还没有邮件。抽到的小鱼会先送到这里，领取后开始检疫。")
	for claimed in [false,true]:
		if claimed: supply_cards()
		for idx in range(s.letters.size()-1,-1,-1):
			var letter=s.letters[idx]
			if letter.claimed!=claimed: continue
			var card=Panel.new()
			card.custom_minimum_size.y=107
			list.add_child(card)
			card.add_theme_stylebox_override("panel",shop.style("f6efda" if claimed else "e9f5df","d9c89e"))
			var art=preload("res://portrait.gd").new()
			art.palette=family.palette(letter)
			art.female=letter.female
			shop.put(card,art,9,6,202,94)
			shop.caption(shop.put(card,Label.new(),211,8,301,42),"Lv.%d    ·    %s   %s"%[letter.level,shop.Models.title(art.palette[0]),shop.sex(letter)],18)
			shop.caption(shop.put(card,Label.new(),211,52,301,36),art.palette[7]+"    /    "+shop.RANK[art.palette[3]],16,"706342")
			var label="已领取  #"+letter.uid if claimed else "领取至检疫缸"
			shop.btn(shop.put(card,Button.new(),535,30,187,46),label,claim_reward.bind(idx),not claimed).disabled=claimed

# Each five-level block alternates currency and useful supplies.
func gift_count():
	return maxi(0,shop.level()-floori(shop.level()/5.)-shop.state.gifts.size())

func gift(level):
	var reward=[0,25,35,30,50][level%5]+mini(50,5*floori(level/5.))
	var media=0 if level%10==3 else (1 if level%10==8 else -1)
	return [reward,media]

func collect(requested):
	var s=shop.state
	var old=s.duplicate(true)
	var levels=range(1,shop.level()+1) if requested==0 else [requested]
	var amount=0
	var items=0
	for level in levels:
		var key=str(level)
		if level<1 or level>shop.level() or level%5==0 or s.gifts.has(key): continue
		var reward=gift(level)
		s.gifts[key]=true
		amount+=reward[0]
		if reward[1]>=0:
			s.media[reward[1]]+=1
			items+=1
	if not amount: return
	s.coins+=amount
	if not family.persist(old):
		summary.text="保存失败，奖励仍保留在邮箱"
		return
	shop.refresh()
	show_tab(4)
	summary.text="已领取 %d 金币"%amount+("  ·  净水耗材 %d 份"%items if items else "")

func supply_cards():
	heading("成长补给    ·    %d 份待领    /    不占用检疫缸"%gift_count())
	for level in range(shop.level(),0,-1):
		if level%5==0 or shop.state.gifts.has(str(level)): continue
		var row=Panel.new()
		row.custom_minimum_size.y=60
		row.add_theme_stylebox_override("panel",shop.style("fff0c6","ead199"))
		list.add_child(row)
		var reward=gift(level)
		var label="Lv.%d    ·    %d 金币"%[level,reward[0]]
		if reward[1]>=0: label+="    +    "+shop.gear.MEDIA[reward[1]]+" × 1"
		shop.caption(shop.put(row,Label.new(),14,7,460,46),label,18)
		shop.btn(shop.put(row,Button.new(),535,8,187,44),"领取补给",collect.bind(level),true)
