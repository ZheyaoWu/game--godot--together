extends CanvasLayer

var shop
var camera:Camera3D
var home:Transform3D
var straight:Transform3D
var orbiting=false
var azimuth=0.
var elevation=0.
var base_fov:float
var enter=Button.new()
var bar=HBoxContainer.new()
var picker=OptionButton.new()
var ratio_label=Label.new()
var observing=false
var focus_id=-1
var zoom=1.0
var limit=1.0
var center=Vector2.ZERO
var dragging=false
var start=Vector2.ZERO
var origin=Vector2.ZERO

func _ready():
	camera=get_parent().get_child(0)
	home=camera.transform
	straight=home
	elevation=atan2(2.78,12.)
	base_fov=camera.fov
	layer=shop.layer+1
	add_child(enter)
	enter.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	enter.offset_left=-264
	enter.offset_right=-118
	enter.offset_top=-80
	enter.offset_bottom=-26
	shop.btn(enter,"沉浸观察",begin,true)
	enter.hide()
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left=-415
	bar.offset_right=415
	bar.offset_top=-72
	bar.offset_bottom=-22
	bar.alignment=BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation",8)
	bar.add_child(ratio_label)
	ratio_label.add_theme_stylebox_override("normal",shop.style("22443eef","86ac85"))
	shop.caption(ratio_label,"",15,"fff6dd")
	bar.add_child(picker)
	picker.custom_minimum_size.x=193
	picker.item_selected.connect(pick)
	shop.paint(picker,true)
	for item in [["−",adjust.bind(-.25)],["＋",adjust.bind(.25)],["退出  Esc",leave]]:
		var b=shop.btn(Button.new(),item[0],item[1])
		b.custom_minimum_size.x=55 if item[0].length()==1 else 114
		bar.add_child(b)
	bar.hide()

func available():
	return shop.feeding.selected<0 and not shop.feeding.death_layer.visible and not shop.journal.shade.visible and shop.state.tier>0 and shop.state.wet and not shop.viewing and shop.page<0 and shop.elapsed<0 and not shop.garden.editing

func begin():
	if not available(): return
	observing=true
	shop.hide()
	enter.hide()
	bar.show()
	picker.clear()
	picker.add_item("自由观察",0)
	for id in shop.previews:
		var e=shop.state.owned[id]
		if e.uid in shop.state.suite: continue
		picker.add_item(shop.family.label(e.uid)+" · "+shop.family.TRAITS[int(e.nature)],id+1)
	pick(0)
	limit=shop.gear.LENGTH[int(shop.state.tier)]/20.0
	center=Vector2.ZERO
	zoom=limit
	frame()

func leave():
	observing=false
	dragging=false
	bar.hide()
	shop.show()
	camera.transform=home
	camera.fov=base_fov

func pick(index):
	focus_id=picker.get_item_id(index)-1
	picker.select(index)

func adjust(step):
	zoom=clampf(zoom+step,1.0,limit)
	frame()

func offset_of(fish):
	var local=home.affine_inverse()*fish.global_position
	return Vector2(local.x,local.y)

func frame():
	# Translate in the camera plane so panning preserves apparent size.
	camera.fov=rad_to_deg(2*atan(tan(deg_to_rad(base_fov)*.5)/zoom))
	center=center.clamp(Vector2(-3.55,-1.62),Vector2(3.55,1.88))
	camera.transform=home.translated_local(Vector3(center.x,center.y,0))
	ratio_label.text=" %.2f×   ·   拖动平移   ·   点鱼跟随   ·   滚轮缩放 "%zoom

func _process(dt):
	enter.visible=not observing and available()
	if not observing: return
	if not available():
		leave()
		return
	if focus_id>=0:
		var fish=shop.previews.get(focus_id)
		if not is_instance_valid(fish):
			pick(0)
			return
		center=center.lerp(offset_of(fish),1-exp(-8*dt))
		frame()
		var state=fish.activity
		if state=="": state="贴底巡游" if fish.get("goby")==true else ("结伴巡游" if "kind" in fish else "自在巡游")
		if fish.has_method("notice_player") and fish.activity=="": state=fish.station
		if fish.get("latch"): state=fish.grazing
		elif fish.courting: state="求偶中"
		elif fish.spawning: state=fish.activity
		elif fish.cover: state="水草间躲藏"
		elif fish.rock_no>=0 and state in ["回到岩边","守石","巡领地","驱赶同类","夜间休息"]: state+=" · "+str(fish.rock_no+1)+" 号石"
		elif not fish.bypass.is_zero_approx() and state!="夜间休息": state="绕行中"
		elif fish.servicing: state="观察水流" if fish.inspect else "躲避水流"
		elif is_instance_valid(fish.meal_target): state="抢食中"
		elif fish.food_watch>0. and fish.watch_wait<=0.: state="等在水面"
		elif fish.activity=="啄食": state="轻啄" if fish.chewing>.01 else "寻找附着物"
		elif is_instance_valid(fish.partner) and fish.activity in ["追逐","领跑"]:
			var slot=shop.previews.find_key(fish.partner)
			if slot!=null: state="与 #"+shop.state.owned[slot].uid+" 嬉游 · "+state
		ratio_label.text=" %.2f×   /   随游笔记   ·   %s "%[zoom,state]

func can_orbit():
	return not observing and shop.tank_list!=null and shop.visible and not shop.walking and not shop.viewing and shop.page<0 and not shop.garden.editing and shop.feeding.selected<0 and shop.elapsed<0 and camera.current and not shop.journal.shade.visible and not shop.diary.shade.visible and not shop.feeding.death_layer.visible and not shop.tank_list.visible

func rotate_view(delta):
	azimuth=clampf(azimuth-delta.x*.0055,-1.19,1.19)
	elevation=clampf(elevation+delta.y*.005,.016,1.19)
	var aim=Vector3(0,1.7,0)
	var radius=straight.origin.distance_to(aim)
	camera.position=aim+Vector3(0,0,radius).rotated(Vector3.RIGHT,-elevation).rotated(Vector3.UP,azimuth)
	camera.look_at(aim)
	home=camera.transform

func _input(event):
	if orbiting:
		if (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed) or not can_orbit():
			orbiting=false
		elif event is InputEventMouseMotion:
			if event.button_mask&MOUSE_BUTTON_MASK_RIGHT:
				rotate_view(event.relative)
				get_viewport().set_input_as_handled()
			else: orbiting=false
	if not observing: return
	if event.is_action_pressed("ui_cancel"):
		if picker.get_popup().visible: return
		leave()
		get_viewport().set_input_as_handled()
	elif dragging and event is InputEventMouseMotion:
		var delta=event.position-start
		if delta.length()>4:
			pick(0)
			var unit=24.3*tan(deg_to_rad(camera.fov)*.5)/get_viewport().get_visible_rect().size.y
			center=origin+Vector2(-delta.x,delta.y)*unit
			frame()
	elif dragging and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		dragging=false
		if event.position.distance_to(start)>4: return
		var nearest=36.0
		var index=0
		for id in shop.previews:
			var fish=shop.previews[id]
			if not fish.visible: continue
			var head=camera.unproject_position(fish.to_global(Vector3(.52,0,0)))
			var tail=camera.unproject_position(fish.to_global(Vector3(-.8 if fish.female else -1.06,0,0)))
			var d=Geometry2D.get_closest_point_to_segment(event.position,head,tail).distance_to(event.position)
			if d<nearest:
				nearest=d
				index=picker.get_item_index(id+1)
		pick(index)

func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and can_orbit():
		orbiting=not event.double_click
		if event.double_click:
			azimuth=0.
			elevation=atan2(2.78,12.)
			home=straight
			camera.transform=home
		get_viewport().set_input_as_handled()
		return
	if not observing or not event is InputEventMouseButton or not event.pressed: return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			dragging=true
			start=event.position
			origin=center
		MOUSE_BUTTON_WHEEL_UP: adjust(.25)
		MOUSE_BUTTON_WHEEL_DOWN: adjust(-.25)
		MOUSE_BUTTON_RIGHT: pick(0)
