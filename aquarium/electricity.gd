extends RefCounted

# Game equipment ratings, watts. One kWh is one unit on the statement.
const PRICE=.6
const LIGHT_W=[6,15,30,48,75,110,155]
const ROOM="room"
const KEEP=7

static func lamp(controls,id,watts):
	var cfg=controls.get(id,{})
	return watts*.01*cfg.get("power",100) if cfg.get("on",true) else 0.

static func appliances(s,r,layout):
	var loads={"空调":0.,"木吊扇":0.,"扇灯":0.,"吊灯":0.,"射灯":0.,"落地灯":0.}
	var controls=r.controls
	var key=str(int(s.vista))
	if layout.has("Light") or (key!="0" and key not in s.get("movable_views",[])):
		loads["落地灯"]=lamp(controls,"Light",9.)
	for id in layout:
		if not id.begins_with("F") or id=="Frame": continue
		var index=int(id.substr(1))
		if index>=s.furnishings.size(): continue
		var cfg=controls.get(id,{})
		var kind=s.furnishings[index]
		match kind:
			44,45,46: loads["落地灯"]+=lamp(controls,id,9.)
			12: loads["吊灯"]+=lamp(controls,id,24.)
			13:
				if cfg.get("on",true): loads["木吊扇"]+=[12.,25.,45.][int(cfg.get("speed",1))-1]
				loads["扇灯"]+=lamp(controls,id+"b",16.)
			14:
				for j in 3: loads["射灯"]+=lamp(controls,id+"s"+str(j),7.)
			17,18:
				if cfg.get("on",false):
					var load=clampf(absf(cfg.setpoint-r.air)/5.,0.,1.)
					loads["空调"]+=(850. if kind==17 else 1350.)*(.12+.88*load)
	return loads

static func aquarium(tank,controls,duty,added_litres,hours,stamp=-1.):
	var k=int(tank.tier)
	var devices=tank.get("devices",[false,false,false])
	var mode=tank.get("thermal_mode","idle")
	var extras=tank.get("extras",[])
	var loads={}
	var light=LIGHT_W[int(tank.get("light_size",k))] if devices[2] else 3.
	loads["水草灯" if devices[2] else "缸顶灯"]=lamp(controls,"L"+str(k),light)*preload("res://climate.gd").output(tank,stamp)
	if not tank.get("wet",false): return loads
	if devices[0]: loads["过滤器"]=[3.,5.,8.,12.,24.,42.,66.][int(tank.get("filter_size",k))]*[1.,1.35,1.72][int(tank.get("filter_type",0))]
	if devices[1]: loads["加热棒"]=[25.,50.,100.,150.,300.,600.,1200.][k]*duty if mode=="heat" else 0.
	if tank.has("cool_fan"): loads["降温风扇"]=5. if mode=="fan" else 0.
	if tank.has("chiller"): loads["冷水机"]=[55.,85.,130.,200.,400.,750.,1400.][k]*duty if mode=="chiller" else 0.
	for i in 3:
		if i in extras: loads[["温度计","水质监测","CO₂ 监测"][i]]=[.1,1.5,1.][i]
	# 6 W pump, equivalent to one minute per litre. Integrate the brief
	# fill event once, even for an online step shorter than the pump cycle.
	if tank.has("ato"): loads["补水泵"]=6.*added_litres/60./hours
	return loads

static func sum_values(loads):
	var total=0.
	for value in loads.values(): total+=value
	return total

static func record(s,day,loads,hours):
	var key=str(day)
	if not s.has("meter"): s.meter={}
	if not s.meter.has(key):
		s.meter[key]={}
		while s.meter.size()>KEEP:
			var oldest=day
			for d in s.meter: oldest=mini(oldest,int(d))
			s.meter.erase(str(oldest))
	var ledger=s.meter[key]
	for group in loads:
		if not ledger.has(group): ledger[group]={}
		var row=ledger[group]
		for name in loads[group]:
			row[name]=row.get(name,0.)+loads[group][name]*hours*.001
		# Show rated power during a refill instead of a time-compressed spike.
		if loads[group].get("补水泵",0.)>0.: loads[group]["补水泵"]=6.
	s.meter_live=loads
