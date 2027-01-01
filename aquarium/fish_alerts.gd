extends CanvasLayer

# Driven by the live tank or the house. Display tanks never own a clock.
const Stock=preload("res://shoal_store.gd")
var shop
var db
var toast=Label.new()
var last=-1
var expires=0
var retry_at=0

func _ready():
	shop=get_parent()
	db=shop.storage.db
	layer=92
	add_child(toast)
	toast.mouse_filter=Control.MOUSE_FILTER_IGNORE
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast.offset_left=-405
	toast.offset_right=405
	toast.offset_top=-63
	toast.offset_bottom=-9
	toast.grow_vertical=Control.GROW_DIRECTION_BEGIN
	toast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	shop.caption(toast,"",17,"f1fff3")
	toast.add_theme_stylebox_override("normal",shop.style("113f3bf2","85ceae",16))
	hide()

func open_log():
	if shop.page<0: shop.storage.open(Stock.CHECK)
	shop.batches.history()

func display(text):
	toast.text=text
	expires=Time.get_ticks_msec()+7500
	show()

func tick(room=null):
	if expires:
		if Time.get_ticks_msec()>=expires: expires=0
		var drawer=room.nav if room else shop.drawer
		visible=expires>0 and not drawer.menu.visible
	var stamp=shop.now()
	if stamp==last: return
	last=stamp
	if stamp<retry_at or shop.preview or shop.walking!=(room!=null): return
	if room:
		if room.leaving or room.locked or not room.built or room!=shop.gallery_cache: return
		if room.river and room.river.flush_time>=0: return
	elif shop.elapsed>=0 or shop.feeding.death_layer.visible or shop.garden.editing: return
	var box=shop.storage
	if box.confirm.visible or box.homes.visible or box.net or is_instance_valid(box.garden): return
	settle(stamp,room)

func settle(stamp,room):
	var s=shop.state
	var patients=s.owned.filter(func(e):return not e.inside and e.until<=stamp and not e.get("ready_notified",false))
	var adults=s.fry.filter(func(e):return e.until<=stamp and not e.get("ready_notified",false))
	var due={}
	var waiting={}
	for e in s.batch_fish:
		var key=str(int(e.batch_id))
		if e.until>stamp:
			waiting[key]=true
			continue
		var plan=s.batch_plans.get(key,{})
		if plan.get("notified",false) and not plan.get("automatic",false): continue
		if not due.has(key): due[key]=[]
		due[key].append(e)
	# A blocked order may wait for hours. Retry without copying or writing
	# the entire save until it fits or its destination changes.
	for key in waiting: due.erase(key)
	for key in due.keys():
		var plan=s.batch_plans.get(key,{})
		if plan.get("blocked",false) and obstacle(plan,due[key])!="": due.erase(key)
	if not patients and not adults and not due: return
	var old=s.duplicate(true)
	var messages=[]
	var arrivals={}
	var held=""
	for key in due:
		var group=due[key]
		var plan=s.batch_plans.get(key,{})
		var dest=plan.get("dest",null)
		var name_text=shop.Models.title(shop.STOCK[int(group[0].id)][0])
		if group.any(func(e):return e.id!=group[0].id): name_text="混合鱼群"
		var prefix="第 %s 批 · %s %d 尾检疫完成，"%[key,name_text,group.size()]
		if plan.get("automatic",false):
			# Check again after earlier batches in the same tick consume space.
			var why=obstacle(plan,group)
			if why=="":
				var ids={}
				for e in group: ids[e.uid]=true
				db.stage(Stock.BATCH,ids,group,dest)
				if not arrivals.has(dest): arrivals[dest]=[]
				arrivals[dest].append_array(group)
				messages.append(prefix+"已自动移入 "+db.destination_name(dest))
				continue
			plan.blocked=true
			held=prefix+db.destination_name(dest)+" · "+why.trim_suffix("，整批未移动")+"。整批暂养，稍后重试"
			messages.append(held)
		else:
			messages.append(prefix+"请到「批量检疫」选择入缸")
		plan.notified=true
		s.batch_plans[key]=plan
	if patients:
		for e in patients: e.ready_notified=true
		messages.append("单尾检疫完成 · %d 尾可入缸，请前往检疫池管理"%patients.size())
	if adults:
		for e in adults: e.ready_notified=true
		messages.append("育苗完成 · %d 尾幼鱼已长大，请前往育苗区管理"%adults.size())
	for msg in messages: s.care_log.append({"time":stamp,"text":msg})
	while s.care_log.size()>40: s.care_log.pop_front()
	s.care_unread=mini(s.care_log.size(),int(s.care_unread)+messages.size())
	var playtime=room.sky_time.playtime if room else s.playtime
	if not shop.RiverLife.commit(shop,playtime,old):
		retry_at=stamp+8
		display("保存失败，入缸和消息已撤销，稍后重试")
		return
	if arrivals: publish(arrivals,room)
	var headline=held if held else messages[0]
	if messages.size()>1:
		if adults: headline+="   ·   育苗完成 %d 尾"%adults.size()
		headline+="   ·   共 %d 条养鱼消息"%messages.size()
	display(headline)
	if shop.batches.history_open and shop.batches.visible: shop.batches.history()

func obstacle(plan,group):
	var dest=plan.get("dest",null)
	if not db.available(dest): return "目标暂不可用"
	return db.destination_problem(Stock.BATCH,group,dest)

func publish(arrivals,room):
	var s=shop.state
	if arrivals.has(int(s.tier)):
		for i in s.owned.size():
			if s.owned[i].inside and not shop.previews.has(i): shop.spawn(i)
	if room:
		for dest in arrivals: room.arrived(dest,arrivals[dest])
		return
	shop.refresh()
	if shop.page==0: shop.update_unlocks()
	var box=shop.storage
	if box.shade.visible: box.refresh_stock()
	var panel=shop.batches
	if panel.visible and not panel.history_open:
		if panel.species<0:
			var keep=panel.groups.has(panel.chosen) and s.batch_fish.any(func(e):return e.batch_id==panel.chosen)
			var value=panel.amount.text if keep else ""
			panel.manage(panel.chosen)
			if keep:
				panel.amount.text=value
				panel.update_details()
		else:
			panel.selected_dest=panel.target.get_selected_metadata()
			panel.fill_targets()
			panel.update_details()
