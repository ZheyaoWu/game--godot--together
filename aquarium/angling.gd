extends RefCounted
const Kit=preload("res://field_kit.gd")
const Art=preload("res://field_models.gd")
const NET_HELP="Ctrl 蹲  1 网 N 换  右键潜行  2 浮钓  3 路亚  4 鱼笼  5 夹网  6 采样筒  Q/E 潜浮  L 灯  F 拍照  T 练习  Tab 鼠标"
const TYPES=["抄网","浮钓","路亚","鱼笼"]
const HELP=["","左键蓄力再松开 · 黑漂时按住提竿收线","按住左键转动视角甩投 · 左键收线 · 右键抽停","左键在近水处放笼或收回 · 进笼后靠近收取"]
const ELITE_CHANCE=.025
var ambush=0.
var drag=45
var duel
var rest_tip=Vector3.ZERO
var bend=Vector2.ZERO
var r
var wear
var mode=0
var level=0
var bait=1
var phase="idle"
var timer=0.
var power=0.
var velocity=0.
var holding=false
var twitch=0.
var rhythm=0.
var stopped=0.
var tension=0.
var end=Vector3.ZERO
var tip=Vector3.ZERO
var start=Vector3.ZERO
var selected
var gear=Node3D.new()
var hook=Node3D.new()
var cork=Node3D.new()
var status=Label.new()
var meter=ProgressBar.new()
var marker=Label.new()
var line=ImmediateMesh.new()
var wire=MeshInstance3D.new()
var line_skin=StandardMaterial3D.new()
var aim_pos=Vector3.ZERO
var castable=false
var forward=Vector3.FORWARD
var nibbles=0
var round_id=0

func setup(host):
	r=host
	wear=r.shop.state.outfit.wear
	r.cam.add_child(gear)
	r.add_child(hook)
	r.add_child(cork)
	Art.bar(cork,Vector3.DOWN*.13,Vector3.UP*.19,.007,"f2d78a")
	Art.oval(cork,Vector3.ZERO,Vector3(.058,.16,.058),"fff4c4")
	Art.bar(cork,Vector3.UP*.08,Vector3.UP*.2,.012,"ff562c")
	r.add_child(wire)
	wire.mesh=line
	line_skin.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	line_skin.albedo_color=Color("e4eacc")
	wire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.shop.caption(r.shop.put(r.ui,status,391,565,370,34),"",15,"fff7d6")
	r.shop.caption(r.shop.put(r.ui,marker,0,0,134,29),"",15,"ffe99d")
	for l in [status,marker]:
		l.add_theme_stylebox_override("normal",r.shop.style("143a3be9","dfbd74"))
		l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	r.shop.put(r.ui,meter,458,550,236,10)
	meter.show_percentage=false
	meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	meter.add_theme_stylebox_override("fill",r.shop.style("ffca52","ffdc74"))
	choose(0)

func clear():
	duel=null
	ambush=0.
	if selected and selected.e.get("elite",false):
		r.fish.erase(selected)
		selected.model.queue_free()
		if r.target==selected: r.target=null
		selected=null
	if mode: r.tip.text=HELP[mode]+"   ·   B 换饵    R 收回    1–6 工具    T 练习    L 灯"
	if selected:
		selected.alarm=.9
		selected.hide_to=selected.home
	selected=null
	holding=false
	timer=0.
	phase="idle"
	hook.hide()
	cork.hide()
	wire.hide()
	marker.hide()
	meter.hide()
	velocity=0.
	power=0.
	twitch=0.
	rhythm=0.
	stopped=0.
	round_id+=1

func choose(index):
	if r.swing>0 or r.taking: return
	if r.river and index==3:
		r.say("这里的大鱼装不进鱼笼，请选浮钓或路亚")
		return
	if index and not wear[index+5]:
		r.say("还没携带"+TYPES[index]+"，在寻鱼之旅的装备室购买")
		return
	clear()
	grip_valid=false
	r.walker.draw_tool()
	mode=index
	r.dip.equip(r,wear[9])
	r.prepared=0.
	r.camera_mode=false
	r.highlight(null)
	r.tool.tooltip_text="相机  ·  C"
	r.tool.get_child(0).texture=preload("res://pond_bar.gd").glyph("camera")
	r.net.visible=mode==0
	gear.visible=mode!=0
	status.visible=mode!=0
	for m in gear.get_children(): m.free()
	for m in hook.get_children(): m.free()
	r.tip.text=preload("res://preferences.gd").hints(NET_HELP)
	if mode==0: return
	level=wear[mode+5]
	bait=wear[5 if mode==2 else 4]
	if mode==3:
		Art.cage(gear,level)
		Art.cage(hook,level)
	else:
		tip=Art.rod(gear,mode==2,level)
		rest_tip=tip
		bend=Vector2.ZERO
	repaint()
	r.tip.text=HELP[mode]+"   ·   B 换饵    R 收回    1–6 工具    T 练习    L 灯"

func repaint():
	var old=hook.get_node_or_null("Bait")
	if old: old.free()
	var food=Node3D.new()
	food.name="Bait"
	hook.add_child(food)
	if mode==3: food.position.y=.06
	Art.bait(food,mode==2,bait)

func next_bait():
	if phase!="idle" or not mode:
		r.say("先选竿或笼，收回后再换饵")
		return
	var slot=5 if mode==2 else 4
	for i in range(1,4):
		var j=(bait+i-1)%3+1
		if Kit.has_item(r.shop.state,slot,j):
			if j==bait: r.say("可在装备室解锁更多饵")
			bait=j
			repaint()
			return

func turn(mouse):
	if phase=="fight": duel.steer(mouse.x)
	if phase=="charge" and mode==2:
		velocity+=mouse.length()*.003*r.cam.fov/70.

func net_fish():
	if not duel.safe:
		r.say("先耗尽体力，靠近到两米以内再抄鱼")
		return
	var offset=selected.model.position-r.cam.position
	if not r.cam.is_position_in_frustum(selected.model.position) or offset.cross(-r.cam.basis.z).length()>.36:
		r.say("准星对准上钩的小鱼，再按右键")
		return
	r.direction=offset.normalized()
	r.reach=offset.length()
	r.intended=selected
	r.swing=r.SWING
	phase="scoop"
	holding=false
	r.net.show()
	gear.hide()
	wire.hide()
	hook.hide()
	cork.hide()
	marker.hide()
	meter.hide()
	status.hide()

func finish_net():
	r.net.hide()
	var f=selected
	selected=null
	clear()
	r.keep_fish(f,true,true)

func rod_pose(dt):
	if phase!="fight" and bend==Vector2.ZERO: return
	var target=Vector2.ZERO
	if phase=="fight":
		var toward=gear.to_local(hook.position)-tip
		target=Vector2(toward.x,-toward.y).normalized()*(.36+tension*1.24+duel.warning*.12*sin(timer*26.)+.044*clampf(duel.payout,0.,4.))

	bend=bend.lerp(target,1.-exp(-dt*14.))
	if bend.length_squared()<.00001 and target==Vector2.ZERO: bend=Vector2.ZERO
	tip=Art.flex(gear,rest_tip,bend)

func press(button,down):
	if r.swing>0.: return
	if phase=="fight" and button in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if down: drag=clampi(drag+(5 if button==MOUSE_BUTTON_WHEEL_UP else -5),5,100)
		return
	if phase=="fight" and button==MOUSE_BUTTON_RIGHT and down:
		net_fish()
		return
	if button==MOUSE_BUTTON_RIGHT and down and mode==2 and phase=="wait":
		if twitch<=0.:
			twitch=.31
			rhythm=minf(1.,rhythm+.38)
		return
	if button!=MOUSE_BUTTON_LEFT: return
	if not down:
		if phase=="charge":
			if mode==2: power=maxf(power,minf(1.,velocity*9.))
			launch()
		if holding: stopped=0.
		holding=false
		return
	if r.data.basket.size()>=r.free_space:
		r.say("检疫空位已用完，请先回家")
		return
	if phase=="idle":
		if mode==3: launch()
		else:
			phase="charge"
			timer=0.
			power=.1
	elif mode==3:
		if hook.position.distance_to(r.cam.position)>3.4: r.say("请靠近鱼笼再收取")
		elif phase=="trapped": land()
		else: clear()
	elif phase=="bite":
		phase="fight"
		duel=preload("res://fish_fight.gd").new(selected)
		cork.hide()
		r.tip.text=preload("res://preferences.gd").hints("滚轮调泄力   Shift 追鱼   左键收线   松开卸力   疲惫后右键抄鱼   R 放生")
		timer=0.
		tension=.32
		holding=true
	elif phase=="fight": holding=true
	elif phase=="wait":
		holding=true
		if mode==2 and stopped>.16 and stopped<1.85: rhythm=minf(1.,rhythm+.28)
		if mode==1 and selected: miss("提早了，等浮漂完全下沉")

func predict():
	var axis=-r.cam.basis.z
	axis.y=0.
	forward=axis.normalized()
	var dist=1.5+power*((5.+3.*level if mode==1 else 7.+3.*level)-1.5)
	if mode==3: dist=1.78
	aim_pos=r.cam.position+forward*dist
	aim_pos.y=0.
	castable=absf(aim_pos.z)<=r.world.LIMIT and r.world.ground(aim_pos.x,aim_pos.z)<-.36
	if castable:
		for stone in r.world.rocks:
			if stone[0].distance_to(aim_pos)<stone[1]+.07: castable=false

func launch():
	predict()
	if not castable:
		clear()
		r.say("落点太浅或有石头，朝深色水面投放")
		return
	start=gear.to_global(tip) if mode!=3 else gear.global_position
	end=aim_pos
	phase="fly"
	timer=0.
	round_id+=1
	hook.position=start
	hook.show()
	if mode==3: gear.hide()

func splash():
	ambush=randf_range(1.6,3.6) if mode in [1,2] and randf()<ELITE_CHANCE else 0.
	phase="wait"
	timer=0.
	for f in r.fish:
		if f.model.position.distance_to(end)<1.8:
			f.alarm=.82
			f.hide_to=f.model.position+(f.model.position-end).normalized()*1.48
			f.curious=0.
	if mode==1: cork.show()

func miss(msg):
	if duel or (selected and selected.e.get("elite",false)):
		clear()
		r.say(msg)
		return
	if selected:
		selected.alarm=.88
		selected.hide_to=selected.home
	selected=null
	phase="wait"
	timer=0.
	r.say(msg,1.3)

func land():
	var f=selected
	selected=null
	clear()
	if f and is_instance_valid(f.model): r.keep_fish(f,false)

func affinity(id):
	# Game preferences for small baits, not feeding restrictions.
	if id>=64: return .16 if mode==3 else .035
	if id in [62,63]: return .76 if mode==1 and bait in [2,3] else .23
	if id in [58,59,61]: return [.82,.94,.59][bait-1] if mode==1 else .12
	if id==60: return .84 if mode==1 else .39
	if id==56: return [.94,.9,.81][bait-1] if mode==1 else .18
	if id==57: return [.79,.97,.62][bait-1] if mode==1 else .78
	if id==33: return [.99,.85,.82][bait-1] if mode==1 else .24
	if id==38: return [.79,.96,.89][bait-1] if mode==2 else [.06,.17,.87][bait-1]
	if id==34: return [.91,.74,1.][bait-1] if mode==2 else [.18,.42,.83][bait-1]
	var kinds=[[16,30],[16,28,29,31,32],[30,31,32]]
	if mode==2: kinds=[[16,28,29,30],[29,31,32],[16,28,29,30]]
	return 1. if id in kinds[bait-1] else .42

func lure_goal(f):
	if selected==f:
		if phase in ["fight","scoop"]: return hook.position
		if phase=="bite" or phase=="trapped": return hook.position+Vector3.UP*.065
		if phase=="wait":
			var hover=.24 if timer>.25 else .04
			return hook.position+Vector3(cos(f.e.slot),.21,sin(f.e.slot))*hover
	if ambush>0. or phase!="wait" or timer<.95 or selected: return null
	if mode==2 and stopped>2.2 and rhythm<.08: return null
	var d=f.model.position.distance_to(hook.position)
	var match_food=affinity(f.e.id)
	var rank=r.shop.STOCK[int(f.e.id)][3]
	var range_m=(1.72+.36*bait+.29*level+rhythm)*(.68+.32*match_food)
	if r.river: range_m+=2.4
	if mode==3: range_m+=.72
	if d>range_m: return null
	if f.roll!=round_id:
		f.roll=round_id
		f.draw=randf()
	var chance=match_food*(.53+.14*bait+.043*level+.16*rhythm)
	if rank>=2: chance*=.61+.2*bait
	if f.draw>chance: return null
	if d<.43 and (mode!=3 or hook.position.y<r.world.ground(hook.position.x,hook.position.z)+.16):
		selected=f
		timer=0.
		nibbles=0 if mode==3 else randi_range(0,2)
		return hook.position
	return hook.position+Vector3.UP*.055

func advance(dt):
	if ambush>0. and phase=="wait" and timer>=ambush:
		ambush=0.
		var pool=[]
		for f in r.fish:
			if affinity(f.e.id)>.6 and not pool.has(f.e.id): pool.append(f.e.id)
		if not pool.is_empty():
			r.surprise(pool.pick_random())
			return
	if not selected: return
	if phase=="wait" and selected.model.position.distance_to(hook.position)>.68:
		miss("收得太快，小鱼没跟上")
		return
	if phase=="wait" and timer>.86:
		timer=0.
		if nibbles>0:
			nibbles-=1
			r.say("轻啄了一下……",.4)
			return
		var odds=(.35+.115*bait+.052*level+.18*rhythm)*affinity(selected.e.id)
		if randf()>odds:
			miss("它试探后游开了")
			return
		phase="trapped" if mode==3 else "bite"
		r.say("入笼了！靠近左键收笼" if mode==3 else "咬住了！按下左键提竿",1.)
	elif phase=="bite" and timer>(4. if selected.e.get("elite",false) else 3.)+level*.22: miss("错过咬口，试着再停一拍")

func move_hook(dt):
	var p=hook.position
	var bottom=r.world.ground(p.x,p.z)+.09
	if mode==3:
		p.y=move_toward(p.y,bottom-.06,dt*1.85)
	elif phase=="fight":
		p=duel.step(self,dt)
		if duel: gear.get_node("Rotor").rotate_z(-duel.payout*dt*6.)
	elif phase=="wait":
		var current=r.world.current(p)
		p+=current*dt*(.17 if mode==1 else .33)
		if mode==1:
			p.y=move_toward(p.y,bottom+.25 if r.river else maxf(bottom,-.78),dt*1.7)
		elif bait==3:
			if holding or twitch>0. or timer<.6: p.y=move_toward(p.y,maxf(bottom,-.54),dt*.9)
			else: p.y=maxf(p.y,bottom)
		else:
			p.y=maxf(bottom,p.y-dt*(.38 if bait==1 else .71))
		if holding or twitch>0.:
			stopped=0.
			var speed=2.36 if mode==1 else (3.4 if twitch>0. else 1.36)
			p=p.move_toward(Vector3(r.cam.position.x,p.y,r.cam.position.z),speed*dt)
			p.y=minf(-.06,p.y+dt*(1.05 if twitch>0. else .16))
			p+=forward.cross(Vector3.UP)*sin(timer*18.)*dt*(1.1 if twitch>0. else .17)
			if Vector2(p.x-r.cam.position.x,p.z-r.cam.position.z).length()<.68:
				clear()
				return
		else: stopped+=dt
		if bottom>-.015 or absf(p.z)>r.world.LIMIT or p.distance_to(r.cam.position)>19.:
			clear()
			r.say("已收回，换个落点吧")
			return
	hook.position=p
	if mode==1:
		cork.position=Vector3(p.x,-.35 if phase in ["fight","bite"] else .018*sin(r.time*5.)-(.08 if selected and timer<.19 else 0.),p.z)
	if mode==2:
		hook.rotation.y=atan2(forward.z,-forward.x)+sin(r.time*17.)*(.54 if holding else .07)
		hook.rotation.z=.47*sin(r.time*12.) if bait==1 else (.42 if twitch>0 else -.09)

var last_grip=Transform3D.IDENTITY
var grip_valid=false

func update(dt):
	if mode==0 or r.swing>0.: return
	r.net.hide()
	status.show()
	timer+=dt
	var charging=phase=="charge"
	var fighting=phase=="fight"
	if charging:
		if mode==1: power=.5-.5*cos(timer*2.5)
		else:
			power=maxf(power*exp(-dt*4.8),clampf(velocity/maxf(dt,.001)*.27,0.,1.))
		predict()
	velocity=0.
	twitch=maxf(0.,twitch-dt)
	rhythm=maxf(0.,rhythm-dt*.085)
	var lift=power if charging else (twitch*2. if phase!="fight" else .38+tension*.32)
	gear.visible=mode!=3 or phase=="idle"
	if mode==3 and gear.visible:
		var top=r.cam.global_transform*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(.15,-.19,-.39)+r.walker.tool_shift())
		var grip=r.walker.hold(1,top)
		gear.global_position=grip.origin-r.cam.global_basis*Vector3(.15,.45,0)
		gear.global_basis=r.cam.global_basis
		top.origin=gear.to_global(Vector3(-.15,.45,0))
		r.walker.hold(0,top)
	elif mode!=3:
		var snap=sin(PI*minf(1.,timer/.33)) if phase=="fly" else 0.
		var steer=duel.steering if fighting else 0.
		var angle=Vector3(.105+lift*.61-.24*snap,.21+.15*lift-.38*steer,.042*sin(r.time*2.)+.19*steer)
		var point=Vector3(.129+.022*sin(r.time*1.8),-.156+.037*lift,-.384+.082*lift-.084*snap)
		var goal=Transform3D(Basis.from_euler(angle),point+r.walker.tool_shift())
		if grip_valid: goal=last_grip.interpolate_with(goal,1.-exp(-dt*(26. if phase=="fly" else 16.)))
		last_grip=goal
		grip_valid=true
		gear.global_transform=r.walker.hold(1,r.cam.global_transform*goal)
		rod_pose(dt)
		var crank=gear.get_node("Crank")
		if holding and phase in ["wait","fight"]:
			crank.rotate_x(dt*(6.3 if fighting else 9.))
			gear.get_node("Rotor").rotate_z(dt*12.)
		var knob=crank.to_global(Vector3(-.115,-.066,0))
		r.walker.hold(0,Transform3D(gear.global_basis*Basis(Vector3.UP,-PI*.5),knob))
	if phase=="fly":
		var u=clampf(timer/(.34+.032*start.distance_to(end)),0.,1.)
		hook.position=start.lerp(end,u)+Vector3.UP*(4.*u*(1.-u)*(.32+power*1.24))
		if u>=1.: splash()
	elif phase!="idle" and not charging:
		move_hook(dt)
		advance(dt)
	fighting=phase=="fight"
	if r.encounter: return
	wire.visible=hook.visible and mode!=3
	if wire.visible:
		line.clear_surfaces()
		line.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,line_skin)
		line.surface_add_vertex(gear.to_global(Vector3(0,-.155,-.132)))
		for guide in gear.get_meta("guides"): line.surface_add_vertex(guide.global_position)
		var eye=gear.to_global(tip)
		var to=cork.position if cork.visible else hook.position
		for j in 13:
			var u=j/12.
			line.surface_add_vertex(eye.lerp(to,u)+Vector3.DOWN*((1.-tension)*.15 if fighting else .11 if holding else .64)*u*(1.-u))
		if cork.visible: line.surface_add_vertex(hook.position)
		line.surface_end()
	var at=aim_pos if charging else hook.position
	marker.visible=(charging or hook.visible) and r.cam.is_position_in_frustum(at)
	if marker.visible:
		marker.position=(r.cam.unproject_position(at)-Vector2(67,49)).clamp(Vector2(12,118),Vector2(1005,498))
		marker.text=("落点" if castable else "浅滩 / 石头") if charging else ("鱼笼" if mode==3 else "钩深 %.1f m"%maxf(0.,-at.y))
		if fighting:
			marker.text="%.1f m · %s"%[duel.distance,duel.label]
		elif phase=="bite": marker.text="咬住！左键提竿"
		else: marker.text+=" · %.1f m"%r.cam.position.distance_to(at)
	meter.visible=charging or fighting
	meter.modulate=Color("ff6060") if fighting and (tension>.74 or tension<.24) else (Color("53faca") if fighting and duel.clean else Color.WHITE)
	meter.value=100.*(power if charging else tension)
	status.modulate=Color.WHITE
	if charging: status.text="力度 %d%% · "%roundi(power*100.)+("松开抛投" if castable else "换个落点")
	elif fighting:
		var hint="向左侧拉" if duel.side>0 else "向右侧拉"
		if duel.burst<=0.: hint="蓄力 · 准备卸力" if duel.warning>.45 else ("稳定收线" if duel.clean else "稳住")
		if tension>.68 or duel.roll!=0.: hint="松开卸力"
		elif tension<.30: hint="按住收线"
		if duel.stamina<=0.: hint="对准右键抄鱼" if duel.safe else "收近至 2 m"
		elif duel.capacity>0. and duel.capacity-duel.line_out<6.: hint="Shift 追鱼"
		if not r.cam.is_position_in_frustum(selected.model.position):
			var side=r.cam.to_local(selected.model.position)
			hint=("右转" if side.x>0. else "左转") if absf(side.x)>absf(side.y) or side.z>=0. else ("抬头" if side.y>0. else "低头")
		status.text="体力 %d%% · 张力 %d%% · %s"%[ceili(duel.stamina*100.),roundi(tension*100.),hint]
		r.tip.text=preload("res://preferences.gd").hints("滚轮调泄力 %d%%   余线 %.1f m   Shift 追鱼   左键收线   松开卸力   右键抄鱼   R 放生"%[drag,duel.capacity-duel.line_out])
	elif phase=="bite":
		status.text="左键提竿 · 咬口 %.1f 秒"%maxf(0.,(4. if selected.e.get("elite",false) else 3.)+level*.22-timer)
		status.modulate=Color("bdff94")
	elif phase=="trapped": status.text="已入笼 · 靠近左键收笼"
	elif phase=="wait": status.text=("正要进笼" if mode==3 else "试探中 · 先等一等") if selected else ("短抽" if twitch>0 else "收线" if holding else "左键慢收 · 右键短抽" if mode==2 else "等待入笼" if mode==3 else "等黑漂再提竿")
	elif phase=="fly": status.text="抛投中"
	else:
		var instruction=["","左键蓄力","左键甩投","左键放笼"][mode]
		if mode in [1,2] and not r.shop.state.outfit.get("trained",false): instruction="左键开始练习"
		status.text="%s · %s · %s · H 帮助"%[TYPES[mode],Kit.NAMES[5 if mode==2 else 4][bait],instruction]
