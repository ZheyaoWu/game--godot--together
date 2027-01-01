extends RefCounted
const Stock=preload("res://shoal_store.gd")
const Feed=preload("res://feeding.gd")
const Gear=preload("res://equipment.gd")
const Climate=preload("res://climate.gd")

static func init_tank(s):
	# Earlier versions could leave the exhibit on an inactive rack.
	for rack in s.racks.values():
		if rack.has("river") and not s.has("river"): s.river=rack.river
		rack.erase("river")
	if not s.has("river"): s.river={}
	var r=s.river
	r.erase("fish") # display counts never represented owned / saleable fish
	r.merge({"bed":preload("res://river_bank.gd").RIVER.duplicate(true),"light":0,
		"tier":Stock.RIVER,"owned":[],"devices":[true,true],"wet":true,"lid":true,
		"temp":25.,"water_goal":25.,"chiller":true,"chlorine":0.,"buffer":0.,
		"burden":0,"waste":0.,"decay_at":0,"yellow":0.,"doses":[],"tint_elapsed":0.,
		"meal":0,"fed_day":0,"fed_count":0,"natural":false,"fish_rate":1.35,"at":s.playtime})
	var bank=preload("res://river_bank.gd")
	if bank.original_bed(r.bed): r.bed=bank.RIVER.duplicate(true)
	r.light=int(r.light)

static func retime(shop,stamp):
	var r=shop.state.river
	shop.family.adjust_rate(r,shop.state.fry,shop.gear.fish_rate(r),stamp)

static func tick(shop,playtime):
	var s=shop.state
	var r=s.river
	if not Stock.has_river(s):
		r.at=playtime
		return
	var dt=playtime-r.at
	if dt<.95: return
	r.at=playtime
	var stamp=shop.now()
	Feed.recover_tank(r,stamp,func(at): retime(shop,at))
	Gear.settle_water(r,stamp)
	Gear.age_tank(r,dt,stamp)
	Gear.filter_water(r,dt,48.*Stock.used(r.owned)/Stock.RIVER_LIMIT,1.69)
	var air=Climate.room(s)
	var passive=lerpf(r.temp,air.air,1.-exp(-dt/720.))
	r.temp=Climate.regulate(r,r.temp,passive,air.rh,dt,720.)
	if r.owned.is_empty() or shop.elapsed>=0: return
	var fam=shop.family
	var males=[]
	var females=[]
	var old
	for e in r.owned:
		if e.due>0 and stamp>=e.due and s.fry.size()+2<=fam.capacity():
			if not old: old=s.duplicate(true)
			for i in 2: s.fry.append(fam.baby(e,randi_range(0,99),r))
			s.born=true
			s.xp+=8
			e.rest=stamp+150
			e.due=0
			e.mate=""
		if not r.natural or e.id>=16 or e.due>0 or e.rest>stamp: continue
		if e.female: females.append(e)
		else: males.append(e)
	males.shuffle()
	females.shuffle()
	var free=fam.capacity()-s.fry.size()-fam.reserved() if males and females else 0
	while males and females and free>=2:
		var dad=males.pop_back()
		var mom=females.pop_back()
		if not fam.compatible(dad.uid,mom.uid): continue
		if not old: old=s.duplicate(true)
		free-=2
		var rank=maxi(shop.STOCK[int(dad.id)][3],shop.STOCK[int(mom.id)][3])
		mom.span=roundi([180,360,720,900][rank]/r.fish_rate)
		mom.due=stamp+mom.span
		mom.mate=dad.uid
		dad.rest=stamp+randi_range(15,32)
		fam.pair_event(dad.uid,mom.uid,stamp)
	if old:
		if not commit(shop,playtime,old): return
		if not shop.walking: shop.refresh()

static func commit(shop,playtime,old):
	var s=shop.state
	s.playtime=playtime
	s.saved_at=shop.now()
	for juvenile in s.fry: shop.family.growth(juvenile)
	if shop.write_state(s): return true
	shop.state=old
	return false

static func day(playtime):
	return 1+floori(playtime/1200.)

static func cost(r,playtime):
	return 0 if Feed.portions_today(r,day(playtime))<2 else Feed.LOAD_STEP

static func care(shop,playtime,operation,i=0):
	var s=shop.state
	var r=s.river
	var stamp=shop.now()
	var old=s.duplicate(true)
	var message=""
	match operation:
		"food","media":
			var food=operation=="food"
			var price=Feed.FOOD[i][1] if food else Gear.COST_MEDIA
			if s.coins<price: return "金币不足"
			s.coins-=price
			if food: s.food[i]+=Feed.PORTIONS
			else: s.media[i]+=1
			message="已补充"+(Feed.FOOD[i][0] if food else Gear.MEDIA[i])
		"feed":
			if r.owned.is_empty(): return "请先移入鱼只"
			var need=Feed.portions(r.owned.size())
			if s.food[i]<need: return "鱼食不足，本餐需要 %d 份"%need
			var load_step=cost(r,playtime)
			if r.burden+load_step>=100: return "负担将满，请先用活性炭"
			Feed.serve(r,s,i,stamp,day(playtime),load_step,func(): retime(shop,stamp),need)
			message="已投喂 %s × %d 份  ·  负担 +%d"%[Feed.FOOD[i][0],need,load_step]
		"use":
			if s.media[i]<1: return "请先购入"+Gear.MEDIA[i]
			Gear.settle_water(r,stamp)
			if i==0 and Gear.untreated(r)<.001: return "暂无可净化的黄水"
			if i==1 and r.burden<=0: return "当前没有负担"
			Gear.apply_media(r,s,i,stamp)
			retime(shop,stamp)
			message="蛋白棉净化中，3 分钟后完成" if i==0 else "已用活性炭吸附污染"
		"change":
			Gear.settle_water(r,stamp)
			Gear.exchange_water(r,0.,19.8)
			var reward=Gear.finish_exchange(r,s,day(playtime))
			message="今日首次换水   +60 金币" if reward else "换水完成  ·  今日已领奖"
		"natural":
			r.natural=not r.natural
			message="孔雀鱼将自然配对" if r.natural else "暂停配对，已有孕期继续"
		"goal":
			r.water_goal=clampf(r.water_goal+i,18.,30.)
			message="目标水温  %d °C"%r.water_goal
		"device":
			r.devices[i]=not r.devices[i]
			if i==1: r.chiller=r.devices[i]
			retime(shop,stamp)
			message=("循环过滤" if i==0 else "恒温系统")+("已开启" if r.devices[i] else "已关闭")
		_: return "未知操作"
	if not commit(shop,playtime,old): return "保存失败，操作已撤销"
	return message
