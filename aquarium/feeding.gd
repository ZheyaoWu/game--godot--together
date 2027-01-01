extends Node
const FOOD=[
	["溪谷日粮",30,4,"d7a04d","基础碎粒"],
	["绯丸小粒",60,8,"e97852","藻香贴片"],
	["彩澜薄片",120,14,"3bb4ab","彩色薄片"],
	["锦耀微珠",180,20,"8461bb","精选微粒"],
	["速鳞拓",165,18,"80539c","雷龙浮棒"]]
const PORTIONS=60
const LOAD_STEP=18
const DECAY=30
var shop
var open=Button.new()
var warning=ConfirmationDialog.new()
const COUNTS=[15,6,12,20,7]
var selected=-1
var mouse=Vector2.ZERO
var held=false
var next_drop=0.
var finished=false
var target=Vector3.ZERO
var camera=Camera3D.new()
var overlay=CanvasLayer.new()
var field=Control.new()
var hint=Label.new()
var bar=ProgressBar.new()
var pointer=Control.new()
var issue=""
var busy_until=0
var hud=Label.new()
var death_layer=ColorRect.new()

static func multiplier(value):
	if value>=75: return .25
	if value>=50: return .5
	if value>=25: return .75
	if value>0: return .9
	return 1.

func init(host):
	shop=host
	shop.state.merge({"sprinkles":[0,0,0,0],"food":[0,0,0,0],"burden":0,"decay_at":0,"fed_day":0,"fed_count":0})

	for k in ["food","sprinkles"]:
		while shop.state[k].size()<FOOD.size(): shop.state[k].append(0)

func _ready():
	shop.btn(shop.put(shop,open,320,90,236,46),"喂食",shop.show_page.bind(5))
	shop.put(shop,hud,0,0,470,42)
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_KEEP_SIZE)
	hud.position.y-=104
	shop.caption(hud,"",17,"fff6dd")
	hud.add_theme_stylebox_override("normal",shop.style("263732ee","bb964b"))
	hud.hide()
	shop.get_parent().add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.size=9.9
	camera.position=Vector3(0,11,6.4)
	camera.look_at(Vector3(0,2.66,0))
	add_child(overlay)
	overlay.layer=shop.layer+7
	overlay.hide()
	overlay.add_child(field)
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field.gui_input.connect(gesture)
	shop.put(field,pointer,0,0,1,1)
	pointer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pointer.draw.connect(func():
		pointer.draw_arc(Vector2.ZERO,17,0,TAU,48,Color("18423b99"),4,true)
		pointer.draw_arc(Vector2.ZERO,17,0,TAU,48,Color("fff9c7"),2,true)
		pointer.draw_circle(Vector2.ZERO,3,Color("fff9c7")))
	var ribbon=shop.put(field,Panel.new(),0,0,886,92)
	ribbon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_KEEP_SIZE)
	ribbon.position.y-=19
	ribbon.add_theme_stylebox_override("panel",shop.style("163e3cf7","88b8a4",20))
	shop.caption(shop.put(ribbon,hint,9,5,703,58),"",16,"fff3d9")
	shop.put(ribbon,bar,34,63,655,11)
	bar.show_percentage=false
	bar.size.y=12
	bar.add_theme_stylebox_override("fill",shop.style("f5c36a","ffdc90",5))
	shop.btn(shop.put(ribbon,Button.new(),715,20,149,50),"结束投喂",leave,true)
	overlay.add_child(warning)
	warning.title="污染警报  ·  不可逆"
	warning.get_ok_button().text="确认承担后果"
	warning.get_cancel_button().text="取消投喂"
	warning.confirmed.connect(confirm_feed)
	warning.canceled.connect(func(): held=false)
	shop.add_child(death_layer)
	death_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_layer.color=Color("55252c22")
	death_layer.z_index=30
	death_layer.hide()

func today():
	return portions_today(shop.state,shop.game_day())

var flush_in=0.
func flush_feed():
	if flush_in<=0.: return
	if shop.save_game(): flush_in=0.
	else:
		flush_in=1.
		issue="余量未能保存，正在重试"
		held=false

var check_in=0.

func scheduled_meal():
	var s=shop.state
	if not s.get("daily_feed",false) or not s.wet or today()!=0 or s.burden>=100: return
	if shop.walking or shop.preview or shop.viewing or shop.page>=0 or shop.elapsed>=0: return
	if selected>=0 or shop.garden.editing or shop.journal.shade.visible or shop.diary.shade.visible or not shop.visible: return
	if fmod(s.playtime,1200.)<120. or shop.residents().is_empty(): return
	if s.food[0]<1 or s.sprinkles.any(func(n): return n>0): return
	# Go through the same inventory, growth, day limit and save transaction as hand feeding.
	selected=0
	finished=false
	drop(Vector3(-3.78,surface_y(),-.8),false,true)
	selected=-1
	if today()!=1: return
	shop.gear.wheel.advance()
	hud.text="自动喂食 · 溪谷日粮 1 份 · 余 %d 份"%shop.state.food[0]
	busy_until=Time.get_ticks_msec()+4000

func _process(_dt):
	check_in-=_dt
	if check_in<=0.:
		check_in=3.
		scheduled_meal()
	if flush_in>0:
		if flush_in<=_dt: flush_feed()
		else: flush_in-=_dt
	var s=shop.state
	open.visible=shop.page<0 and not shop.viewing and shop.elapsed<0 and not shop.garden.editing and not shop.journal.shade.visible
	open.text=tr("喂食 %d 次   ·   负担 %d%%")%[today(),s.burden]
	open.add_theme_color_override("font_color",Color("ac3128" if s.burden>=75 else "294731"))
	hud.visible=open.visible and Time.get_ticks_msec()<busy_until
	if shop.page==5: describe()
	if selected>=0:
		if not held: mouse=field.get_local_mouse_position()
		var p=aim(mouse)
		pointer.visible=can_drop(p) and not warning.visible
		pointer.position=mouse
		if held and pointer.visible:
			next_drop-=_dt
			if next_drop<=0:
				drop(p)
				next_drop=2.6/COUNTS[selected]
		var count=int(s.sprinkles[selected])
		bar.max_value=COUNTS[selected]
		bar.value=COUNTS[selected]-count if count or finished else 0
		var detail="点按水面撒食，按住拖动连续撒。首次撒食扣一份，余量可续喂。"
		if count>0: detail="本份还可撒 %d 次，松开暂停，关闭后保留余量。"%count
		elif finished: detail="这一份已撒完。再次点击水面可确认下一份。" if s.food[selected]>0 else "本瓶已用完。"
		hint.text="%s    ·    %d / %d    ·    库存 %d 份    ·    今日 %d 次    ·    负担 %d%%\n%s"%[FOOD[selected][0],bar.value,bar.max_value,s.food[selected],today(),s.burden,issue if issue else detail]
	if morsels: drift(minf(.08,_dt))

func recover(stamp):
	recover_tank(shop.state,stamp,shop.family.retime)

static func recover_tank(s,stamp,retime):
	if s.burden<=0: return
	while s.burden>0 and s.decay_at<=stamp:
		var event=s.decay_at
		s.burden-=1
		s.decay_at+=DECAY
		if multiplier(s.burden+1)!=multiplier(s.burden):
			retime.call(event)

func cards(msg):
	for i in FOOD.size():
		var info=FOOD[i]
		var p=Panel.new()
		p.custom_minimum_size=Vector2(278,161)
		shop.grid.add_child(p)
		p.add_theme_stylebox_override("panel",shop.style("fff5de",info[3],16))
		for box in [] if i==4 else [[23,17,40,15,"384839"],[17,30,52,57,info[3]],[19,45,48,26,"fff6d7"],[24,34,4,9,"ffffff"]]:
			var part=shop.put(p,Panel.new(),box[0],box[1],box[2],box[3])
			part.add_theme_stylebox_override("panel",shop.style(box[4],box[4],6))
		if i==4: preload("res://lid.gd").jar(p)
		else: shop.caption(shop.put(p,Label.new(),18,44,50,26),"★".repeat(i+1),11,"975424")
		shop.caption(shop.put(p,Label.new(),74,8,196,32),info[0]+"  ·  "+info[4],17)
		shop.caption(shop.put(p,Label.new(),74,39,196,56),"成长 / 孕期 +%d 秒\n剩余 %d 次"%[info[2],shop.state.food[i]],16)
		shop.btn(shop.put(p,Button.new(),10,105,143,43),tr("购买 %d 金币")%info[1],buy.bind(i))
		var b=shop.btn(shop.put(p,Button.new(),158,105,108,43),"续喂" if shop.state.sprinkles[i]>0 else "投喂",feed.bind(i),true)
		b.disabled=shop.state.food[i]<1 and shop.state.sprinkles[i]<=0
	for note in ["每瓶 60 次  ·  全缸投喂\n推进育苗与已有孕期\n每天前两次不增加负担\n之后每次增加 18 点\n活性炭可立即减 30 点","负担  /  成长与繁育减速\n1 – 24     减慢 10%\n25 – 49     减慢 25%\n50 – 74     减慢 50%\n75 以上     减慢 75%"]:
		var label=Label.new()
		label.custom_minimum_size=Vector2(278,161)
		shop.grid.add_child(label)
		label.add_theme_stylebox_override("normal",shop.style("f0f4dc","92aa72",16))
		shop.caption(label,note,16)
	shop.notice.text=msg
	describe()

func describe():
	var s=shop.state
	var cost=0 if today()<2 else LOAD_STEP
	shop.hint.text="金币 %d   ·   今日 %d 次   ·   系统负担 %d%%   ·   下次 +%d   ·   成长与繁育 ×%.2f"%[s.coins,today(),s.burden,cost,s.fish_rate]
	if s.burden>=100:
		shop.notice.text="请先降低系统负担"
	elif s.burden+cost>=100:
		shop.notice.text="危险！再次投喂会使主缸全部鱼永久阵亡。请先用活性炭或等待恢复。"
	elif shop.notice.text=="" or shop.notice.text.begins_with("危险！"):
		shop.notice.text="每日前两次不增负担，之后每次 +18。每 30 秒减 1，达到 100% 主缸鱼全部阵亡。"

func buy(i):
	var s=shop.state
	if s.coins<FOOD[i][1]:
		shop.notice.text="金币不足"
		return
	var old=s.duplicate(true)
	s.coins-=FOOD[i][1]
	s.food[i]+=PORTIONS
	if shop.family.persist(old): shop.show_page(5,"已购入 "+FOOD[i][0]+" × 60 次")
	else: shop.notice.text=shop.family.error

func feed(i):
	var s=shop.state
	if shop.page!=5 or shop.viewing or shop.elapsed>=0 or (s.food[i]<1 and s.sprinkles[i]<=0): return
	if not s.wet or shop.previews.is_empty() and s.fry.is_empty():
		shop.notice.text="请先注水并放入小鱼"
		return
	if s.burden>=100:
		shop.notice.text="请先降低系统负担"
		return
	selected=i
	finished=false
	issue=""
	shop.show_page(-1)
	shop.hide()
	overlay.show()
	camera.make_current()

func leave():
	flush_feed()
	held=false
	selected=-1
	overlay.hide()
	shop.get_parent().get_child(0).make_current()
	shop.show()
	shop.refresh()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: held=false

func _input(event):
	if selected<0: return
	if event is InputEventMouseMotion:
		mouse=event.position
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT): held=false
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		held=false
	if not warning.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()

func surface_y():
	return shop.get_parent().surface[1].position.y

func aim(screen):
	return Plane(Vector3.UP,surface_y()).intersects_ray(camera.project_ray_origin(screen),camera.project_ray_normal(screen))

func can_drop(p):
	return absf(p.x)<4.07 and absf(p.z)<1.39

func gesture(event):
	if selected<0 or warning.visible or not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	held=false
	if not event.pressed: return
	var p=aim(event.position)
	if not can_drop(p): return
	mouse=event.position
	held=true
	next_drop=.32
	drop(p)

func confirm_feed():
	if selected>=0: drop(target,true)

static func portions_today(s,day):
	return int(s.fed_count) if s.fed_day==day else 0

static func serve(s,inventory,i,stamp,day,cost,retime):
	inventory.food[i]-=1
	s.meal=stamp
	s.fed_count=portions_today(s,day)+1
	s.fed_day=day
	if not s.burden and cost: s.decay_at=stamp+DECAY
	s.burden=mini(100,s.burden+cost)
	retime.call()
	var seconds=FOOD[i][2]
	for e in inventory.fry:
		for key in ["sub_at","until"]:
			if e[key]>stamp: e[key]=maxi(stamp,e[key]-seconds)
	for e in s.owned:
		if e.due>stamp: e.due=maxi(stamp,e.due-seconds)

func drop(p,confirmed=false,automatic=false):
	var i=selected
	var s=shop.state
	issue=""
	if i<0 or not can_drop(p): return
	if s.sprinkles[i]>0:
		s.sprinkles[i]-=1
		scatter(i,p)
		flush_in=.4
		return
	if s.food[i]<1 or s.burden>=100:
		issue="没有可用鱼食或负担已满，请先结束投喂。"
		held=false
		return
	var stamp=shop.now()
	recover(stamp)
	var cost=0 if today()<2 else LOAD_STEP
	var fatal=s.burden+cost>=100
	if not confirmed and (finished or fatal):
		held=false
		target=p
		warning.title="污染警报  ·  不可逆" if fatal else "再喂一份？"
		warning.get_ok_button().text="确认承担后果" if fatal else "确认投喂"
		warning.dialog_text="将使用一份%s，系统负担 +%d。"%[FOOD[i][0],cost]
		if fatal: warning.dialog_text+="\n负担将达到 100%%，主缸内 %d 条鱼将永久阵亡。\n建议取消并使用活性炭。"%shop.residents().size()
		warning.reset_size()
		warning.popup_centered()
		return
	var old=s.duplicate(true)
	if automatic: s.feed_slot=(int(s.get("feed_slot",0))+1)%28
	s.sprinkles[i]=0 if fatal or automatic else COUNTS[i]-1
	serve(s,s,i,stamp,shop.game_day(),cost,shop.family.retime)
	var lost=[]
	var keep={}
	if fatal:
		if s.clutch.get("main",false): s.clutch={}
		var kept=[]
		for index in s.owned.size():
			var e=s.owned[index]
			if e.inside and e.uid not in s.suite:
				lost.append(shop.previews[index])
				s.book[e.uid].lost=true
			else:
				if e.inside: keep[kept.size()]=shop.previews[index]
				kept.append(e)
		s.owned=kept
	if not shop.family.persist(old):
		issue=shop.family.error
		held=false
		return
	if fatal:
		for pair in shop.family.pairs: pair.release_pair()
		shop.previews=keep
	if fatal:
		leave()
		surface(lost)
	elif automatic:
		for j in 4: scatter(i,p)
	else: scatter(i,p)

func scatter(i,p):
	finished=shop.state.sprinkles[i]==0
	if finished: held=false
	var n=[6,3,5,7,4][i]
	var start=randf()*TAU
	for j in n:
		var a=start+j*2.4
		var offset=Vector3(cos(a),0.,sin(a))*.42*sqrt(float(j)/n)
		make_piece(i,(p+offset).clamp(Vector3(-4.04,surface_y(),-1.36),Vector3(4.04,surface_y(),1.36)),j)
	assign()

var shapes={}
func make_piece(i,p,j):
	var water=shop.get_parent().water
	var obj=MeshInstance3D.new()
	var shape
	if shapes.has(i): shape=shapes[i]
	elif i==4:
		shape=CylinderMesh.new()
		shape.top_radius=.034
		shape.bottom_radius=.037
		shape.height=.107
		shape.radial_segments=12
	elif i==1:
		shape=CylinderMesh.new()
		shape.top_radius=.094
		shape.bottom_radius=.104
		shape.height=.037
		shape.radial_segments=16
	elif i==2:
		shape=PrismMesh.new()
		shape.size=Vector3(.14,.019,.09)
		shape.left_to_right=randf_range(.13,.87)
	else:
		shape=SphereMesh.new()
		shape.radial_segments=8
		shape.rings=4
		shape.radius=.035 if i==0 else .023
		shape.height=.058 if i==0 else .048
	shapes[i]=shape
	obj.mesh=shape
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(["b56527","80a544","f59846","de4121","af742e"][i]).lightened(randf_range(0.,.2))
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority=5
	mat.emission_enabled=true
	mat.emission=mat.albedo_color
	mat.emission_energy_multiplier=.16
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	obj.material_override=mat
	water.add_child(obj)
	obj.rotation.y=randf()*TAU
	obj.position=p+Vector3.UP*.32
	morsels.append({"node":obj,"age":-j*.012,"ring":j==0,"float":13. if i==4 else randf_range(2.,8.),"sink":[.39,.51,.21,.33,.14][i],"rest":0.,"i":i,"seed":randf()*TAU})

var morsels=[]
var timer=0.
func assign():
	var crowd={}
	var residents=shop.residents()
	for f in residents:
		if is_instance_valid(f.meal_target): crowd[f.meal_target]=crowd.get(f.meal_target,0)+1
	for f in residents:
		if f.spawning or f.courting or f.servicing or f.chewing>0 or is_instance_valid(f.meal_target): continue
		var best=INF
		for food in morsels:
			if food.rest>0 or food.node.position.y<.82: continue
			var dist=f.position.distance_squared_to(food.node.position)+crowd.get(food.node,0)*.86
			if dist<best:
				best=dist
				f.meal_target=food.node
		if is_instance_valid(f.meal_target): crowd[f.meal_target]=crowd.get(f.meal_target,0)+1

func landing(p):
	var g=shop.garden
	var height=maxf(.18,g.height_at(p)+.01)
	for obj in g.models:
		if not obj.visible: continue
		for m in obj.find_children("*","MeshInstance3D",true,false):
			if not m.is_visible_in_tree() or not m.mesh: continue
			var local=m.global_transform.affine_inverse()
			var hit=m.get_aabb().intersects_segment(local*Vector3(p.x,surface_y()-.01,p.z),local*Vector3(p.x,0,p.z))
			if hit!=null: height=maxf(height,(m.global_transform*hit).y)
	return minf(surface_y()-.1,height+.022)

func ripple(obj):
	var ring=MeshInstance3D.new()
	var torus=TorusMesh.new()
	torus.inner_radius=.062
	torus.outer_radius=.072
	torus.rings=24
	torus.ring_segments=6
	ring.mesh=torus
	var tint=StandardMaterial3D.new()
	tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color=Color(.8,1.,.96,.72)
	tint.render_priority=5
	ring.material_override=tint
	obj.get_parent().add_child(ring)
	ring.position=Vector3(obj.position.x,surface_y()+.026,obj.position.z)
	var tween=ring.create_tween()
	tween.tween_property(ring,"scale",Vector3(4.,1.,4.),.48)
	tween.parallel().tween_property(tint,"albedo_color:a",0.,.48)
	tween.tween_callback(ring.queue_free)

func drift(dt):
	timer-=dt
	if timer<=0:
		timer=.17
		assign()
	var fish=shop.residents()
	for food in morsels.duplicate():
		var obj=food.node
		food.age+=dt
		var u=food.age
		var wave=sin(u*3.+food.seed)
		var gone=false
		if shop.elapsed>=0 or shop.feeding.death_layer.visible: gone=true
		elif food.rest>0:
			food.rest+=dt
			obj.material_override.albedo_color.a=1.-smoothstep(3.,4.,food.rest)
			gone=food.rest>=4.
		else:
			obj.rotation.z=1.45+wave*.23 if food.i==4 else wave*(.54 if food.i==2 else .11)
			obj.position.x=clampf(obj.position.x+dt*wave*.065,-4.08,4.08)
			if food.ring and u>=.22 and u-dt<.22: ripple(obj)
			if u<.22: obj.position.y=3.74-(3.741-surface_y())*pow(maxf(0.,u)/.22,2)
			elif u<food.float: obj.position.y=surface_y()-.001+.012*wave
			else:
				obj.position.y-=dt*food.sink*(1.+.22*wave)
				if not food.has("floor") or food.check<=u:
					food.floor=landing(obj.position)
					food.check=u+.26
				if obj.position.y<=food.floor:
					obj.position.y=food.floor
					food.rest=.001
			for f in fish:
				if f.meal_target!=obj: continue
				if f.courting or f.servicing or obj.position.y<.78:
					f.meal_target=null
				elif f.mouth().distance_to(obj.position)<.085+.064*f.scale.x:
					f.chewing=.68
					if f.has_method("gulp"):
						f.gulp(food.i==4)
						if obj.position.y>surface_y()-.15:
							preload("res://lid.gd").splash(obj.get_parent(),obj.position)
							ripple(obj)
					gone=true
					break
		if gone:
			for f in fish:
				if f.meal_target==obj: f.meal_target=null
			morsels.erase(food)
			obj.queue_free()

func surface(lost):
	hud.text="污染超限  ·  主缸 %d 条鱼阵亡  ·  请先净化"%lost.size()
	busy_until=Time.get_ticks_msec()+9000
	death_layer.show()
	for f in lost:
		f.set_process(false)
		f.courting=false
		for skin in f.skins: skin.set_shader_parameter("power",0.)
		var tween=f.create_tween()
		tween.tween_interval(randf_range(0.,.48))
		# Roll around the fish's local head axis, preserving pitch and heading.
		var start=f.quaternion
		var roll=Quaternion(Vector3.RIGHT,randf_range(1.46,1.65)*(1 if randf()>.5 else -1))
		tween.tween_property(f,"quaternion",start*roll,randf_range(1.2,1.55)).set_trans(Tween.TRANS_SINE)
		tween.tween_property(f,"position:y",surface_y()-.03-.115*f.scale.x,4.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.parallel().tween_property(f,"position:x",clampf(f.position.x+.14*f.basis.x.normalized().x,-3.1,3.1),4.35)
		tween.tween_interval(1.1)
		tween.tween_callback(f.queue_free)
	get_tree().create_timer(7.5).timeout.connect(death_layer.hide)
