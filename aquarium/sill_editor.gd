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
var camera
var original
var fov
var overhead=false
var dragging=false
var drag_height=0.
var grab=Vector3.ZERO
var ratio
var airy=false
var window_button
var desk_button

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
	camera=shop.get_parent().get_child(0)
	original=camera.transform
	fov=camera.fov
	ratio=20./shop.gear.LENGTH[int(shop.state.tier)]
	airy=shop.state.get("window_ajar",false)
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
	panel.offset_top=-200
	panel.offset_bottom=-12
	panel.add_theme_stylebox_override("panel",Bar.surface("10352ff7",21,"8bc2aa",7))
	shop.caption(shop.put(panel,Label.new(),12,11,101,32),"缸边盆栽",19,"ffe2a6")
	strip("side",["左盆","右盆"],123,11,78)
	message=shop.caption(shop.put(panel,Label.new(),298,11,313,32),"当前鱼缸  ·  实时预览",14,"add1bf")
	button("重置",624,11,68,reset)
	button("取消",699,11,68,close.bind(false))
	mark(button("保存",774,11,82,close.bind(true)),true)
	shop.caption(shop.put(panel,Label.new(),8,56,72,32),"植株",15,"add1bf")
	strip("plant",Sill.PLANTS,81,56,104)
	for id in [4,5,6]: groups.plant[id].position.x-=109
	groups.plant[3].position.x=735
	groups.plant[3].size.x=121
	window_button=button("",12,144,97,toggle_window)
	desk_button=button("",116,144,119,toggle_view)
	button("原位",242,144,68,home)
	shop.caption(shop.put(panel,Label.new(),322,144,219,32),"拖动盆栽可调整位置",14,"add1bf")
	shop.caption(shop.put(panel,Label.new(),493,100,60,32),"陶盆",15,"add1bf")
	strip("glaze",Sill.GLAZES,555,100,71)
	shop.caption(shop.put(panel,Label.new(),8,100,72,32),"叶冠",15,"add1bf")
	button("缩小",81,100,66,adjust.bind("size",-5))
	percent=shop.caption(shop.put(panel,Label.new(),148,100,74,32),"",16,"fff4da")
	button("放大",222,100,66,adjust.bind("size",5))
	button("左转",296,100,89,adjust.bind("angle",-15))
	button("右转",391,100,91,adjust.bind("angle",15))
	shop.caption(shop.put(panel,Label.new(),493,144,60,32),"日光",15,"add1bf")
	strip("tone",Sill.TONES,555,144,96)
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

func toggle_window():
	airy=not airy
	update_view()

func toggle_view():
	overhead=not overhead
	if overhead:
		camera.position=Vector3(0,18,12)
		camera.look_at(Vector3(0,0,2.42))
		camera.fov=37.
	else:
		camera.transform=original
		camera.fov=fov
	update_view()

func home():
	var cfg=draft.sides[side]
	cfg.erase("x")
	cfg.erase("z")
	update_view()

func reset():
	draft=Sill.options({})
	update_view()

func update_view():
	var cfg=draft.sides[side]
	var selected={"side":side,"plant":cfg.plant,"glaze":cfg.glaze,"tone":draft.tone}
	for key in groups:
		for i in groups[key].size(): mark(groups[key][i],selected[key]==i)
	percent.text=str(cfg.size)+"%" if cfg.plant!=Sill.HIDDEN else "—"
	window_button.text="关窗" if airy else "开窗"
	desk_button.text="回到原视角" if overhead else "俯视摆放"
	var tank=shop.get_parent()
	tank.wind_preview=int(airy)
	# Reopening a hidden pot must not drop it into the other one.
	for i in 2:
		var item=draft.sides[i]
		if item.plant==Sill.HIDDEN: continue
		var p=Sill.location(item,i,ratio)
		if not available(p,i):
			for dir in [-1.,1.]:
				var free=Vector2(dir*(5.16+.61*ratio),.35-1.54*ratio)
				if available(free,i):
					item.x=free.x
					item.z=free.y
					break
	tank.light_preview=draft.tone
	tank.room_size(shop.gear.LENGTH[int(shop.state.tier)],draft)
	message.text="当前鱼缸  ·  实时预览" if cfg.plant!=Sill.HIDDEN else "已收起  ·  选择植株即可摆回"

func available(p,i):
	var gap=.71*ratio
	if absf(p.x)>9.93-gap or absf(p.y)>4.46-gap: return false
	var corner=Vector2(maxf(absf(p.x)-4.26,0.),maxf(absf(p.y)-1.56,0.))
	if corner.length()<gap: return false
	var other=draft.sides[1-i]
	return other.plant==Sill.HIDDEN or p.distance_to(Sill.location(other,1-i,ratio))>=gap*2.

func on_plane(mouse):
	return Plane(Vector3.UP,drag_height).intersects_ray(camera.project_ray_origin(mouse),camera.project_ray_normal(mouse))

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		dragging=false
		if not event.pressed: return
		var best=INF
		var pots=shop.get_parent().plants
		for i in 2:
			if draft.sides[i].plant==Sill.HIDDEN: continue
			var pot=pots[i]
			var foot=camera.unproject_position(pot.global_position)
			var top=camera.unproject_position(pot.to_global(Vector3.UP*(1.+2.2*draft.sides[i].size*.01)))
			var point=Geometry2D.get_closest_point_to_segment(event.position,foot,top)
			var radius=foot.distance_to(camera.unproject_position(pot.global_position+camera.basis.x*ratio))
			var distance=point.distance_to(event.position)
			if distance>=best or distance>maxf(16.,radius): continue
			drag_height=0.
			# Use the plane at the grab height so dragging a tall leaf does not
			# jump when the lens is low or when changing the table view.
			var ray=camera.project_ray_normal(point)
			var delta=pot.global_position-camera.project_ray_origin(point)
			var flat=ray.slide(Vector3.UP)
			if flat.length_squared()>.001:
				drag_height=clampf(ray.y*delta.dot(flat)/flat.length_squared()-delta.y,0.,3.6*ratio)
			var hit=on_plane(event.position)
			if hit==null: continue
			grab=pot.global_position-hit
			best=distance
			dragging=true
			side=i
		if dragging: update_view()
	elif event is InputEventMouseMotion and dragging:
		if not event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			dragging=false
			return
		var hit=on_plane(event.position)
		if hit==null: return
		var target=hit+grab
		var cfg=draft.sides[side]
		var p=Vector2(target.x,target.z)
		if not available(p,side):
			message.text="请留在桌面上，避开鱼缸和另一盆"
			return
		cfg.x=p.x
		cfg.z=p.y
		shop.get_parent().plants[side].position=Vector3(p.x,-.013,p.y)
		message.text="松开鼠标放下  ·  保存后生效"

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close(false)

func close(save):
	if save:
		var old_window=shop.state.get("window_ajar",false)
		shop.state.window_ajar=airy
		var previous=shop.state.get("sill")
		shop.state.sill=draft
		if not shop.save_game():
			shop.state.window_ajar=old_window
			if previous==null: shop.state.erase("sill")
			else: shop.state.sill=previous
			message.text="保存失败，请重试"
			return
	camera.transform=original
	camera.fov=fov
	shop.get_parent().wind_preview=-1
	shop.get_parent().light_preview=-1
	shop.show_page(7 if from_store and not save else -1)
	queue_free()
