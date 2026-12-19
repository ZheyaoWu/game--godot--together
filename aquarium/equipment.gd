extends Node
const NAMES=["挂壁循环过滤器","恒温加热棒","水草灯"]
const FISH_BONUS=[20,15]
const COST=[50,30,30]
const DESC=["持续减少水中污物","逐渐加热至 25°C","补充光照，分株加快 50%"]
var shop
var tank
var display=Label.new()
var devices=[]
var clock=0.0
var interval=0.0
var lamp=OmniLight3D.new()
var readout=Label3D.new()
var soil
var hovering=false
const LENGTH=[20,40,60,80]
const LIMIT=[3,7,15,25]
const PRICE=[0,100,300,700]
const SIZE=["20×14×16","40×23×25","60×30×35","80×40×40"]
const FLOW=[75,180,450,1000]
const WATT=[6,15,30,48]
const EXTRA=[["电子温度计",12,"贴壁数显 · 实时水温"],["水质检测仪",35,"显示水质、污物与余氯"],["CO₂ 浓度监测仪",20,"显示溶解 CO₂ 浓度"],["深海蓝背景板",25,"蓝色渐变背景"],["水草泥",30,"深色底床 · 分株速度 +15%"],["CO₂ 供气套装",55,"逐步供气 · 促进水草分株"]]

func fish_rate(state):
	var boost=0
	var installed=state.get("devices",[false,false,false])
	for i in FISH_BONUS.size():
		if installed[i]: boost+=FISH_BONUS[i]
	return (1.+boost*.01)*preload("res://feeding.gd").multiplier(state.get("burden",0))

func _ready():
	shop=get_parent()
	tank=shop.get_parent()
	shop.state.merge({"devices":[false,false,false],"temp":22.0,"waste":16.0,"chlorine":0.0,"buffer":0.0})
	shop.state.merge({"extras":[],"co2":3.0,"filter_size":0,"light_size":0})
	var s=shop.state
	s.merge({"yellow":0.,"next_yellow":0,"reward_date":"","media":[0,0],"doses":[]})
	if not s.has("reward_day"):
		s.reward_day=0
		s.next_yellow=s.playtime+PERIOD if s.wet else 0
		shop.save_game()
	settle(shop.now())
	shop.put(shop,display,22,82,330,214)
	display.z_index=5
	display.hide()
	display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	display.add_theme_stylebox_override("normal",shop.style("194841ed","8cb4a2"))
	shop.caption(display,"",16,"f5ffdd")
	display.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	display.add_theme_constant_override("line_spacing",9)
	s.merge({"mounts":[[3,.15,0],[0,3.6,0],[0,0,0],[2,-3.37,0],[0,2.9,0],[0,-2.6,0],[1,0,0]]})
	for i in 7:
		var d=Node3D.new()
		tank.add_child(d)
		devices.append(d)
	soil=tank.box(tank,Vector3(0,.161,0),Vector3(8.28,.025,2.94),"4d362b")
	var f=devices[0]
	tank.box(f,Vector3(0,3.26,-.33),Vector3(.81,1.16,.58),"24434a")
	tank.box(f,Vector3(0,3.83,-.33),Vector3(.89,.12,.63),"537978")
	for j in 7: tank.box(f,Vector3(0,2.87+j*.11,-.63),Vector3(.69,.028,.04),"406166")
	for side in [-1,1]:
		tank.box(f,Vector3(.41*side,3.26,-.33),Vector3(.026,.83,.4),"152e38")
		for j in 4: tank.box(f,Vector3(.43*side,3.48-j*.082,-.33),Vector3(.022,.026,.26),"609288")
		tank.box(f,Vector3(.43*side,2.99,-.33),Vector3(.025,.05,.1),"80edbb")
		var x=.19*side
		var low=1.08 if side<0 else 3.14
		tank.box(f,Vector3(x,3.99,-.02),Vector3(.108,.115,.63),"85c8bf")
		tank.box(f,Vector3(x,3.9,-.28),Vector3(.11,.22,.11),"628f8b")
		tank.box(f,Vector3(x,(4.+low)/2.,.24),Vector3(.11,4.-low,.11),"689796")
		tank.box(f,Vector3(x,low,.24),Vector3(.19,.24,.19),"234451")
	tank.box(f,Vector3(.19,3.13,.38),Vector3(.37,.1,.31),"38585a")
	for i in 5: tank.box(f,Vector3(-.19,1.+.05*i,.24),Vector3(.21,.018,.21),"7b9b95")
	var h=devices[1]
	tank.box(h,Vector3(0,1.91,.13),Vector3(.16,2.12,.18),"42555c")
	tank.box(h,Vector3(0,2.95,.13),Vector3(.24,.4,.24),"263d44")
	tank.box(h,Vector3(0,1.69,.23),Vector3(.065,1.39,.04),"ff8442")
	var meter=devices[3]
	tank.box(meter,Vector3(0,2.35,0),Vector3(.72,.46,.12),"173439")
	tank.box(meter,Vector3(0,2.35,-.065),Vector3(.65,.34,.024),"08242a")
	tank.box(meter,Vector3(0,2.35,.065),Vector3(.65,.34,.024),"08242a")
	meter.add_child(readout)
	readout.font_size=52
	readout.pixel_size=.00375
	readout.modulate=Color("9affd8")
	readout.outline_size=0
	readout.position=Vector3(0,2.35,.09)
	readout.double_sided=false
	var front=readout.duplicate()
	front.rotation.y=PI
	front.position.z=-.09
	meter.add_child(front)
	for i in range(4,7):
		var d=devices[i]
		tank.box(d,Vector3(0,2.35,.09),Vector3(.16,.97,.14),"264455")
		tank.box(d,Vector3(0,2.34,.17),Vector3(.085,.8,.04),["ffb362","7cebf1","aeea79","bb99ff"][i-3])
		for j in 6: tank.box(d,Vector3(.04,2.1+j*.1,.2),Vector3(.06,.02,.02),"fff3cb")
		if i==6:
			tank.box(d,Vector3(0,1.53,.11),Vector3(.07,.84,.07),"aacfd0")
			tank.box(d,Vector3(0,1.13,.18),Vector3(.32,.14,.29),"8caebe")
	for x in [-3.36,3.36]:
		tank.box(devices[2],Vector3(x,4.05,.05),Vector3(.08,.46,.14),"273f46")
	tank.box(devices[2],Vector3(0,4.28,.05),Vector3(7.1,.16,.35),"263f44")
	tank.box(devices[2],Vector3(0,4.2,.18),Vector3(6.94,.058,.1),"fffad3")
	devices[2].add_child(lamp)
	lamp.position=Vector3(0,3.76,1.5)
	lamp.omni_range=6
	lamp.shadow_enabled=true
	lamp.shadow_bias=.04
	lamp.light_color=Color("ffffe6")
	lamp.light_energy=1.25
	sync()

func owned(i):
	var s=shop.state
	return s.devices[i] if i<3 else [0,1,2,5][i-3] in s.extras

func find_space(i):
	var s=shop.state
	var d=devices[i]
	if i==2: d.scale.x=1.
	var first=s.mounts[i].duplicate()
	place(i,first)
	if shop.garden.studio.clear_mount(d):
		s.mounts[i]=first
		return true
	for wall in ([0,2] if i==2 else [0,1,3,2]):
		var span=4.18 if wall%2==0 else 1.5
		var edge=span-[.54,.19,3.58,.41,.14,.14,.22][i]
		for step in range(-floori(edge/.3),floori(edge/.3)+1):
			var data=[wall,step*.3,0.]
			place(i,data)
			if shop.garden.studio.clear_mount(d):
				s.mounts[i]=data
				return true
	sync()
	shop.notice.text="缸壁没有合适的安装位置，请先移开其他设备或造景。"
	return false

func sync():
	var s=shop.state
	readout.text="%.1f°C"%s.temp if s.wet else "— °C"
	devices[3].get_child(4).text=readout.text
	var main=not shop.viewing and not shop.garden.editing
	soil.visible=not shop.viewing and 4 in s.extras
	devices[2].scale.x=float(LENGTH[int(s.light_size)])/LENGTH[int(s.tier)]
	display.visible=main and shop.page<0 and hovering
	var lines=["一号缸   ·   "+SIZE[int(s.tier)]+" cm"]
	var score=clampf(100-s.waste-s.chlorine,0,100)
	for row in [["水温",0,"%.1f °C"%s.temp],["水质",1,"%.1f / 100"%score],["污物",1,"%.1f"%s.waste],["余氯",1,"%.1f"%s.chlorine],["CO₂ 浓度",2,"%.1f mg/L"%s.co2]]:
		lines.append(row[0]+"    "+((row[2] if s.wet else "未注水") if row[1] in s.extras else "？（未解锁相关设备）"))
	display.text="\n".join(lines)
	tank.surface[0].material_override.set_shader_parameter("blue",3 in s.extras)
	lamp.light_energy=1.25*float(WATT[int(s.light_size)])/WATT[int(s.tier)]
	for i in devices.size():
		devices[i].visible=not shop.viewing and owned(i)
		if shop.garden.studio.mount!=i: place(i,s.mounts[i])
	var outlet=devices[0].transform*Vector3(.19,3.13,.38)
	tank.surface[1].material_override.set_shader_parameter("flow_source",Vector2(outlet.x,outlet.z) if s.devices[0] else Vector2(20,20))
	if not s.wet:

		lamp.visible=false
		return
	lamp.visible=true
	tank.surface[0].material_override.set_shader_parameter("murk",s.waste/100.0)
	var yellow=yellow_at(shop.now())*.01
	tank.surface[0].material_override.set_shader_parameter("yellow",yellow)
	tank.amber.material_override.albedo_color.a=.28*yellow

func offer(title,desc,price,locked,callback):
	var p=Panel.new()
	p.custom_minimum_size=Vector2(278,157)
	shop.grid.add_child(p)
	p.add_theme_stylebox_override("panel",shop.style("f4ffdf","98d56b",16))
	shop.caption(shop.put(p,Label.new(),4,8,270,32),title,19)
	shop.caption(shop.put(p,Label.new(),4,40,270,54),desc,15)
	var b=shop.btn(shop.put(p,Button.new(),14,100,250,43),locked if locked!="" else "购买   %d 金币"%price,callback,true)
	b.disabled=locked!=""
	return b

func place(i,data):
	var wall=int(data[0])
	var d=devices[i]
	if i==2: data[1]=clampf(data[1],-4.18+3.58*d.scale.x,4.18-3.58*d.scale.x)
	d.rotation.y=wall*PI/2.
	d.position=Basis(Vector3.UP,d.rotation.y)*Vector3(data[1],data[2],-1.5 if wall%2==0 else -4.18)

func placement(b,i):
	b.size.x=133
	shop.btn(shop.put(b.get_parent(),Button.new(),155,100,110,43),"放置",shop.garden.studio.install.bind(i),true)

func cards():
	var s=shop.state
	var t=int(s.tier)
	for i in 3:
		var price=COST[i]+(maxi(0,t-1)*25 if i!=1 else 0)
		var installed=s.devices[i] and (i==1 or (s.filter_size if i==0 else s.light_size)==t)
		var desc=["%d L/h  ·  %s型\n适配 %d cm 缸"%[FLOW[t],["迷你","小","中","大"][t],LENGTH[t]],DESC[1],"%d cm  ·  %d W\n分株速度 +50%%"%[LENGTH[t],WATT[t]]][i]
		if i<2:
			desc=("%d L/h  ·  适配 %d cm 缸"%[FLOW[t],LENGTH[t]] if i==0 else DESC[i])+"\n成长与繁育速度 +%d%%"%FISH_BONUS[i]
		var btn=offer(NAMES[i],desc,price,"已安装" if installed else "",purchase.bind(i))
		if s.devices[i]: placement(btn,i)
	for i in 2:
		var effect="3 分钟内减黄 20 个百分点" if i==0 else "吸附有害物质，立即减负 30 点"
		var b=offer(MEDIA[i],effect+"\n持有 %d 份"%s.media[i],COST_MEDIA,"",buy_media.bind(i))
		b.size.x=137
		b.text="购买  %d 金币"%COST_MEDIA
		var use=shop.btn(shop.put(b.get_parent(),Button.new(),157,100,107,43),"使用一份",use_media.bind(i))
		use.disabled=s.media[i]<1 or not s.wet or (available()<.001 if i==0 else s.burden<=0)
	for i in EXTRA.size():
		var row=EXTRA[i]
		var btn=offer(row[0],row[2],row[1],"已安装" if i in s.extras else "",extra.bind(i))
		if i in s.extras and i in [0,1,2,5]: placement(btn,6 if i==5 else i+3)
	for i in SIZE.size():
		var lock="当前主缸" if i==t else ("已升级" if i<t else "")
		offer(SIZE[i]+" cm", "容量 %d  ·  过滤 %d L/h\n灯长 %d cm  ·  %d W"%[LIMIT[i],FLOW[i],LENGTH[i],WATT[i]],PRICE[i],lock,upgrade.bind(i))

func upgrade(i):
	var s=shop.state
	if i<=s.tier: return
	var price=PRICE[i]
	if s.coins<price:
		shop.notice.text="金币不足"
		return
	var old=s.duplicate(true)
	s.coins-=price
	s.tier=i
	if not shop.save_game():
		shop.state=old
		shop.notice.text="保存失败"
		return
	shop.CAP=LIMIT[i]
	for key in shop.previews:
		shop.previews[key].scale=shop.fish_scale(shop.previews[key])
	shop.show_page(3,"主缸已升级，旧过滤器和灯具继续运行，可购买适配款。")

func extra(i):
	var s=shop.state
	if i in s.extras: return
	if s.coins<EXTRA[i][1]:
		shop.notice.text="金币不足"
		return
	var prior=s.duplicate(true)
	if i in [0,1,2,5] and not find_space(6 if i==5 else i+3): return
	s.coins-=EXTRA[i][1]
	s.extras.append(i)
	if not shop.save_game():
		shop.state=prior
		sync()
		shop.notice.text="保存失败"
		return
	var scroll=shop.grid.get_parent()
	var y=scroll.scroll_vertical
	shop.show_page(3,EXTRA[i][0]+"已安装")
	scroll.set_deferred("scroll_vertical",y)

func purchase(i):
	var s=shop.state
	var t=int(s.tier)
	if s.devices[i] and (i==1 or (s.filter_size if i==0 else s.light_size)==t): return
	var price=COST[i]+(maxi(0,t-1)*25 if i!=1 else 0)
	if s.coins<price:
		shop.notice.text="金币不足"
		return
	var old=s.duplicate(true)
	if not find_space(i): return
	s.coins-=price
	s.devices[i]=true
	shop.family.retime()
	if i==0: s.filter_size=t
	if i==2: s.light_size=t
	if not shop.save_game():
		shop.state=old
		sync()
		shop.notice.text="保存失败，已取消购买"
		return
	shop.show_page(3,NAMES[i]+"已安装在一号缸")

func exchange(previous,t):
	var s=shop.state
	for drop in [9.59,9.88,10.17]:
		if previous<drop and t>=drop:
			s.buffer=minf(100,s.buffer+100.0/3)
			s.chlorine=maxf(0,s.chlorine-5)
	var a=smoothstep(13.2,18.4,previous)
	var b=smoothstep(13.2,18.4,t)
	if b>a:
		var part=(b-a)/(2+b)
		s.waste*=1-part
		s.temp=lerpf(s.temp,21.0,part)
		var used=minf(s.buffer,100*(b-a))
		s.buffer=maxf(0,s.buffer-used)
		s.chlorine=maxf(0,s.chlorine*(1-part)+.15*(100*(b-a)-used))
	if t>=18.4: s.buffer=0
	sync()

func _process(dt):
	var over=shop.guide.hover.is_visible_in_tree() and shop.guide.hover.get_global_rect().has_point(shop.get_viewport().get_mouse_position())
	if over!=hovering:
		hovering=over
		sync()
	clock+=dt
	if clock<.5: return
	var step=clock
	clock=0
	var s=shop.state
	if s.wet:
		settle(shop.now())
		if s.devices[0]: s.cycled=minf(60,s.cycled+step)
		s.co2=move_toward(s.co2,20.0 if 5 in s.extras else 3.0,step*.45)
		s.temp=move_toward(s.temp,25.0 if s.devices[1] else 22.0,step*(.075 if s.devices[1] else .012))
		s.waste=clampf(s.waste+step*(.012+.033*shop.residents().size()-(.155*FLOW[int(s.filter_size)]/FLOW[int(s.tier)]*(1.0+.22*(shop.CAP-3)) if s.devices[0] else 0.0)),0,100)
		var growth=(.5*WATT[int(s.light_size)]/WATT[int(s.tier)] if s.devices[2] else 0.0)+(.15 if 4 in s.extras else 0.0)+.25*clampf((s.co2-3)/17,0,1)
		if growth>0:
			for e in s.decor:
				if e.kind>=4 and e.ready>shop.now(): e.ready=maxf(shop.now(),e.ready-step*growth)
		shop.guide.update()
		interval+=step
		if interval>=10 and shop.elapsed<0:
			interval=0
			shop.save_game()
	sync()

const MEDIA=["蛋白棉","活性炭"]
const COST_MEDIA=15
const PERIOD=5*1200
var message=""
var message_end=0

func yellow_at(stamp):
	var s=shop.state
	var result=float(s.yellow)
	for d in s.doses:
		result-=d.amount*clampf((stamp-d.start)/180.,0,1)
	return clampf(result,0,100)

func available():
	var s=shop.state
	var amount=float(s.yellow)
	for d in s.doses: amount-=d.amount
	return maxf(amount,0)

func settle(stamp):
	var s=shop.state
	if not s.wet or not s.next_yellow: return
	for d in s.doses.duplicate():
		if stamp>=d.start+180:
			s.yellow=maxf(0,s.yellow-d.amount)
			s.doses.erase(d)
	if s.playtime>=s.next_yellow:
		var cycles=1+floori((s.playtime-s.next_yellow)/float(PERIOD))
		var event_time=stamp-(s.playtime-s.next_yellow-(cycles-1)*PERIOD)
		s.yellow+=minf(100.-yellow_at(event_time),20.*cycles)
		s.next_yellow+=cycles*PERIOD

func buy_media(i):
	var s=shop.state
	if s.coins<COST_MEDIA:
		shop.notice.text="金币不足"
		return
	var old=s.duplicate(true)
	s.coins-=COST_MEDIA
	s.media[i]+=1
	if not shop.save_game():
		shop.state=old
		shop.notice.text="保存失败，购买已取消"
		return
	shop.show_page(3,"已购入一份"+MEDIA[i])

func use_media(i):
	var s=shop.state
	settle(shop.now())
	if not s.wet or s.media[i]<1 or (available()<.001 if i==0 else s.burden<=0): return
	var old=s.duplicate(true)
	s.media[i]-=1
	if i==0:
		s.doses.append({"start":shop.now(),"amount":minf(20.,available())})
	else:
		s.burden=maxi(0,s.burden-30)
		shop.family.retime()
	if not shop.save_game():
		shop.state=old
		shop.notice.text="未保存，已退回耗材"
		return
	shop.show_page(3,"蛋白棉净化中，3 分钟后完成" if i==0 else "活性炭已吸附污染，当前负担 %d%%"%s.burden)

func complete_change(stamp,day):
	var s=shop.state
	settle(stamp)
	var old=s.duplicate(true)
	s.next_yellow=s.playtime+PERIOD
	var grant=day>s.reward_day
	if grant:
		s.reward_day=day
		s.coins+=60
	message="今日首次换水  +60 金币" if grant else "换水完成 · 今日已领奖"
	if not shop.save_game():
		shop.state=old
		message="保存失败，换水奖励未结算"
	message_end=stamp+6
