extends Control

const Sill=preload("res://sill.gd")
const Bar=preload("res://pond_bar.gd")
var shop
var draft
var side=0
var panel=Panel.new()
var groups={}
var percent
var message
var from_store=false

func button(title,x,y,w,action):
	var b=shop.put(panel,Button.new(),x,y,w,32)
	b.text=title
	b.add_theme_font_size_override("font_size",15)
	b.add_theme_stylebox_override("hover",Bar.surface("417868",10,"8ecbbb"))
	b.add_theme_stylebox_override("pressed",Bar.surface("25473f",10,"abe4ce"))
	for state in ["font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,Color("fff7de"))
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(action)
	mark(b,false)
	return b

func mark(b,on):
	b.add_theme_stylebox_override("normal",Bar.surface("c5ee9c" if on else "275049",10,"d5ffbd" if on else "46766c"))
	b.add_theme_color_override("font_color",Color("15382a" if on else "e4f3e5"))

func strip(key,names,x,y,width):
	groups[key]=[]
	for i in names.size():
		var b=button(names[i],x+i*(width+5),y,width,pick.bind(key,i))
		if key=="glaze":
			var dot=shop.put(b,Panel.new(),8,10,12,12)
			dot.add_theme_stylebox_override("panel",Bar.surface(Sill.CLAY[i],6,"ffffff70"))
			dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
			b.text="   "+b.text
		groups[key].append(b)

func open(host):
	shop=host
	from_store=shop.page==7
	draft=Sill.options(shop.state.get("sill",{}))
	shop.page=7
	shop.modal.hide()
	shop.hud.hide()
	shop.icons.hide()
	shop.refresh()
	shop.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left=-436
	panel.offset_right=436
	panel.offset_top=-157
	panel.offset_bottom=-12
	panel.add_theme_stylebox_override("panel",Bar.surface("10352ff7",21,"8bc2aa",7))
	shop.caption(shop.put(panel,Label.new(),12,11,101,32),"缸边盆栽",19,"ffe2a6")
	strip("side",["左盆","右盆"],123,11,78)
	message=shop.caption(shop.put(panel,Label.new(),298,11,313,32),"当前鱼缸  ·  实时预览",14,"add1bf")
	button("重置",624,11,68,reset)
	button("取消",699,11,68,close.bind(false))
	mark(button("保存",774,11,82,close.bind(true)),true)
	shop.caption(shop.put(panel,Label.new(),8,56,72,32),"植株",15,"add1bf")
	strip("plant",Sill.PLANTS,81,56,97)
	shop.caption(shop.put(panel,Label.new(),493,56,60,32),"陶盆",15,"add1bf")
	strip("glaze",Sill.GLAZES,555,56,71)
	shop.caption(shop.put(panel,Label.new(),8,100,72,32),"叶冠",15,"add1bf")
	button("缩小",81,100,66,adjust.bind("size",-5))
	percent=shop.caption(shop.put(panel,Label.new(),148,100,74,32),"",16,"fff4da")
	button("放大",222,100,66,adjust.bind("size",5))
	button("左转",296,100,89,adjust.bind("angle",-15))
	button("右转",391,100,91,adjust.bind("angle",15))
	shop.caption(shop.put(panel,Label.new(),493,100,60,32),"日光",15,"add1bf")
	strip("tone",Sill.TONES,555,100,96)
	update_view()

func pick(key,i):
	if key=="side": side=i
	elif key=="tone": draft.tone=i
	else: draft.sides[side][key]=i
	update_view()

func adjust(key,step):
	var cfg=draft.sides[side]
	if cfg.plant==3: return
	if key=="angle": cfg.angle=posmod(cfg.angle+step,360)
	else: cfg.size=clampi(cfg.size+step,70,115)
	update_view()

func reset():
	draft=Sill.options({})
	update_view()

func update_view():
	var cfg=draft.sides[side]
	var selected={"side":side,"plant":cfg.plant,"glaze":cfg.glaze,"tone":draft.tone}
	for key in groups:
		for i in groups[key].size(): mark(groups[key][i],selected[key]==i)
	percent.text=str(cfg.size)+"%" if cfg.plant<3 else "—"
	var tank=shop.get_parent()
	tank.light_preview=draft.tone
	tank.room_size(shop.gear.LENGTH[int(shop.state.tier)],draft)
	message.text="当前鱼缸  ·  实时预览" if cfg.plant<3 else "已收起  ·  选择植株即可摆回"

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close(false)

func close(save):
	if save:
		var previous=shop.state.get("sill")
		shop.state.sill=draft
		if not shop.save_game():
			if previous==null: shop.state.erase("sill")
			else: shop.state.sill=previous
			message.text="保存失败，请重试"
			return
	shop.get_parent().light_preview=-1
	shop.show_page(7 if from_store and not save else -1)
	queue_free()
