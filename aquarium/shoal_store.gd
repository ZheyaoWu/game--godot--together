extends RefCounted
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
	return int(s.finish)==4 or 4 in s.finishes or not s.river.owned.is_empty()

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
	if src==CHECK and e.until>shop.now(): return "检疫中"
	return ""

func value(e,src):
	return quote(shop,e,src==FRY).total

func check(src,ids,dest):
	var s=shop.state
	if shop.elapsed>=0 or shop.walking or shop.feeding.death_layer.visible: return "请先结束当前操作"
	if ids.is_empty(): return "请勾选要处理的小鱼"
	var matched=0
	var needed=0
	for e in records(src):
		if not ids.has(e.uid): continue
		matched+=1
		if dest==RIVER: needed+=space(e)
		if shop.needs_lid(e,dest): return shop.LID_NOTE
		if dest>=0 and shop.too_large(e,dest): return "体长超过目标缸长的 32%，请选择更大的缸"
		if dest==SALE and e.get("protected_sale",false): return "已锁定，请先解锁"
		var why=locked(e,src)
		if why!="" and not (src==CHECK and dest==SALE): return "#"+e.uid+" "+why+"，整批未移动"
	if matched!=ids.size(): return "鱼只位置已改变，请重新选择"
	if dest==SALE: return ""
	if src==STORE:
		if dest!=CHECK: return "仓库鱼只须先检疫"
		if not shop.med.fits_batch(records(src).filter(func(f):return ids.has(f.uid))): return "没有合适尺寸的检疫位，请扩容后再试"
		if shop.quarantine_count()+matched>s.bays: return "检疫缸空位不足，整批未移动"
		return ""
	if dest==RIVER:
		if not has_river(s): return "请先解锁洄游巨缸所在的住宅"
		if src==RIVER: return "鱼只已在巨缸内"
		if s.river.burden>=100: return "巨缸负担已满，请先换水"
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
	var free=shop.gear.LIMIT[dest]-(shop.previews.size() if active else tank.owned.size())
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
	var origin=s.owned if src in [MAIN,CHECK] else records(src)
	for e in selected:
		origin.erase(e)
		if src==FRY: shop.family.growth(e)
		if dest==SALE:
			shop.clear_sold(e)
			s.coins+=value(e,src)
			continue
		e.erase("bay_id")
		e.erase("blue_at")
		e.inside=dest>=0 or dest==RIVER
		if src==CHECK and not e.get("admitted",false) and (dest>=0 or dest in [POND,LOTUS,RIVER]): s.xp+=15
		if src in [MAIN,FRY] or dest>=0 or dest in [POND,LOTUS,RIVER]: e.admitted=true
		if dest==STORE: s.holding.append(e)
		elif dest==RIVER: s.river.owned.append(e)
		elif dest==POND: s.outdoor.append(e)
		elif dest==LOTUS: s.lotus_pool.append(e)
		elif dest==CHECK:
			e.until=shop.now()+300
			s.owned.append(e)
		elif dest==s.tier: s.owned.append(e)
		else: s.racks[str(dest)].owned.append(e)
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
