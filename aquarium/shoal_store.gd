extends RefCounted
const BATCH=-9
const MAX_ORDER=640
const BATCH_LIMIT=12800
const RIVER=-8
# Space points are game units. A stable measured length controls swimming
# room and mass adds filtration load. Never recalculate an old fish's size.
const RIVER_LIMIT=6400
static func space(e):
	var cm=clampf(float(e.get("cm",4.)),.5,160.)
	var grams=maxf(.01,e.get("grams",.012*cm*cm*cm))
	return maxi(10,roundi(7.+.30*cm*cm+.33*pow(grams,.75)))

static func used(records_list):
	var points=0
	for e in records_list: points+=space(e)
	return points

static func has_river(s):
	return int(s.get("home_level",2 if 4 in s.finishes else 0))>=2 or not s.river.owned.is_empty()

const MAIN=-1
const CHECK=-2
const FRY=-3
const STORE=-4
const POND=-6
const LIMIT=30
const LOTUS=-7
const LOTUS_LIMIT=90
const LOTUS_PRICE=1800
const SALE=-5
const QUALITY=["普通","特殊","稀有","史诗","传奇","闪光"]
const EDGE=["b7c0c7","6bc585","4b9dec","aa78ea","f59a38","ff52ae"]
const GRADES={"小C":1,"大C":2,"粗C":3,"长鳍":3,"缎带":4}
var shop

func _init(host):
	shop=host
	shop.state.merge({"holding":[],"pond_up":0,"blue":0})

func unlock():
	var s=shop.state
	if s.lotus_open: return ""
	if s.coins<LOTUS_PRICE: return "金币不足，还差 %d 金币"%(LOTUS_PRICE-s.coins)
	var old=s.duplicate(true)
	s.coins-=LOTUS_PRICE
	s.lotus_open=true
	if not shop.family.persist(old): return shop.family.error
	return ""

func capacity():
	return 50+25*int(shop.state.pond_up)

func price():
	return 150*(1+int(shop.state.pond_up))

func expand():
	var s=shop.state
	if s.coins<price(): return "金币不足"
	var old=s.duplicate(true)
	s.coins-=price()
	s.pond_up+=1
	if not shop.family.persist(old): return shop.family.error
	return "鱼池已扩至 %d 格"%capacity()

static func shiny(state,e):
	return state.book.get(e.get("uid",""),{}).get("origin","")=="变异" or e.get("colors",[]).has("ffe8a4")

static func quote(host,e,nursery=false):
	var base=int(host.STOCK[int(e.id)][2]*(.45 if nursery else .5))
	var fin=0
	var shine=0
	if int(e.id)<16:
		fin=[0,10,15,25,35][GRADES.get(e.get("fin","普通"),0)]
		if shiny(host.state,e): shine=50
	var bonus=roundi(base*(fin+shine)*.01)
	var detail=""
	if fin: detail=e.fin+" +%d%%"%fin
	if shine: detail+=(" · " if fin else "")+"闪光 +50%"
	return {"total":base+bonus,"bonus":bonus,"detail":detail}

func grade(e):
	if shiny(shop.state,e): return 5
	if e.has("plumage"):
		if e.get("elite",false): return 4
		return 3 if e.plumage.patch>0. else int(shop.STOCK[int(e.id)][3])-1
	return GRADES.get(e.fin,0)

func records(src):
	var s=shop.state
	match src:
		BATCH: return s.batch_fish
		RIVER: return s.river.owned
		MAIN: return s.owned.filter(func(e):return e.inside)
		CHECK: return s.owned.filter(func(e):return not e.inside)
		FRY: return s.fry
		STORE: return s.holding
		POND: return s.outdoor
		LOTUS: return s.lotus_pool if s.lotus_open else []
	return []

func locked(e,src):
	if src in [MAIN,RIVER] and (e.due>0 or e.uid in shop.state.suite or shop.family.busy(e.uid)): return "繁殖中"
	if src==FRY and e.until>shop.now(): return "未成年"
	if src in [CHECK,BATCH] and e.until>shop.now(): return "检疫中"
	return ""

func value(e,src):
	return quote(shop,e,src==FRY).total

func batch_space(group):
	var free=BATCH_LIMIT-used(shop.state.batch_fish)
	return "批量检疫池仅余 %d 点，请减少数量或先移走已检疫的鱼"%free if used(group)>free else ""

func quarantine(group):
	var s=shop.state
	s.batch_serial+=1
	var until=shop.now()+300
	for e in group:
		e.inside=false
		e.until=until
		e.batch_id=int(s.batch_serial)
		s.batch_fish.append(e)

# Quote and commit use the same future serials, so the displayed measurements
# and the registered fish agree even for a mixed-sex order.
func quote_order(id,elite,count,male,female):
	var s=shop.state
	var q={"group":[],"error":"","total":0,"males":0}
	if shop.preview or shop.walking or shop.elapsed>=0 or shop.feeding.death_layer.visible:
		q.error="请先结束当前操作"
	elif id not in shop.market_ids() or (elite and id not in range(39,44)):
		q.error="当前品种不可购买"
	elif shop.page==1 and s.day!=shop.day_key():
		q.error="每日商店已刷新，请重新选择"
	elif not ((shop.page==0 and shop.level()>=shop.STOCK[id][1]) or (shop.page==1 and id in s.daily)):
		q.error="请重新选择商品"
	elif count<1 or count>MAX_ORDER:
		q.error="购买数量须为 1 至 %d 尾"%MAX_ORDER
	elif male<0 or female<0 or male+female==0:
		q.error="请输入公母比例，两项不能同时为 0"
	if q.error!="": return q
	q.total=shop.STOCK[id][2]*(5 if elite else 1)*count
	q.males=roundi(float(count)*male/(male+female))
	# Distribute the sexes across the batch so partial transfers remain representative.
	for i in count:
		var is_female=roundi(float(i+1)*q.males/count)==roundi(float(i)*q.males/count)
		var e={"uid":str(int(s.serial)+i+1),"id":id,"female":is_female}
		if elite: e.elite=true
		preload("res://measure.gd").ensure(e,shop.STOCK)
		e.erase("uid")
		q.group.append(e)
	q.error=batch_space(q.group)
	if s.coins<q.total: q.error="金币不足，还差 %d 金币"%(q.total-s.coins)
	return q

func destination_name(dest):
	var s=shop.state
	if dest==RIVER: return "洄游巨缸"
	if dest==POND: return "庭院圆池"
	if dest==LOTUS: return "听荷池"
	if dest in s.order: return "%d 号缸"%[s.order.find(dest)+1]
	return "原目标缸"

func available(dest):
	var s=shop.state
	return dest in s.order or (dest==RIVER and has_river(s)) or dest==POND or (dest==LOTUS and s.lotus_open)

func buy_order(id,elite,count,male,female,dest=null,automatic=false):
	if (automatic or dest!=null) and not available(dest): return "请重新选择目标鱼缸"
	var q=quote_order(id,elite,count,male,female)
	if q.error!="": return q.error
	var s=shop.state
	var old=s.duplicate(true)
	for e in q.group: shop.family.register(e,"商店")
	quarantine(q.group)
	if dest!=null: s.batch_plans[str(int(s.batch_serial))]={"dest":dest,"automatic":automatic}
	s.coins-=q.total
	s.xp+=10*count
	if not shop.family.persist(old): return shop.family.error
	shop.soundscape.purchase()
	shop.update_hint()
	if shop.page==0: shop.update_unlocks()
	return ""

func check(src,ids,dest):
	var s=shop.state
	if shop.elapsed>=0 or shop.walking or shop.feeding.death_layer.visible: return "请先结束当前操作"
	if ids.is_empty(): return "请勾选要处理的小鱼"
	var group=[]
	for e in records(src):
		if not ids.has(e.uid): continue
		group.append(e)
		if dest==SALE and e.get("protected_sale",false): return "已锁定，请先解锁"
		var why=locked(e,src)
		if why!="" and not (src==CHECK and dest==SALE): return "#"+e.uid+" "+why+"，整批未移动"
	if group.size()!=ids.size(): return "鱼只位置已改变，请重新选择"
	if dest==SALE: return ""
	return destination_problem(src,group,dest)

func destination_problem(src,group,dest):
	var s=shop.state
	var matched=group.size()
	if dest>=0 and dest not in s.order: return "请选择已有的鱼缸"
	for e in group:
		if shop.needs_lid(e,dest): return shop.LID_NOTE
		if dest>=0 and shop.too_large(e,dest): return "体长超过目标缸长的 32%，请选择更大的缸"
	if src==STORE:
		if dest==BATCH: return batch_space(group)
		if dest!=CHECK: return "仓库鱼只须先检疫"
		if not shop.med.fits_batch(group): return "没有合适尺寸的检疫位，请扩容后再试"
		if shop.quarantine_count()+matched>s.bays: return "检疫缸空位不足，整批未移动"
		return ""
	if dest==RIVER:
		if not has_river(s): return "请先解锁洄游巨缸所在的住宅"
		if src==RIVER: return "鱼只已在巨缸内"
		if s.river.burden>=100: return "巨缸负担已满，请先换水"
		var needed=used(group)
		var free_river=maxi(0,RIVER_LIMIT-used(s.river.owned))
		return "本批需 %d 点，巨缸仅余 %d 点，整批未移动"%[needed,free_river] if needed>free_river else ""
	if dest==LOTUS:
		if not s.lotus_open: return "请先解锁听荷池"
		return "听荷池空间不足" if src==LOTUS or s.lotus_pool.size()+matched>LOTUS_LIMIT else ""
	if dest==POND:
		return "室外鱼池空间不足" if s.outdoor.size()+matched>LIMIT or src==POND else ""
	if dest==STORE:
		return "仓库空位不足，请扩容" if s.holding.size()+matched>capacity() else ""
	if dest<0: return "请选择目标鱼缸"
	if src==MAIN and dest==s.tier: return "请选择另一口鱼缸"
	var active=dest==s.tier
	var tank=s if active else s.racks.get(str(dest),{})
	if not tank.get("wet",false): return "目标缸尚未注水"
	if tank.get("burden",0)>=100: return "目标缸负担已满"
	var free=shop.gear.LIMIT[dest]-(records(MAIN).size() if active else tank.owned.size())
	if matched>free: return "目标缸仅剩 %d 个空位，整批未移动"%free
	return ""

func move(src,ids,dest):
	var problem=check(src,ids,dest)
	if problem!="": return problem
	var s=shop.state
	var old=s.duplicate(true)
	var active={}
	for i in shop.previews: active[s.owned[i].uid]=shop.previews[i]
	var selected=records(src).filter(func(e):return ids.has(e.uid))
	stage(src,ids,selected,dest)
	if not shop.family.persist(old): return shop.family.error
	shop.previews={}
	for i in s.owned.size():
		var e=s.owned[i]
		if not e.inside: continue
		if active.has(e.uid):
			shop.previews[i]=active[e.uid]
			active.erase(e.uid)
		else: shop.spawn(i)
	for f in active.values(): f.queue_free()
	shop.refresh()
	return ""

# Apply validated changes without touching 3D nodes. The caller persists the
# complete transaction before publishing new residents to either view.
func stage(src,ids,selected,dest):
	var s=shop.state
	var origin=s.owned if src in [MAIN,CHECK] else records(src)
	if src==BATCH:
		s.batch_fish=origin.filter(func(e):return not ids.has(e.uid))
		var affected={}
		for e in selected: affected[str(int(e.batch_id))]=true
		for e in s.batch_fish:
			var key=str(int(e.batch_id))
			if affected.erase(key):
				# Splitting a batch manually cancels its whole-batch reservation.
				s.batch_plans[key]={"automatic":false,"notified":true}
		for key in affected: s.batch_plans.erase(key)
	for e in selected:
		if src==BATCH: e.erase("batch_id")
		else: origin.erase(e)
		if src==FRY: shop.family.growth(e)
		if dest==SALE:
			shop.clear_sold(e)
			s.coins+=value(e,src)
			continue
		e.erase("bay_id")
		e.erase("blue_at")
		e.inside=dest>=0 or dest==RIVER
		if src in [CHECK,BATCH] and not e.get("admitted",false) and (dest>=0 or dest in [POND,LOTUS,RIVER]): s.xp+=15
		if src in [MAIN,FRY] or dest>=0 or dest in [POND,LOTUS,RIVER]: e.admitted=true
		if dest==BATCH: continue
		if dest==STORE: s.holding.append(e)
		elif dest==RIVER: s.river.owned.append(e)
		elif dest==POND: s.outdoor.append(e)
		elif dest==LOTUS: s.lotus_pool.append(e)
		elif dest==CHECK:
			e.erase("ready_notified")
			e.until=shop.now()+300
			s.owned.append(e)
		elif dest==s.tier: s.owned.append(e)
		else: s.racks[str(dest)].owned.append(e)
	if dest==BATCH: quarantine(selected)
