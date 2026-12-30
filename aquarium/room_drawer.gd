extends "res://pond_bar.gd"

func setup(host):
	room=host
	prepare(room.shop)
	retire([room.label,room.row,room.shortcuts,room.climate.tab,room.meter.tab])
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
	var settings=["gear","设置",get_node("/root/Preferences").toggle]
	var tanks=["选缸观赏"]
	for tier in shop.state.order:
		tanks.append(["fish","%d cm"%shop.gear.LENGTH[tier],room.look.bind(tier)])
	rebuild([["空间",tank,yard,ward,fry,window,light,power,paint],["房间",["sofa","布置",room.editor.begin],["eye","全景",room.overview],["orbit","环绕 / 行走",room.toggle],settings],tanks,["主缸快捷入口",home,["bag","商店",go.bind("store")],["box","仓库",go.bind("warehouse")],["map","寻鱼之旅",go.bind("field")]]], [tank,yard,ward,fry,light,window,paint,settings],["选择鱼缸",expand])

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
	visible=not room.editor.visible and not room.salon.panel.visible and not room.leaving and not room.locked
	if not visible:
		if menu.visible: dismiss()
		return
	if (context!=area() or room.focus!=room.get_meta("panel_focus")) and not menu.visible: make_page()
	ticker-=dt
	if ticker<=0.:
		refresh_status()
		ticker=.18
