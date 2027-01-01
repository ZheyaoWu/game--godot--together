extends ColorRect

const Stock=preload("res://shoal_store.gd")
var shop
var db
var board=Panel.new()
var amount
var male
var female
var target
var primary
var detail
var summary
var alert
var receipt
var species=-1
var elite=false
var groups={}
var rows={}
var chosen=-1
var scroll
var last=-1
var selected_dest
var buy_day

func _ready():
	shop=get_parent()
	db=shop.storage.db
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color=Color("082b2bed")
	shop.put(self,board,0,0,906,512)
	board.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	board.add_theme_stylebox_override("panel",shop.style("faf6eb","87ab91",22))
	hide()

func label(x,y,w,h,txt,sz=17,ink="24564b"):
	var n=shop.caption(shop.put(board,Label.new(),x,y,w,h),txt,sz,ink)
	n.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	return n

func button(x,y,w,txt,fn,accent=false):
	return shop.btn(shop.put(board,Button.new(),x,y,w,42),txt,fn,accent)

func field(x,y,w,value):
	var n=shop.put(board,LineEdit.new(),x,y,w,44)
	n.add_theme_constant_override("minimum_character_width",2)
	n.size.x=w
	n.text=str(value)
	n.alignment=HORIZONTAL_ALIGNMENT_CENTER
	n.add_theme_font_size_override("font_size",21)
	n.add_theme_color_override("font_color",Color("174e45"))
	n.add_theme_color_override("caret_color",Color("174e45"))
	n.add_theme_stylebox_override("normal",shop.style("ffffff","9fbeaf",10))
	n.add_theme_stylebox_override("focus",shop.style("00000000","d49645",10))
	n.text_changed.connect(func(_v): update_details())
	return n

func number(n):
	return n.text.to_int() if n.text.length()<=6 and n.text.is_valid_int() and not n.text.begins_with("-") else -1

func start(title):
	for child in board.get_children():
		board.remove_child(child)
		child.queue_free()
	move_to_front()
	show()
	var focus=get_viewport().gui_get_focus_owner()
	if focus: focus.release_focus()
	label(30,16,295,46,title,26)
	label(352,16,436,46,"独立检疫池  ·  已用 %d / %d 点"%[Stock.used(shop.state.batch_fish),Stock.BATCH_LIMIT],17,"6d7259")
	button(792,18,86,"返回",close_panel)
	detail=label(352,220,528,38,"",18)
	summary=label(352,264,528,38,"",18)
	alert=label(352,309,528,61,"",16,"9e5022")
	alert.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	receipt=label(30,448,848,42,"",17)
	receipt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	receipt.add_theme_stylebox_override("normal",shop.style("e8f1e5","d7e5d6",12))

func close_panel():
	hide()
	groups.clear()
	rows.clear()
	for child in board.get_children():
		board.remove_child(child)
		child.queue_free()

func _input(event):
	if visible and event.is_action_pressed("ui_cancel"):
		close_panel()
		get_viewport().set_input_as_handled()

func order(id,royal):
	species=id
	elite=royal
	buy_day=shop.state.day
	start("批量购买")
	var price=shop.STOCK[id][2]*(5 if elite else 1)
	var card=shop.put(board,Panel.new(),28,84,296,278)
	card.add_theme_stylebox_override("panel",shop.style("e6f1e5","c2d8c1",16))
	shop.caption(shop.put(card,Label.new(),0,22,296,42),("精英 · " if elite else "")+shop.Models.title(shop.STOCK[id][0]),21)
	var art=preload("res://portrait.gd").new()
	art.palette=shop.family.palette({"id":id,"elite":elite})
	shop.put(card,art,16,80,264,85)
	shop.caption(shop.put(card,Label.new(),0,176,296,36),"每尾 %d 金币"%price,19)
	shop.caption(shop.put(card,Label.new(),0,216,296,36),"持有 %d 金币"%shop.state.coins,16,"806c52")
	button(28,384,296,"查看批量检疫",manage)
	label(352,83,100,44,"购买数量")
	amount=field(453,83,92,clampi(floori(float(shop.state.coins)/price),1,10))
	for i in 4:
		var preset=[10,50,100,300][i]
		button(556+i*82,84,76,str(preset),quantity.bind(preset))
	label(352,141,100,44,"公母比例")
	male=field(453,141,64,1)
	label(517,140,35,44,"∶",22).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	female=field(552,141,64,1)
	for i in 3:
		var ratio=[[1,2],[1,0],[0,1]][i]
		button(630+i*85,142,78,["1∶2","全公","全母"][i],set_ratio.bind(ratio))
	primary=button(352,384,526,"确认购买并检疫",purchase,true)
	receipt.text="每批最多 %d 尾   ·   自动检疫 5 分钟   ·   期满后选缸移入，可继续暂养"%Stock.MAX_ORDER
	update_details()

func quantity(n):
	amount.text=str(n)
	update_details()

func set_ratio(ratio):
	male.text=str(ratio[0])
	female.text=str(ratio[1])
	update_details()

func purchase():
	if species<0 or not visible or primary.disabled: return
	if shop.page==1 and buy_day!=shop.state.day:
		close_panel()
		shop.notice.text="每日商店已刷新，请重新选择"
		return
	var count=number(amount)
	var problem=db.buy_order(species,elite,count,number(male),number(female))
	if problem!="":
		alert.text=problem
		return
	var msg="第 %d 批  ·  %s %d 尾已送检  ·  余 %d 金币"%[shop.state.batch_serial,shop.STOCK[species][0],count,shop.state.coins]
	shop.notice.text=msg
	manage(int(shop.state.batch_serial),msg)

func manage(preferred=-1,msg=""):
	var offset=scroll.scroll_vertical if visible and species<0 and is_instance_valid(scroll) else 0
	species=-1
	start("批量检疫")
	receipt.text=msg if msg else "每批独立计时，离线也计入 5 分钟   ·   期满后可整批移入，或修改本次数量分开放养"
	groups.clear()
	rows.clear()
	for e in shop.state.batch_fish:
		var key=int(e.batch_id)
		if not groups.has(key): groups[key]=[]
		groups[key].append(e)
	if groups.is_empty():
		chosen=-1
		label(0,163,906,60,"暂无待入缸的批次",24).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label(0,220,906,42,"在商店选择「批量购买」，或从仓库鱼池选择「送批量检疫池」。").horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		return
	scroll=shop.put(board,ScrollContainer.new(),26,82,304,343)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var stack=VBoxContainer.new()
	scroll.add_child(stack)
	stack.add_theme_constant_override("separation",9)
	var keys=groups.keys()
	keys.reverse()
	for key in keys:
		var row=shop.btn(Button.new(),"",select_batch.bind(key))
		row.custom_minimum_size=Vector2(280,76)
		row.add_theme_font_size_override("font_size",16)
		stack.add_child(row)
		rows[key]=row
	scroll.set_deferred("scroll_vertical",offset)
	label(352,82,96,44,"目标鱼缸")
	target=shop.put(board,OptionButton.new(),453,82,425,44)
	shop.paint(target,false)
	target.item_selected.connect(func(_i):
		selected_dest=target.get_selected_metadata()
		update_details())
	var s=shop.state
	if Stock.has_river(s): add_target("洄游巨缸  ·  余 %d 点"%maxi(0,Stock.RIVER_LIMIT-Stock.used(s.river.owned)),Stock.RIVER)
	for tier in s.order:
		var tank=s if tier==s.tier else s.racks[str(tier)]
		var free=shop.gear.LIMIT[tier]-(shop.previews.size() if tier==s.tier else tank.owned.size())
		add_target("%d 号缸  ·  %d cm  ·  %s"%[s.order.find(tier)+1,shop.gear.LENGTH[tier],"余 %d 尾"%free if tank.wet else "未注水"],tier)
	add_target("庭院圆池  ·  余 %d 尾"%(Stock.LIMIT-s.outdoor.size()),Stock.POND)
	if s.lotus_open: add_target("听荷池  ·  余 %d 尾"%(Stock.LOTUS_LIMIT-s.lotus_pool.size()),Stock.LOTUS)
	add_target("仓库鱼池  ·  余 %d 尾  ·  取出需重新检疫"%(db.capacity()-s.holding.size()),Stock.STORE)
	label(352,150,96,44,"本次数量")
	amount=field(453,150,105,1)
	button(574,151,134,"整批",func(): quantity(groups[chosen].size()))
	button(722,151,156,"按余量填入",fit_target)
	primary=button(352,384,526,"整批入缸",transfer,true)
	select_batch(preferred if groups.has(preferred) else keys[0])

func add_target(txt,dest):
	target.add_item(txt)
	var i=target.item_count-1
	target.set_item_metadata(i,dest)
	if dest==selected_dest or (selected_dest==null and dest==shop.state.tier and not Stock.has_river(shop.state)):
		target.select(i)

func select_batch(key):
	chosen=key
	amount.text=str(groups[chosen].size())
	update_rows()
	for k in rows: shop.paint(rows[k],k==chosen)

func update_rows():
	last=shop.now()
	for key in groups:
		var group=groups[key]
		var e=group[0]
		var name_text=("精英 · " if e.get("elite",false) else "")+shop.Models.title(shop.STOCK[int(e.id)][0])
		if group.any(func(f):return f.id!=e.id or f.get("elite",false)!=e.get("elite",false)): name_text="混合鱼群"
		var left=maxi(0,int(e.until)-last)
		var clock="检疫 %02d:%02d"%[floori(left/60.),left%60] if left else "检疫完成"
		rows[key].text="第 %d 批   ·   %s\n%d 尾   ·   %s"%[key,name_text,group.size(),clock]
	update_details()

func _process(_dt):
	if visible and species<0 and not groups.is_empty() and last!=shop.now(): update_rows()

func fit_target():
	var group=groups[chosen]
	var dest=target.get_selected_metadata()
	var low=0
	var high=group.size()
	while low<high:
		var mid=ceili((low+high)*.5)
		if db.destination_problem(Stock.BATCH,group.slice(0,mid),dest)=="": low=mid
		else: high=mid-1
	quantity(maxi(low,1))

func update_details():
	var n=number(amount)
	primary.disabled=true
	if species>=0:
		var q=db.quote_order(species,elite,n,number(male),number(female))
		detail.text="公 %d 尾   ·   母 %d 尾   ·   共 %d 尾"%[q.males,n-q.males,n] if q.group else ""
		summary.text="合计 %d 金币    ·    检疫占用 %d 点"%[q.total,Stock.used(q.group)] if q.group else ""
		alert.text=q.error
		if q.error=="":
			primary.disabled=false
			alert.text="付款后剩余 %d 金币"%int(shop.state.coins-q.total)
			if Stock.has_river(shop.state):
				var free=Stock.RIVER_LIMIT-Stock.used(shop.state.river.owned)
				alert.text+="   ·   巨缸余 %d 点"%free
				if Stock.used(q.group)>free: alert.text+="，需分批或换缸"
		return
	var group=groups[chosen]
	var dest=target.get_selected_metadata()
	if n<1 or n>group.size():
		detail.text=""
		summary.text=""
		primary.text="移入所选鱼缸"
		alert.text="本次可移入 1 至 %d 尾"%group.size()
		return
	var part=group.slice(0,n)
	var girls=part.filter(func(e):return e.female).size()
	detail.text="本次公 %d 尾   ·   母 %d 尾   ·   占用 %d 点"%[n-girls,girls,Stock.used(part)]
	summary.text="第 %d 批   ·   移入后留池 %d 尾"%[chosen,group.size()-n]
	var waiting=group[0].until>shop.now()
	alert.text=db.destination_problem(Stock.BATCH,part,dest)
	primary.disabled=waiting or alert.text!=""
	if alert.text=="": alert.text="检疫完成后即可移入所选鱼缸" if waiting else "检疫完成，目标空间足够"
	primary.text=("整批移入" if n==group.size() else "移入 %d 尾"%n)+"   ·   "+target.text.get_slice("  ·  ",0)

func transfer():
	if not visible or species>=0 or not groups.has(chosen) or primary.disabled: return
	var count=number(amount)
	if count<1 or count>groups[chosen].size(): return
	var ids={}
	for e in groups[chosen].slice(0,count): ids[e.uid]=true
	var error=db.move(Stock.BATCH,ids,target.get_selected_metadata())
	if error!="":
		alert.text=error
		return
	var msg="第 %d 批   ·   已移入%s %d 尾"%[chosen,target.text.get_slice("  ·  ",0),count]
	if shop.storage.shade.visible:
		shop.storage.render(shop.storage.list.scroll_vertical)
	else:
		shop.notice.text=msg
		if shop.page==0: shop.update_unlocks()
	manage(chosen,msg)
