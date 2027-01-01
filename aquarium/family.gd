extends Node
var shop
var pairs=[]
var retry={}
var error=""
const FIN={10:"小C",11:"大C",12:"粗C",13:"缎带",14:"长鳍",15:"长鳍"}
const COST=[80,160,260,400]

func capacity():
	return 6*(shop.state.order.size()+int(shop.state.pools))

func expansion_price():
	var n=int(shop.state.pools)
	if n>=COST.size()*shop.state.order.size(): return 0
	return COST[mini(n,COST.size()-1)]

const TRAITS=["内向","活泼","社交大师","社恐","胆小","勇敢"]
var personality_rng=RandomNumberGenerator.new()
const Line=preload("res://lineage.gd")

func register(e,origin="来源未知",dad="",mom=""):
	var s=shop.state
	if not e.has("uid"):
		s.serial+=1
		e.uid=str(int(s.serial))
		var generation=1
		if dad!="": generation=1+maxi(s.book[dad].gen,s.book[mom].gen)
		s.book[e.uid]={"id":e.id,"female":e.female,"gen":generation,"dad":dad,"mom":mom,"origin":origin,"colors":e.get("colors",shop.STOCK[int(e.id)].slice(4))}
		if e.has("born_at"): s.book[e.uid].born_at=e.born_at
		elif origin!="来源未知": s.book[e.uid].arrived=shop.now()
	e.merge({"fin":FIN.get(int(e.id),"普通" if int(e.id)<16 else "原生鳍")})
	if int(e.id) in Line.DRAGONS:
		Line.complete(e)
		s.book[e.uid].plumage=e.plumage.duplicate()
		if e.id>=39: e.fin=Line.TITLES[int(e.id)-39] if e.get("elite",false) else "原生鳍"
	s.book[e.uid].fin=e.fin
	if e.get("elite",false): s.book[e.uid].elite=true
	if not e.has("nature"):
		e.nature=personality_rng.randi_range(0,5)
		e.stride=personality_rng.randf_range(.88,1.14)
	preload("res://measure.gd").ensure(e,shop.STOCK)
	s.book[e.uid].cm=e.cm
	s.book[e.uid].grams=e.grams
	s.book[e.uid].nature=TRAITS[int(e.nature)]
	e.merge({"due":0,"rest":0,"mate":"","span":0})

func init(host):
	personality_rng.randomize()
	shop=host
	var s=shop.state
	s.merge({"serial":0,"book":{},"pools":0,"suite":[],"natural":true})
	var mom=null
	var dad=null
	var migrated=false
	for e in s.owned+s.fry+s.batch_fish+s.get("holding",[])+s.outdoor+s.lotus_pool+s.river.owned:
		if not e.has("nature") or (int(e.id) in Line.DRAGONS and not e.get("plumage",{}).has("metal")): migrated=true
		register(e)
		if not e.inside or not s.owned.has(e): continue
		if e.female and mom==null: mom=e
		if not e.female and dad==null: dad=e
	if s.due>0 and mom!=null and dad!=null:
		mom.due=s.due
		mom.mate=dad.uid
		mom.span=s.duration
	s.due=0
	shop.feeding.recover(shop.now())
	if retime() or migrated: shop.save_game()

func label(id):
	if id=="": return "未知"
	var a=shop.state.book[id]
	return ("精英 · " if a.get("elite",false) else "")+"#%s %s%s"%[id,a.get("nickname",shop.STOCK[int(a.id)][0]),"母" if a.female else "公"]

func palette(e):
	var stock=shop.STOCK[int(e.id)].duplicate()
	if e.has("colors"):
		for i in 3: stock[4+i]=e.colors[i]
	stock.append(e.get("fin",FIN.get(int(e.id),"普通" if int(e.id)<16 else "原生鳍")))
	stock.append(e.get("elite",false))
	stock.append(e.get("cm",0.))
	if int(e.id) in Line.DRAGONS:
		var entry=e.duplicate()
		Line.complete(entry)
		stock.append(entry.plumage)
	return stock

func baby(m,roll,home=null):
	var book=shop.state.book
	var dad=book[m.mate]
	var mom=book[m.uid]
	var parent=dad if roll<45 else mom
	var child=shop.new_fry(int(parent.id),int(m.due),home)
	child.fin=(dad if randi()%2 else mom).get("fin","普通")
	child.colors=parent.colors.duplicate()
	var carriers=int(dad.get("elite",false))+int(mom.get("elite",false))
	if carriers and personality_rng.randi_range(1,1000)<=carriers*3: child.elite=true
	var origin="父系" if roll<45 else "母系"
	if int(parent.id) in Line.DRAGONS:
		# Older broods may outlive a parent whose book entry lacks measurements.
		var father=dad.duplicate()
		var mother=mom.duplicate()
		father.uid=m.mate
		mother.uid=m.uid
		Line.complete(father)
		Line.complete(mother)
		child.plumage=Line.offspring(father.plumage,mother.plumage,personality_rng)
		origin="双亲选育" if child.plumage.mutation=="" else "变异"
	if int(parent.id)>=16:
		register(child,origin,m.mate,m.uid)
		return child
	if roll>=90:
		origin="混合"
		child.colors=[dad.colors[0],mom.colors[1],dad.colors[2]]
		if dad.colors==mom.colors:
			child.colors[1]=Color(mom.colors[1]).lightened(.22).to_html(false)
	if roll==99:
		origin="变异"
		child.colors[1]=Color.from_hsv(fmod(Color(child.colors[1]).h+.38,1.0),.84,1).to_html(false)
		child.colors[2]="ffe8a4"
	register(child,origin,m.mate,m.uid)
	return child

func persist(old):
	if shop.save_game():
		error=""
		return true
	shop.state=old
	error="保存失败，操作已撤销"
	return false

func expand():
	var s=shop.state
	var price=expansion_price()
	if price==0 or s.coins<price: return
	var old=s.duplicate(true)
	s.coins-=price
	s.pools+=1
	if persist(old): shop.refresh()

func reserved():
	var count=0
	for tank in [shop.state,shop.state.river]+shop.state.racks.values():
		if tank.get("clutch",{}): count+=2
		for e in tank.owned:
			if e.inside and e.get("due",0)>0: count+=2
	for pair in pairs:
		if pair.stage!="rest": count+=2
	return count

func busy(uid):
	var c=shop.state.clutch
	if c.get("main",false):
		if uid in [c.dad,c.mom] and not c.returned: return true
		if uid in [c.dad,c.mom] and c.id!=42 and c.id in preload("res://lineage.gd").DRAGONS and shop.now()<c.hatch: return true
		if uid==c.dad and c.id in [31,32,62,63,64,65] and shop.now()<c.hatch: return true
	for pair in pairs:
		if pair.stage!="rest" and uid in [pair.dad_id,pair.mom_id]: return true
	return false

func compatible(dad,mom):
	var book=shop.state.book
	if not book.has(dad) or not book.has(mom): return false
	var a=int(book[dad].id)
	var b=int(book[mom].id)
	return a==b or (a<16 and b<16)

func conceive(dad,mom,directed=false):
	if not compatible(dad,mom): return
	if shop.state.book[mom].id>=16:
		shop.hatch.start(dad,mom,shop.now())
		return
	var s=shop.state
	var old=s.duplicate(true)
	if directed:
		if s.suite or s.fry.size()+reserved()+2>capacity(): return
		var ready=0
		for e in s.owned:
			if e.uid not in [dad,mom] or not e.inside or e.female!=(e.uid==mom): continue
			if e.due>0 or e.rest>shop.now() or busy(e.uid): return
			ready+=1
		if ready!=2: return
		s.suite=[dad,mom]
	var stamp=shop.now()
	for e in s.owned:
		if e.uid==mom and e.due==0:
			var rank=maxi(shop.STOCK[int(e.id)][3],shop.STOCK[int(s.book[dad].id)][3])
			e.span=roundi([180,360,720,900][rank]/s.fish_rate)
			e.due=stamp+e.span
			e.mate=dad
			pair_event(dad,mom,stamp)
		if e.uid==dad: e.rest=stamp+randi_range(15,32)
	if persist(old) and directed: sync_suite()

func sync_suite():
	for i in shop.previews:
		var f=shop.previews[i]
		f.visible=shop.state.owned[i].uid not in shop.state.suite
		f.set_process(f.visible)

func tick():
	var s=shop.state
	var stamp=shop.now()
	for p in pairs.duplicate():
		if p.stage=="rest":
			pairs.erase(p)
			p.queue_free()
	var changed=false
	for i in shop.previews:
		var e=s.owned[i]
		if not e.female: continue
		if e.due>0 and stamp>=e.due and s.fry.size()+2<=capacity():
			var old=s.duplicate(true)
			for j in 2: s.fry.append(baby(e,randi_range(0,99)))
			s.born=true
			s.xp+=8
			e.rest=stamp+150
			e.due=0
			e.mate=""
			if e.uid in s.suite: s.suite=[]
			if not persist(old): return
			changed=true
		shop.previews[i].pregnancy(clampf(1.0-float(e.due-stamp)/maxf(e.span,1),0,1) if e.due>0 else 0.0)
	if changed:
		sync_suite()
		shop.refresh()
	if not s.natural or shop.journal.shade.visible: return
	if shop.page>=0 or shop.viewing or shop.garden.editing or shop.elapsed>=0: return
	var males=[]
	var females=[]
	for i in shop.previews:
		var e=s.owned[i]
		if is_instance_valid(shop.previews[i].meal_target) or e.id>=16 or e.uid in s.suite or e.due>0 or e.rest>stamp or busy(e.uid) or retry.get(e.uid,0)>stamp: continue
		if e.female: females.append(i)
		else: males.append(i)
	males.shuffle()
	females.shuffle()
	while males.size() and females.size() and s.fry.size()+reserved()+2<=capacity():
		var d=males.pop_back()
		var match_index=females.find_custom(func(i): return compatible(s.owned[d].uid,s.owned[i].uid))
		if match_index<0: continue
		var m=females.pop_at(match_index)
		var p=preload("res://courtship.gd").new()
		shop.add_child(p)
		pairs.append(p)
		p.begin(d,m)
		retry[p.dad_id]=stamp+15
		retry[p.mom_id]=stamp+15

# Store the rate alongside absolute deadlines so reloads never apply a bonus twice.
func retime(at=-1):
	var s=shop.state
	return adjust_rate(s,s.fry,shop.gear.fish_rate(s),shop.now() if at<0 else at)

static func adjust_rate(s,fry,rate,stamp):
	var previous=s.get("fish_rate",1.)
	s.fish_rate=rate
	if is_equal_approx(previous,rate): return false
	var ratio=previous/rate
	for e in s.owned:
		if e.due>stamp:
			e.due=stamp+maxi(1,roundi((e.due-stamp)*ratio))
			e.span=maxi(1,roundi(e.span*ratio))
	for e in fry:
		if e.get("home_tier",s.tier)!=s.tier: continue
		for key in ["sub_at","until"]:
			if e[key]>stamp: e[key]=stamp+maxi(1,roundi((e[key]-stamp)*ratio))
	return true

func pair_event(dad,mom,stamp):
	for key in [dad,mom]:
		var a=shop.state.book[key]
		a.merge({"pairings":[]})
		a.pairings.append([stamp,mom if key==dad else dad])

func play(f,b):
	var i=shop.previews.find_key(f)
	var j=shop.previews.find_key(b)
	if i==null or j==null: return
	var first=shop.state.owned[i].uid
	var second=shop.state.owned[j].uid
	for key in [first,second]:
		var other=second if key==first else first
		var a=shop.state.book[key]
		a.merge({"playmates":{}})
		a.playmates[other]=a.playmates.get(other,0)+1

func growth(e):
	if not e.has("uid"): return
	var a=shop.state.book[e.uid]
	a.sub_at=e.sub_at
	a.adult_at=e.until
