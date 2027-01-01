extends Node
const Stock=preload("res://shoal_store.gd")
var shop
var db
var shade=ColorRect.new()
var board=Panel.new()
var list=ScrollContainer.new()
var grid=GridContainer.new()
var species=OptionButton.new()
var limit=OptionButton.new()
var target=OptionButton.new()
var status=Label.new()
var title=Label.new()
var ponds=Button.new()
var purchase=ConfirmationDialog.new()
var expand=Button.new()
var batches=Button.new()
var transfer=Button.new()
var store_button=Button.new()
var confirm=ConfirmationDialog.new()
var receipt=RichTextLabel.new()
var detail=Panel.new()
var tabs=[]
var picks={}
var src=Stock.MAIN
var shown=[]
var boxes={}
var pending=[]
var destination
var offsets={}
var previous_page=-1
var previous_scroll=0

var sparkles=[]
var net=false
var overlay=Control.new()
var quick=Button.new()
var net_button=Button.new()
var guide=Label.new()

var last=-1

func _ready():
	shop=get_parent()
	db=Stock.new(shop)
	shop.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color=Color("092829bc")
	shade.hide()
	shop.put(shade,board,0,0,1010,598)
	board.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	board.add_theme_stylebox_override("panel",shop.style("fff9e9","87ab91",20))
	for j in 5:
		tabs.append(shop.btn(shop.put(board,Button.new(),15+j*99,14,96,43),["当前主缸","检疫池","育苗区","仓库鱼池","室外鱼池"][j],open.bind(Stock.POND if j==4 else -1-j)))
	tabs.append(shop.btn(shop.put(board,Button.new(),510,14,96,43),"洄游巨缸",open.bind(Stock.RIVER)))
	shop.caption(shop.put(board,title,608,13,298,44),"",14)
	shop.btn(shop.put(board,Button.new(),908,14,82,42),"关闭",close)
	shop.put(board,species,20,69,190,40)
	species.add_item("全部品种")
	for item in shop.STOCK: species.add_item(item[0])
	shop.put(board,limit,220,69,159,40)
	limit.add_item("全部品质")
	for text in Stock.QUALITY: limit.add_item(text+"及以下")
	for m in [species,limit]:
		shop.paint(m,false)
		m.item_selected.connect(filter_changed)
	shop.btn(shop.put(board,Button.new(),390,69,128,40),"全选可用",select_all,true)
	shop.btn(shop.put(board,Button.new(),528,69,90,40),"取消勾选",clear_all)
	shop.btn(shop.put(board,ponds,807,69,181,40),"",change_pool)
	add_child(purchase)
	purchase.title="解锁园林 · 听荷池"
	purchase.ok_button_text="确认解锁"
	purchase.cancel_button_text="取消"
	purchase.confirmed.connect(buy_pool)
	shop.btn(shop.put(board,expand,630,69,358,40),"",upgrade)
	shop.btn(shop.put(board,batches,806,69,182,40),"批量检疫",func(): shop.batches.manage(),true)
	shop.put(board,list,19,120,972,345)
	list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	list.add_child(grid)
	grid.columns=5
	grid.add_theme_constant_override("h_separation",10)
	grid.add_theme_constant_override("v_separation",10)
	shop.caption(shop.put(board,status,20,469,746,48),"",16)
	shop.btn(shop.put(board,Button.new(),771,471,103,42),"锁定所选",protect.bind(true))
	shop.btn(shop.put(board,Button.new(),884,471,103,42),"解锁所选",protect.bind(false))
	shop.put(board,target,20,527,250,48)
	shop.paint(target,false)
	target.item_selected.connect(func(_i): summary())
	shop.btn(shop.put(board,transfer,281,527,205,48),"",request_target,true)
	shop.btn(shop.put(board,store_button,497,527,210,48),"送入仓库",request.bind(Stock.STORE))
	shop.btn(shop.put(board,Button.new(),717,527,270,48),"出售所选 / 全部符合项",request.bind(Stock.SALE))
	shop.put(shade,detail,0,0,488,396)
	detail.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	detail.add_theme_stylebox_override("panel",shop.style("fffaeb","79b69c",20))
	detail.hide()
	add_child(homes)
	homes.add_theme_stylebox_override("panel",shop.style("fff9e9","87ab91",20))
	add_child(confirm)
	confirm.add_child(receipt)
	receipt.add_theme_font_size_override("normal_font_size",17)
	receipt.hide()
	confirm.confirmed.connect(execute)
	shop.btn(shop.put(shop,net_button,831,90,73,46),"捞鱼",begin_net,true)
	shop.btn(shop.put(shop,quick,1013,100,123,42),"批量管理",manage_pool,true)
	shop.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(draw_net)
	overlay.gui_input.connect(on_net)
	overlay.hide()
	shop.caption(shop.put(overlay,guide,200,85,750,46),"",17,"fff9df")
	guide.add_theme_stylebox_override("normal",shop.style("153c39ef","91b7a2"))
	shop.btn(shop.put(overlay,Button.new(),395,560,180,50),"取消  Esc",close)
	shop.btn(shop.put(overlay,Button.new(),590,560,180,50),"查看网中鱼",finish_net,true)

func change_pool():
	if src==Stock.LOTUS: open(Stock.POND)
	elif shop.state.lotus_open: open(Stock.LOTUS)
	else:
		purchase.dialog_text="花费 %d 金币解锁听荷池？\n曲岸深池，水深 2.2 米，独立容纳 %d 尾。\n原来的圆池和鱼只都会保留，可在两池之间转移。\n现有 %d 金币"%[Stock.LOTUS_PRICE,Stock.LOTUS_LIMIT,shop.state.coins]
		purchase.popup_centered()

func buy_pool():
	var error=db.unlock()
	if error!="": status.text=error
	else: open(Stock.LOTUS)

func manage_pool():
	open(Stock.FRY if shop.nursery else Stock.CHECK)

func open(group=Stock.MAIN,draw_now=true):
	if shop.elapsed>=0 or shop.walking: return
	if shade.visible: offsets[src]=list.scroll_vertical
	if shop.page!=2:
		previous_page=shop.page
		previous_scroll=shop.grid.get_parent().scroll_vertical
	src=group
	shop.page=2
	shop.modal.hide()
	shop.icons.hide()
	shop.hud.hide()
	shop.action.hide()
	shop.slots.hide()
	shop.note.hide()
	shop.garden.sync()
	shop.guide.update()
	detail.hide()
	board.show()
	shade.show()
	picks.clear()
	species.select(0)
	limit.select(0)
	fill_targets()
	if draw_now: render(offsets.get(src,0))

func refresh_stock():
	var prior=target.selected
	fill_targets()
	if prior>=0 and prior<target.item_count: target.select(prior)
	render(list.scroll_vertical)

func fill_targets():
	target.clear()
	if src==Stock.STORE:
		add_target("先送单尾检疫位",Stock.CHECK)
		add_target("送批量检疫池",Stock.BATCH)
	else:
		for tier in shop.state.order:
			if src==Stock.MAIN and tier==shop.state.tier: continue
			var active=tier==shop.state.tier
			var tank=shop.state if active else shop.state.racks[str(tier)]
			var free=shop.gear.LIMIT[tier]-(shop.previews.size() if active else tank.owned.size())
			add_target("%d 号缸 · %d cm · %s"%[shop.state.order.find(tier)+1,shop.gear.LENGTH[tier],"余 %d"%free if tank.wet else "未注水"],tier)
			if active: target.select(target.item_count-1)
		if shop.state.lotus_open and src!=Stock.LOTUS:
			add_target("听荷池 · 余 %d"%(Stock.LOTUS_LIMIT-shop.state.lotus_pool.size()),Stock.LOTUS)
		if src!=Stock.POND:
			add_target("庭院圆池 · 余 %d"%(Stock.LIMIT-shop.state.outdoor.size()),Stock.POND)
	if src in [Stock.LOTUS,Stock.POND] and shop.state.lotus_open: target.select(target.item_count-1)
	tabs[5].visible=Stock.has_river(shop.state)
	shop.paint(tabs[5],src==Stock.RIVER)
	if tabs[5].visible and src not in [Stock.RIVER,Stock.STORE]:
		add_target("洄游巨缸 · 余 %d 点"%maxi(0,Stock.RIVER_LIMIT-Stock.used(shop.state.river.owned)),Stock.RIVER)
		if shop.room_return.get("river",false): target.select(target.item_count-1)
	transfer.disabled=target.item_count==0
	transfer.text="送检疫池" if src==Stock.STORE else ("转缸" if src==Stock.MAIN else "一键入缸")
	transfer.tooltip_text="未勾选时处理所有符合条件的小鱼"
	store_button.visible=src!=Stock.STORE
	if target.item_count==0: target.text="暂无其他缸"
	for j in 5: shop.paint(tabs[j],(src in [Stock.POND,Stock.LOTUS]) if j==4 else src==-1-j)

func add_target(text,id):
	target.add_item(text)
	target.set_item_metadata(target.item_count-1,id)

func close():
	clear_detail()
	if shade.visible: offsets[src]=list.scroll_vertical
	net=false
	overlay.hide()
	shade.hide()
	picks.clear()
	var target_page=previous_page
	previous_page=-1
	shop.show_page(target_page)
	if target_page>=0: shop.grid.get_parent().set_deferred("scroll_vertical",previous_scroll)

func filter_changed(_id):
	picks.clear()
	render(0)

func name_for(e):
	return shop.state.book[e.uid].get("nickname","").strip_edges() if shop.state.book[e.uid].get("nickname","").strip_edges()!="" else "#"+e.uid

func portrait(parent,e,x,y,w,h):
	var art=preload("res://portrait.gd").new()
	art.live=parent==detail and e.has("plumage")
	art.palette=shop.family.palette(e)
	art.female=e.female
	shop.put(parent,art,x,y,w,h)

func render(scroll=0):
	for n in grid.get_children():
		grid.remove_child(n)
		n.queue_free()
	boxes.clear()
	shown.clear()
	drawn.clear()
	sparkles.clear()
	var entries=db.records(src).duplicate()
	if picks: entries.sort_custom(func(a,b):return picks.has(a.uid) and not picks.has(b.uid))
	for e in entries:
		if species.selected>0 and int(e.id)!=species.selected-1: continue
		var grade=db.grade(e)
		if limit.selected>0 and grade>=limit.selected: continue
		shown.append(e)
		var pad=Control.new()
		pad.custom_minimum_size=Vector2(181,156)
		grid.add_child(pad)
	visible_row=-1
	fill_rows(scroll)
	if shown.is_empty():
		var empty=Label.new()
		grid.add_child(empty)
		empty.custom_minimum_size=Vector2(930,280)
		shop.caption(empty,"这里还没有小鱼。可从主缸、检疫池或育苗区送入仓库。" if src==Stock.STORE else "没有符合条件的小鱼",18)
	update_labels()
	summary()
	restore.call_deferred(scroll)

var visible_row=-1
var drawn={}

func fill_rows(scroll):
	var first=maxi(0,floori(scroll/166.)-1) if shown.size()>40 else 0
	if first==visible_row: return
	visible_row=first
	var start=first*5
	var end=mini(shown.size(),start+30 if shown.size()>40 else 40)
	for n in drawn.keys():
		if n>=start and n<end: continue
		var e=drawn[n]
		boxes.erase(e.uid)
		var old=grid.get_child(n).get_child(0)
		old.get_parent().remove_child(old)
		old.queue_free()
		drawn.erase(n)
	sparkles=sparkles.filter(func(g):return is_instance_valid(g) and g.is_inside_tree())
	for n in range(start,end):
		if drawn.has(n): continue
		var e=shown[n]
		drawn[n]=e
		var grade=db.grade(e)
		var cell=Panel.new()
		grid.get_child(n).add_child(cell)
		cell.size=Vector2(181,156)
		cell.custom_minimum_size=Vector2(181,156)
		var style=shop.style("fff0cf" if e.get("elite",false) else "ffedf9" if grade==5 else "f4f9ee","da9036" if e.get("elite",false) else Stock.EDGE[grade],13)
		style.set_border_width_all(3)
		cell.add_theme_stylebox_override("panel",style)
		var b=shop.put(cell,Button.new(),4,4,173,148)
		b.flat=true
		b.pressed.connect(show_detail.bind(e))
		var name_label=shop.caption(shop.put(cell,Label.new(),9,5,78,28),name_for(e),15)
		name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		portrait(cell,e,9,31,163,65)
		var tag=shop.caption(shop.put(cell,Label.new(),6,96,169,24),shop.STOCK[int(e.id)][0]+" · "+("精英" if e.get("elite",false) else Stock.QUALITY[grade]),15)
		if grade==5:
			var gem=shop.caption(shop.put(cell,Label.new(),10,37,34,26),"✦",21,"f22b98")
			sparkles.append(gem)
		var state_label=shop.caption(shop.put(cell,Label.new(),5,120,171,26),"",14,"577159")
		var price=shop.caption(shop.put(cell,Label.new(),88,5,51,27),"%d 金"%db.value(e,src),13,"995319")
		price.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var tick=shop.put(cell,CheckBox.new(),137,3,40,35)
		tick.button_pressed=picks.has(e.uid)
		tick.toggled.connect(mark.bind(e.uid))
		boxes[e.uid]=[tick,state_label]
	update_labels()

func restore(scroll):
	await get_tree().process_frame
	if is_instance_valid(list): list.scroll_vertical=scroll

func update_labels():
	for e in shown:
		if not boxes.has(e.uid): continue
		var why=db.locked(e,src)
		var label=boxes[e.uid][1]
		label.add_theme_color_override("font_color",Color("577159"))
		label.text=("精英 · " if e.get("elite",false) else "")+e.fin+" · "+shop.sex(e) if why=="" else why+(" "+shop.clock_text(ceili(e.until-shop.now())) if src in [Stock.FRY,Stock.CHECK] else "")

		if e.get("protected_sale",false):
			label.text="已锁定 · "+label.text
			label.add_theme_color_override("font_color",Color("a85522"))

func summary():
	var s=shop.state
	title.text="金币 %d  ·  仓库 %d/%d  ·  检疫 %d/%d"%[s.coins,s.holding.size(),db.capacity(),shop.quarantine_count(),s.bays]
	ponds.visible=src in [Stock.POND,Stock.LOTUS]
	ponds.text="切换到圆池" if src==Stock.LOTUS else ("切换到听荷池" if s.lotus_open else "解锁听荷池 %d"%Stock.LOTUS_PRICE)
	batches.visible=src in [Stock.CHECK,Stock.STORE]
	batches.text="批量检疫  ·  %d 尾"%s.batch_fish.size()
	if batches.visible: expand.text="仓库 +25  ·  %d"%db.price()
	elif src==Stock.LOTUS: expand.text="听荷池 %d/%d"%[s.lotus_pool.size(),Stock.LOTUS_LIMIT]
	elif src==Stock.POND: expand.text="参观圆池 %d/%d"%[s.outdoor.size(),Stock.LIMIT]
	else: expand.text="仓库扩容  +25 格  ·  %d 金币"%db.price()
	# Apply the new label before resizing, so the warehouse price cannot set the pond button minimum.
	expand.add_theme_font_size_override("font_size",15 if ponds.visible or batches.visible else 18)
	ponds.add_theme_font_size_override("font_size",16)
	expand.size.x=165 if ponds.visible or batches.visible else 358
	status.text="筛选 %d 尾  ·  已勾选 %d 尾    |    点卡片看详情，未勾选时按筛选结果整批处理"%[shown.size(),picks.size()]
	if src in [Stock.CHECK,Stock.FRY] and target.selected>=0:
		transfer.text="选缸放入" if target.get_selected_metadata()>=0 else ("移入巨缸" if target.get_selected_metadata()==Stock.RIVER else "移入鱼池")
	if src==Stock.RIVER: status.text="洄游巨缸  %d 尾  ·  空间 %d / %d 点  ·  已选 %d 尾"%[s.river.owned.size(),Stock.used(s.river.owned),Stock.RIVER_LIMIT,picks.size()]
	if target.selected>=0 and target.get_selected_metadata()==Stock.RIVER:
		var batch=shown.filter(func(e): return picks.has(e.uid) if picks else db.locked(e,src)=="")
		status.text="按体长和体重计算空间  ·  %s %d 尾  ·  需要 %d 点"%["已选" if picks else "全部可转",batch.size(),Stock.used(batch)]
	transfer.disabled=target.selected<0
	if not transfer.disabled and target.get_selected_metadata()<0:
		for e in shown:
			if (picks.has(e.uid) or picks.is_empty()) and shop.needs_lid(e,target.get_selected_metadata()):
				transfer.disabled=true
				status.text=shop.LID_NOTE
				break

func mark(on,uid):
	if on: picks[uid]=true
	else: picks.erase(uid)
	summary()

func protect(on):
	if picks.is_empty():
		status.text="请勾选需要锁定或解锁的鱼"
		return
	var old=shop.state.duplicate(true)
	for e in db.records(src):
		if picks.has(e.uid): e.protected_sale=on
	if not shop.family.persist(old):
		picks.clear()
		render(list.scroll_vertical)
		status.text=shop.family.error
		return
	clear_all()
	update_labels()
	status.text="已锁定，出售时将跳过" if on else "已解锁"

func clear_all():
	for pair in boxes.values(): pair[0].set_pressed_no_signal(false)
	picks.clear()
	summary()

func select_all():
	picks.clear()
	for e in shown:
		if db.locked(e,src)=="" and not e.get("protected_sale",false): picks[e.uid]=true
	for uid in boxes: boxes[uid][0].set_pressed_no_signal(picks.has(uid))
	summary()

var garden
func upgrade():
	if src in [Stock.POND,Stock.LOTUS]:
		garden=preload("res://outdoor.gd").new()
		garden.room=self
		board.hide()
		shade.add_child(garden)
		return
	pending=[]
	receipt.hide()
	receipt.custom_minimum_size=Vector2.ZERO
	confirm.get_label().show()
	confirm.ok_button_text="确认扩容"
	confirm.title="扩容仓库鱼池"
	confirm.dialog_text="花费 %d 金币，容量从 %d 格增加到 %d 格？"%[db.price(),db.capacity(),db.capacity()+25]
	confirm.popup_centered()

func request_target():
	if target.selected<0: return
	if target.get_selected_metadata()>=0:
		var ids=[]
		for e in shown:
			if picks.has(e.uid) or (picks.is_empty() and db.locked(e,src)==""): ids.append(e.uid)
		if ids.is_empty():
			status.text="没有可以入缸的小鱼"
			return
		choose_home(src,ids,true)
	else: request(target.get_selected_metadata())

func request(dest):
	var explicit=not picks.is_empty()
	var ids={}
	var total=0
	var extra=0
	var premium=[]
	var rows=PackedStringArray()
	var shiny=0
	var skipped=0
	for e in shown:
		if picks and not picks.has(e.uid): continue
		if not picks and db.locked(e,src)!="" and not (src==Stock.CHECK and dest==Stock.SALE): continue
		if dest==Stock.SALE and e.get("protected_sale",false):
			skipped+=1
			continue
		ids[e.uid]=true
		var offer=Stock.quote(shop,e,src==Stock.FRY)
		if dest==Stock.SALE:
			var who=shop.state.book[e.uid].get("nickname","").strip_edges().left(10)
			rows.append("#%s  %s %s%s    ·    %d 金币"%[e.uid,who,shop.STOCK[int(e.id)][0],shop.sex(e),offer.total])
		total+=offer.total
		extra+=offer.bonus
		if offer.bonus: premium.append(offer.detail)
		if db.grade(e)==5: shiny+=1
	if skipped and ids.is_empty():
		status.text="所选小鱼已锁定，未出售"
		return
	var why=db.check(src,ids,dest)
	if why!="":
		status.text=why
		return
	destination=dest
	if dest==Stock.SALE:
		picks=ids.duplicate()
		for uid in boxes: boxes[uid][0].set_pressed_no_signal(picks.has(uid))
	pending=ids.keys()
	var label="出售" if dest==Stock.SALE else ("送入仓库" if dest==Stock.STORE else "移入"+target.text.get_slice(" · ",0))
	confirm.title=label
	confirm.ok_button_text="确认出售" if dest==Stock.SALE else "确认转移"
	confirm.cancel_button_text="取消"
	confirm.dialog_text=("勾选" if explicit else "全部符合条件的")+" %d 尾，确定%s？"%[pending.size(),label]
	if dest==Stock.SALE: confirm.dialog_text+="\n出售将永久删除这 %d 条鱼的日记，共获得 %d 金币。\n想保留日记请取消并放入仓库。已跳过 %d 条锁定鱼。"%[pending.size(),total,skipped]
	if dest==Stock.SALE and ids.keys().any(func(uid):return shop.state.book[uid].origin.begins_with("野采")): confirm.dialog_text+="\n钓获纪录和对应的纪录照会保留。"
	if extra and dest==Stock.SALE:
		confirm.dialog_text+="\n"+(premium[0] if premium.size()==1 else "%d 尾优质孔雀鱼"%premium.size())+" · 已含加价 %d 金币"%extra
	if shiny: confirm.dialog_text+="\n其中有 %d 尾闪光鱼。"%shiny
	receipt.visible=dest==Stock.SALE
	confirm.get_label().visible=not receipt.visible
	receipt.custom_minimum_size=Vector2.ZERO
	if receipt.visible:
		receipt.custom_minimum_size=Vector2(540,mini(384,206+rows.size()*28))
		receipt.text=confirm.dialog_text+"\n\n逐尾售价  ·  已含品质加价\n"+"\n".join(rows)
		receipt.scroll_to_line(0)
		confirm.dialog_text=""
	confirm.reset_size()
	confirm.popup_centered()

func execute():
	if pending.is_empty():
		var msg=db.expand()
		summary()
		status.text=msg
		return
	var scroll=list.scroll_vertical
	var target_index=target.selected
	var kind=species.selected
	var rank=limit.selected
	var error=db.move(src,pending,destination)
	if error!="":
		status.text=error
		return
	var count=pending.size()
	pending=[]
	offsets[src]=scroll
	shade.hide()
	open(src,false)
	if target_index>=0: target.select(target_index)
	species.select(kind)
	limit.select(rank)
	render(scroll)
	status.text="已送入批量检疫池 %d 尾，点右上方「批量检疫」查看"%count if destination==Stock.BATCH else "已处理 %d 尾"%count

var detail_scroll=0
func size_detail(w,h):
	detail.size=Vector2(w,h)
	detail.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)

func ancestry(uid,original):
	clear_detail()
	size_detail(906,526)
	var book=shop.state.book
	var a=book[uid]
	var line=preload("res://lineage.gd")
	shop.caption(shop.put(detail,Label.new(),20,12,866,38),shop.STOCK[int(a.id)][0]+"   /   选育家谱   ·   F%d"%a.gen,22)
	var ids=[a.dad,uid,a.mom]
	for j in 3:
		var card=shop.put(detail,Panel.new(),18+292*j,60,285,324)
		card.add_theme_stylebox_override("panel",shop.style("e0f2df" if j==1 else "f4f0e5","93b99e",14))
		var key=ids[j]
		var title_text=["父鱼","本鱼","母鱼"][j]
		if not book.has(key):
			shop.caption(shop.put(card,Label.new(),0,120,285,50),title_text+"  ·  未知",17)
			continue
		var b=book[key]
		var title_btn=shop.btn(shop.put(card,Button.new(),11,10,263,36),title_text+"  #%s   F%d   "%[key,b.gen]+("母" if b.female else "公"),ancestry.bind(key,original),j==1)
		if j==1: title_btn.mouse_filter=Control.MOUSE_FILTER_IGNORE
		if not b.has("plumage"):
			shop.caption(shop.put(card,Label.new(),0,118,285,60),"旧档未记录品相",16)
			continue
		portrait(card,b,9,47,267,110)
		var v=line.values(b,shop.Models.SHAPE[shop.STOCK[int(b.id)][0]])
		for i in 5:
			var y=156+25*i
			shop.caption(shop.put(card,Label.new(),8,y,69,24),line.NAMES[i],14)
			var meter=shop.put(card,ColorRect.new(),81,y+8,124,8)
			meter.color=Color("d1ded5")
			var ratio=b.plumage[line.KEYS[i]]/line.HIGH[i]
			shop.put(meter,ColorRect.new(),0,0,124.*ratio,8).color=Color("408571" if j==1 else "769287")
			shop.caption(shop.put(card,Label.new(),206,y,72,24),v[i],15)
		var note=b.fin+("   ·   异帆" if b.plumage.patch>0. else "")
		if b.plumage.mutation!="": note+="   ·   新生"+b.plumage.mutation
		shop.caption(shop.put(card,Label.new(),0,284,285,32),note,15,"985626")
	var descendants=shop.put(detail,ScrollContainer.new(),26,395,853,60)
	var row=HBoxContainer.new()
	descendants.add_child(row)
	for key in book:
		var child=book[key]
		if uid in [child.dad,child.mom]:
			shop.btn(add_button(row),"  子代 #"+key+"  ",ancestry.bind(key,original))
	if not row.get_child_count(): shop.caption(shop.put(detail,Label.new(),20,399,866,36),"还没有子代",16)
	shop.caption(shop.put(detail,Label.new(),22,454,663,56),"点击亲鱼或子代逐代查看   ·   面板按成鱼展鳍比例比较\n条形表示相对品种上限，帆比与尾幅以体高为基准。",15)
	shop.btn(shop.put(detail,Button.new(),700,458,180,46),"返回鱼只详情",show_detail.bind(original),true)

func add_button(row):
	var b=Button.new()
	row.add_child(b)
	b.custom_minimum_size=Vector2(130,39)
	return b

func admire(e):
	clear_detail()
	size_detail(978,564)
	detail.add_theme_stylebox_override("panel",shop.style("081d29","488788",18))
	var art=preload("res://portrait.gd").new()
	art.live=true
	art.closeup=true
	art.palette=shop.family.palette(e)
	art.female=e.female
	shop.put(detail,art,17,36,944,472)
	shop.caption(shop.put(detail,Label.new(),22,9,934,36),shop.STOCK[int(e.id)][0]+"   /   高清赏鱼   ·   "+name_for(e),21,"ecfaff")
	shop.caption(shop.put(detail,Label.new(),20,506,586,42),"左键拖动转身   ·   滚轮放大   ·   右键拖动画面",17,"a2d9de")
	shop.btn(shop.put(detail,Button.new(),623,505,150,41),"重置视角",admire.bind(e))
	shop.btn(shop.put(detail,Button.new(),794,505,160,41),"返回鱼只详情",show_detail.bind(e),true)

func show_detail(e):
	size_detail(488,396)
	detail_scroll=list.scroll_vertical
	clear_detail()
	var bio=shop.state.book[e.uid]
	var g=db.grade(e)
	detail.add_theme_stylebox_override("panel",shop.style("fffaf0",Stock.EDGE[g],18))
	detail.show()
	grid.mouse_filter=Control.MOUSE_FILTER_IGNORE
	board.hide()
	shop.caption(shop.put(detail,Label.new(),12,10,464,39),name_for(e)+"   ·   "+shop.Models.title(shop.STOCK[int(e.id)][0]),20)
	portrait(detail,e,72,53,344,147)
	shop.btn(shop.put(detail,Button.new(),17,54,106,38),"高清赏鱼",admire.bind(e),true)
	var place="洄游巨缸" if src==Stock.RIVER else "听荷池" if src==Stock.LOTUS else "庭院圆池" if src==Stock.POND else [shop.tank_name(),"检疫池","育苗区","仓库鱼池"][-1-src]
	var why=db.locked(e,src)
	if e.get("protected_sale",false): why="已锁定 · 禁止出售"
	var desc="%s    ·    %s    ·    %s    ·    F%d    ·    %s\n词条   %s   /   %s    ·    %s\n%s    ·    %s"%[Stock.QUALITY[g],shop.sex(e),bio.get("nature",""),bio.gen,"#"+e.uid,("精英 / " if e.get("elite",false) else "")+e.fin,bio.origin,"变异色" if g==5 else "常规色",place,why if why else "可管理"]
	var offer=Stock.quote(shop,e,src==Stock.FRY)
	desc+=" · 售 %d 金币"%offer.total+("（含加价 %d）"%offer.bonus if offer.bonus else "")
	if int(e.id) in preload("res://lineage.gd").DRAGONS: desc+="   ·   熟悉度 %d/100"%e.get("bond",0)
	if e.has("plumage"):
		shop.btn(shop.put(detail,Button.new(),365,54,106,38),"选育家谱",ancestry.bind(e.uid,e),true)
		desc+="\n"+preload("res://lineage.gd").label(e,shop.Models.SHAPE[shop.STOCK[int(e.id)][0]])
	shop.caption(shop.put(detail,Label.new(),10,196,468,122),desc+"\n"+preload("res://measure.gd").label(e)+("   ·   巨缸 %d 点"%Stock.space(e) if Stock.has_river(shop.state) else ""),15 if e.has("plumage") else 17)
	shop.btn(shop.put(detail,Button.new(),22,327,120,46),"返回",hide_detail)
	shop.btn(shop.put(detail,Button.new(),155,327,143,46),"水族日记",read_diary.bind(e.uid))
	shop.btn(shop.put(detail,Button.new(),311,327,155,46),"取消勾选" if picks.has(e.uid) else "勾选本鱼",pick_one.bind(e.uid),true)

func clear_detail():
	for n in detail.get_children():
		detail.remove_child(n)
		n.queue_free()

func hide_detail():
	clear_detail()
	detail.hide()
	board.show()
	restore.call_deferred(detail_scroll)

func pick_one(uid):
	if boxes.has(uid): boxes[uid][0].button_pressed=not picks.has(uid)
	else: mark(not picks.has(uid),uid)
	hide_detail()

func read_diary(uid):
	# Keep the live selection and scroll position behind the diary.
	shade.hide()
	var d=shop.diary
	d.breed.select(0)
	d.scope.select(0)
	d.open()
	d.shade.visibility_changed.connect(shade.show,CONNECT_ONE_SHOT)
	for i in d.selector.item_count:
		if d.selector.get_item_metadata(i)==uid:
			d.switch(i)
			break

func begin_net():
	net=true
	shop.page=2
	shop.hud.hide()
	shop.icons.hide()
	shop.action.hide()
	shop.garden.sync()
	shop.guide.update()
	picks.clear()
	overlay.show()
	overlay.mouse_default_cursor_shape=Control.CURSOR_CROSS

func finish_net():
	if not picks: return
	var selected=picks.duplicate()
	net=false
	overlay.hide()
	open(Stock.MAIN,false)
	picks=selected
	render(0)

func nearest(p,stock):
	var best=INF
	var found=""
	var cam=shop.get_viewport().get_camera_3d()
	for f in stock:
		if not is_instance_valid(f) or f.is_queued_for_deletion() or not f.is_visible_in_tree(): continue
		var center=cam.unproject_position(f.global_position)
		var end=cam.unproject_position(f.global_position+f.basis.x*.49)
		var gap=p.distance_to(Geometry2D.get_closest_point_to_segment(p,end,center+(center-end)*1.7))
		if gap<best and gap<(25. if net else 15.):
			found=stock[f]
			best=gap
	return found

func on_net(e):
	var click=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed
	if not click and not (e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT): return
	var stock=net_stock()
	var uid=nearest(e.position,stock)
	if uid=="" or shop.family.busy(uid): return
	if picks.has(uid) and click: picks.erase(uid)
	elif not picks.has(uid):
		picks[uid]=true
		var caught=stock.find_key(uid)
		if caught: shop.clearance.startle(caught.position,caught,stock.keys().filter(func(f): return picks.has(stock[f])))
	overlay.queue_redraw()

func net_stock():
	var result={}
	for i in shop.previews: result[shop.previews[i]]=shop.state.owned[i].uid
	return result

func draw_net():
	var cam=shop.get_viewport().get_camera_3d()
	var stock=net_stock()
	for fish in stock:
		if picks.has(stock[fish]):
			var pos=cam.unproject_position(fish.global_position)
			overlay.draw_arc(pos,20,0,TAU,36,Color("ffdf76"),2,true)
	var p=overlay.get_local_mouse_position()
	overlay.draw_line(p+Vector2(20,20),p+Vector2(105,105),Color("ad7345"),8,true)
	overlay.draw_circle(p,27,Color("b6ebf942"))
	for j in range(-20,21,7):
		var h=sqrt(729.-j*j)
		overlay.draw_line(p+Vector2(-h,j),p+Vector2(h,j),Color("defaf59b"),1,true)
		overlay.draw_line(p+Vector2(j,-h),p+Vector2(j,h),Color("defaf59b"),1,true)
	overlay.draw_arc(p,27,0,TAU,48,Color("e0ffff"),3,true)

func _process(_dt):
	var free=shop.visible and shop.page<0 and shop.elapsed<0 and not shop.garden.editing and not shop.journal.shade.visible and not shop.diary.shade.visible and not shop.feeding.death_layer.visible
	net_button.visible=free and not shop.viewing and shop.state.wet
	quick.visible=free and shop.viewing
	if net:
		var uid=nearest(overlay.get_local_mouse_position(),net_stock())
		guide.text="点击或拖网选鱼  ·  再点放回    |    已捞 %d 尾    %s"%[picks.size(),shop.family.label(uid) if uid else ""]
		overlay.queue_redraw()
	if not shade.visible: return
	fill_rows(list.scroll_vertical)
	for gem in sparkles: gem.modulate.a=.62+.38*sin(Time.get_ticks_msec()*.005)
	if last!=shop.now():
		last=shop.now()
		update_labels()

func _unhandled_input(e):
	if shop.walking or purchase.visible or confirm.visible or homes.visible: return
	if e.is_action_pressed("ui_cancel") and (net or shade.visible):
		if is_instance_valid(garden): garden.finish()
		elif detail.visible: hide_detail()
		else: close()
		get_viewport().set_input_as_handled()
		return
	if not quick.visible or shop.choice.visible or not e is InputEventMouseButton or not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT: return
	var stock={}
	for f in shop.get_parent().pool.get_children():
		if f.has_meta("patient_uid"): stock[f]=f.get_meta("patient_uid")
	if not shop.nursery and shop.viewing and not shop.med.room.wide:
		for item in shop.med.room.swimmers:
			if floori(item[3]/3.)==shop.quarantine_page: stock[item[0]]=item[0].get_meta("patient_uid")
	var uid=nearest(e.position,stock)
	if not uid: return
	get_viewport().set_input_as_handled()
	choose_home(Stock.FRY if shop.nursery else Stock.CHECK,[uid])

var homes=PopupPanel.new()
var home_cards

func choose_home(source,ids,batch=false):
	if ids.is_empty(): return
	if is_instance_valid(home_cards):
		homes.remove_child(home_cards)
		home_cards.queue_free()
	home_cards=VBoxContainer.new()
	homes.add_child(home_cards)
	var heading=Label.new()
	home_cards.add_child(heading)
	shop.caption(heading,tr("选择目标鱼缸   ·   %d 尾    /    鱼缸正面实景")%ids.size(),21)
	var scroller=ScrollContainer.new()
	scroller.custom_minimum_size=Vector2(852,mini(444,ceili((shop.state.order.size()+int(Stock.has_river(shop.state)))/3.)*222))
	home_cards.add_child(scroller)
	var cards=GridContainer.new()
	cards.columns=3
	scroller.add_child(cards)
	for tier in shop.state.order:
		var active=tier==shop.state.tier
		var tank=shop.state if active else shop.state.racks[str(tier)]
		var why=db.check(source,ids,tier)
		var free=shop.gear.LIMIT[tier]-(shop.previews.size() if active else tank.owned.size())
		var b=Button.new()
		cards.add_child(b)
		b.custom_minimum_size=Vector2(273,217)
		shop.paint(b,why=="" and active)
		b.disabled=why!=""
		b.tooltip_text=why
		var title_text="%d 号缸%s  ·  %s cm"%[shop.state.order.find(tier)+1,"  当前" if active else "",shop.gear.SIZE[tier]]
		shop.caption(shop.put(b,Label.new(),4,4,265,34),title_text,16)
		shop.photos.insert(b,tank,9,40,255,111)
		var species_list=[]
		for entry in tank.owned:
			var name_text=shop.STOCK[int(entry.id)][0]
			if entry.inside and not name_text in species_list: species_list.append(name_text)
		var tags="、".join(species_list.slice(0,2))+(" 等" if species_list.size()>2 else "")
		var summary_label=shop.caption(shop.put(b,Label.new(),5,151,263,27),"余 %d 位  ·  "%free+(tags if tags else "空缸"),14)
		summary_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		var line=shop.caption(shop.put(b,Label.new(),6,176,261,32),why if why else "放入这口缸",15,"ae4124" if why else "28683e")
		line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		b.pressed.connect(move_home.bind(source,ids,tier,batch))
	if source!=Stock.RIVER and Stock.has_river(shop.state):
		var why=db.check(source,ids,Stock.RIVER)
		var b=Button.new()
		cards.add_child(b)
		b.custom_minimum_size=Vector2(273,217)
		shop.paint(b,why=="")
		b.disabled=why!=""
		b.tooltip_text=why
		shop.caption(shop.put(b,Label.new(),4,12,265,40),"洄游   /   淡水巨缸",20)
		shop.caption(shop.put(b,Label.new(),4,66,265,32),"本批需要 %d 点"%Stock.used(db.records(source).filter(func(e):return ids.has(e.uid))),16)
		shop.caption(shop.put(b,Label.new(),4,109,265,32),"余 %d 点  ·  负担 %d%%"%[maxi(0,Stock.RIVER_LIMIT-Stock.used(shop.state.river.owned)),shop.state.river.burden],16)
		var note=shop.caption(shop.put(b,Label.new(),5,162,263,40),why if why else "放入巨缸",15,"ae4124" if why else "28683e")
		note.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		b.pressed.connect(move_home.bind(source,ids,Stock.RIVER,batch))
	var cancel=Button.new()
	home_cards.add_child(cancel)
	shop.btn(cancel,"取消",homes.hide)
	homes.reset_size()
	homes.popup_centered()

func move_home(source,ids,tier,batch):
	homes.hide()
	if batch:
		for i in target.item_count:
			if target.get_item_metadata(i)==tier: target.select(i)
		for uid in ids:
			picks[uid]=true
			if boxes.has(uid): boxes[uid][0].set_pressed_no_signal(true)
		request(tier)
		return
	var result=db.move(source,ids,tier)
	shop.note.text=result if result else ("已移入洄游巨缸  ·  " if tier==Stock.RIVER else "已移入 %d 号缸    ·    "%(shop.state.order.find(tier)+1))+shop.family.label(ids[0])
