extends RefCounted

# Field Museum IR28, Appendix 5, Bajo Algodón column. Schools are a
# composite of the survey area, not a reconstruction of a single station.
# https://museohn.unmsm.edu.pe/docs/pub_ictio/RI28FishesHidalgoMaldonado-Ocampo2016.pdf
const Routes=preload("res://watersheds.gd")
const REGION="秘鲁 · 阿尔戈东河下游"
const CHINA="浙江松阳 · 瓯江水系 / 松阴溪支流小港"
const YELLOW="河南 · 黄河金滩湾"
const EAST=[30,31,32,30,31,32]
const TAXA={58:"Rhodeus sinensis",59:"Pseudorasbora parva",60:"Hyphessobrycon agulha",61:"Acrossocheilus fasciatus",56:"Carassius auratus",57:"Hemiculter leucisculus",38:"Channa argus",33:"Cyprinus carpio",34:"Culter alburnus",30:"Zacco platypus",31:"Rhinogobius giurinus",32:"Rhinogobius davidi",16:"Paracheirodon innesi",28:"Hyphessobrycon loretoensis",29:"Hyphessobrycon eques"}
const SCHOOLS=[16,28,29,28,29,16]

static func atlas(shop):
	shop.grid.get_parent().scroll_vertical=0
	shop.notice.text="地形与溪段名为创作。鱼种按流域调查选取，数量和具体落点为游戏设计。"
	Routes.cards(shop)
	for east in ["yellow",true,false]:
		var card=Panel.new()
		card.custom_minimum_size=Vector2(426,344)
		shop.grid.add_child(card)
		card.add_theme_stylebox_override("panel",shop.style("e3f3ea" if east else "fff0d3","96b6a1" if east else "dabb8d",18))
		if east is String:
			shop.caption(shop.put(card,Label.new(),8,12,410,36),"03   ·   金滩追浪",23)
			shop.caption(shop.put(card,Label.new(),8,51,410,32),"原型   黄河河南段 · 孟津至范县",16)
			shop.caption(shop.put(card,Label.new(),6,84,414,188),"中华鳑鲏、麦穗鱼游浅岸 · G 采集黑藻和菹草\n黄河鲤在底层找食，浮钓用麦香饵。\n翘嘴鲌追小鱼，试试米诺和亮片。\n草岸有乌鳢，春夏护幼，需带网大缸。\n中鱼滚轮调泄力，Shift 沿岸追鱼。\n鲤、鲌可入室外池，乌鳢需防跳网。",16)
			shop.btn(shop.put(card,Button.new(),63,278,300,48),"前往金滩湾",shop.depart.bind(east),true)
			continue
		shop.caption(shop.put(card,Label.new(),8,12,410,36),"01   ·   竹影石涧" if east else "02   ·   茶色林溪",23)
		shop.caption(shop.put(card,Label.new(),8,51,410,32),"原型   "+(CHINA if east else REGION),16)
		var detail="砾石河床与清浅急滩。宽鳍鱲在中层巡游，\n石底可见光唇鱼与两种吻虾虎鱼。\n\n松阳小港流域鱼类名录 · 表 3.1-14\n宽鳍鱲  /  子陵吻虾虎鱼  /  戴氏吻虾虎鱼\n\nG 采集卵石、沉木和溪岸莎草（科级示意）" if east else "亚马逊流域的黑水支溪，落叶沉入浅滩。\n留意藤帘湾的红尾旗灯。\n\n菲尔德博物馆调查 IR28 · 附录 5\n红绿灯  /  洛雷托灯  /  红扯旗\n\nC 切换抄网与相机，F 直接拍照"
		shop.caption(shop.put(card,Label.new(),6,84,414,188),detail,16)
		shop.btn(shop.put(card,Button.new(),63,278,300,48),"前往小港" if east else "前往阿尔戈东河",shop.depart.bind(east),east)

static func spot(p,east=false):
	if Routes.SITES.has(east):
		var i=0
		for threshold in [-114.,-71.,-30.,23.,66.,115.]:
			if p.z>threshold: i+=1
		return Routes.SITES[east][5].split(" ")[i]
	if p.z< -108.: return "丹崖渡" if east is String else ("云门潭" if east else "藤帘湾")
	if p.z>108.: return "芦雪洲" if east is String else ("枫溪口" if east else "睡莲汊")
	if p.z< -70.: return "菹草浅湾" if east is String else ("石笋急峡" if east else "沉林汊")
	if p.z>70.: return "柳堤旧埠" if east is String else ("翠篁深潭" if east else "急水峡")
	if east is String: return "风车滩" if p.z< -22. else "雁归渡" if p.z>22. else "芦花汊"
	if p.z< -53.: return "篁影深潭" if east else "老树湾"
	if p.z< -30.: return "白岩峡" if east else "盘根滩"
	if p.z>51.: return "听泉岸" if east else "琥珀湾"
	if p.z>29.: return "青竹洲" if east else "林冠浅滩"
	if east: return "石门潭" if p.z< -14. else "竹影湾" if p.z< -3. else "白石滩" if p.z<6. else "叠水口" if p.z<16. else "青苔渡"
	if p.z< -14.: return "青石潭"
	if p.z< -3.: return "蕨影湾"
	if p.z<6.: return "倒木滩"
	if p.z<16.: return "萤草渡"
	return "南岸浅湾"

static func population(s,east=false):
	if Routes.SITES.has(east):
		s.merge({"tributaries":{}})
		if not s.tributaries.has(east):
			s.tributaries[east]={"generation":{},"seen":{},"basket":[],"seed":randi_range(1000,900000)}
		return s.tributaries[east]
	if east is String:
		s.merge({"huanghe":{"generation":{},"seen":{},"basket":[],"seed":randi_range(1000,900000)}})
		return s.huanghe
	if east:
		s.merge({"xiaogang":{"generation":{},"seen":{},"basket":[],"seed":randi_range(1000,900000)},"gathered":{}})
		return s.xiaogang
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
	var prefix="河" if breed in [33,34,38,56,57,58,59] else "港" if breed in [30,31,32,61] else "溪" if breed==16 else "棉"
	if breed>=62: prefix=["塘","莲","梗","椰","香","星","莫"][breed-62]
	return {"id":breed,"tag":prefix+"%02d-%d"%[slot+1,gen+1],"female":rng.randf()<.38,"nature":rng.randi_range(0,5),"stride":rng.randf_range(.86,1.15),"slot":slot}

static func stamp():
	return Time.get_datetime_string_from_system(false,true).left(16)

static func encounter(shop,e,p,path,east):
	var book=population(shop.state,east).seen
	if book.has(e.tag): return
	book[e.tag]={"region":Routes.SITES[east][0] if Routes.SITES.has(east) else YELLOW if east is String else CHINA if east else REGION,"date":stamp(),"spot":spot(p,east),"photo":path,"depth":maxf(0.,-p.y),"shots":[]}

static func receive(shop):
	var total=unload(shop,"creek")+unload(shop,"xiaogang")+unload(shop,"huanghe")
	for key in Routes.SITES: total+=unload(shop,key)
	return total

static func unload(shop,key):
	var s=shop.state
	var area=s.get("tributaries",{}).get(key) if Routes.SITES.has(key) else s.get(key)
	if not area or not area.basket: return 0
	s.merge({"journals":{}})
	var count=0
	while area.basket and s.owned.filter(func(f):return not f.inside).size()<s.bays:
		var e=area.basket.pop_front()
		var met=area.seen[e.tag]
		var region=met.get("region","林间浅溪")
		var page={"date":met.date,"photo":met.photo,"text":"初遇 · %s / %s\n%s   水深 %.1f 米\n%s"%[region,met.spot,e.tag,met.depth,Routes.SITES[key][3] if Routes.SITES.has(key) else TAXA.get(int(e.id),"林间浅溪")]}
		e.inside=false
		e.until=shop.now()+300
		s.owned.append(e)
		shop.family.register(e,"野采 · "+met.spot)
		s.book[e.uid].first_seen=met.date+"  "+region+" / "+met.spot+"  "+e.tag
		s.journals[e.uid]=[page]
		s.journals[e.uid].append_array(met.shots)
		area.seen.erase(e.tag)
		count+=1
	return count
