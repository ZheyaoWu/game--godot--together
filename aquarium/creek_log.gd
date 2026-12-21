extends RefCounted

# Field Museum IR28, Appendix 5, Bajo Algodón column. Schools are a
# composite of the survey area, not a reconstruction of a single station.
# https://museohn.unmsm.edu.pe/docs/pub_ictio/RI28FishesHidalgoMaldonado-Ocampo2016.pdf
const REGION="秘鲁 · 阿尔戈东河下游"
const TAXA={16:"Paracheirodon innesi",28:"Hyphessobrycon loretoensis",29:"Hyphessobrycon eques"}
const SCHOOLS=[16,28,29,28,29,16]

static func spot(p):
	if p.z< -14.: return "青石潭"
	if p.z< -3.: return "蕨影湾"
	if p.z<6.: return "倒木滩"
	if p.z<16.: return "萤草渡"
	return "南岸浅湾"

static func population(s):
	s.merge({"creek":{"generation":{},"seen":{},"basket":[],"seed":randi_range(1000,900000)}})
	# Preserve previous observations without reassigning photos to a new species.
	if not s.creek.has("survey"):
		s.merge({"journals":{}})
		s.journals.merge({"tank":[]})
		for tag in s.creek.seen.keys():
			var slot=int(tag.substr(1).get_slice("-",0))-1
			if slot<5 or slot>=25 or s.creek.basket.any(func(e):return e.tag==tag): continue
			var met=s.creek.seen[tag]
			if not s.journals.tank.any(func(page):return page.get("photo","")==met.photo):
				s.journals.tank.append({"date":met.date,"photo":met.photo,"text":"旧版浅溪 · "+met.spot+"  "+tag})
			s.creek.seen.erase(tag)
		s.creek.survey="IR28"
	return s.creek

static func specimen(data,slot,breed):
	var gen=int(data.generation.get(str(slot),0))
	var rng=RandomNumberGenerator.new()
	rng.seed=int(data.seed)+slot*701+gen*491
	return {"id":breed,"tag":("溪%02d-%d" if breed==16 else "棉%02d-%d")%[slot+1,gen+1],"female":rng.randf()<.38,"nature":rng.randi_range(0,5),"stride":rng.randf_range(.86,1.15),"slot":slot}

static func stamp():
	return Time.get_datetime_string_from_system(false,true).left(16)

static func encounter(shop,e,p,path):
	var book=shop.state.creek.seen
	if book.has(e.tag): return
	book[e.tag]={"region":REGION,"date":stamp(),"spot":spot(p),"photo":path,"depth":maxf(0.,-p.y),"shots":[]}

static func receive(shop):
	var s=shop.state
	if not s.has("creek") or not s.creek.basket: return 0
	s.merge({"journals":{}})
	var count=0
	while s.creek.basket and s.owned.filter(func(f):return not f.inside).size()<s.bays:
		var e=s.creek.basket.pop_front()
		var met=s.creek.seen[e.tag]
		var region=met.get("region","林间浅溪")
		var page={"date":met.date,"photo":met.photo,"text":"初遇 · %s / %s\n%s   水深 %.1f 米\n%s"%[region,met.spot,e.tag,met.depth,TAXA.get(int(e.id),"林间浅溪")]}
		e.inside=false
		e.until=shop.now()+300
		s.owned.append(e)
		shop.family.register(e,"野采 · "+met.spot)
		s.book[e.uid].first_seen=met.date+"  "+region+" / "+met.spot+"  "+e.tag
		s.journals[e.uid]=[page]
		s.journals[e.uid].append_array(met.shots)
		s.creek.seen.erase(e.tag)
		count+=1
	return count
