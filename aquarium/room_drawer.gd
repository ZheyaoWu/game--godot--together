extends "res://pond_bar.gd"

const Prefs=preload("res://preferences.gd")
const KEYS=[KEY_F,KEY_G,KEY_J,KEY_N,KEY_L,KEY_R,KEY_C,KEY_M,KEY_F10,KEY_V,KEY_U,KEY_I,KEY_O,KEY_B,KEY_H]
var keys=[]
var keys_used=[]
var key_labels=[]
var near_window
var manage_here=Button.new()
var hint_key=KEY_F1
var hint_off=false
var return_to_look=false
var window_fade=0.

func setup(host):
	room=host
	prepare(room.shop)
	retire([room.label,room.row,room.shortcuts,room.climate.tab,room.meter.tab])
	near_window=words(self,"",0,0,520,34,17,"ffffff")
	near_window.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	near_window.position=Vector2((size.x-520.)*.5,size.y-117.)
	resized.connect(func(): near_window.position=Vector2((size.x-520.)*.5,size.y-117.))
	outline(near_window)
	near_window.hide()
	shop.btn(manage_here,"",func(): go("ward_list" if area()==2 else "fry_list"),true)
	add_child(manage_here)
	manage_here.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	manage_here.offset_left=-158
	manage_here.offset_right=158
	manage_here.offset_top=-119
	manage_here.offset_bottom=-73
	manage_here.focus_mode=Control.FOCUS_NONE
	manage_here.hide()
	hint_off=get_node("/root/Preferences").option("window_hint_off",false)
	make_page()

func make_page():
	context=area()
	room.set_meta("panel_focus",room.focus)
	var home=["back","回主缸",room.back]
	var tank=["tank","管理选中缸",room.manage]
	var yard=["yard","回屋" if context==1 else "去小院",room.enter_yard]
	var ward=["health","检疫池" if context==2 else "检疫室",room.visit_ward]
	var fry=["fry","育苗区" if context==3 else "育苗室",room.visit_nursery]
	var light=["light","温控与灯光",room.climate.tab]
	var power=["power","用电账单",room.meter.tab]
	var paint=["brush","装潢",room.salon.open]
	var window=["window","管理鱼池" if context==1 else ("关窗" if room.opened else "开窗"),room.toggle_window]
	var drape=["drape","开帘" if room.shop.state.quiet_view else "静赏合帘",room.drapes.toggle]
	var settings=["gear","设置",get_node("/root/Preferences").toggle]
	var vista=["vista","窗景",go.bind("views")]
	var store=["bag","商店",go.bind("store")]
	var study=["steps","二楼书房",room.visit_study]
	var tanks=["选缸观赏"]
	if room.river: tanks.append(["tank","洄游巨缸",room.river.open])
	for tier in shop.state.order:
		tanks.append(["fish","%d cm"%shop.gear.LENGTH[tier],room.look.bind(tier)])
	rebuild([["空间",tank,yard,ward,fry,window,light,power,paint],["房间",vista,study,drape,["sofa","布置",room.editor.begin],["eye","全景",room.overview],["orbit","环绕 / 行走",room.toggle],settings],tanks,["主缸快捷入口",home,["bag","商店",go.bind("store")],["box","仓库",go.bind("warehouse")],["map","寻鱼之旅",go.bind("field")]]], [tank,yard,ward,fry,light,window,paint,["map","寻鱼之旅",go.bind("field")],settings,drape,store,vista,study],["选择鱼缸",expand])
	var primary=[{0:tank[1],9:drape[1]},{5:window[1],1:yard[1]},{2:ward[1],0:tank[1]},{3:fry[1],0:tank[1]}]
	primary[context][10]="商店"
	primary[context][11]="窗景"
	caption_actions(primary[context])
	install_keys()

func go(target):
	room.destination=target
	room.back()

func area():
	if not room.orbit and room.feet.x< -11.: return 1
	if room.in_nursery(): return 3
	if not room.orbit and room.feet.z>room.back_z(): return 2
	return 0

func invoke(cb):
	super.invoke(cb)
	if room.opened!=room.get_meta("previous_window",false):
		room.set_meta("previous_window",room.opened)
		context=-1

func _process(dt):
	if not room or not room.built: return
	visible=not (room.river and room.river.active) and not room.editor.visible and not room.salon.panel.visible and not room.leaving and not room.locked
	if not visible:
		if menu.visible: dismiss()
		return
	if (context!=area() or room.focus!=room.get_meta("panel_focus")) and not menu.visible: make_page()
	if keys_used!=Prefs.keys.values(): install_keys()
	manage_here.visible=context in [2,3] and not menu.visible and not closed
	if manage_here.visible:
		var key=OS.get_keycode_string(keys[context])
		manage_here.text="%s  ·  %s     |    Alt 点击批量管理"%[key,"管理检疫" if context==2 else "管理育苗"]
	elif context==0 and not room.orbit and not menu.visible and not closed:
		var stairs=room.suite
		if room.feet.y>20. or Vector2(room.feet.x-stairs.right+6.,room.feet.z-stairs.first).length()<9.:
			near_window.text="双击图鉴左右两侧切换雌雄 / 品系    ·    %s 回楼下"%OS.get_keycode_string(keys[12]) if room.feet.y>20. else "沿亮灯踏步上楼    ·    %s 直达二楼书房"%OS.get_keycode_string(keys[12])
	var aiming=room.following and not room.orbit and not menu.visible and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	for lab in key_labels: lab.visible=aiming
	# The bench keeps the player further from the window along its centre.
	var facing=room.cam.global_basis.z.z>.68
	var nearby=not room.orbit and area()==0 and not menu.visible and not closed
	nearby=nearby and (room.feet.z< -1.65 or (facing and room.feet.z<5.6))
	window_fade=move_toward(window_fade,1. if nearby and not hint_off else 0.,dt*3.)
	near_window.visible=window_fade>0.
	if near_window.visible:
		near_window.text=OS.get_keycode_string(keys[5])+("   关窗" if room.opened else "   开窗")+"   ·   "+OS.get_keycode_string(keys[9])+("   开帘" if room.shop.state.quiet_view else "   静赏合帘")+"     ·     "+OS.get_keycode_string(hint_key)+"   隐藏提示"
		near_window.modulate.a=window_fade*(.76+.24*cos(Time.get_ticks_msec()*.0029))
	if context==0 and not room.orbit and not menu.visible and not closed and (room.feet.y>20. or Vector2(room.feet.x-room.suite.right+6.,room.feet.z-room.suite.first).length()<9.):
		near_window.show()
		near_window.modulate.a=1.
	if room.river and not menu.visible and area()==0 and room.river.hit(room.cam.position,-room.cam.basis.z,38.):
		near_window.show()
		near_window.modulate.a=1.
		near_window.text="双击玻璃    ·    洄游巨缸    /    造景与放鱼"
	ticker-=dt
	if ticker<=0.:
		refresh_status()
		ticker=.18

func outline(label):
	var bold=FontVariation.new()
	bold.base_font=label.get_theme_font("font")
	bold.variation_embolden=.58
	label.add_theme_font_override("font",bold)
	label.add_theme_constant_override("outline_size",4)
	label.add_theme_color_override("font_outline_color",Color("092823d6"))

func install_keys():
	for label in key_labels:
		if is_instance_valid(label): label.queue_free()
	key_labels.clear()
	keys_used=Prefs.keys.values()
	keys=KEYS.duplicate()
	hint_key=KEY_F1
	while hint_key in keys_used or hint_key==KEY_F10: hint_key+=1
	var spare=hint_key+1
	for i in keys.size():
		if keys[i] in keys_used and keys[i]!=KEY_F10:
			while spare in keys_used or spare==KEY_F10: spare+=1
			keys[i]=spare
			spare+=1
		var b=bar.get_child(i)
		var label=words(b,OS.get_keycode_string(keys[i]),0,41,b.size.x,20,13,"f6fff5")
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		outline(label)
		key_labels.append(label)
	var desk=words(tab,"T",6,40,40,20,13,"f6fff5")
	desk.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	outline(desk)
	key_labels.append(desk)
	hint.position.x=65

func expand():
	if not menu.visible and room.following:
		return_to_look=true
		room.follow(false)
	super.expand()

func dismiss():
	super.dismiss()
	if return_to_look and not room.leaving and not room.orbit and not room.editor.visible:
		room.follow(true)
	return_to_look=false

func shortcut(event):
	if not event.pressed or event.echo or event.alt_pressed or event.meta_pressed or event.ctrl_pressed: return false
	var code=event.keycode
	if menu.visible:
		if code in [KEY_B,KEY_T]:
			dismiss()
			return true
		return false
	if code==hint_key and not room.orbit:
		hint_off=not hint_off
		get_node("/root/Preferences").save("window_hint_off",hint_off)
		return true
	if code==KEY_T:
		expand()
		return true
	var index=keys.find(code)
	if index==-1 or code==KEY_F10: return false # Global preferences handles F10.
	var button=bar.get_child(index)
	if not button.disabled: button.pressed.emit()
	return true
