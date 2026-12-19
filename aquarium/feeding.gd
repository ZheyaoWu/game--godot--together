extends Node
const FOOD=[
	["溪谷日粮",30,4,"d7a04d","基础碎粒"],
	["绯丸小粒",60,8,"e97852","藻香贴片"],
	["彩澜薄片",120,14,"3bb4ab","彩色薄片"],
	["锦耀微珠",180,20,"8461bb","精选微粒"]]
const PORTIONS=60
const LOAD_STEP=18
const DECAY=30
var shop
var open=Button.new()
var warning=ConfirmationDialog.new()
var pending=-1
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
	shop.state.merge({"food":[0,0,0,0],"burden":0,"decay_at":0,"fed_day":0,"fed_count":0})

func _ready():
	shop.btn(shop.put(shop,open,320,90,236,46),"喂食",shop.show_page.bind(5))
	shop.put(shop,hud,0,0,470,42)
	hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_KEEP_SIZE)
	hud.position.y-=104
	shop.caption(hud,"",17,"fff6dd")
	hud.add_theme_stylebox_override("normal",shop.style("263732ee","bb964b"))
	hud.hide()
	shop.add_child(warning)
	warning.title="污染警报  ·  不可逆"
	warning.get_ok_button().text="确认承担后果"
	warning.get_cancel_button().text="取消投喂"
	warning.confirmed.connect(confirm_feed)
	shop.add_child(death_layer)
	death_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_layer.color=Color("55252c22")
	death_layer.z_index=30
	death_layer.hide()

func today():
	return int(shop.state.fed_count) if shop.state.fed_day==shop.game_day() else 0

func _process(_dt):
	var s=shop.state
	open.visible=shop.page<0 and not shop.viewing and shop.elapsed<0 and not shop.garden.editing and not shop.journal.shade.visible
	open.text="喂食 %d 次   ·   负担 %d%%"%[today(),s.burden]
	open.add_theme_color_override("font_color",Color("ac3128" if s.burden>=75 else "294731"))
	hud.visible=open.visible and Time.get_ticks_msec()<busy_until
	if shop.page==5: describe()
	if morsels: drift(minf(.08,_dt))

func recover(stamp):
	var s=shop.state
	if s.burden<=0: return
	while s.burden>0 and s.decay_at<=stamp:
		var event=s.decay_at
		s.burden-=1
		s.decay_at+=DECAY
		if multiplier(s.burden+1)!=multiplier(s.burden):
			shop.family.retime(event)

func cards(msg):
	for i in FOOD.size():
		var info=FOOD[i]
		var p=Panel.new()
		p.custom_minimum_size=Vector2(278,161)
		shop.grid.add_child(p)
		p.add_theme_stylebox_override("panel",shop.style("fff5de",info[3],16))
		for box in [[23,17,40,15,"384839"],[17,30,52,57,info[3]],[19,45,48,26,"fff6d7"],[24,34,4,9,"ffffff"]]:
			var part=shop.put(p,Panel.new(),box[0],box[1],box[2],box[3])
			part.add_theme_stylebox_override("panel",shop.style(box[4],box[4],6))
		shop.caption(shop.put(p,Label.new(),18,44,50,26),"★".repeat(i+1),11,"975424")
		shop.caption(shop.put(p,Label.new(),74,8,196,32),info[0]+"  ·  "+info[4],17)
		shop.caption(shop.put(p,Label.new(),74,39,196,56),"成长 / 孕期 +%d 秒\n剩余 %d 次"%[info[2],shop.state.food[i]],16)
		shop.btn(shop.put(p,Button.new(),10,105,143,43),"购买 %d 金币"%info[1],buy.bind(i))
		var b=shop.btn(shop.put(p,Button.new(),158,105,108,43),"投喂",feed.bind(i),true)
		b.disabled=shop.state.food[i]<1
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

func confirm_feed():
	var i=pending
	pending=-1
	if i>=0: feed(i,true)

func feed(i,confirmed=false):
	var s=shop.state
	if shop.page!=5 or shop.viewing or shop.elapsed>=0 or s.food[i]<1: return
	if not s.wet or shop.previews.is_empty() and s.fry.is_empty():
		shop.notice.text="请先注水并放入小鱼"
		return
	var stamp=shop.now()
	recover(stamp)
	var cost=0 if today()<2 else LOAD_STEP
	var fatal=s.burden+cost>=100
	if s.burden>=100:
		shop.notice.text="请先降低系统负担"
		return
	if fatal and not confirmed:
		pending=i
		warning.dialog_text="负担将达到 100%%，主缸内 %d 条鱼将永久阵亡。\n检疫缸、独立繁殖缸和育苗区不受波及。\n建议取消并使用活性炭。"%shop.residents().size()
		warning.popup_centered()
		return
	var old=s.duplicate(true)
	s.food[i]-=1
	s.meal=stamp
	s.fed_count=today()+1
	s.fed_day=shop.game_day()
	if not s.burden and cost: s.decay_at=stamp+DECAY
	s.burden=mini(100,s.burden+cost)
	shop.family.retime()
	var seconds=FOOD[i][2]
	for e in s.fry:
		for key in ["sub_at","until"]:
			if e[key]>stamp: e[key]=maxi(stamp,e[key]-seconds)
	for e in s.owned:
		if e.due>stamp: e.due=maxi(stamp,e.due-seconds)
	var lost=[]
	var keep={}
	if fatal:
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
		shop.notice.text=shop.family.error
		return
	if fatal:
		for pair in shop.family.pairs: pair.release_pair()
		shop.previews=keep
	shop.show_page(-1)
	if fatal: surface(lost)
	else: scatter(i)

func scatter(i):
	var s=shop.state
	hud.text="%s  ·  进度 +%d 秒  ·  剩余 %d 次  ·  负担 %d%%"%[FOOD[i][0],FOOD[i][2],s.food[i],s.burden]
	busy_until=Time.get_ticks_msec()+3700
	var water=shop.get_parent().water
	for j in [15,6,12,20][i]:
		var obj=MeshInstance3D.new()
		var shape
		if i==1:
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
		obj.mesh=shape
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(["b56527","80a544","f59846","de4121"][i]).lightened(randf_range(0.,.2))
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		obj.material_override=mat
		water.add_child(obj)
		obj.rotation.y=randf()*TAU
		obj.position=Vector3(randf_range(-2.62,2.62),3.38,randf_range(-.64,.64))
		morsels.append({"node":obj,"age":0.,"float":randf_range(2.,8.),"sink":[.39,.51,.21,.33][i],"rest":0.,"i":i,"seed":randf()*TAU})
	assign()

var morsels=[]
var timer=0.
func assign():
	for f in shop.residents():
		if f.courting or f.servicing or f.chewing>0 or is_instance_valid(f.meal_target): continue
		var best=INF
		for food in morsels:
			if food.rest>0 or food.node.position.y<.82: continue
			var dist=f.position.distance_squared_to(food.node.position)
			if dist<best:
				best=dist
				f.meal_target=food.node

func landing(p):
	var g=shop.garden
	var height=.28 if g.beds.has(g.cell(p)) else .18
	for obj in g.models:
		if not obj.visible: continue
		for m in obj.find_children("*","MeshInstance3D",true,false):
			if not m.is_visible_in_tree() or not m.mesh: continue
			var local=m.global_transform.affine_inverse()
			var hit=m.get_aabb().intersects_segment(local*Vector3(p.x,3.41,p.z),local*Vector3(p.x,0,p.z))
			if hit!=null: height=maxf(height,(m.global_transform*hit).y)
	return minf(3.32,height+.022)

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
			obj.rotation.z=wave*(.54 if food.i==2 else .11)
			obj.position.x+=dt*wave*.065
			if u<food.float: obj.position.y=3.38+.012*wave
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
		tween.tween_property(f,"position:y",3.39-.115*f.scale.x,4.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.parallel().tween_property(f,"position:x",clampf(f.position.x+.14*f.basis.x.normalized().x,-3.1,3.1),4.35)
		tween.tween_interval(1.1)
		tween.tween_callback(f.queue_free)
	get_tree().create_timer(7.5).timeout.connect(death_layer.hide)
