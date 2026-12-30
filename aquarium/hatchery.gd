extends Node
# difficulty, temperature, pH, GH, hatch seconds, start of spawning window, end
const RULES=[
	[4,24,27,5.5,6.5,3,600,710,1190],[5,26.5,29,5.5,6.5,5,600,720,1190],
	[5,25,28,5.,6.,2,660,720,1190],[4,26,28,5.5,6.5,3,600,0,210],
	[2,24,27,6.,7.,6,540,0,300],[3,24,28,5.5,7.,6,480,0,360],
	[1,24,28,6.,7.5,10,480,0,720],[2,25,28,6.,7.,6,540,0,240],
	[1,23,28,6.,7.5,12,530,0,720],[3,25,28,6.,7.,6,900,0,300],
	[3,25,27,5.5,6.5,5,640,0,260],[2,24,28,6.,7.,8,500,0,360],
	[3,24,27,5.5,7.,6,540,0,300],[2,24,27,5.5,7.,7,510,0,360],
	[3,19,24,6.5,7.5,10,720,0,360],[3,20,25,6.5,8.,12,810,0,480],[4,19,24,6.5,7.5,10,840,0,480],
	[3,19,25,6.5,8.,12,900,0,480],[4,21,27,6.5,8.,12,900,0,480],
	[3,22,25,6.,7.5,9,720,0,480],[3,22,26,6.,8.,12,800,0,480],
	[5,21,25,6.,7.5,9,1200,0,480],[4,21,27,6.,8.,12,940,0,480],
	[4,22,26,6.,7.5,8,840,0,480],[4,21,25,6.,7.5,9,960,0,480],
	[5,22,26,6.,7.5,8,1500,0,600],[5,25,29,5.,7.,11,1100,0,480],[4,21,25,6.,7.5,9,960,0,480],
	# Cichlid pair spawning. Game timing is accelerated.
	[3,26,28,6.,7.4,8,840,60,600],
	[3,26,28,6.,7.4,8,840,60,600],
	[3,26,28,6.,7.4,8,840,60,600],
	[3,26,28,6.,7.4,8,840,60,600],
	[3,26,28,6.,7.4,8,840,60,600],
	[5,27,29,5.,6.5,4,1150,60,600],
	[4,28,30,5.5,6.8,5,1100,60,600],
	[4,28,30,5.5,6.8,5,1100,60,600],
	[4,28,30,5.5,6.8,5,1100,60,600],
	[4,28,30,5.5,6.8,5,1100,60,600],
	[4,28,30,5.5,6.8,5,1100,60,600],
	[4,28,30,5.5,6.8,5,1100,60,600],
	[3,19,25,6.5,8.,12,780,0,480],
	[3,19,25,6.5,8.,12,780,0,480],
	# Accelerated game windows, in STOCK order.
	[4,19,24,6.5,8.,10,960,60,540],
	[2,18,25,6.5,8.,12,720,0,480],
	[3,23,27,5.5,7.,6,580,0,300],
	[3,18,24,6.5,7.8,10,840,0,420],
	[4,20,24,6.5,7.5,10,810,0,420],
	[4,20,24,6.5,7.5,10,840,0,420],
	[5,23,26,6.5,7.5,10,1140,0,420],
	[5,23,26,6.5,7.5,10,1140,0,420],
	[4,21,24,6.5,7.5,10,970,0,420],
	[4,21,24,6.5,7.5,10,990,0,420],
	[4,23,26,6.5,7.5,10,810,0,420]]
const GOODS=[
	["隔卵网",60,"隔开亲鱼，提高存活率"],["人工产卵丝",40,"可替代缸中细叶水草"],
	["遮光罩",100,"自动遮光，保护感光卵"],["榄仁叶",20,"一份降低 0.5 pH"],
	["泥炭滤材",80,"可反复调低 pH"],["纯水设备",600,"软水换水，GH 降低 2"],
	["水质检测笔",150,"显示准确的 pH 与 GH"],["草履虫培养液",50,"每份供一窝开口"],
	["丰年虾孵化器",200,"持续供饵，提高育成率"]]
var shop
var rain=AudioStreamPlayer.new()
var notice=""
var notice_time=0
var panel
var info
var action
var toast=Label.new()
var toast_until=0
var away_seconds=0
var returned=0
var selected=0
const Spawn=preload("res://spawning.gd")
var last_check=-1
var main_button
func main_reason(id,dad):
	var s=shop.state
	if not s.wet or shop.elapsed>=0: return "需要稳定水位"
	if shop.Climate.comfort(id,s.temp)!=0.:
		var span=shop.Climate.band(id)
		return "主缸需 %s–%s°C"%[span[0],span[1]]
	if s.burden>50: return "请先减负"
	if Spawn.site(shop,id,dad).is_empty():
		return "公鱼需要可用石巢" if id in [31,32,62,63,64,65] else ("请铺底砂" if id==30 else "请种水草并留出空间")
	return ""

func start_main(dad,mom,stamp):
	var s=shop.state
	if s.clutch or s.suite or not shop.family.compatible(dad,mom): return false
	var id=int(s.book[mom].id)
	if id<16 or s.fry.size()+shop.family.reserved()+2>shop.family.capacity(): return false
	var ready=0
	for e in s.owned:
		if e.uid in [dad,mom] and e.female==(e.uid==mom) and e.inside and e.rest<=stamp and not e.due and not shop.family.busy(e.uid): ready+=1
	if ready!=2 or main_reason(id,dad)!="": return false
	var old=s.duplicate(true)
	var at=stamp+18
	var r=RULES[id-16]
	var rate=main_chance(id)
	s.clutch={"main":true,"site":Spawn.site(shop,id,dad),"id":id,"dad":dad,"mom":mom,"spawn":at,"hatch":at+r[6],"end":at+r[6]+300,"rain":at<s.rain_end,"ok":randi_range(1,100)<=rate,"returned":false}
	s.report=""
	return shop.family.persist(old)

func main_chance(id):
	return 49 if id in [31,32,62,63,64,65] else 66-7*RULES[id-16][0]

func watch():
	shop.journal.shade.hide()
	for lens in shop.get_parent().get_children():
		if not lens.has_method("offset_of") or not lens.available(): continue
		lens.begin()
		var c=shop.state.clutch
		var f=Spawn.parent_fish(shop,c.dad)
		if f and shop.now()<c.spawn+12:
			lens.pick(lens.picker.get_item_index(shop.previews.find_key(f)+1))
		else:
			lens.center=lens.offset_of(shop.get_parent().water.get_node("SpawnSite"))
			lens.frame()
		break

func begin_main():
	var chosen=shop.journal.chosen
	if start_main(chosen[0],chosen[1],shop.now()):
		watch()
	else:
		notice="请检查亲鱼休养时间、环境和育苗空位"
		notice_time=shop.now()+4

func main_panel(j,c):
	j.heading(shop.STOCK[int(c.id)][0]+"  ·  主缸繁殖")
	j.line("父鱼 "+shop.family.label(c.dad)+"     母鱼 "+shop.family.label(c.mom),18)
	if c.id in preload("res://lineage.gd").BROOD: j.line("雄鱼将卵含入口中孵化，雌鱼在外围巡护。")
	elif c.id>=44 and c.id<56: j.line("亲鱼结对，在叶面排卵，轮流扇鳍护卵。")
	elif c.id==42: j.line("亲鱼短暂结对，在缸边产卵后回到开阔水域。")
	elif c.id in [35,36,38]: j.line("亲鱼环抱产卵，卵浮在水面附近，双亲留守。")
	else: j.line("石下黏卵，母鱼离巢后由公鱼扇鳍护卵。" if c.id in [31,32,62,63,64,65] else ("亲鱼并排翻动底砂，卵留在砂砾中。" if c.id==30 else "追逐后并游撒卵，卵散落草间，亲鱼不留守。"))
	info=j.line("",17,"256658",65)
	panel=info
	action=null
	j.summary.text="已预留两格育苗位 · 离线继续孵化"
	var b=Button.new()
	j.list.add_child(b)
	shop.btn(b,"回主缸观察",watch,true)
	update_panel()


func init(host):
	shop=host
	var s=shop.state
	s.merge({"tools":[0,0,0,0,0,0,0,0,0],"ph":7.,"gh":8,"spawn_temp":25.,"rain_end":0,"clutch":{},"amazon":false,"report":"","meal":0,"auto_spawn":false,"auto_main":false})

func _ready():
	add_child(rain)
	rain.volume_db=-25
	shop.put(shop,toast,0,0,570,42)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_KEEP_SIZE)
	toast.position.y-=156
	toast.add_theme_stylebox_override("normal",shop.style("164746ee","f5c366"))
	shop.caption(toast,"",17,"fff4cb")
	toast.hide()

func cards():
	var s=shop.state
	for i in GOODS.size():
		var g=GOODS[i]
		var consumable=i in [3,7]
		shop.gear.offer(g[0],g[2]+("\n持有 %d 份"%s.tools[i] if consumable else "\n永久设备"),g[1],"已安装" if s.tools[i] and not consumable else "",buy.bind(i))
	shop.notice.text="在「定向选育」选择同种卵生鱼，进入繁殖缸调水。设备自动生效。"

func buy(i):
	var s=shop.state
	if s.tools[i] and i not in [3,7]: return
	if s.coins<GOODS[i][1]:
		shop.notice.text="金币不足"
		return
	var old=s.duplicate(true)
	s.coins-=GOODS[i][1]
	s.tools[i]+=1
	if shop.family.persist(old):
		shop.soundscape.purchase()
		var scroll=shop.grid.get_parent()
		var y=scroll.scroll_vertical
		shop.show_page(6)
		scroll.set_deferred("scroll_vertical",y)

func adjust(i):
	var s=shop.state
	if s.clutch: return
	var old=s.duplicate(true)
	notice=""
	match i:
		0: s.spawn_temp=23. if s.spawn_temp>=29 else s.spawn_temp+.5
		1:
			if s.ph<=5.: return
			if s.tools[4]: s.ph-=.5
			elif s.tools[3]:
				s.tools[3]-=1
				s.ph-=.5
			else: notice="需要榄仁叶或泥炭滤材"
		2:
			if s.tools[5]:
				s.gh=maxi(1,s.gh-2)
				s.rain_end=shop.now()+1200
				notice="软水换水完成，雨季持续一个游戏日"
			else: notice="需要纯水设备"
		3:
			s.spawn_temp=25.
			s.ph=7.
			s.gh=8
			s.rain_end=0
		4:
			var was_main=s.auto_main
			s.auto_main=not s.auto_spawn and not was_main
			s.auto_spawn=was_main
	notice_time=shop.now()+3
	if not shop.family.persist(old): notice=shop.family.error
	if i==4: shop.journal.show_tab(5)

func missing(id):
	var s=shop.state
	var r=RULES[id-16]
	var needs=[]
	if s.spawn_temp<r[1] or s.spawn_temp>r[2]: needs.append("调温")
	if s.ph<r[3] or s.ph>r[4]: needs.append("调酸度")
	if s.gh>r[5]: needs.append("软水")
	if id<30 and not s.tools[1] and not s.decor.any(func(d):return int(d.kind) in [4,10,19,20,21,22,27,30]): needs.append("产卵丝或水草")
	if r[0]>=4 and not s.tools[2]: needs.append("遮光罩")
	if r[0]>=3 and s.tools[7]<=0: needs.append("草履虫")
	if id==25 and s.tier<2: needs.append("60 cm 缸")
	if s.burden>maxi(10,60-r[0]*10): needs.append("减负")
	if r[0]>=3 and shop.now()-s.meal>1200: needs.append("喂食")
	return needs

func chance(id,at):
	var s=shop.state
	return mini(100,95-8*RULES[id-16][0]+(10 if s.tools[0] else 0)+(12 if at<s.rain_end else 0)+(5 if s.tools[8] else 0)+(5 if s.tools[7] else 0))

func start(dad,mom,stamp):
	var s=shop.state
	if s.clutch or s.suite or not shop.family.compatible(dad,mom): return false
	var id=int(s.book[mom].id)
	if id<16 or missing(id) or s.fry.size()+shop.family.reserved()+2>shop.family.capacity(): return false
	var ready=0
	for e in s.owned:
		if e.uid in [dad,mom] and e.inside and e.rest<=stamp and not e.due and not shop.family.busy(e.uid): ready+=1
	if ready!=2: return false
	var r=RULES[id-16]
	var phase=fposmod(s.playtime+stamp-shop.now(),1200.)
	var wait=0 if phase>=r[7] and phase<r[8] else ceili(fposmod(r[7]-phase,1200.))
	var at=stamp+wait
	var old=s.duplicate(true)
	s.suite=[dad,mom]
	s.clutch={"id":id,"dad":dad,"mom":mom,"spawn":at,"hatch":at+r[6],"end":at+r[6]+300,"rain":at<s.rain_end,"ok":randi_range(1,100)<=chance(id,at),"returned":false}
	if s.tools[7]: s.tools[7]-=1
	s.report=""
	if not shop.family.persist(old): return false
	shop.family.sync_suite()
	return true

func settle(stamp):
	var s=shop.state
	var c=s.clutch
	if not c: return
	if not c.returned and stamp>=c.spawn+12:
		var old=s.duplicate(true)
		for e in s.owned:
			if e.uid in [c.dad,c.mom]: e.rest=(c.hatch if c.get("main",false) and c.id!=42 and (c.id in preload("res://lineage.gd").DRAGONS or (c.id>=44 and c.id<56) or (c.id in [31,32,62,63,64,65] and e.uid==c.dad)) else c.spawn)+180
		if not c.get("main",false): s.suite=[]
		shop.family.pair_event(c.dad,c.mom,c.spawn)
		c.returned=true
		if not shop.family.persist(old): return
		shop.family.sync_suite()
	if stamp<c.end or (c.ok and s.fry.size()+2>shop.family.capacity()): return
	var old=s.duplicate(true)
	s.report=shop.STOCK[int(c.id)][0]+" · 未能孵化，亲鱼安全回缸"
	if c.ok:
		for i in 2: s.fry.append(shop.family.baby({"mate":c.dad,"uid":c.mom,"due":c.end},0))
		s.report=shop.STOCK[int(c.id)][0]+" · 两尾鱼苗已起飞，送入育苗区"
		s.xp+=8
		s.born=true
		if c.id==17 and c.rain and not s.amazon:
			s.amazon=true
			s.report="解锁隐藏成就 · 亚马逊的第一场雨   /   宝莲灯幼苗 +2"
	s.clutch={}
	if shop.family.persist(old):
		toast.text=s.report
		toast_until=shop.now()+10
		if shop.nursery: shop.rebuild_pool()

func attempt(stamp):
	var s=shop.state
	if not (s.auto_spawn or s.auto_main) or not s.natural or s.suite or s.clutch or shop.elapsed>=0 or shop.journal.shade.visible and shop.journal.mode in [3,5]: return
	for m in s.owned:
		if m.female and m.id>=16 and m.inside:
			for d in s.owned:
				if d.female or d.id!=m.id or not d.inside: continue
				if s.auto_main:
					var r=RULES[int(m.id)-16]
					var phase=fposmod(s.playtime,1200.)
					if stamp>=shop.now()-1 and phase>=r[7] and phase<r[8] and start_main(d.uid,m.uid,stamp):
						toast.text=shop.STOCK[int(m.id)][0]+" · 主缸逐偶，定向选育可跟随观察"
						toast_until=shop.now()+14
						return
				elif start(d.uid,m.uid,stamp): return

func resume_game():
	var s=shop.state
	var now=shop.now()
	var before=s.fry.size()
	settle(now)
	if away_seconds>0 and s.wet:
		var old=s.duplicate(true)
		var start_time=now-away_seconds
		# Finish existing broods before considering new pairs.
		for cycle in 17:
			var advanced=false
			for m in s.owned:
				if not m.inside or not m.female: continue
				if m.due and m.due<=now and s.fry.size()+2<=shop.family.capacity():
					for i in 2: s.fry.append(shop.family.baby(m,randi_range(0,99)))
					s.xp+=8
					s.born=true
					m.rest=m.due+150
					m.due=0
					m.mate=""
					if m.uid in s.suite: s.suite=[]
					advanced=true
				if not s.natural or m.id>=16 or m.due or m.uid in s.suite or s.fry.size()+shop.family.reserved()+2>shop.family.capacity(): continue
				for d in s.owned:
					if d.female or d.id>=16 or not d.inside or d.uid in s.suite: continue
					var at=maxi(start_time,maxi(d.rest,m.rest))+45
					if at>now: continue
					var rank=maxi(shop.STOCK[int(d.id)][3],shop.STOCK[int(m.id)][3])
					m.span=roundi([180,360,720,900][rank]/s.fish_rate)
					m.due=at+m.span
					m.mate=d.uid
					shop.family.pair_event(d.uid,m.uid,at)
					d.rest=at+30
					advanced=true
					break
			if not advanced: break
		shop.family.persist(old)
		shop.family.sync_suite()
		if away_seconds>=60:
			attempt(maxi(start_time+45,now-1200))
			settle(now)
	returned=shop.state.fry.size()-before

func display(j):
	var s=shop.state
	var c=s.clutch
	main_button=null
	last_check=-1
	if c: j.chosen=[c.dad,c.mom]
	if c.get("main",false):
		main_panel(j,c)
		return
	selected=int(s.book[j.chosen[1]].id)
	var r=RULES[selected-16]
	var row=Control.new()
	j.list.add_child(row)
	row.custom_minimum_size.y=389
	shop.caption(shop.put(row,Label.new(),0,2,470,38),shop.STOCK[selected][0]+"   ·   "+"★".repeat(r[0])+"   /   卵生鱼繁殖缸",19)
	shop.btn(shop.put(row,Button.new(),488,2,236,39),"自动配对 · "+("繁殖缸" if s.auto_spawn else ("主缸" if s.auto_main else "关")),adjust.bind(4),s.auto_spawn or s.auto_main).disabled=not c.is_empty()
	j.pool_view(row)
	action=null
	panel=shop.put(row,preload("res://eggs.gd").new(),4,46,740,166)
	panel.host=self
	info=shop.put(row,Label.new(),0,215,741,82)
	shop.caption(info,"",16)
	if not c:
		for i in 4:
			shop.btn(shop.put(row,Button.new(),6+183*i,300,174,39),["温度 +0.5°","降低 pH −0.5","软水换水","恢复初始"][i],adjust.bind(i))
		action=shop.btn(shop.put(row,Button.new(),163,345,200,42),"繁殖缸",begin,true)
		shop.btn(shop.put(row,Button.new(),4,345,149,42),"重新选鱼",j.show_tab.bind(3))
		shop.btn(shop.put(row,Button.new(),610,345,132,42),"设备",store_page)
		main_button=shop.btn(shop.put(row,Button.new(),372,345,230,42),"主缸繁殖",begin_main,true)
	else:
		action=null
		shop.caption(shop.put(row,Label.new(),0,302,740,76),"撒卵后自动送回亲鱼  ·  已预留 2 格育苗位\n开口后自动入育苗区，离线也会继续",17)
	j.summary.text="同种亲鱼   ·   自动入缸需开启主缸自由配对"
	update_panel()

func store_page():
	shop.journal.shade.hide()
	shop.show_page(6)

func begin():
	var j=shop.journal
	if start(j.chosen[0],j.chosen[1],shop.now()):
		j.show_tab(5)
	else:
		notice="亲鱼休养中或育苗位不足"
		notice_time=shop.now()+3

func update_panel():
	var s=shop.state
	var r=RULES[selected-16]
	var stamp=shop.now()
	var c=s.clutch
	if c:
		if c.get("main",false):
			var step="逐偶" if stamp<c.spawn else ("产卵中" if stamp<c.spawn+12 else ("扇鳍护卵" if c.id in [31,32,62,63,64,65] else "卵发育中"))
			var until=c.spawn if stamp<c.spawn else c.hatch
			if stamp>=c.hatch:
				step="等待起飞" if c.ok else "白卵 · 等待清理"
				until=c.end
			info.text=step+"  ·  "+shop.clock_text(maxi(0,until-stamp))
			return
		var phase="等待夜幕" if r[7]>0 else "等待日出"
		var end=c.spawn
		if stamp>=c.spawn:
			var t=float(stamp-c.spawn)/maxf(1.,c.hatch-c.spawn)
			phase="撒卵" if t<.02 else ("胚胎发育" if t<.48 else "发眼期")
			if not c.ok and t>.4: phase="白卵 · 本窝未受精"
			end=c.hatch
			if stamp>=c.hatch:
				phase=("破壳" if stamp<c.hatch+12 else "吸收卵黄 · 等待起飞") if c.ok else "白卵 · 等待清理"
				end=c.end
		info.text="%s   ·   %s\n%s   /   %s"%[phase,shop.clock_text(maxi(0,end-stamp)),"雨季" if c.rain else "常规","亲鱼已回缸" if c.returned else "亲鱼在缸"]
		return
	var needs=missing(selected)
	var wait=fposmod(s.playtime,1200.)
	var at=stamp+(0 if wait>=r[7] and wait<r[8] else ceili(fposmod(r[7]-wait,1200.)))
	var water="pH %.1f   GH %d"%[s.ph,s.gh] if s.tools[6] else "水质未测"
	info.text="目标 %.1f–%.1f°C   pH %.1f–%.1f   GH ≤ %d   ·   %s产卵   ·   负担 ≤ %d\n当前 %.1f°C   %s   负担 %d   ·   %s\n%s"%[r[1],r[2],r[3],r[4],r[5],"夜间" if r[7] else "晨间",60-r[0]*10,s.spawn_temp,water,s.burden,"雨季 "+shop.clock_text(s.rain_end-stamp) if s.rain_end>stamp else "常规",notice if notice and stamp<notice_time else ("还需 "+"、".join(needs) if needs else "环境达标，入缸后自动等待合适时段")]
	action.disabled=not needs.is_empty()
	action.text="繁殖缸 · %d%%"%chance(selected,at) if not action.disabled else "繁殖缸未达标"
	if last_check==stamp: return
	last_check=stamp
	var reason=main_reason(selected,shop.journal.chosen[0])
	main_button.disabled=reason!=""
	main_button.text="主缸繁殖 · %d%%"%main_chance(selected) if reason=="" else reason

func _process(_dt):
	var j=shop.journal
	if shop.state.rain_end>shop.now():
		if not rain.stream: build_rain()
		if not rain.playing: rain.play()
	elif rain.playing: rain.stop()
	toast.visible=shop.now()<toast_until and not j.shade.visible and shop.page<0
	if not j.shade.visible or j.mode not in [3,5] or not is_instance_valid(panel) or not panel.is_inside_tree(): return
	if not shop.state.clutch and not is_instance_valid(action):
		j.show_tab(3)
		j.summary.text=shop.state.report
		return
	update_panel()

func build_rain():
	var stream=AudioStreamWAV.new()
	stream.mix_rate=16000
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	stream.loop_end=48000
	var data=PackedByteArray()
	data.resize(96000)
	var rng=RandomNumberGenerator.new()
	var low=0.
	var drop=0.
	for i in 48000:
		low=lerpf(low,rng.randf_range(-1.,1.),.24)
		if rng.randf()<.002: drop=rng.randf_range(.1,.53)
		drop*=.966
		data.encode_s16(i*2,int(13500.*(low+drop*sin(.51*i))))
	stream.data=data
	rain.stream=stream
