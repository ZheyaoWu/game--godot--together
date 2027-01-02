extends Node
const NAMES=["挂壁循环过滤器","恒温加热棒","水草灯"]
const FISH_BONUS=[20,15]
const COST=[50,30,30]
const DESC=["持续减少水中污物","可调恒温 · 18～30°C","满亮度时分株加快 50%"]
var guard
var shop
var tank
var display=Label.new()
var devices=[]
var clock=0.0
var interval=0.0
var cooling=preload("res://cooling.gd").new()
const HVAC={1:["恒温加热棒","heat_on",30],7:["夹式降温风扇","cool_fan",55],8:["挂壁冷水机","chiller",240]}
var thermal_labels={}
var change_start=1.
var pump=Node3D.new()
var wheel=preload("res://ration_wheel.gd").new()
var lamp_dot
var gauge
var report=AcceptDialog.new()
var refill_button
const ATO_PRICE=120
var strip
var diode
var filter_heads=[]
var filter_box=[]
var lamp_caps=[]
var lamp=OmniLight3D.new()
var instruments=preload("res://instruments.gd").new()


var hovering=false
const LENGTH=[20,40,60,80,120,180,250]
const ROWS_Z=[5,9,11,15,19,23,29]
const LIMIT=[3,7,15,25,34,46,60]
const PRICE=[0,100,300,700,1350,2400,3900]
const SIZE=["20×14×16","40×23×25","60×30×35","80×40×40","120×55×50","180×70×60","250×90×75"]
const FLOW=[75,180,450,1000,2100,4100,7800]
const WATT=preload("res://electricity.gd").LIGHT_W
const EXTRA=[["电子温度计",12,"贴壁数显 · 实时水温"],["水质检测仪",35,"显示水质、污物与余氯"],["CO₂ 浓度监测仪",20,"显示溶解 CO₂ 浓度"],["深海蓝背景板",25,"蓝色渐变背景"],["水草泥",30,"深色底床 · 分株速度 +15%"],["CO₂ 供气套装",55,"逐步供气 · 促进水草分株"]]

func fish_rate(state):
	var boost=0
	var installed=state.get("devices",[false,false,false])
	for i in FISH_BONUS.size():
		if installed[i]: boost+=FISH_BONUS[i]
	return (1.+boost*.01)*preload("res://feeding.gd").multiplier(state.get("burden",0))

signal built
func _ready():
	shop=get_parent()
	tank=shop.get_parent()
	guard=preload("res://lid.gd").new()
	guard.shop=shop
	tank.add_child(guard)
	shop.state.merge({"devices":[false,false,false],"temp":22.0,"waste":16.0,"chlorine":0.0,"buffer":0.0})
	shop.state.merge({"extras":[],"co2":3.0,"filter_size":0,"light_size":0})
	var s=shop.state
	s.merge({"diffuser":0,"gas_rate":2,"gas_auto":false})
	s.merge({"stored":[],"concealed":[],"hide_gear":false,"lamp_type":0,"filter_type":0,"programs":[],"timer":false,"sunrise":8,"sunset":16})
	for list in [s.stored,s.concealed]:
		for n in list.size(): list[n]=int(list[n])
	s.merge({"yellow":0.,"reward_date":"","media":[0,0],"doses":[]})
	if not s.has("reward_day"):
		s.reward_day=0
		shop.save_game()
	# Legacy playtime includes every offline second. Retire the old deadline
	# once per tank, preserving outstanding paid purification.
	if not s.has("tint_elapsed"):
		s.tint_elapsed=0.
		var pending=0.
		for dose in s.doses: pending+=dose.amount
		s.yellow=minf(s.yellow,5.+pending)
	s.erase("next_yellow")
	settle(shop.now())
	shop.put(shop,display,22,82,350,262)
	display.z_index=5
	display.hide()
	display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	display.add_theme_stylebox_override("normal",shop.style("194841ed","8cb4a2"))
	shop.caption(display,"",16,"f5ffdd")
	display.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	display.add_theme_constant_override("line_spacing",9)
	s.merge({"mounts":[[3,.15,0],[0,3.6,0],[0,0,0],[2,-3.37,0],[0,2.9,0],[0,-2.6,0],[1,0,0]]})
	if s.mounts.size()==7: s.mounts.append([0,-1.8,0.])
	if s.mounts.size()==8: s.mounts.append([3,0.,0.])
	for i in 9:
		var d=Node3D.new()
		tank.add_child(d)
		devices.append(d)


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
		instruments.face(f,Vector3(x,3.99,-.02),.06,.63,"86bdb9")
		instruments.rod(f,Vector3(x,3.9,-.28),.062,.22,"628f8b")
		for end in [-.28,.24]: instruments.ball(f,Vector3(x,3.99,end),.073,"45696c")
		instruments.rod(f,Vector3(x,(4.+low)/2.,.24),.06,4.-low,"77aeafbb")
		instruments.rod(f,Vector3(x,low,.24),.096,.24,"234451")
		instruments.rod(f,Vector3(x,low+.155,.24),.083,.054,"9bb2b6",.42)
	tank.box(f,Vector3(.19,3.13,.38),Vector3(.37,.1,.31),"38585a")
	for sgn in [-1.,1.]:
		for y in [2.79,3.693]:
			instruments.face(f,Vector3(.323*sgn,y,-.631),.024,.029,"b3c6bc")
		tank.box(f,Vector3(.351*sgn,3.791,-.636),Vector3(.079,.151,.063),"1c3034")
	for m in f.get_children():
		if m is MeshInstance3D and m.position.z<-.3: filter_box.append(m)
	# Replace the hang-on housing while retaining the inlet and return tubes.
	for model_id in 2:
		if tank.has_meta("staged"): await get_tree().process_frame
		var head=Node3D.new()
		filter_heads.append(head)
		f.add_child(head)
		for a in [-1,1]:
			instruments.rod(head,Vector3(.19*a,3.58,-.28),.065,.72,"6e999a")
		if model_id==0:
			instruments.rod(head,Vector3(0,2.59,-.49),.41,1.54,"98a4a8",.58)
			instruments.rod(head,Vector3(0,1.81,-.49),.45,.067,"2c3335",.63)
			for side in [-1.,1.]:
				var connector=Vector3(side*.19,3.64,-.29)
				instruments.rod(head,connector,.103,.24,"213035",.36)
				for j in 3: instruments.rod(head,connector+Vector3.UP*(j*.045-.04),.106,.014,"bdc7cd",.62)
				tank.box(head,Vector3(side*.41,3.28,-.49),Vector3(.08,.28,.164),"354349")
				instruments.face(head,Vector3(side*.41,3.31,-.399),.032,.026,"bac0c4")
			instruments.text(head,Vector3(0,2.23,-.074),"A Q U A",.084,"f4ebe0")
			for y in [1.94,2.89,3.24,3.4]:
				instruments.rod(head,Vector3(0,y,-.49),.43,.091,"acc4b7",.6)
			instruments.rod(head,Vector3(0,3.48,-.49),.42,.18,"144146",.21,.34)
		else:
			tank.box(head,Vector3(0,1.87,-.35),Vector3(.71,2.9,.5),"263841")
			for j in 9: tank.box(head,Vector3((j-4)*.078,3.43,-.16),Vector3(.04,.24,.12),"3c5a62")
			for side in [-1.,1.]:
				tank.box(head,Vector3(side*.284,2.16,-.093),Vector3(.041,2.21,.029),"889b9b")
			for j in 6:
				tank.box(head,Vector3(0,1.25+j*.081,-.091),Vector3(.46,.029,.032),"111e25")
			tank.box(head,Vector3(0,.71,-.36),Vector3(.79,.65,.57),"83afa6")
	for i in 5: instruments.rod(f,Vector3(-.19,1.+.05*i,.24),.111,.019,"7b9b95")
	if tank.has_meta("staged"): await get_tree().process_frame
	instruments.setup(tank,devices)
	wheel.build(instruments)
	cooling.build(tank,instruments,devices[7],devices[8])
	if tank.has_meta("staged"): await get_tree().process_frame
	for x in [-3.36,3.36]:
		tank.box(devices[2],Vector3(x,4.05,.05),Vector3(.08,.46,.14),"273f46")
	strip=tank.box(devices[2],Vector3(0,4.28,.05),Vector3(7.1,.16,.35),"263f44")
	for side in [-1,1]:
		lamp_caps.append(tank.box(devices[2],Vector3(3.49*side,4.28,.05),Vector3(.15,.188,.38),"23404b"))
	diode=tank.box(devices[2],Vector3(0,4.2,.18),Vector3(6.94,.058,.1),"fffad3")
	for j in 24:
		tank.box(devices[2],Vector3(-3.34+j*.29,4.372,.05),Vector3(.034,.035,.31),"51676b")
	devices[2].add_child(lamp)
	lamp.position=Vector3(0,3.76,1.5)
	lamp.omni_range=6
	lamp.shadow_enabled=true
	lamp.shadow_bias=.04
	lamp.light_color=Color("ffffe6")
	lamp.light_energy=1.25
	shop.add_child(report)
	report.title="主缸适温手册"
	report.ok_button_text="知道了"
	tank.add_child(pump)
	pump.position=Vector3(-3.85,3.86,-1.46)
	tank.box(pump,Vector3(0,-.22,-.21),Vector3(.42,.64,.34),"30454c")
	tank.box(pump,Vector3.ZERO,Vector3(.45,.13,.66),"e2e8de")
	tank.box(pump,Vector3(0,-.31,.21),Vector3(.11,.57,.11),"80a5ab")
	tank.box(pump,Vector3(0,-.52,.21),Vector3(.23,.15,.21),"ebfaf5")
	lamp_dot=tank.box(pump,Vector3(0,0,.34),Vector3(.22,.045,.025),"73ffca")
	lamp_dot.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	instruments.hardware(devices,pump)
	level_step(0.)
	sync()
	built.emit()

func level_step(dt):
	var s=shop.state
	if not s.wet or shop.elapsed>=0: return
	var desired=s.get("level",1.)
	var current=(tank.surface[1].position.y-.14)/tank.FULL_DEPTH
	var v=move_toward(current,desired,.05*dt) if dt>0. else desired
	if absf(v-current)>.0000001: tank.water_height(v)
	for f in shop.previews.values(): f.ceiling=tank.surface[1].position.y

func temperature_report():
	var s=shop.state
	var lines=["水温 %.1f°C    ·    "%s.temp+shop.Climate.community(s),""] if s.wet else ["请先注水。"]
	var groups={}
	for e in s.owned:
		if not e.inside or e.uid in s.suite: continue
		var id=0 if e.id<16 else int(e.id)
		groups[id]=groups.get(id,0)+1
	for id in groups:
		var fish="孔雀鱼" if id==0 else shop.STOCK[id][0]
		var delta=shop.Climate.comfort(id,s.temp)
		var info="舒适" if not delta else ("偏冷" if delta<0 else "偏热")
		lines.append("%s × %d    ·    %d–%d°C    ·    %s"%([fish,groups[id]]+shop.Climate.band(id)+[info]))
	lines.append("\n偏离适温只会稍微放慢游速。\n低温可用加热棒，偏热可用风扇或冷水机。")
	report.dialog_text="\n".join(lines)
	report.popup_centered()

func water_status():
	if not shop: return
	var s=shop.state
	for i in shop.previews:
		var diff=shop.Climate.comfort(s.owned[i].id,s.get("temp",22.))
		shop.previews[i].comfort_speed=1.-minf(.22,absf(diff)*.04)
	if shop.page==3 and is_instance_valid(gauge):
		var litres=shop.Climate.missing_litres(s)
		gauge.text=("%.1f°C  ·  水位 %.1f%%  ·  缺 %.2f L\n"%[s.temp,s.get("level",1.)*100.,litres]+shop.Climate.community(s)) if s.wet else "请先为主缸注水"
		refill_button.disabled=not s.wet or litres<.005

func refill():
	var s=shop.state
	if not s.wet or shop.elapsed>=0 or shop.Climate.missing_litres(s)<.005: return
	var before=s.level
	s.level=1.
	if not shop.save_game():
		s.level=before
		shop.notice.text="保存失败，已取消补水"
		return
	water_status()
	shop.notice.text="已补入等温清水 · 水质与换水奖励不变"

func toggle_ato():
	var s=shop.state
	if 10 in s.stored: return mount_part(10)
	var cost=0 if s.has("ato") else ATO_PRICE
	if s.coins<cost:
		shop.notice.text="金币不足"
		return
	var old=s.duplicate(true)
	s.coins-=cost
	if cost:
		s.stored.append(10)
		refresh_cards(old)
		return
	s.ato=not s.get("ato",false)
	if s.ato and s.get("level",1.)<=.99: s.level=1.
	if not shop.save_game():
		shop.state=old
		shop.notice.text="保存失败，已取消操作"
		return
	shop.show_page(3,"本缸自动补水已开启" if s.ato else "本缸自动补水已暂停")

func owned(i):
	var s=shop.state
	if i>=7: return s.has(HVAC[i][1])
	return s.devices[i] if i<3 else [0,1,2,5][i-3] in s.extras

func half_width(i):
	return [.54,.19,3.58*devices[2].scale.x,.41,.36,.24,.42,.64,.73][i]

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
		var edge=span-half_width(i)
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
	instruments.refresh(s)
	wheel.refresh(s,not shop.viewing and not shop.garden.editing and not s.hide_gear)
	cooling.sync(s,instruments)
	update_thermal()
	water_status()
	pump.visible=s.has("ato") and not shop.viewing and not shop.garden.editing
	lamp_dot.material_override.albedo_color=Color("73ffca" if s.get("ato",false) else "63747b")
	var main=not shop.viewing and not shop.garden.editing


	devices[2].scale.x=float(LENGTH[int(s.light_size)])/LENGTH[int(s.tier)]
	display.visible=main and shop.page<0 and hovering
	var lines=[shop.tank_name()+"  "+SIZE[int(s.tier)]+" cm  ·  室温 %.1f °C"%shop.Climate.room(s).air]
	var score=clampf(100-s.waste-s.chlorine,0,100)
	for row in [["水温",0,"%.1f °C"%s.temp],["水质",1,"%.1f / 100"%score],["污物",1,"%.1f"%s.waste],["余氯",1,"%.1f"%s.chlorine],["CO₂ 浓度",2,"%.1f mg/L"%s.co2]]:
		lines.append(row[0]+"    "+((row[2] if s.wet else "未注水") if row[1] in s.extras else "？（未解锁相关设备）"))
	if s.wet:
		lines.append("湿度 %.0f%%    水位 %.1f%%"%[shop.Climate.moisture(s),s.get("level",1.)*100.])
		lines.append(shop.Climate.community(s))
	display.text="\n".join(lines)
	tank.surface[0].material_override.set_shader_parameter("blue",3 in s.extras and not s.get("back_removed",false))
	tank.surface[0].visible=3 in s.extras and not s.get("back_removed",false)
	lamp.light_color=shop.Climate.color(shop.Climate.tank_lamp(s).kelvin)
	for m in filter_box: m.visible=int(s.filter_type)==0
	for i in 2:
		filter_heads[i].visible=int(s.filter_type)==i+1
		lamp_caps[i].material_override.albedo_color=Color(["23404b","bd8449","65b8bd"][int(s.lamp_type)])
	diode.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	diode.material_override.albedo_color=Color("454b48").lerp(lamp.light_color,shop.Climate.intensity(s))
	lamp.light_energy=1.25*shop.Climate.intensity(s)*float(WATT[int(s.light_size)])/WATT[int(s.tier)]
	for i in devices.size():
		devices[i].visible=not shop.viewing and owned(i)
		if shop.garden.studio.mount!=i: place(i,s.mounts[i])
	update_return()
	shop.garden.terrain.material.set_shader_parameter("wet",float(s.wet and not shop.garden.editing))
	for i in devices.size():
		var hide_mesh=s.hide_gear or i in s.concealed
		if i==2:
			for part in devices[i].get_children():
				if part is MeshInstance3D: part.visible=not hide_mesh
		elif hide_mesh: devices[i].hide()
	if s.hide_gear or 10 in s.concealed: pump.hide()
	if s.hide_gear or 11 in s.concealed: tank.surface[0].hide()
	if not s.wet:
		lamp.visible=false
		return
	lamp.visible=true
	tank.surface[0].material_override.set_shader_parameter("murk",s.waste/100.0)
	var yellow=yellow_at(shop.now())*.01
	tank.surface[0].material_override.set_shader_parameter("yellow",yellow)
	tank.amber.material_override.albedo_color.a=.28*yellow
	shop.garden.terrain.material.set_shader_parameter("turbidity",maxf(s.waste*.01,yellow))

func offer(title,desc,price,locked,callback):
	var p=Panel.new()
	p.custom_minimum_size=Vector2(278,157)
	shop.grid.add_child(p)
	p.set_meta("product",title)
	p.add_theme_stylebox_override("panel",shop.style("f4ffdf","98d56b",16))
	shop.caption(shop.put(p,Label.new(),4,8,270,32),title,19)
	shop.caption(shop.put(p,Label.new(),4,40,270,54),desc,15)
	var b=shop.btn(shop.put(p,Button.new(),14,100,250,43),locked if locked!="" else tr("购买   %d 金币")%price,callback,true)
	b.disabled=locked!=""
	return b

func update_return():
	var s=shop.state
	var tier=int(s.tier)
	var rate=FLOW[int(s.filter_size)]*[1.,1.35,1.72][int(s.filter_type)] if s.devices[0] else 0.
	var nozzle=devices[0].transform
	tank.current(SIZE[tier].split("×"),nozzle*Vector3(.19,3.13,.38),nozzle.basis.z,rate/FLOW[tier])

func place(i,data):
	var wall=int(data[0])
	var d=devices[i]
	if i==2: data[1]=clampf(data[1],-4.18+3.58*d.scale.x,4.18-3.58*d.scale.x)
	d.rotation.y=wall*PI/2.
	if i==6:
		data[2]=0.
		instruments.gauges.rotation.y=-d.rotation.y
	d.position=Basis(Vector3.UP,d.rotation.y)*Vector3(data[1],data[2],-1.5 if wall%2==0 else -4.18)
	if i==0 and shop.garden.studio.mount==0: update_return()

func placement(b,i):
	b.size.x=133
	shop.btn(shop.put(b.get_parent(),Button.new(),155,100,110,43),"放置",shop.garden.studio.install.bind(i),true)

func update_thermal():
	if shop.page!=3: return
	var s=shop.state
	for i in thermal_labels:
		var label=thermal_labels[i]
		if not is_instance_valid(label): continue
		var key=HVAC[i][1]
		var phase="待机"
		if not s.get(key,true): phase="暂停"
		elif not s.wet: phase="未注水"
		elif i==7 and s.get("chiller",false): phase="冷水机优先"
		elif s.get("thermal_mode","idle")==("heat" if i==1 else ("fan" if i==7 else "chiller")):
			phase="加热中" if i==1 else ("风冷中" if i==7 else "制冷中")
		label.text="%.1f°C · %s"%[shop.Climate.goal(s),phase]

func set_goal(delta):
	var s=shop.state
	var before=shop.Climate.goal(s)
	s.water_goal=clampf(snappedf(before+delta,.1),18.,30.)
	if not shop.save_game():
		s.water_goal=before
		shop.notice.text="保存失败，温度未修改"
	else:
		s.thermal_mode="idle"
		shop.notice.text="本缸共用目标 %.1f°C   ·   加热与制冷自动切换"%s.water_goal
	sync()

func thermal_switch(i):
	var s=shop.state
	var old=s.duplicate(true)
	var item=HVAC[i]
	var key=item[1]
	if not owned(i):
		if i==1:
			purchase(1)
			return
		if s.coins<item[2]:
			shop.notice.text="金币不足"
			return
		if i in s.stored: return
		s.coins-=item[2]
		s.stored.append(i)
		refresh_cards(old)
		return
	else:
		s[key]=not s.get(key,true)
	s.thermal_mode="idle"
	if not shop.family.persist(old):
		sync()
		shop.notice.text=shop.family.error
		return
	shop.show_page(3,item[0]+("已启用" if s[key] else "已暂停")+"   ·   本缸温控设备共用目标温度")

func thermal_cards():
	var s=shop.state
	thermal_labels.clear()
	for i in [1,7,8]:
		var item=HVAC[i]
		var desc={1:"低于目标时加热 · 成长繁育 +15%",7:"蒸发降温 · 潮湿时效果减弱",8:"精准制冷 · 优先于风扇运行"}[i]
		var b=offer(item[0],desc+"\n"+("加快水分蒸发" if i==7 else "目标可调 18–30°C"),item[2],"",thermal_switch.bind(i))
		if not owned(i):
			if i in s.stored: b.text="已收纳"; b.disabled=true
			continue
		placement(b,i)
		b.text="暂停" if s.get(item[1],true) else "开启"
		var panel=b.get_parent()
		var detail=panel.get_child(1)
		detail.text=desc
		detail.position.y=33
		detail.size.y=24
		thermal_labels[i]=shop.caption(shop.put(panel,Label.new(),52,57,174,38),"",15)
		for sign_value in [-1,1]:
			var step=shop.btn(shop.put(panel,Button.new(),14 if sign_value<0 else 224,57,40,38),"−" if sign_value<0 else "+",set_goal.bind(sign_value*.1))
			step.tooltip_text="调整本缸共用目标温度，每次 0.1°C"
	update_thermal()

func accessory(key,cost):
	if key=="lid" and 9 in shop.state.stored: return mount_part(9)
	if shop.state.get(key,false): return
	if shop.state.coins<cost:
		shop.notice.text="金币不足"
		return
	var old=shop.state.duplicate(true)
	shop.state.coins-=cost
	if key=="lid":
		shop.state.stored.append(9)
		refresh_cards(old)
		return
	shop.state[key]=true
	if shop.family.persist(old):
		shop.show_page(3,"防跳网已安装，投喂时自动移开" if key=="lid" else "回到主缸，按住 T 移动鼠标逗鱼")
	else: shop.notice.text=shop.family.error

const FIT=["挂壁循环过滤器","恒温加热棒","水草灯","电子温度计","水质监测","CO₂ 监测","CO₂ 供气","夹式降温风扇","挂壁冷水机","磁吸防跳网","自动补水器","背景板"]
func mounted(i):
	if i==9: return shop.state.get("lid",false)
	if i==10: return shop.state.has("ato")
	if i==11: return 3 in shop.state.extras and not shop.state.get("back_removed",false)
	return owned(i)

func refresh_cards(old):
	var scroll=shop.grid.get_parent()
	var y=scroll.scroll_vertical
	if not shop.family.persist(old):
		shop.notice.text=shop.family.error
		sync()
		return
	shop.show_page(3)
	scroll.set_deferred("scroll_vertical",y)

func hide_part(i):
	var s=shop.state
	var old=s.duplicate(true)
	if i<0: s.hide_gear=not s.hide_gear
	elif i in s.concealed: s.concealed.erase(i)
	else: s.concealed.append(i)
	refresh_cards(old)

func mount_part(i):
	var s=shop.state
	var old=s.duplicate(true)
	var install=i in s.stored
	if install and i<9 and not find_space(i): return
	if i==9 and not install and shop.residents().any(func(f):return f.has_method("gulp")):
		shop.notice.text="缸内有雷龙，请保留防跳网，可选择隐藏"
		return
	if install: s.stored.erase(i)
	else: s.stored.append(i)
	if i<3: s.devices[i]=install
	elif i<7:
		var j=[0,1,2,5][i-3]
		if install: s.extras.append(j)
		else: s.extras.erase(j)
	elif i<9:
		if install: s[HVAC[i][1]]=true
		else: s.erase(HVAC[i][1])
	elif i==9: s.lid=install
	elif i==10:
		if install: s.ato=true
		else: s.erase("ato")
	if i==1: s.heat_on=install
	shop.family.retime()
	refresh_cards(old)

func configure(key,value):
	var s=shop.state
	var old=s.duplicate(true)
	if key in ["kelvin","power"]:
		var controls=shop.Climate.room(s).controls
		var id="L"+str(int(s.tier))
		var cfg=shop.Climate.tank_lamp(s)
		cfg[key]=value
		cfg.on=true
		controls[id]=cfg
	else: s[key]=value
	refresh_cards(old)

func model(key,index,cost):
	var s=shop.state
	var old=s.duplicate(true)
	var code=key+str(index)
	if index>0 and code not in s.programs:
		if s.coins<cost:
			shop.notice.text="金币不足"
			return
		s.coins-=cost
		s.programs.append(code)
	else: s[key]=index
	refresh_cards(old)

func management():
	var s=shop.state
	var b=offer("设备管理","仅隐藏外观 · 设备继续运转",0,"",hide_part.bind(-1))
	b.text="恢复单件显示设置" if s.hide_gear else "一键隐藏设备"
	for i in FIT.size():
		if not mounted(i) and i not in s.stored and not (i==11 and 3 in s.extras): continue
		var part=offer(FIT[i],"已安装" if mounted(i) else "已收纳",0,"",mount_part.bind(i))
		part.text="拆卸" if mounted(i) else "安装"
		if i==11: part.pressed.disconnect(mount_part.bind(i)); part.pressed.connect(toggle_back)
		if mounted(i):
			part.size.x=110
			shop.btn(shop.put(part.get_parent(),Button.new(),136,100,128,43),"显示" if i in s.concealed else "隐藏",hide_part.bind(i))
	wheel.card(self)
	if 5 in s.extras:
		var co=instruments.diffusion
		var nozzles=offer("CO₂ · "+co.MODES[int(s.diffuser)],co.DETAIL[int(s.diffuser)]+"\n套装内含三种出气头",0,"",configure.bind("diffuser",(int(s.diffuser)+1)%3))
		nozzles.text="换用"+co.MODES[(int(s.diffuser)+1)%3]
		var rate=offer("供气量 · "+["暂停","轻缓","标准"][int(s.gas_rate)],"计泡器与缸内气泡同步\n随灯时，关灯自动停气",0,"",configure.bind("gas_rate",(int(s.gas_rate)+1)%3))
		rate.size.x=118
		rate.text="换挡"
		shop.btn(shop.put(rate.get_parent(),Button.new(),139,100,126,43),"随灯开关" if s.gas_auto else "独立供气",configure.bind("gas_auto",not s.gas_auto),s.gas_auto)
	for key in ["lamp_type","filter_type"]:
		var lights=key=="lamp_type"
		if not s.devices[2 if lights else 0]: continue
		for i in 3:
			var price=[0,85,180][i]
			var installed=int(s[key])==i
			var title=(["标准水草灯","晨昏定时灯","全光谱调光灯"] if lights else ["挂壁过滤","静音外置桶","大流量底滤"])[i]
			var flow=roundi(FLOW[int(s.filter_size)]*[1.,1.35,1.72][i])
			var desc=["常规照明","每日定时 · 功率 +12%","定时 / 亮度 / 色温 · 功率 +40%"][i] if lights else "%d L/h · 循环净化"%flow
			var switcher=offer(title,desc,price,"已启用" if installed else "",model.bind(key,i,price))
			if not installed and (i==0 or key+str(i) in s.programs): switcher.text="切换型号"
	if not s.devices[2] or s.lamp_type<1: return
	b=offer("光照计划","游戏时间 · 支持跨午夜",0,"",configure.bind("timer",not s.timer))
	b.text="关闭定时" if s.timer else "开启定时"
	var cfg=shop.Climate.tank_lamp(s)
	for item in [["sunrise","开灯时间",s.sunrise,1,0,23,"时"],["sunset","关灯时间",s.sunset,1,0,23,"时"],["kelvin","色温",cfg.kelvin,300,2200,6500," K"],["power","亮度",cfg.power,10,0,100,"%"]]:
		if s.lamp_type<2 and item[0] in ["kelvin","power"]: continue
		var down=offer(item[1],str(int(item[2]))+tr(item[6]),0,"",configure.bind(item[0],maxi(item[4],item[2]-item[3])))
		down.text="−"
		down.size.x=112
		shop.btn(shop.put(down.get_parent(),Button.new(),142,100,122,43),"+",configure.bind(item[0],mini(item[5],item[2]+item[3])))

func cards():
	management()
	var s=shop.state
	var t=int(s.tier)
	offer("磁吸防跳网","雷龙入缸必备 · 本缸专用\n喂食时自动移开，结束后合盖",65,"已安装" if s.get("lid",false) else ("已收纳" if 9 in s.stored else ""),accessory.bind("lid",65))
	offer("赤珠 · 逗鱼棒","本缸按住 T 移动鼠标\n喂熟后可见展鳃、咬缸",45,"已配备 · 按住 T" if s.get("wand",false) else "",accessory.bind("wand",45))
	refill_button=offer("水位与适温","",0,"",refill)
	refill_button.size.x=132
	refill_button.text="免费补水"
	shop.btn(shop.put(refill_button.get_parent(),Button.new(),152,100,112,43),"适温明细",temperature_report)
	gauge=refill_button.get_parent().get_child(1)
	water_status()
	var automatic=offer("自动补水器","水位降至 99% 时自动补满\n仅当前缸 · 离线有效",ATO_PRICE,"",toggle_ato)
	if 10 in s.stored: automatic.text="安装"
	if s.has("ato"): automatic.text="暂停自动补水" if s.ato else "开启自动补水"
	thermal_cards()
	for i in [0,2]:
		var price=COST[i]+(maxi(0,t-1)*25 if i!=1 else 0)
		var installed=s.devices[i] and (i==1 or (s.filter_size if i==0 else s.light_size)==t)
		var desc=["%d L/h  ·  %s型\n适配 %d cm 缸"%[FLOW[t],["迷你","小","中","大","加长","宽景","巨幕"][t],LENGTH[t]],DESC[1],"%d cm  ·  %d W\n分株速度 +50%%"%[LENGTH[t],WATT[t]]][i]
		if i==0:
			desc="%d L/h  ·  适配 %d cm 缸"%[FLOW[t],LENGTH[t]]+"\n成长与繁育速度 +%d%%"%FISH_BONUS[i]
		var btn=offer(NAMES[i],desc,price,"已安装" if installed else "",purchase.bind(i))
		if i in s.stored: btn.text="已收纳"; btn.disabled=true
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
		if i==3 and 3 in s.extras:
			var bg=offer(row[0],row[2],0,"",toggle_back)
			bg.text="重新安装" if s.get("back_removed",false) else "拆卸背景板"
			continue
		if i==4:
			var mud=offer("水草泥","在底砂工坊铺设 · 当格分株 +15%",30,"",open_soil)
			mud.text="去铺设" if 5 in s.sands else "去底砂工坊"
			continue
		var btn=offer(row[0],row[2],row[1],"已安装" if i in s.extras else "",extra.bind(i))
		if i in [0,1,2,5] and (6 if i==5 else i+3) in s.stored: btn.disabled=true; btn.text="已收纳"
		if i in s.extras and i in [0,1,2,5]: placement(btn,6 if i==5 else i+3)
	var furnishing=preload("res://interior.gd")
	var layout=furnishing.plan(s,SIZE)
	for i in SIZE.size():
		var lock="当前鱼缸" if i==t else ("前往鱼缸" if str(i) in s.racks else "")
		var b=offer(SIZE[i]+" cm", "独立新缸  ·  容量 %d 尾\n造景网格 %d × %d"%[LIMIT[i],12*(i+1),ROWS_Z[i]],PRICE[i],lock,upgrade.bind(i))
		if i!=t: b.disabled=false
		if lock=="":
			var spot=furnishing.locate(s,layout,i,SIZE)
			var note="需先布置缸柜"
			if spot:
				note="已有合适空位"
				if spot==furnishing.Plan.preferred(int(s.finish),i): note="预留缸位"
				b.tooltip_text=furnishing.ITEMS[furnishing.stand_kind(s,spot[0])][0]
			b.text="%s · %d 金币"%[note,PRICE[i]]
	for panel in shop.grid.get_children():
		preload("res://product_view.gd").insert(self,panel)

func upgrade(i):
	var s=shop.state
	if i==s.tier: return
	if str(i) in s.racks:
		shop.enter_room(i)
		return
	if s.coins<PRICE[i]:
		shop.notice.text="金币不足"
		return
	var furnishing=preload("res://interior.gd")
	var layout=furnishing.plan(s,SIZE)
	var spot=furnishing.locate(s,layout,i,SIZE)
	if not spot:
		shop.notice.text="没有合适的空位。请先在家具页购买能承重 %d kg 的桌柜，回房间布置后再购缸。"%furnishing.MASS[i]
		return
	var old=s.duplicate(true)
	layout["T"+str(i)]=spot
	s.layouts[furnishing.Plan.key(s)]=layout
	s.coins-=PRICE[i]
	s.racks[str(i)]={"tier":i,"wet":false,"owned":[],"resting_since":shop.now()}
	s.order.append(i)
	if not shop.family.persist(old):
		shop.notice.text="保存失败"
		return
	shop.soundscape.purchase()
	shop.show_page(-1)
	shop.enter_room(i)

func toggle_back():
	var old=shop.state.duplicate(true)
	shop.state.back_removed=not shop.state.get("back_removed",false)
	var ok=shop.family.persist(old)
	sync()
	shop.show_page(3,("背景板已收起，可免费重装" if shop.state.back_removed else "背景板已装好") if ok else "保存失败")

func open_soil():
	shop.show_page(-1)
	shop.garden.toggle()
	shop.garden.select(0)

func extra(i):
	var s=shop.state
	if i in s.extras: return
	if s.coins<EXTRA[i][1]:
		shop.notice.text="金币不足"
		return
	var prior=s.duplicate(true)
	var idx=6 if i==5 else i+3
	if i in [0,1,2,5] and idx in s.stored: return
	s.coins-=EXTRA[i][1]
	if i in [0,1,2,5]: s.stored.append(idx)
	else:
		s.extras.append(i)
		if i==3: s.back_removed=true
	if not shop.save_game():
		shop.state=prior
		sync()
		shop.notice.text="保存失败"
		return
	var scroll=shop.grid.get_parent()
	var y=scroll.scroll_vertical
	shop.show_page(3,EXTRA[i][0]+"已购入")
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
	if i in s.stored: return
	s.coins-=price
	s.stored.append(i)
	s.devices[i]=false
	shop.family.retime()
	if i==0: s.filter_size=t
	if i==2: s.light_size=t
	if not shop.save_game():
		shop.state=old
		sync()
		shop.notice.text="保存失败，已取消购买"
		return
	shop.show_page(3,NAMES[i]+"已收纳，请在设备管理选择安装")

func exchange(previous,t):
	exchange_water(shop.state,previous,t)
	sync()

static func exchange_water(s,previous,t):
	for drop in [9.59,9.88,10.17]:
		if previous<drop and t>=drop:
			s.buffer=minf(100,s.buffer+100.0/3)
			s.chlorine=maxf(0,s.chlorine-5)
	var a=smoothstep(13.2,18.4,previous)
	var b=smoothstep(13.2,18.4,t)
	if b>a:
		var part=(b-a)/(2+b)
		s.waste*=1-part
		if s.has("film"):
			s.film.mass[7]*=1.-part
			s.film.food*=1.-part
		s.temp=lerpf(s.temp,21.0,part)
		var used=minf(s.buffer,100*(b-a))
		s.buffer=maxf(0,s.buffer-used)
		s.chlorine=maxf(0,s.chlorine*(1-part)+.15*(100*(b-a)-used))
	if t>=18.4: s.buffer=0

func _process(dt):
	cooling.spin(shop.state,dt)
	if devices[6].visible: instruments.diffusion.update(shop.state,dt,tank.surface[1].position.y,self)
	var nav=shop.drawer
	var over=nav and nav.tab and nav.tab.is_visible_in_tree() and not shop.viewing and not nav.menu.visible and not shop.tank_list.visible and nav.tab.get_global_rect().has_point(shop.get_viewport().get_mouse_position())
	if over!=hovering:
		hovering=over
		sync()
	clock+=dt
	if clock<.5: return
	var step=clock
	clock=0
	var s=shop.state
	if s.devices[2]: lamp.light_energy=1.25*shop.Climate.intensity(s)*float(WATT[int(s.light_size)])/WATT[int(s.tier)]
	if s.wet:
		settle(shop.now())
		age_water(step)
		if s.devices[0]: s.cycled=minf(60,s.cycled+step)
		var gas=instruments.diffusion.rate(s)
		if s.get("level",1.)*tank.FULL_DEPTH+.14 < (3. if s.diffuser==2 else 1.38): gas=0.
		var exchange=[1.,1.28,1.54][int(s.diffuser)] if gas>0. else 1.
		s.co2=move_toward(s.co2,3.+17.*gas,step*.45*exchange)
		filter_water(s,step,shop.residents().size(),.155*[1.,1.35,1.72][int(s.filter_type)]*FLOW[int(s.filter_size)]/FLOW[int(s.tier)]*(1.0+.22*(shop.CAP-3)))
		var light=shop.Climate.intensity(s)*WATT[int(s.light_size)]/WATT[int(s.tier)] if s.devices[2] else 0.
		var carbon=clampf((s.co2-3)/17,0,1)
		if not shop.preview and not shop.walking and shop.elapsed<0: shop.garden.films.step(shop.garden,step,light,carbon)
		for e in s.decor:
			if e.kind<4 or e.ready<=shop.now(): continue
			var growth=shop.garden.Flora.bonus(int(e.kind),light,carbon)
			var soil_bonus=.15 if not e.get("mount",0) and int(e.kind) in shop.garden.ROOTED and shop.garden.terrain.kind_at(shop.garden,Vector3(e.x,0,e.z))==5 else 0.
			e.ready=maxf(shop.now(),e.ready-step*(growth+soil_bonus))
		shop.guide.update()
		interval+=step
		if interval>=10 and shop.elapsed<0:
			interval=0
			shop.save_game()
	sync()

static func filter_water(s,step,count,flow):
	s.waste=clampf(s.waste+step*(.012+.033*count-(flow if s.devices[0] else 0.)),0.,100.)

const MEDIA=["蛋白棉","活性炭"]
const COST_MEDIA=15
const PERIOD=5*1200
var message=""
var message_end=0

func yellow_at(stamp):
	return tint(shop.state,stamp)

static func tint(s,stamp):
	var result=float(s.yellow)
	for d in s.doses:
		result-=d.amount*clampf((stamp-d.start)/180.,0,1)
	return clampf(result,0,100)

func available():
	return untreated(shop.state)

static func untreated(s):
	var amount=float(s.yellow)
	for d in s.doses: amount-=d.amount
	return maxf(amount,0)

func settle(stamp):
	settle_water(shop.state,stamp)

static func settle_water(s,stamp):
	if not s.wet: return
	for d in s.doses.duplicate():
		if stamp>=d.start+180:
			s.yellow=maxf(0,s.yellow-d.amount)
			s.doses.erase(d)

func age_water(step):
	var s=shop.state
	if not s.wet or shop.preview or shop.walking or shop.elapsed>=0: return
	age_tank(s,step,shop.now())

static func age_tank(s,step,stamp):
	s.tint_elapsed+=step
	if s.tint_elapsed<10.: return
	var rate=5. if s.devices[0] else 10.
	var rise=rate*s.tint_elapsed/PERIOD
	s.yellow+=minf(100.-tint(s,stamp),rise)
	s.tint_elapsed=0.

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

static func apply_media(s,inventory,i,stamp):
	inventory.media[i]-=1
	if i==0: s.doses.append({"start":stamp,"amount":minf(20.,untreated(s))})
	else: s.burden=maxi(0,s.burden-30)

func use_media(i):
	var s=shop.state
	settle(shop.now())
	if not s.wet or s.media[i]<1 or (available()<.001 if i==0 else s.burden<=0): return
	var old=s.duplicate(true)
	apply_media(s,s,i,shop.now())
	if i==1: shop.family.retime()
	if not shop.save_game():
		shop.state=old
		shop.notice.text="未保存，已退回耗材"
		return
	shop.show_page(3,"蛋白棉净化中，3 分钟后完成" if i==0 else "活性炭已吸附污染，当前负担 %d%%"%s.burden)

static func finish_exchange(s,inventory,day):
	s.tint_elapsed=0.
	s.yellow-=untreated(s)/3.
	if day<=inventory.reward_day: return false
	inventory.reward_day=day
	inventory.coins+=60
	return true

func complete_change(stamp,day):
	var s=shop.state
	settle(stamp)
	var old=s.duplicate(true)
	var grant=finish_exchange(s,s,day)
	message="今日首次换水  +60 金币" if grant else "换水完成 · 今日已领奖"
	if not shop.save_game():
		shop.state=old
		message="保存失败，换水奖励未结算"
	message_end=stamp+6
