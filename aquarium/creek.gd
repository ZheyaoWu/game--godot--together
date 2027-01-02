extends Node3D
const Logbook=preload("res://creek_log.gd")
const Land=preload("res://brook_land.gd")
var shop
var local=false
var river=false
var route=""
var encounter

func area():
	if route!="": return route
	return "yellow" if river else local

func region():
	if route!="": return Logbook.Routes.SITES[route][0]
	return Logbook.YELLOW if river else Logbook.CHINA if local else Logbook.REGION

var samples=[]
var marker
var nearest=null
var world=Land.new()
var cam=Camera3D.new()
var ui=CanvasLayer.new()
var fish=[]
var data
var time=0.
var water_depth=0.
var fast=false
var taking=false
var exiting=false
var target
var watched=0.
var note=""
var until=0.
var title=Label.new()
var prompt=Label.new()
var tip=Label.new()
var reticle=Label.new()
var net=Node3D.new()
var swing=0.
var intended
var direction=Vector3.FORWARD
var audio=AudioStreamPlayer.new()
var ambient=AudioStreamPlayer.new()
var motion=preload("res://immersion.gd").new()
var dirty=false
var visited={}
var camera_mode=false
var tool
var main
var free_space=0

var dive=preload("res://river_dive.gd").new()
var fishing=preload("res://angling.gd").new()
var walker=preload("res://walker.gd").new()
var landed
var marked
var reach=1.8
const MouseLook=preload("res://mouse_look.gd")
var view_input=MouseLook.new()
const SWING=2.08
const HIT=.44

func highlight(f):
	if marked==f: return
	if marked and is_instance_valid(marked.model):
		for skin in marked.model.skins: skin.set_shader_parameter("net_ready",false)
	marked=f
	if marked:
		for skin in marked.model.skins: skin.set_shader_parameter("net_ready",true)

# Preserve the intercept in world space until the rim has swept past the fish.
var intercept=Vector3.ZERO
var entry=Vector3.ZERO
var entry_heading=0.
var entry_pitch=0.
var prepared=0.

func pocket(f):
	landed=f.model
	var axis=net.global_basis.inverse()*Vector3(cos(landed.heading),landed.pitch,-sin(landed.heading))
	landed.reparent(net,true)
	entry=landed.position
	entry_heading=atan2(-axis.z,axis.x)
	entry_pitch=axis.normalized().y

func pose_net():
	if not net.visible or taking: return
	var t=SWING-swing
	var push=smoothstep(.045,HIT+.04,t)
	var follow=smoothstep(HIT,HIT+.38,t)
	var lift=smoothstep(HIT+.22,HIT+.86,t)
	var back=smoothstep(SWING-.42,SWING,t)
	var idle=Vector3(.54,-.337+.016*sin(time*2.),-1.12)+walker.tool_shift()*1.46
	var start=idle.lerp(Vector3(.13,-.094,-.94),prepared)
	var aim_point=cam.basis.inverse()*direction*reach
	if intended and t<HIT:
		var current=cam.to_local(intended.model.position)
		if current.distance_to(aim_point)<.58 or fishing.phase=="scoop":
			aim_point=aim_point.lerp(current,smoothstep(.13,HIT,t))
	elif t>=HIT:
		aim_point=cam.to_local(intercept)
	var pos=start.lerp(aim_point,push)
	pos+=Vector3(.04,-.19,.045)*sin(PI*push)+Vector3(0,.016,.093-.347*follow)
	pos=pos.lerp(Vector3(.068,.032,-1.079),lift)
	net.position=pos.lerp(idle,back)
	var ready=Vector3(.22,-.35,.17)*(1.-prepared)
	net.rotation=ready.lerp(Vector3(-.06+.51*lift,-.395*lift,.07*lift),push).lerp(Vector3(.22,-.35,.17),back)
	dip.handle(self,push*(1.-back),lift*(1.-back),smoothstep(HIT+.25,HIT+.56,t)*(1.-back))
	if not landed: return
	var wriggle=sin(t*20.)*(1.-.64*lift)
	var settle=Vector3(.018*wriggle,-.008 if dip.kind==5 else -.052+.014*wriggle,.246+.014*sin(14.*t))
	landed.position=entry.lerp(settle,follow)
	var face=0. if cos(entry_heading)>0. else PI
	landed.heading=lerp_angle(entry_heading,face+.24*wriggle,follow)
	landed.pitch=lerpf(entry_pitch,.16*wriggle,follow)
	landed.steering=wriggle*.61
	landed.speed=.29+.38*absf(wriggle)
	if swing<=.38:
		var held=landed
		landed=null
		if fishing.phase=="scoop":
			held.reparent(self,true)
			fishing.finish_net()
		else: held.queue_free()

func water_step(surface,quick):
	if surface!="wade": return
	var point=cam.position+cam.basis.x*(.12 if cos(walker.beat)>0. else -.12)
	point+=motion.velocity.normalized()*.31
	point.y=.014
	preload("res://lid.gd").splash(motion,point,.92 if quick else .54)

func capture(on,by_tab=false):
	view_input.clear()
	if not MouseLook.set_look(self,on,by_tab):
		dip.charging=false
		highlight(null)
		fishing.holding=false
		if fishing.phase=="charge": fishing.clear()

func _exit_tree():
	MouseLook.reset()

var exploring=false
var passage
var chunk_started=0

func _ready():
	MouseLook.reset()
	process_mode=Node.PROCESS_MODE_DISABLED
	passage=preload("res://passage.gd").show_on(self,"顺流而下，寻找鱼群")
	await RenderingServer.frame_post_draw
	await embark()
	passage.advance("抵达河岸",.97)
	await RenderingServer.frame_post_draw
	process_mode=Node.PROCESS_MODE_INHERIT
	exploring=true
	passage.finish()

func embark():
	add_child(walker)
	walker.footfall.connect(water_step)
	main=shop.get_parent()
	main.process_mode=Node.PROCESS_MODE_DISABLED
	main.hide()
	main.beams.hide()
	for layer in main.find_children("*","CanvasLayer",true,false): layer.hide()
	for sound in main.find_children("*","AudioStreamPlayer",true,false): sound.stream_paused=true
	world.route=route
	world.local=local or (route!="" and route!="morona")
	world.river=river
	data=Logbook.population(shop.state,area())
	free_space=shop.state.bays-shop.quarantine_count()
	cam.near=.035
	cam.far=157.
	cam.fov=59
	passage.advance("沿河岸铺开山林",.15)
	var ambience_job=preload("res://scene_work.gd").start(self,prepare_river_sound)
	await preload("res://scene_work.gd").run(self,world.build.bind(cam))
	add_child(cam)
	cam.make_current()
	add_child(world)
	passage.advance("整理随身装备",.53)
	await get_tree().process_frame
	var z=16.
	var x=world.bend(z)-world.width(z)*(1.025 if river else 1.13)
	cam.position=Vector3(x,world.ground(x,z)+1.55,z)
	cam.look_at(Vector3(world.bend(10.),.44,9.))
	if river: cam.look_at(Vector3(0.,1.9,-6.))
	build_net()
	build_ui()
	await get_tree().process_frame
	dip.attach(self)
	dive.setup(self)
	fishing.setup(self)
	if river: fishing.choose(1)
	await ambience_job.finish()
	sounds()
	await get_tree().process_frame
	if route!="":
		await Logbook.Routes.populate(self)
		return
	for j in 70:
		await fish_batch()
		var group=floori(j/5.)
		var stream_z=[7.,1.,-7.,-18.,13.,-25.,-34.,-46.,-58.,-67.,24.,36.,49.,62.][group]
		var e=Logbook.specimen(data,j,(Logbook.EAST if local else Logbook.SCHOOLS)[group%6])
		if river:
			e=Logbook.specimen(data,j,33 if j%5 in [0,2,4] else 34)
			stream_z+=.8*(j%5-2)
		add_wild(e,stream_z,j)
	# Never recycle old survey slots or rare-encounter tags.
	for group in 8:
		await fish_batch()
		var reach_z=[-77.,-87.,-94.,-103.,76.,84.,93.,102.][group]
		var species=([56,57,56,33,34,57,56,57] if river else (Logbook.EAST if local else Logbook.SCHOOLS))[group%8 if river else group%6]
		for rank in 5:
			var index=200+group*5+rank
			add_wild(Logbook.specimen(data,index,species),reach_z,index)
	# Stable new slots above the survey and trophy ranges, including two near home.
	var reach_groups=[58,59,58,56,33,59,57,58,59,34,58,59] if river else ([61,30,61,31,30,61,32,30,61,31,61,30] if local else [60,28,16,60,29,60,16,60,28,29,60,16])
	for group in reach_groups.size():
		await fish_batch()
		var z0=[-115.,-125.,-135.,-145.,-155.,114.,124.,134.,144.,154.,6.,-37.][group]
		for k in 5:
			var index=300+group*5+k
			add_wild(Logbook.specimen(data,index,reach_groups[group]),z0,index)
	if river:
		for i in 10:
			add_wild(Logbook.specimen(data,250+i,56 if i<5 else 57),11. if i<5 else -12.,250+i)
		await prepare_samples()
		for j in 6:
			await fish_batch()
			var wild=add_wild(Logbook.specimen(data,70+j,38),[10.,-9.,-36.,-60.,27.,54.][j],70+j)
			wild.charge=0.
			wild.air_at=9.+4.7*j
			wild.air_end=0.
			wild.brood=[]
			if j%2==0 and floori(shop.state.playtime/(7.*shop.Climate.DAY))%4 in [0,1]:
				for k in 19:
					var fry=preload("res://field_models.gd").oval(wild.model,Vector3.ZERO,Vector3(.114,.026,.022),"594129")
					preload("res://field_models.gd").oval(fry,Vector3(-.45,0,0),Vector3(.32,.76,.34),"cb954e")
					fry.position=Vector3(-.56+.41*cos(k*2.4),.33+.16*sin(k*1.34),.31*sin(k*2.4))
					wild.brood.append(fry)
		say("M 河道图 · G 采集水草 · 按 1 切抄网，Q 下潜网捕",3.)
		return
	if local:
		await prepare_samples()
		say("小港 · 竹影石涧   靠近标记按 G 采集，回家打开水草造景 → 野采篮",6.)
		return
	say("亚马逊流域 · 林间黑水溪   |   走进水里，按 Q 下潜。",6.)

func fish_batch():
	if Time.get_ticks_usec()-chunk_started>5500:
		passage.advance("寻找沿岸鱼群",.61+.27*minf(1.,fish.size()/float(170 if route=="" else 69)))
		await get_tree().process_frame
		chunk_started=Time.get_ticks_usec()

func add_wild(e,stream_z,j):
	preload("res://measure.gd").ensure(e,shop.STOCK)
	var model=shop.Models.make(shop.STOCK[e.id][0])
	model.palette=shop.family.palette(e)
	model.female=e.female
	model.courting=true
	add_child(model)
	shop.Models.light_skin(model,Vector4(world.sun.global_basis.z.x,world.sun.global_basis.z.y,world.sun.global_basis.z.z,world.sun.light_energy),shop.Models.saved_glow(shop.state),world.sun.light_color,true)
	for skin in model.skins: skin.set_shader_parameter("stream_tint",2 if world.local else 1)
	model.scale=Vector3.ONE*{16:.145,28:.17,29:.218,30:.245,31:.178,32:.157,33:.39,34:.46}.get(e.id,.21)*e.stride*(1.14 if e.get("elite",false) else 1.)
	if e.id>=62: model.scale=Vector3.ONE*e.cm*.031
	if e.id==60: model.scale=Vector3.ONE*.19*e.stride
	if e.id in [33,34,38,56,57,58,59,61]: model.scale=Vector3.ONE*e.cm/(100.*shop.Models.span(model))
	var bank_offset={16:0.,28:-.96,29:1.16,30:0.,31:-1.42,32:1.42,33:-6.4,34:-5.1}.get(e.id,0.)
	if e.id==56: bank_offset=-world.width(stream_z)*.71
	if e.id==57: bank_offset=-world.width(stream_z)*.42
	if e.id==38: bank_offset=-world.width(stream_z)*.73
	if e.id in [58,59]: bank_offset=world.width(stream_z)*(.73 if j%10<5 else -.66)
	if e.id==61: bank_offset=.33*world.width(stream_z)
	bank_offset=clampf(bank_offset,-world.width(stream_z)*.77,world.width(stream_z)*.77)
	var home=Vector3(world.bend(stream_z)+bank_offset,{16:-.58,28:-.94,29:-1.23,30:-.53,31:-1.,32:-1.,33:-2.4,34:-.54}.get(e.id,-.55),stream_z)
	var bed=world.ground(home.x,home.z)
	if e.id in [33,56,61,31,32]: home.y=minf(-.35,bed+.34)
	elif e.id in [58,59]: home.y=minf(-.38,bed+.61)
	elif e.id==60: home.y=-1.16
	model.position=home+Vector3(sin(j)*.49,0,cos(j)*.59)
	model.position.y=clampf(model.position.y,minf(-.34,world.ground(model.position.x,model.position.z)+.19),-.34)
	fish.append({"e":e,"model":model,"home":home,"speed":Vector3.ZERO,"alarm":0.,"hide_to":home,"curious":0.,"cool":0.,"rest_next":3.+j%9,"rest_end":0.,"lee":null,"roll":-1,"draw":0.,"intent":"巡游"})
	return fish.back()

func surprise(id):
	var e=Logbook.specimen(data,100+id,id)
	e.elite=true
	e.stride=1.04
	e.tag="★"+e.tag
	var f=add_wild(e,fishing.hook.position.z,e.slot)
	f.home=fishing.hook.position
	f.model.position=f.home
	fishing.selected=f
	fishing.holding=false
	fishing.phase="intro"
	encounter=preload("res://elite_strike.gd").new()
	shop.put(ui,encounter,0,0,1152,648)
	encounter.build(self,e)

var chart=preload("res://channel_map.gd").new()
func build_ui():
	add_child(ui)
	ui.layer=80
	const Icons=preload("res://pond_bar.gd")
	var nav=Panel.new()
	ui.add_child(nav)
	nav.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	nav.offset_left=-210
	nav.offset_right=-18
	nav.offset_top=15
	nav.offset_bottom=61
	nav.add_theme_stylebox_override("panel",Icons.surface("103431ed",20,"bcffdf47",6))
	Icons.icon(nav,"map","河道图  M",chart.flip,Vector2(6,3),42,40)
	tool=Icons.icon(nav,"camera","切换相机 / 抄网  C",switch_tool,Vector2(51,3),42,40)
	Icons.icon(nav,"gear","设置  F10",get_node("/root/Preferences").toggle,Vector2(96,3),42,40)
	Icons.icon(nav,"home","回家送检  Esc",leave,Vector2(141,3),45,40,false,true)
	ui.add_child(chart)
	chart.link(self)
	for item in [[title,22,18,592,48],[prompt,296,511,560,34],[tip,20,568,1112,44]]:
		var l=shop.caption(shop.put(ui,item[0],item[1],item[2],item[3],item[4]),"",16,"fff5d9")
		l.add_theme_stylebox_override("normal",shop.style("103a38e6","85b798"))
		l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shop.caption(shop.put(ui,reticle,0,0,36,36),"◎",21,"fffce5")
	reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
	reticle.add_theme_color_override("font_outline_color",Color("164643"))
	reticle.add_theme_constant_override("outline_size",4)
	tip.text=preload("res://preferences.gd").hints("WASD 移动 Ctrl 下蹲   鼠标转向   Q/E 潜浮   Shift 加速   空格跳跃   左键捞鱼   F 拍照   C 换工具   Tab 鼠标")

func switch_tool():
	dip.charging=false
	if taking or swing>0: return
	if fishing.mode!=0: fishing.choose(0)
	camera_mode=not camera_mode
	tool.tooltip_text="切换抄网  C" if camera_mode else "切换相机  C"
	tool.get_child(0).texture=preload("res://pond_bar.gd").glyph("net" if camera_mode else "camera")
	highlight(null)
	net.visible=not camera_mode
	tip.text="对准鱼只后左键或 F 拍照    滚轮变焦    C 换抄网    鼠标转向    Tab 释放鼠标    %s 下潜 / %s 上浮"%[preload("res://preferences.gd").key_name(KEY_Q),preload("res://preferences.gd").key_name(KEY_E)] if camera_mode else preload("res://preferences.gd").hints(fishing.NET_HELP)

func say(msg,duration=2.6):
	note=msg
	until=time+duration

var dip=preload("res://dip_net.gd").new()
var school

func build_net():
	cam.add_child(net)
	dip.kind=shop.state.outfit.wear[9]
	dip.build(net,dip.kind)
	add_child(motion)

func train():
	if fishing.phase!="idle" or swing>0.: return
	dip.charging=false
	school=preload("res://casting_school.gd").new()
	school.start(self)

func sounds():
	add_child(audio)
	add_child(ambient)
	audio.stream=motion.clip("res://underflow.wav").duplicate()
	audio.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	audio.stream.loop_end=int(audio.stream.get_length()*audio.stream.mix_rate)
	audio.volume_db=-65.
	audio.play()
	ambient.stream=river_sound
	ambient.volume_db=-22.
	ambient.play()

static var river_sound

func prepare_river_sound():
	if river_sound: return
	var rng=RandomNumberGenerator.new()
	rng.seed=843
	var wave=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=22050
	wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wave.loop_end=wave.mix_rate*5
	var bytes=PackedByteArray()
	bytes.resize(wave.loop_end*2)
	var smooth=0.
	var slow=0.
	for i in wave.loop_end:
		var t=i/22050.
		var n=rng.randf_range(-1.,1.)
		smooth=lerpf(smooth,n,.32)
		slow=lerpf(slow,n,.004)
		var b=fmod(t,.625)
		var pop=sin(TAU*(280.*b+390.*b*b))*b*exp(-b*28.)
		var value=(smooth-slow)*(.58+.11*sin(t*TAU*.8))+pop
		bytes.encode_s16(i*2,int(value*22000))
	wave.data=bytes
	river_sound=wave

func footing(p):
	var h=world.ground(p.x,p.z)
	if route=="lantau" and absf(p.z-2.)<.92:
		var u=(p.x-world.bend(2.))/(world.width(2.)+1.4)
		var deck=.62+1.73*(1.-u*u)
		if absf(u)<1. and p.y>deck+.47: h=maxf(h,deck)
	if river and p.z>=90.94 and p.z<=96.46 and absf(p.x-world.bend(91.)+world.width(91.))<1.65: h=maxf(h,.88)
	for rock in world.rocks:
		if absf(rock[0].z-p.z)>1.6: continue
		var d=Vector2(p.x-rock[0].x,p.z-rock[0].z).length()
		if d<rock[1]: h=maxf(h,rock[0].y+.73*sqrt(rock[1]*rock[1]-d*d))
	return h

func walk(dt):
	var input=Vector3(float(preload("res://preferences.gd").held(KEY_D))-float(preload("res://preferences.gd").held(KEY_A)),0,float(preload("res://preferences.gd").held(KEY_S))-float(preload("res://preferences.gd").held(KEY_W)))
	if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: input=Vector3.ZERO
	fast=preload("res://preferences.gd").held(KEY_SHIFT) and input.length_squared()>0.
	var v=input.normalized().rotated(Vector3.UP,cam.rotation.y)
	if world.submerged:
		v=cam.basis*input.normalized()
		if dip.quiet:
			v*=.39
			fast=false
	var base=cam.position-Vector3.UP*walker.offset
	if not world.submerged: v*=1.-.6*walker.crouch
	var travel=motion.step(self,base,v,dt)
	var p=base+Vector3(travel.x,0,travel.z)+dive.drift(base,v,dt)
	p.x=clampf(p.x,-Land.BANK_LIMIT,Land.BANK_LIMIT)
	p.z=clampf(p.z,-Land.LIMIT,Land.LIMIT)
	for tree in world.trunks:
		var d=Vector2(p.x-tree[0].x,p.z-tree[0].z)
		if absf(d.y)>tree[1]+.26: continue
		if d.length()<tree[1]+.26:
			d=d.normalized()*(tree[1]+.26)
			p.x=tree[0].x+d.x
			p.z=tree[0].z+d.y
	p.x=clampf(p.x,-Land.BANK_LIMIT,Land.BANK_LIMIT)
	p.z=clampf(p.z,-Land.LIMIT,Land.LIMIT)
	var h=footing(p)
	var vertical=float(preload("res://preferences.gd").held(KEY_E))-float(preload("res://preferences.gd").held(KEY_Q))
	if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: vertical=0.
	motion.rise=lerpf(motion.rise,vertical*1.48,1.-exp(-dt*4.8))
	if dive.return_up:
		motion.rise=0.
		water_depth=0.
		p.y+=dt*1.22 if p.y<.13 else 0.
	elif world.submerged:
		p.y+=travel.y+dt*(motion.rise+.034*sin(time*1.78)+.012)
		water_depth=maxf(0.,maxf(h+1.55,.23)-p.y)
	else:
		var limit=1.26 if route!="" and h<-.49 else maxf(0.,-h-.1)
		water_depth=clampf(water_depth-motion.rise*dt,0.,limit)
	var y=maxf(h+.29,maxf(h+1.55,.23)-water_depth)
	if h>(-.49 if route!="" else -.7): y=h+1.55
	if not dive.return_up or p.y>.13: p.y=lerpf(p.y,y,1.-exp(-dt*12.))
	p.y=maxf(p.y,h+.25)
	walker.ground="wade" if h<-.015 else ("rock" if h>world.ground(p.x,p.z)+.01 else "grass")
	var exertion=0.
	if swing>0.: exertion=sin(PI*clampf((SWING-swing)/1.07,0.,1.))
	elif fishing.phase=="charge": exertion=-fishing.power
	elif fishing.phase=="fight": exertion=-clampf(fishing.tension,0.,1.)
	elif fishing.phase=="fly": exertion=1.-smoothstep(.07,.43,fishing.timer)
	walker.action=lerpf(walker.action,exertion,1.-exp(-dt*14.))
	walker.release_grips()
	cam.position=p+Vector3.UP*walker.pose(dt,p,cam.rotation.y,Vector3(p.x-base.x,0.,p.z-base.z),h<-.7,fast)
	if world.submerged!=(p.y<-.025): world.light(p.y<-.025)
	motion.tick(self,dt)
	audio.volume_db=move_toward(audio.volume_db,-18. if world.submerged else -65.,dt*46.)
	ambient.volume_db=move_toward(ambient.volume_db,-65. if world.submerged else -25.,dt*46.)

# A shared route per original shoal. Use stable slot ids so netting a fish
# does not shuffle the others' phase or their home reach.
func river_goal(f):
	var slot=int(f.e.slot)
	var rank=slot%5
	var beat=time-(.11 if f.e.id in [57,30,60] else .074)*rank
	var fast_water=f.e.id in [30,57,59]
	var phase=beat*(.88 if fast_water else .65)+floori(slot/5.)*1.82
	var center=f.home+Vector3(1.38*sin(phase),.13*cos(.9*phase),1.04*sin(phase*.57))
	if fast_water:
		center.z+=.44*sin(phase*1.4)
	var offset=Vector3((2-rank)*.27,.18*sin(time*1.24+slot*2.4),.41*cos(slot*2.4+time*.52))
	var push=Vector3.ZERO
	var align=Vector3.ZERO
	var count=0
	for other in schools[f.e.id]:
		if f.model==other.model or absf(other.home.z-f.home.z)>7.: continue
		var gap=f.model.position-other.model.position
		var length=gap.length()
		if length>1.55: continue
		push+=gap.normalized()*maxf(0.,.46-length)
		align+=other.speed
		count+=1
	var cohesion=.41 if f.e.id in [16,60,30,57] else .24
	return center+offset+push*2.2+align*(cohesion/maxi(1,count))

# Choose one intent per fish. Timers prevent repeated decisions at the edge of a refuge.
func wild_goal(f,goal,away,dt):
	var p=f.model.position
	var nature=int(f.e.nature)
	var stream=world.current(p)
	var distance=away.length()
	var alert=[1.65,1.07,1.14,1.92,2.26,.86][nature]+(1.36 if fast else 0.)
	# Bottom residents hold station until a diver closes the gap. A sprint
	# still startles them outside the reach of the sampling tube.
	if route!="" and not fast: alert*=.54 if f.e.id in [66,67] else .66
	if not fishing.mode and not camera_mode and world.submerged:
		if dip.quiet: alert*=.62
		if dip.kind==3: alert*=.5
	if fishing.selected==f:
		f.intent="追饵"
		f.alarm=0.
		return fishing.lure_goal(f)
	f.alarm=maxf(0.,f.alarm-dt)
	f.cool=maxf(0.,f.cool-dt)
	if f.e.id==38 and f.has("brood") and world.submerged:
		if distance<1.87 and f.cool<=0. and (f.brood or nature in [1,5]):
			f.charge=.77
			f.cool=5.
		if f.charge>0.:
			f.charge-=dt
			f.model.flare=1.
			f.intent="护幼驱赶" if f.brood else "警戒突进"
			if distance<.54:
				f.model.bite=.25
				motion.recoil=-away.normalized()*2.3
				say("乌鳢冲近了，给它留些空间",2.)
				f.charge=0.
				return f.home
			return cam.position
		if f.cool>2.8: return f.home
	if distance<alert and f.alarm<=0. and f.cool<=0.:
		f.alarm=[1.6,.93,1.13,2.1,2.6,.78][nature]
		f.cool=f.alarm+.88
		f.hide_to=world.refuge(p,cam.position,false)
		if f.hide_to==null: f.hide_to=p+away.normalized()*2.1
		f.curious=4.3 if nature==5 else (1.7 if nature in [1,2] else 0.)
	if f.alarm>0.:
		f.intent="躲藏"
		return f.hide_to
	var bite=fishing.lure_goal(f)
	if bite!=null:
		f.intent="追饵"
		return bite
	if f.curious>0.:
		f.curious-=dt
		if distance<5.:
			f.intent="回望"
			return cam.position+away.normalized()*(1.27 if nature==5 else 1.88)+Vector3(0.,-.08,0.)
	var id=f.e.id
	var beat=time+f.e.slot*2.414
	var pulse=sin(time*.67+floori(f.e.slot/5.)*2.16)
	if id>=62:
		var rest=f.home
		var drift=sin(.85*beat)
		var u=smoothstep(.46,.91,drift)
		if id<64:
			f.intent="短冲" if u>0. and u<1. else "守石"
			rest+=Vector3(.39*u,0.,.16*u)
		elif id==68:
			f.intent="结伴觅食"
			rest+=Vector3(.47*sin(time*.66+floori(f.e.slot/5.)),.07,.42*sin(time*.41))
		else:
			f.intent="刮藻" if u<.8 else "贴石"
			rest+=Vector3(.12*cos(beat*.77),0.,.26*sin(.51*beat)+.084*u)
		rest.y=world.ground(rest.x,rest.z)+(.138 if id==68 else .042)
		return rest
	if id==38 and f.has("air_at") and time>=f.air_at and f.cool<=0.:
		if f.air_end<=0.: f.air_end=time+2.3
		if time<f.air_end:
			f.intent="浮头换气"
			if not f.get("sipped",false) and f.model.mouth().y>-.035:
				f.model.sip(0.)
				f.sipped=true
				f.air_end=time+f.model.SIP_LENGTH
			return Vector3(p.x+.14*cos(f.model.heading),-.096,p.z-.14*sin(f.model.heading))
		f.air_end=0.
		f.sipped=false
		f.air_at=time+26.+7.*sin(beat)
	if id in [33,56,58,61] and sin(beat*.86)>.09:
		f.intent="刮藻" if id==61 else "探底觅食"
		var pick=f.home+Vector3(.57*cos(beat*.46),0,.81*sin(beat*.59))
		pick.y=world.ground(pick.x,pick.z)+(.17 if id==33 else .066)+.16*(1.-smoothstep(-.89,.12,cos(beat*4.)))
		return pick
	if id==34 and pulse>.74:
		var closest=5.5
		var chase
		for other in active:
			if other.e.id not in [57,59] or absf(other.home.z-f.home.z)>7.: continue
			var gap=p.distance_to(other.model.position)
			if gap<closest:
				closest=gap
				chase=other
		if chase!=null:
			f.intent="截击"
			if closest<1.56 and chase.cool<=0.:
				chase.hide_to=chase.model.position+(chase.model.position-p).normalized()*1.46
				chase.alarm=.88
				chase.cool=2.2
			return chase.model.position+chase.speed*.23
	if id in [57,30,59] and pulse<-.63:
		f.intent="逐流抢食"
		goal.y=-.19+.087*sin(beat*3.)
		return goal+stream*1.21
	if id in [16,28,29,60] and pulse>.51:
		f.intent="林下散游"
		goal.y+=.23*sin(beat*1.16)
		return goal+Vector3(.62*sin(beat),0,.54*cos(beat))
	if time>f.rest_next:
		f.rest_next=time+6.+f.e.slot%9
		f.lee=world.refuge(p,p,true)
		f.rest_end=time+3.7
	if time<f.rest_end and f.lee!=null:
		f.intent="石后歇息"
		return f.lee
	if stream.length()>.24 and sin(time*.69+floori(f.e.slot/5.)*2.)>.22:
		f.intent="逆流"
		return f.home-stream*.85+Vector3(sin(f.e.slot)*.5,0,cos(f.e.slot)*.5)
	f.intent="巡游"
	return goal

# Rebuild only from live entries so a landed or released fish is never a neighbour.
var schools={}
var active=[]
func animate_fish(dt):
	active.clear()
	schools.clear()
	for f in fish:
		if landed==f.model: continue
		var m=f.model
		var near_reach=fishing.selected==f or absf(f.home.z-cam.position.z)<32.
		if near_reach!=m.visible:
			m.visible=near_reach
			m.set_process(near_reach)
		if not near_reach: continue
		if not schools.has(f.e.id): schools[f.e.id]=[]
		schools[f.e.id].append(f)
		active.append(f)
	for f in active:
		var m=f.model
		var i=f.e.slot
		var bottom=f.e.id in [31,32] or f.e.id>=62
		var goal=f.home if bottom else river_goal(f)
		if river or f.e.id==61:
			var layer=world.ground(goal.x,goal.z)
			if f.e.id in [33,56,61]: goal.y=layer+.36
			elif f.e.id in [58,59]: goal.y=lerpf(layer,-.18,.38 if f.e.id==58 else .61)
			else: goal.y=(-.38 if f.e.id==57 else -.68)+.14*cos(time+i)
		var away=m.position-cam.position
		if bottom and f.e.id<62:
			var rest=f.home+Vector3(cos(i*2.4)*.84,0.,sin(i*2.4)*1.53)
			var hop=smoothstep(.63,.98,sin(time*(1.84 if f.e.id==31 else 2.31)+i))
			goal=rest+Vector3(.55*hop,0.,-.24*hop)
			goal.y=world.ground(goal.x,goal.z)+.034+(.15 if f.e.id==31 else .091)*hop
		if f.has("brood"):
			goal=f.home+Vector3(sin(time*.51+i)*.52,.11*sin(time),.58*cos(time*.41))
			for k in f.brood.size():
				var a=k*2.4+time*.88
				var radius=.21+.036*(k%9)
				f.brood[k].position=Vector3(-.56+radius*cos(a),.25+.084*sin(time*3.+k),radius*sin(a))
				f.brood[k].rotation.y=-a-1.57+.18*sin(time*14.+k)
		goal=wild_goal(f,goal,away,dt)
		if f.intent in ["追饵","截击","逐流抢食","刮藻","探底觅食"]:
			m.attend(m.get_parent().to_global(goal),.18)
		elif f.intent=="回望":
			m.attend(cam.global_position,.42)
		var flow=world.current(m.position)
		var cruise=1.13 if f.e.id in [30,57] else .89 if f.e.id==16 else .74
		if f.intent=="截击": cruise=1.94
		elif f.intent in ["探底觅食","刮藻"]: cruise=.34
		elif f.intent=="逐流抢食": cruise=1.29
		elif f.intent=="巡游": cruise*=.78+.22*sin(time*1.71+i)
		var desired=(goal-m.position).limit_length((2. if f.alarm>0 else cruise)*f.e.stride)
		if f.get("charge",0.)>0.: desired=(goal-m.position).normalized()*3.65
		if f.intent=="追饵": desired=(goal-m.position)*2.6
		if f.alarm>0.: desired=(goal-m.position)*3.
		if f.intent in ["追饵","躲藏"]: desired=desired.limit_length(2.35)
		var fin=(desired-flow).limit_length(maxf(cruise*1.5,desired.length()+.38))
		f.speed=f.speed.lerp(fin+flow,1.-exp(-dt*4.))
		var p=m.position+f.speed*dt
		p.x=clampf(p.x,world.bend(p.z)-world.width(p.z)*(.85 if river else .58),world.bend(p.z)+world.width(p.z)*(.85 if river else .58))
		var bed=world.ground(p.x,p.z)
		if bottom:
			for rock in world.rocks:
				if absf(rock[0].z-p.z)>1.6: continue
				var r=rock[1]
				var d=Vector2(p.x-rock[0].x,p.z-rock[0].z).length()
				if d<r: bed=maxf(bed,rock[0].y+.73*sqrt(r*r-d*d))
			if route!="" and bed>-.25:
				p=m.position.lerp(f.home,dt*1.4)
				f.alarm=0.
				bed=world.ground(p.x,p.z)
			bed=minf(-.31 if route!="" else -.48,bed)
			p.y=clampf(p.y,bed+.024,minf(-.28,bed+(.85 if f.intent=="追饵" else .62 if f.alarm>0 else .29)))
		else:
			var clearance=.22 if f.e.id in [33,34,38] else .085
			p.y=clampf(p.y,minf(-.21,bed+clearance),-.096 if f.intent=="浮头换气" else -.165 if f.intent=="逐流抢食" else -.28)
		if fishing.selected==f and fishing.phase in ["fight","scoop","bite","trapped"]:
			p=fishing.hook.position+Vector3.UP*.076
			if fishing.phase=="fight":
				f.speed=(p-m.position)/maxf(.001,dt)
				f.intent=fishing.duel.label
		m.position=p
		var turn=0.
		var face=f.speed-flow
		if bottom and f.alarm<=0. and f.intent!="追饵" and f.speed.length()<.16: face=-flow
		if f.intent=="回望": face=-away
		if Vector2(face.x,face.z).length()>.035:
			turn=clampf(angle_difference(m.heading,atan2(-face.z,face.x))*8.,-8.,8.)
		var response=7. if f.e.id in [33,34,38,56] else 13.
		turn=lerpf(f.get("yaw",0.),turn,1.-exp(-dt*response))
		f.yaw=turn
		m.heading+=turn*dt
		m.steering=lerpf(m.steering,turn*.14,1.-exp(-dt*10.))
		m.speed=f.speed.length() if bottom and f.intent!="追饵" else (f.speed-flow).length()
		var tilt=clampf(f.speed.y,-.36,.36)
		if route!="" and f.intent in ["守石","贴石","刮藻"]:
			var axis=Vector3(cos(m.heading),0,-sin(m.heading))*.092
			tilt=clampf(atan((world.ground(p.x+axis.x,p.z+axis.z)-world.ground(p.x-axis.x,p.z-axis.z))/.184),-.48,.48)
			if f.intent=="刮藻": tilt-=.059*sin(time*9.+i)
		elif f.intent in ["探底觅食","刮藻"]:
			tilt-=.38*smoothstep(-.77,.38,cos((time+i*2.414)*4.))
		if f.intent=="浮头换气":
			tilt=clampf(asin(clampf(.18/maxf(.01,m.scale.x),0.,.65))-.066,.08,.61)
			if f.get("sipped",false): tilt-=.11*smoothstep(.34,.66,m.time-m.sip_at)
		m.pitch=lerpf(m.pitch,tilt,1.-exp(-dt*8.))
		if fishing.selected==f and fishing.phase=="fight":
			m.pitch=clampf(f.speed.y*.55,-.98,.98)+fishing.duel.roll*.38
			m.heading+=fishing.duel.roll*dt*2.6

func aim(ray):
	var width=dip.WIDTH[dip.kind] if not fishing.mode and not camera_mode else .31
	var best=.23 if width>.31 else .16
	var result=null
	for f in fish:
		if landed==f.model: continue
		if not f.model.visible: continue
		var v=f.model.position-cam.position
		var distance=v.length()
		if distance>4.8 or v.dot(ray)<0.: continue
		var error=v.cross(ray).length()/maxf(distance,.98)
		if error>best or v.cross(ray).length()>width: continue
		var blocked=false
		for i in range(1,10):
			var point=cam.position+v*i*.1
			if world.ground(point.x,point.z)>point.y:
				blocked=true
				break
		if not blocked:
			for rock in world.rocks:
				if Geometry3D.get_closest_point_to_segment(rock[0],cam.position,f.model.position).distance_to(rock[0])<rock[1]*.8:
					blocked=true
					break
		if not blocked:
			best=error
			result=f
	return result

func _process(delta):
	if exiting: return
	var dt=minf(.06,delta)
	if school:
		school.tick(dt)
		return
	if encounter:
		if encounter.tick(dt):
			encounter.queue_free()
			encounter=null
			fishing.phase="bite"
			fishing.timer=0.
			say("精英咬钩！左键提竿",1.9)
		return
	time+=dt
	if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: view_input.turn_camera(cam,dt,1.44)
	else: view_input.clear()
	if not taking:
		dip.track(self)
		walk(dt)
		dive.tick(dt)
		fishing.update(dt)
		if encounter: return
		if not taking: animate_fish(dt)
	var ray=-cam.basis.z
	var next=aim(ray)
	if next!=target:
		target=next
		dip.focus=0.
		watched=0.
	if target and not taking and not dip.charging and swing<=0. and fishing.phase=="idle":
		watched+=dt
		if watched>.48 and not visited.has(target.e.tag):
			visited[target.e.tag]=true
			if not data.seen.has(target.e.tag): photograph(target,true)
			else: say("又见面啦！%s   初遇于%s"%[target.e.tag,data.seen[target.e.tag].spot])
	if swing>0 and not taking:
		var previous=swing
		swing=maxf(0.,swing-dt*(1.52 if dip.kind==1 and not fishing.mode and previous>SWING-HIT else 1.))
		if previous>SWING-HIT and swing<=SWING-HIT: scoop()
	if swing<=0.: prepared=move_toward(prepared,dip.charge if dip.charging else 0.,dt*4.)
	pose_net()
	var ready=(not river or world.submerged) and fishing.mode==0 and target and not taking and not camera_mode and swing<=0. and data.basket.size()<free_space and cam.position.distance_to(target.model.position)<=dip.REACH[dip.kind] and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	highlight(fishing.selected if fishing.phase=="fight" and fishing.duel.safe else target if ready else null)
	reticle.modulate=Color("ffdf48") if ready else Color.WHITE
	reticle.position=get_viewport().get_visible_rect().size*.5-Vector2(18,18)
	dip.progress(self,dt)
	if local or river:
		locate_sample()
		if not tip.text.ends_with("采集"): tip.text+="   G 采集"
	title.text="%s  ·  %s   |   %s   ·   鱼篓 %d/%d"%[region(),Logbook.spot(cam.position,area()),"水深 %.1f m"%-cam.position.y if world.submerged else "水面" if cam.position.y<.35 else "岸边",data.basket.size(),free_space]
	tip.visible=Input.is_key_pressed(KEY_H)
	prompt.text=note if time<until else ""
	if target and (time>=until or dip.quiet) and fishing.phase=="idle" and not fishing.mode:
		var dist=cam.position.distance_to(target.model.position)
		var hint="左键下网" if ready else "再靠近些"
		if camera_mode: hint="左键拍照"
		elif river and not world.submerged: hint="Q 潜水下网"
		elif data.basket.size()>=free_space: hint="检疫位已满"
		elif dip.kind>=4 and ready: hint=("松开合围" if dip.kind==4 else "松开封口") if dip.charge>=1. and dip.charging else "按住左键跟稳鱼影"
		elif dip.quiet: hint=("预判 · 左键" if ready else "靠近下网") if dip.focus>=1. else "跟稳鱼影"
		prompt.text="%s · %.1f m · %s · %s"%[shop.Models.title(shop.STOCK[target.e.id][0]),dist,target.intent,hint]
	if fishing.phase in ["fight","bite","charge","fly"] and not note.begins_with("气瓶"): prompt.text=""
	if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: prompt.text="Tab 继续探索   ·   Esc 回家送检"
	prompt.visible=prompt.text!=""
	if not fishing.mode:
		fishing.status.visible=not prompt.visible and not tip.visible
		fishing.status.text="左键拍照 · C 抄网 · H 帮助" if camera_mode else dip.label()+(" · 按住左键瞄准，满环松开 · H 帮助" if dip.kind>=4 else " · 左键捞鱼 · 5 夹网 · 6 采样筒 · H 帮助")
	elif tip.visible: fishing.status.hide()

func _input(e):
	if school:
		get_viewport().set_input_as_handled()
		school.handle(e)
		return
	if exiting or taking or encounter: return
	if MouseLook.toggle_key(e):
		capture(Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED,true)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		fishing.turn(e.relative)
		view_input.sample(e.screen_relative*.003*cam.fov/70.)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and fishing.mode and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and (e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] or fishing.phase=="fight"):
		if e.button_index==MOUSE_BUTTON_LEFT and e.pressed and fishing.mode in [1,2] and fishing.phase=="idle" and not shop.state.outfit.get("trained",false):
			train()
		else: fishing.press(e.button_index,e.pressed)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.keycode==preload("res://preferences.gd").keys.get(KEY_SPACE,KEY_SPACE):
		get_viewport().set_input_as_handled()

func _unhandled_input(e):
	if exiting or taking or encounter: return
	if e.is_action_pressed("ui_cancel"): leave()
	elif Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode>=KEY_1 and e.keycode<=KEY_4: fishing.choose(e.keycode-KEY_1)
		if e.keycode in [KEY_5,KEY_6] and swing<=0.:
			fishing.choose(0)
			dip.equip(self,4 if e.keycode==KEY_5 else 5)
			say(dip.label()+(" · 近距合围" if dip.kind==4 else " · 仅限 20 cm 以内小鱼")+" · 按住左键跟稳，满环松开")
		if e.keycode==KEY_T: train()
		if e.keycode==KEY_N: dip.cycle(self)
		if e.keycode==KEY_L: dive.light()
		if e.keycode==KEY_B: fishing.next_bait()
		if e.keycode==KEY_R and fishing.mode and swing<=0.: fishing.clear()
		if e.keycode==KEY_G and (local or river): collect_sample()
		if e.keycode==KEY_M: chart.flip()
		if e.keycode==KEY_F and swing<=0. and fishing.phase=="idle": photograph(target,false)
		if e.keycode==KEY_C: switch_tool()
	elif e is InputEventMouseButton and not e.pressed and dip.charging and e.button_index==MOUSE_BUTTON_LEFT:
		dip.charging=false
		if dip.charge>=1. and dip.locked and dip.locked==aim(-cam.basis.z): cast(-cam.basis.z)
		else: say("保持准星跟随同一条鱼，满环再松开")
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			cam.fov=clampf(cam.fov+(-5 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 5),26.,84.)
		if e.button_index==MOUSE_BUTTON_LEFT:
			var ray=-cam.basis.z
			if camera_mode: photograph(aim(ray),false)
			elif dip.kind>=4 and swing<=0.:
				dip.charging=true
				dip.charge=0.
				dip.locked=aim(ray)
			else: cast(ray)

func cast(ray):
	if river and not world.submerged:
		say("按 Q 潜入水下捞鱼，岸上用 2 / 3 钓鱼")
		return
	if swing>0 or taking: return
	if data.basket.size()>=free_space:
		say("检疫位已满，可以继续拍照，回家腾出空位再来。")
		return
	direction=ray
	intended=aim(ray)
	if dip.kind==5 and intended and intended.e.cm>20.:
		intended=null
		say("采样筒只适合 20 cm 以内的小鱼")
		return
	dip.led=intended!=null and intended==target and dip.focus>=1.
	if dip.kind>=4 and intended:
		direction=(intended.model.position-cam.position).normalized()
	elif dip.led:
		direction=(intended.model.position+intended.speed*HIT*(.66 if dip.kind==1 else 1.)-cam.position).normalized()
	reach=clampf(cam.position.distance_to(intended.model.position),.72,dip.REACH[dip.kind]) if intended else 1.89
	highlight(null)
	swing=SWING

func scoop():
	var f=intended
	intended=null
	intercept=cam.position+direction*reach
	if fishing.phase=="scoop":
		intercept=f.model.position
		pose_net()
		pocket(f)
		return
	if not f or not cam.is_position_in_frustum(f.model.position) or f.model.position.distance_to(cam.position)>dip.REACH[dip.kind] or (f.model.position-cam.position).cross(direction).length()>dip.WIDTH[dip.kind]+(.14 if dip.led else 0.):
		for other in fish:
			if other.model.position.distance_to(cam.position)<(1.3 if dip.kind==3 else 2.6): other.alarm=.86
		dip.streak=0
		say("扑空 · %.1f m 内按住右键跟稳鱼影"%dip.REACH[dip.kind])
		return
	intercept=f.model.position
	pose_net()
	keep_fish(f,true)

func keep_fish(f,by_net,rod=false):
	if data.basket.size()>=free_space or not fish.has(f): return
	if not data.seen.has(f.e.tag): await photograph(f,true)
	if not data.seen.has(f.e.tag) or exiting: return
	var prior=shop.state.records.duplicate(true) if rod else {}
	var photo=""
	var caption=preload("res://measure.gd").label(f.e)
	if rod:
		taking=true
		var trophy=preload("res://trophy.gd").new()
		photo=await trophy.capture(self,f.e)
		taking=false
		var page={"date":Logbook.stamp(),"text":region()+" · "+Logbook.spot(cam.position,area())+"\n双手留影 · "+f.e.tag+"   "+caption,"photo":photo,"cm":f.e.cm,"grams":f.e.grams,"tag":f.e.tag}
		data.seen[f.e.tag].shots.append(page)
		if trophy.record(shop.state.records,f.e,page): caption+="  新纪录！"
		if photo=="": caption+="  留影失败"
	var slot=str(f.e.slot)
	data.basket.append(f.e)
	data.generation[slot]=int(data.generation.get(slot,0))+1
	if not shop.write_state(shop.state):
		if rod:
			shop.state.records=prior
			data.seen[f.e.tag].shots.pop_back()
			if photo!="": DirAccess.remove_absolute(ProjectSettings.globalize_path(photo))
		data.basket.pop_back()
		data.generation[slot]-=1
		say("鱼篓保存失败，小鱼仍在溪里。")
		return
	if by_net and not rod:
		dip.streak+=1
		caption+=(" · 预判命中" if dip.led else "")+" · 连中 %d"%dip.streak
	fish.erase(f)
	target=null
	if by_net and not rod and swing>0.: pocket(f)
	else: f.model.queue_free()
	say("%s  ·  %s   回家后进入检疫池"%[shop.STOCK[f.e.id][0],caption],4.)

func photograph(f,automatic):
	if taking or exiting: return
	taking=true
	fishing.gear.hide()
	highlight(null)
	if not automatic or swing<=0.:
		net.hide()
		walker.hide()
	ui.hide()
	var original=cam.transform
	if automatic and f and not cam.is_position_in_frustum(f.model.position):
		var delta=f.model.position-cam.position
		if delta.length()>.01: cam.look_at(f.model.position,Vector3.UP if absf(delta.normalized().y)<.99 else Vector3.RIGHT)
	await RenderingServer.frame_post_draw
	var image=get_viewport().get_texture().get_image()
	net.visible=not camera_mode and fishing.mode==0
	fishing.gear.visible=fishing.mode!=0 and (fishing.mode!=3 or fishing.phase=="idle")
	walker.show()
	ui.show()
	var stamp=str(Time.get_unix_time_from_system()).replace(".","_")+"_"+str(Time.get_ticks_usec())
	var folder=ProjectSettings.globalize_path(shop.diary.scraps)
	var path=shop.diary.scraps.path_join("brook_"+stamp+".jpg")
	var album=shop.diary.album
	var saved=false
	if not automatic:
		saved=DirAccess.make_dir_recursive_absolute(album)==OK and image.save_jpg(album.path_join("浅溪_"+stamp+".jpg"),.94)==OK
	if automatic and f:
		var point=cam.unproject_position(f.model.position)
		var size=image.get_size()
		var dim=Vector2i(size*clampf(.42/cam.position.distance_to(f.model.position),.18,.54))
		var uv=point/get_viewport().get_visible_rect().size
		var start=(Vector2i(uv*Vector2(size))-dim/2).clamp(Vector2i.ZERO,size-dim)
		image=image.get_region(Rect2i(start,dim))
	cam.transform=original
	if image.get_width()>960: image.resize(960,roundi(960.*image.get_height()/image.get_width()))
	if DirAccess.make_dir_recursive_absolute(folder)!=OK or image.save_jpg(path,.89)!=OK:
		taking=false
		say("照片保存失败，请检查可用空间。")
		return
	var page={"date":Logbook.stamp(),"text":region()+" · "+Logbook.spot(cam.position,area()),"photo":path}
	if f:
		visited[f.e.tag]=true
		var known=data.seen.has(f.e.tag)
		Logbook.encounter(shop,f.e,f.model.position,path,area())
		if known and not automatic:
			page.text+="   "+f.e.tag
			data.seen[f.e.tag].shots.append(page)
	if not automatic:
		shop.state.journals.merge({"tank":[]})
		shop.state.journals.tank.append(page)
	dirty=not shop.write_state(shop.state)
	taking=false
	if dirty: say("日记存档失败，回家时将重试。")
	elif automatic: say("初遇  ·  "+f.e.tag+"   已留影",1.4)
	else: say("已存到草缸相册与全缸手账" if saved else "已贴进手账，原图未写入相册")

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_inside_tree(): capture(false,true)
	if what==NOTIFICATION_WM_CLOSE_REQUEST and shop and dirty: shop.write_state(shop.state)

func leave():
	if taking or exiting or encounter or swing>0.: return
	if not shop.write_state(shop.state):
		say("存档失败，请重试。")
		return
	exiting=true
	reopen.call_deferred()

func reopen():
	var page=preload("res://passage.gd").show_on(get_parent(),"带着收获回家")
	page.replace_tank(main,"",self,shop.room_return)

func prepare_samples():
	marker=Label.new()
	shop.caption(shop.put(ui,marker,0,0,224,34),"",15,"ffefbf")
	marker.add_theme_stylebox_override("normal",shop.style("173f39e8","e0bf71"))
	marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	marker.hide()
	shop.state.merge({"gathered":{}})
	var existing=30 if river else 48
	for j in existing+16:
		if j%4==0: await get_tree().process_frame
		var k=[30,31][j%2] if river else [2,3,17][j%3]
		var z=15.-j*2.36 if j<18 else (-31.-(j-18)*4.4 if j<27 else 24.+(j-27)*5.)
		if j>=36: z=(1. if j%2 else -1.)*(74.+floori((j-36)/2.)*5.6)
		if river: z=-101.+j*7.
		if j>=existing: z=(1. if j%2 else -1.)*(111.+floori((j-existing)/2.)*6.5)
		var side=-1 if river or (j/3)%2==0 else 1
		var x=world.bend(z)+side*world.width(z)*[.82,.74,.87][j%3]
		var obj=Node3D.new()
		add_child(obj)
		var form=(j/3)%3
		if river: preload("res://flora.gd").new().clump(obj,k,j%3)
		elif k==17: preload("res://leaves.gd").new().grow(obj,k)
		else: preload("res://hardscape.gd").new().build(obj,k,0,form,1+hash("%s:%d"%[area(),j])%2147483646)
		obj.scale=Vector3.ONE*(.23 if river else (.65 if k==17 else .44))
		obj.position=Vector3(x,world.ground(x,z)+.06,z)
		obj.rotation.y=.34*side
		samples.append({"obj":obj,"key":str(k)+"-"+str(form if k in [2,3] else 0),"title":{2:"溪涧卵石",3:"斜风木",17:"溪岸莎草",30:"轮叶黑藻",31:"菹草"}[k]})

func locate_sample():
	marker.hide()
	nearest=null
	var best=7.
	for entry in samples:
		var p=entry.obj.position+Vector3.UP*.32
		var distance=cam.position.distance_to(p)
		if distance>=best or not cam.is_position_in_frustum(p): continue
		var point=cam.unproject_position(p)
		if point.y<105 or point.y>587: continue
		nearest=entry
		best=distance
		marker.position=Vector2(clampf(point.x-112,8,920),minf(460.,point.y-34))
		marker.text=("G 采集 " if best<=2.55 else "靠近 ")+entry.title+" · %.1f m"%distance
		marker.show()

func collect_sample():
	locate_sample()
	if not nearest or cam.position.distance_to(nearest.obj.position+Vector3.UP*.32)>2.55:
		say("沿浅滩寻找标记，靠近到 2.5 米内按 G。")
		return
	var bag=shop.state.gathered
	var key=nearest.key
	var count=int(bag.get(key,0))
	bag[key]=count+1
	if not shop.write_state(shop.state):
		bag[key]=count
		say("保存失败，素材留在原地。")
		return
	say(nearest.title+" 已收入野采篮 · 回家后在水草造景里取用")
	samples.erase(nearest)
	nearest.obj.queue_free()
	nearest=null
	marker.hide()
