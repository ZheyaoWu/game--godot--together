extends RefCounted

# Thermal time is measured on the same timeline as the daylight cycle.
const DAY=1200.
static func room(s):
	var key=str(int(s.vista))
	if not s.climates.has(key): s.climates[key]={"air":22.,"controls":{}}
	return s.climates[key]

static func weather(s,t,stamp):
	var season=floori(t/(7.*DAY))%4
	var half_day=floori(t/600.)
	var roll=fposmod(half_day*37.+floori(half_day/3.)*23.+floori(s.cloud_seed),100.)
	var sky=2 if stamp<s.get("rain_end",0) or roll<20 else (1 if roll<48 else 0)
	var outside=[21.,30.,18.,7.][season]+[0.,1.5,0.,-1.5][int(s.vista)]
	outside+=3.5*cos(TAU*(t-462.)/DAY)-[0.,1.4,3.6][sky]
	return [season,sky,outside]

static func rain(s):
	return [0.,.22,1.][weather(s,s.playtime,Time.get_unix_time_from_system())[1]]

static func color(k):
	return Color("ffad60").lerp(Color("fff1d7"),clampf((k-2200.)/2200.,0.,1.)).lerp(Color("d9edff"),clampf((k-4400.)/2100.,0.,1.))

static func tank_lamp(s):
	return room(s).controls.get("L"+str(int(s.tier)),{"on":true,"power":100,"kelvin":4400})

static func intensity(s):
	var cfg=tank_lamp(s)
	return cfg.power*.01 if cfg.on else 0.

static func advance(s,t):
	var r=room(s)
	# The room preview advances the same cursor without changing the save's
	# offline anchor. Reopening a tank only integrates the time still missing.
	var left=minf(4800.,t-s.thermal_time)
	if left<.25: return
	var now=Time.get_unix_time_from_system()
	var layout=s.layouts.get(str(int(s.vista)),{})
	var target=0.
	var count=0
	var breeze=0.
	for id in layout:
		if not id.begins_with("F") or id=="Frame": continue
		var index=int(id.substr(1))
		if index>=s.furnishings.size(): continue
		var kind=s.furnishings[index]
		var cfg=r.controls.get(id,{})
		if kind in [17,18] and cfg.get("on",false):
			count+=1
			target+=cfg.setpoint
		if kind==13 and cfg.get("on",true): breeze=maxf(breeze,cfg.get("speed",1)/3.)
	var tanks=s.racks.values()
	tanks.append(s)
	while left>0.:
		var dt=minf(left,10.)
		var outside=weather(s,t-left+dt*.5,now-left+dt*.5)[2]
		var equilibrium=target/maxi(1,count) if count else lerpf(22.,outside,.55)
		r.air=lerpf(r.air,equilibrium,1.-exp(-dt*(1.+.3*breeze)/(52. if count else 165.)))
		for tank in tanks:
			if not tank.get("wet",false): continue
			var water=tank.get("temp",22.)
			var heater=tank.get("devices",[false,false])[1]
			var tau=110.+60.*int(tank.tier)
			var next=lerpf(water,r.air,1.-exp(-dt*(1.+.42*breeze)/tau))
			if heater and next<25.: next=maxf(next,move_toward(minf(25.,water),25.,.075*dt))
			tank.temp=next
		left-=dt
	s.thermal_time=t
