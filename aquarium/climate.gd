extends RefCounted

# Thermal time is measured on the same timeline as the daylight cycle.
const DAY=1200.
# Everyday comfort bands, separate from the hatchery's spawning conditions.
# 火焰灯 uses the 2.3 cm orange ember tetra (H. amandae).
# Guppy, cardinal, black neon and ember bands follow Fluval Species Spotlight.
# Other references: Seriously Fish (neon, rummy nose), Aquarium Co-Op (green neon),
# AquaInfo (lemon), Good Fishkeeping (Congo), Abyss Aquatics (glass bloodfin)
# and Tropical Fish and Aquariums (black skirt, red eye and diamond).
# Indexed like shop.STOCK, starting with its sixteen fancy guppy strains.
const TETRAS=[[21,25],[24,28],[23,28],[24,27],[22,26],[24,28],
	[22,27],[22,26],[22,26],[23,26],[24,27],[22,28],[22,28],[20,28],[17,24],[18,26],[18,24],[18,26],[19,27],[19,25],[18,26],[18,25],[16,27],[19,26],[18,25],[18,26],[24,29],[18,25]]
const DEPTH_MM=[135.,210.,252.,336.,420.,504.,630.]
const AREA_M2=[.028,.092,.18,.32,.66,1.26,2.25]
const MIN_LEVEL=.90
static func band(id):
	if id>=62: return [[19,25],[19,25],[22,27],[22,27],[20,25],[20,25],[22,27]][id-62]
	if id==60: return [22,27]
	if id==61: return [17,24]
	if id>=56: return [17,26]
	if id>=50: return [27,30]
	if id>=44: return [26,29] if id==49 else [24,28]
	return [23,27] if id<16 else TETRAS[int(id)-16]

static func comfort(id,temp):
	var span=band(id)
	return temp-clampf(temp,span[0],span[1])

static func community(tank):
	var lo=0
	var hi=100
	var chilly=0
	var hot=0
	for e in tank.owned:
		if not e.inside or e.get("uid","") in tank.get("suite",{}): continue
		var limits=band(e.id)
		lo=maxi(lo,limits[0])
		hi=mini(hi,limits[1])
		var diff=comfort(e.id,tank.get("temp",22.))
		if diff<0: chilly+=1
		if diff>0: hot+=1
	if lo==0: return "暂无主缸鱼只"
	if hi<lo: return "适温无交集 · 建议分缸"
	var note="舒适" if not (chilly or hot) else ("偏冷 %d 尾"%chilly if chilly else "偏热 %d 尾"%hot)
	return "共同适温 %d–%d°C  ·  "%[lo,hi]+note

static func missing_litres(tank):
	var k=int(tank.tier)
	return (1.-tank.get("level",1.))*DEPTH_MM[k]*AREA_M2[k]

static func moisture(s):
	return room(s).get("rh",55.)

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
	return cfg.power*.01*output(s) if cfg.on else 0.

static func output(s,stamp=-1.):
	var model=int(s.get("lamp_type",0)) if s.get("devices",[false,false,false])[2] else 0
	if model>0 and s.get("timer",false):
		var phase=fmod(stamp if stamp>=0. else s.get("playtime",0.),1200.)
		var hour=floori((1080.+(phase-720.)*1.5 if phase>=720. else 360.+phase)/60.)%24
		if posmod(hour-int(s.sunrise),24)>=posmod(int(s.sunset)-int(s.sunrise),24): return 0.
	return [1.,1.12,1.4][model]

static func goal(tank):
	return clampf(tank.get("water_goal",25.),18.,30.)

# Cooling and heating share one thermostat. The fan's cooling capacity
# decreases as the room approaches saturation.
static func regulate(tank,water,passive,humidity,dt,tau):
	var target=goal(tank)
	tank.thermal_mode="idle"
	if passive<target and tank.get("devices",[false,false])[1] and tank.get("heat_on",true):
		tank.thermal_mode="heat"
		return maxf(passive,move_toward(minf(target,water),target,.075*dt))
	if passive>target:
		if tank.get("chiller",false):
			tank.thermal_mode="chiller"
			return minf(passive,move_toward(maxf(target,water),target,.095*dt))
		if tank.get("cool_fan",false) and (water>target+.25 or passive>target+.25):
			tank.thermal_mode="fan"
			return maxf(target,passive-(1.-humidity*.01)*7.*(1.-exp(-dt/tau)))
	return passive

const Power=preload("res://electricity.gd")

static func advance(s,t,online=true):
	var r=room(s)
	# The room preview advances the same cursor without changing the save's
	# offline anchor. Reopening a tank only integrates the time still missing.
	var left=minf(4800.,t-s.thermal_time)
	if left<.25: return
	var now=Time.get_unix_time_from_system()
	var layout=s.layouts.get(preload("res://home_plan.gd").key(s),{})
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
		var start=t-left
		var day=floori(start/DAY)
		var daytime=start-day*DAY<720.
		var boundary=day*DAY+(720. if daytime else DAY)
		var dt=minf(left,10.)
		if online: dt=minf(dt,boundary-start)
		var hours=dt/(60. if daytime else 40.)
		var loads={}
		var forecast=weather(s,t-left+dt*.5,now-left+dt*.5)
		var outside=forecast[2]
		var equilibrium=target/maxi(1,count) if count else lerpf(22.,outside,.55)
		r.air=lerpf(r.air,equilibrium,1.-exp(-dt*(1.+.3*breeze)/(52. if count else 165.)))
		# Relative humidity relaxes towards outdoor conditions. Cooling coils
		# remove moisture. Each open surface contributes vapour to this room.
		var ambient=[48.,63.,43.,36.][forecast[0]]+[0.,11.,30.][forecast[1]]
		ambient+=[0.,-3.,7.,9.][int(s.vista)]
		if count: ambient-=clampf((outside-r.air)*1.6,0.,14.)
		r.rh=lerpf(r.get("rh",55.),ambient,1.-exp(-dt/180.))
		if online: loads[Power.ROOM]=Power.appliances(s,r,layout)
		var vapour=0.
		for tank in tanks:
			var group=str(int(tank.tier))
			if not tank.get("wet",false):
				if online: loads[group]=Power.aquarium(tank,r.controls,0.,0.,hours,t-left+dt*.5)
				continue
			var water=tank.get("temp",22.)
			var tau=110.+60.*int(tank.tier)
			var next=lerpf(water,r.air,1.-exp(-dt*(1.+.42*breeze)/tau))
			var passive=next
			next=regulate(tank,water,next,r.rh,dt,tau)
			tank.temp=next
			var k=int(tank.tier)
			# Game-scaled vapour pressure deficit, expressed as mm per game day.
			var deficit=maxf(.04,exp(.06*(next-25.))-r.rh*.01*exp(.06*(r.air-25.)))
			var mm=4.8*deficit*(1.+.65*breeze)*dt/DAY
			if tank.thermal_mode=="fan": mm*=2.6
			var before=tank.get("level",1.)
			tank.level=maxf(MIN_LEVEL,before-mm/DEPTH_MM[k])
			vapour+=(before-tank.level)*DEPTH_MM[k]*AREA_M2[k]
			var added=0.
			if tank.get("ato",false) and tank.level<=.99:
				added=missing_litres(tank)
				tank.level=1.
			if online:
				# Partial duty at the setpoint pays only for the heat actually moved.
				var capacity=.075 if tank.thermal_mode=="heat" else .095
				var duty=clampf(absf(next-passive)/(capacity*dt),0.,1.)
				loads[group]=Power.aquarium(tank,r.controls,duty,added,hours,t-left+dt*.5)
		if online: Power.record(s,day+1,loads,hours)
		r.rh=clampf(r.rh+vapour*24.,25.,95.)
		left-=dt
	s.thermal_time=t
