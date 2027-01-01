extends Panel
const Climate=preload("res://climate.gd")
var gallery
var shop
var tab=Button.new()
var menu=OptionButton.new()
var status=Label.new()
var power=Button.new()
var hint=Label.new()
var fields=[]
var units=[]
var displays={}
var settings
var selected=0
var dirty=false
var flush_at=0
var last=-1

func setup(host):
	gallery=host
	shop=host.shop
	settings=Climate.room(shop.state).controls
	shop.btn(shop.put(host.ui,tab,20,68,356,40),"",func(): visible=not visible,true)
	shop.put(host.ui,self,20,114,300,424)
	add_theme_stylebox_override("panel",shop.style("153a36f5","91b6a1"))
	shop.caption(shop.put(self,status,10,9,280,66),"",16,"fff1d0")
	shop.put(self,menu,16,79,268,39)
	menu.add_theme_font_size_override("font_size",16)
	menu.item_selected.connect(choose)
	shop.btn(shop.put(self,power,16,129,268,38),"",toggle)
	for j in 4:
		var label=shop.caption(shop.put(self,Label.new(),20,174+j*51,260,24),"",15,"fff1d0")
		var slider=shop.put(self,HSlider.new(),20,199+j*51,260,20)
		slider.value_changed.connect(change.bind(j))
		fields.append([label,slider])
	shop.caption(shop.put(self,hint,8,379,284,34),"",14,"c4e7ba")
	hide()
	refresh()

func refresh():
	tab.show()
	menu.clear()
	units.clear()
	var e=gallery.editor
	for id in e.nodes:
		if id not in e.data: continue
		var k=e.kinds[id]
		var model=e.nodes[id]
		var title=e.ITEMS[k][0].get_slice(" · ",1)
		if id.begins_with("F"): title+=" #%d"%(int(id.substr(1))+1)
		match k:
			17,18: register(id,title,"air",model)
			13:
				register(id,title,"fan",model)
				register(id+"b","扇灯 "+title.get_slice(" ",1),"lamp",model)
			14:
				for j in 3: register(id+"s"+str(j),title+"  ·  "+["左","中","右"][j],"spot",model.heads[j],(j-1)*18)
			12,20,21,44,45,46: register(id,"茶几烛光" if k==20 else title,"lamp",model)
	for tier in shop.state.order:
		register("L"+str(tier),"#%d · "%(shop.state.order.find(tier)+1)+tr("缸顶照明"),"tank",tier)
	choose(0)
	last=-1
	tick()

func register(id,title,kind,node,angle=0):
	if not settings.has(id): settings[id]={}
	settings[id].merge({"on":kind!="air","power":100,"kelvin":4400 if kind=="tank" else (2400 if id=="Coffee" else 3200),"setpoint":24,"speed":1,"side":angle,"pitch":0})
	menu.add_item(title)
	var u={"kind":kind,"node":node,"cfg":settings[id]}
	units.append(u)
	apply(u)

func apply(u):
	var n=u.node
	var c=u.cfg
	var color=Climate.color(c.kelvin)
	var strength=c.power*.01 if c.on else 0.
	match u.kind:
		"air":
			for label in n.find_children("*","Label3D",true,false):
				label.text="%d°"%c.setpoint if c.on else "—"
				label.modulate=Color("91fff7" if c.on else "698079")
		"fan": n.rpm=([12.,32.,58.][int(c.speed)-1] if c.on else 0.)
		"tank":
			var bar=gallery.bars[n]
			bar[0].light_color=color
			bar[0].light_energy=2.4*strength
			bar[1].material_override.albedo_color=Color("384441").lerp(color,strength)
			for child in gallery.tanks[n].get_children():
				if child is CanvasLayer and "gear" in child:
					displays[n]=child
					child.state.climates=shop.state.climates
					child.gear.sync()
		_:
			if u.kind=="spot": n.rotation_degrees=Vector3(-c.pitch,0,c.side)
			for light in n.find_children("*","Light3D",true,false):
				light.set_meta("manual",true)
				light.light_color=color
				light.light_energy=(8. if u.kind=="spot" else 3.)*strength
			for m in n.find_children("*","MeshInstance3D",true,false):
				if m.has_meta("flame"):
					m.visible=strength>0.
					m.material_override.albedo_color=color*strength
				if m.has_meta("bulb"):
					m.material_override.emission=color
					m.material_override.emission_energy_multiplier=strength*1.45
					m.material_override.albedo_color=Color("675748").lerp(color,strength)

const RANGES={
	"setpoint":["目标温度",16,30,1," °C"],"speed":["风速",1,3,1," 档"],
	"power":["亮度",0,100,1," %"],"kelvin":["色温",2200,6500,100," K"],
	"side":["左右偏转",-60,60,1,"°"],"pitch":["前后倾角",-60,60,1,"°"]
}

func choose(i):
	selected=i
	menu.select(i)
	var u=units[i]
	var keys={"air":["setpoint"],"fan":["speed"],"spot":["power","kelvin","side","pitch"]}.get(u.kind,["power","kelvin"])
	size.y=220+51*keys.size()
	hint.position.y=size.y-45
	for j in fields.size():
		var slider=fields[j][1]
		fields[j][0].visible=j<keys.size()
		slider.visible=j<keys.size()
		if not slider.visible: continue
		var key=keys[j]
		var spec=RANGES[key]
		slider.set_meta("key",key)
		slider.set_block_signals(true)
		slider.min_value=0 if spec[1]>=0 else spec[1]
		slider.max_value=spec[2]
		slider.min_value=spec[1]
		slider.step=spec[3]
		slider.value=u.cfg[key]
		slider.set_block_signals(false)
	update_text()

func update_text():
	var u=units[selected]
	power.text="已开启   ·   点此关闭" if u.cfg.on else "已关闭   ·   点此开启"
	shop.paint(power,u.cfg.on)
	for field in fields:
		if field[1].visible:
			var key=field[1].get_meta("key")
			var spec=RANGES[key]
			field[0].text="%s      %d%s"%[tr(spec[0]),u.cfg[key],spec[4]]
	hint.text={"air":"多台开启时取平均目标温度","fan":"加快空气流动与缸水换热","spot":"以灯轨为准，分别调整三个灯头","tank":"缸顶灯与已安装的水草灯同步"}.get(u.kind,"仅调节这盏灯 · 各窗景独立保存")
	if units.size()==shop.state.order.size(): hint.text="在「布置」中放置空调、扇或灯"

func toggle():
	var cfg=units[selected].cfg
	cfg.on=not cfg.on
	changed()

func change(value,j):
	units[selected].cfg[fields[j][1].get_meta("key")]=int(value)
	changed()

func changed():
	apply(units[selected])
	update_text()
	dirty=true
	flush_at=Time.get_ticks_msec()+450

func tick():
	var s=shop.state
	var t=gallery.sky_time.playtime
	Climate.advance(s,t)
	for preview in displays.values():
		preview.gear.cooling.spin(preview.state,gallery.get_process_delta_time())
	if dirty and Time.get_ticks_msec()>=flush_at:
		dirty=not shop.write_state(s)
		flush_at=Time.get_ticks_msec()+4000
		if dirty: hint.text="保存失败，稍后重试"
	if last==int(t): return
	last=int(t)
	for tier in displays:
		var data=s if tier==int(s.tier) else s.racks[str(tier)]
		var preview=displays[tier]
		preview.state.playtime=t
		var gain=Climate.intensity(preview.state)
		gallery.bars[tier][0].light_energy=2.4*gain
		gallery.bars[tier][1].material_override.albedo_color=Color("384441").lerp(gallery.bars[tier][0].light_color,gain)
		if preview.state.devices[2]:
			preview.gear.diode.material_override.albedo_color=Color("454b48").lerp(preview.gear.lamp.light_color,gain)
			preview.gear.lamp.light_energy=1.25*gain*preview.gear.WATT[int(preview.state.light_size)]/preview.gear.WATT[int(tier)]
		if preview.state.wet:
			var ps=preview.state
			var light=Climate.intensity(ps)*preview.gear.WATT[int(ps.light_size)]/preview.gear.WATT[int(tier)] if ps.devices[2] else 0.
			preview.garden.films.step(preview.garden,1.,light,clampf((ps.co2-3.)/17.,0.,1.))
			data.film=ps.film
		preview.state.temp=data.get("temp",22.)
		preview.state.thermal_mode=data.get("thermal_mode","idle")
		preview.gear.cooling.sync(preview.state,preview.gear.instruments)
		preview.state.level=data.get("level",1.)
		preview.gear.level_step(0.)
		preview.gear.water_status()
		for i in preview.garden.models.size():
			if preview.state.decor[i].kind in [15,16]:
				preview.garden.models[i].position.y=preview.garden.waterline()
		preview.gear.instruments.refresh(preview.state)
	var w=Climate.weather(s,t,shop.now())
	var season=tr(["春","夏","秋","冬"][w[0]])
	var weather=tr(["晴","多云","雨"][w[1]])
	tab.text=tr("温控与灯光")+" · %s %s  %.1f°C  %.0f%%"%[season,weather,Climate.room(s).air,Climate.moisture(s)]
	tab.add_theme_font_size_override("font_size",14 if tab.text.length()>31 else 16)
	var tank=s if gallery.focus==int(s.tier) else s.racks[str(gallery.focus)]
	status.text="室外 %.1f°C    ·    室内 %.1f°C\n%d 号缸    %s"%[w[2],Climate.room(s).air,s.order.find(gallery.focus)+1,"%.1f°C  ·  水位 %.1f%%\n%s"%[tank.get("temp",22.),tank.get("level",1.)*100.,Climate.community(tank)] if tank.get("wet",false) else "未注水"]
