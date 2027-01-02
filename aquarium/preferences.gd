extends CanvasLayer
const PATH="user://preferences.cfg"
const LANG=["zh_CN","zh_TW","en","ja","ko","es"]
const SIZES=[Vector2i(1152,648),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440)]
const ACTIONS={KEY_CTRL:"下蹲",KEY_SHIFT:"快跑",KEY_SPACE:"跳跃",KEY_W:"前进",KEY_S:"后退",KEY_A:"左移",KEY_D:"右移",KEY_Q:"下潜",KEY_E:"上浮"}
static var keys={}
var cfg=ConfigFile.new()
var shade=ColorRect.new()
var pending=0
var bus
var paused=false
const MouseLook=preload("res://mouse_look.gd")
var resume_mouse=false
var buttons={}
var quality
var language
var resolution
var step_bus
var volume
var percentage
var camera_panel=Panel.new()
var menu=Panel.new()
var aa_mode:=0

static func held(k):
	return Input.is_key_pressed(keys.get(k,k))

static func key_name(k):
	return OS.get_keycode_string(keys.get(k,k))

static func movement():
	return "".join([key_name(KEY_W),key_name(KEY_A),key_name(KEY_S),key_name(KEY_D)])

static func hints(line):
	return line.replace("Ctrl","{c}").replace("Shift","{s}").replace("空格","{j}").replace("WASD","{m}").replace("Q/E","{q}/{e}").format({"c":key_name(KEY_CTRL),"s":key_name(KEY_SHIFT),"j":key_name(KEY_SPACE),"m":movement(),"q":key_name(KEY_Q),"e":key_name(KEY_E)})

func option(k,d):
	return cfg.get_value("options",k,d)

func save(k,v):
	cfg.set_value("options",k,v)
	if cfg.save(PATH)!=OK: push_warning("无法保存设置")

# Use the native tooltip's hit testing, translation, dismissal and screen bounds.
func style_hint(node):
	if node is PopupPanel and node.theme_type_variation=="TooltipPanel":
		var skin=box("103e3bf7",9)
		skin.set_border_width_all(1)
		skin.border_color=Color("82b6a9")
		skin.set_content_margin_all(8)
		skin.content_margin_left=13
		skin.content_margin_right=13
		skin.shadow_size=0
		node.add_theme_stylebox_override("panel",skin)
	elif node is Label and node.theme_type_variation=="TooltipLabel":
		node.add_theme_color_override("font_color",Color("fff8df"))
		node.add_theme_font_size_override("font_size",15)
		for item in node.get_parent().get_children(true):
			if item is CanvasItem:
				item.modulate.a=0.
				item.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(item,"modulate:a",1.,.085).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _ready():
	get_tree().node_added.connect(style_hint)
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=110
	cfg.load(PATH)
	for k in ACTIONS: keys[k]=option(str(k),k)
	var catalogs=[]
	for i in LANG.size():
		var t=Translation.new()
		t.locale=LANG[i]
		catalogs.append(t)
	for line in preload("res://locales.gd").ROWS.strip_edges().split("\n"):
		var row=line.split("|")
		assert(row.size()==6,line)
		for j in LANG.size(): catalogs[j].add_message(row[0],row[j])
	for t in catalogs: TranslationServer.add_translation(t)
	TranslationServer.set_locale(LANG[option("language",0)])
	AudioServer.add_bus()
	bus=AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,"Music")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color=Color("071f29aa")
	shade.hide()
	var panel=menu
	shade.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.size=Vector2(816,518)
	panel.position=(shade.size-panel.size)*.5
	panel.add_theme_stylebox_override("panel",box("f9efd9",23))
	label(panel,"设置",34,20,134,28)
	add_button(panel,"镜头与画面",172,19,205,show_camera.bind(true))
	aa_mode=clampi(int(option("aa",0)),0,3)
	add_button(panel,"关闭",648,19,132,close)
	label(panel,"语言",35,84,144)
	language=options(panel,84,["简体中文","繁體中文","English","日本語","한국어","Español"],option("language",0),set_language)
	label(panel,"音乐",35,149,144)
	volume=HSlider.new()
	place(panel,volume,172,149,143)
	percentage=label(panel,"",323,149,67)
	volume.value=option("volume",100)
	volume.value_changed.connect(set_volume)
	set_volume(volume.value,false)
	label(panel,"画质",35,214,144)
	quality=options(panel,214,["流畅","均衡","精细","超清 · 2K"],option("quality",2),set_quality)
	set_quality(quality.selected,false)
	label(panel,"分辨率",35,279,144)
	var modes=[]
	for v in SIZES: modes.append("%d × %d"%[v.x,v.y])
	modes.append("全屏")
	resolution=options(panel,279,modes,option("window",SIZES.find(get_window().size)),set_window)
	if resolution.selected>=0 and cfg.has_section_key("options","window"): set_window(resolution.selected,false)
	label(panel,"帧率上限",35,344,144)
	var cap=options(panel,344,["垂直同步","30 FPS","60 FPS","90 FPS","120 FPS","144 FPS","165 FPS","200 FPS"],clampi(option("fps",0),0,7) if option("fps",0)!=8 else 0,set_fps)
	set_fps(cap.selected,false)
	label(panel,"自定义按键",430,20,204,21)
	var index=0
	for k in ACTIONS:
		var y=75+index*42
		label(panel,ACTIONS[k],432,y,172)
		buttons[k]=add_button(panel,key_name(k),603,y,176,bind_key.bind(k))
		index+=1
	label(panel,"按键重复时自动互换",430,458,358,15)
	AudioServer.add_bus()
	step_bus=AudioServer.bus_count-1
	AudioServer.set_bus_name(step_bus,"Footsteps")
	label(panel,"脚步声",35,399,138)
	var steps=place(panel,HSlider.new(),172,399,143)
	var value=label(panel,"",323,399,67)
	steps.value=option("footsteps",70)
	set_steps(steps.value,value,false)
	steps.value_changed.connect(set_steps.bind(value))
	add_button(panel,"恢复默认按键",35,456,211,reset_keys)
	label(panel,"F10  ·  Esc",263,456,145,15)

	setup_camera()

func show_camera(on):
	bind_key(0)
	menu.visible=not on
	camera_panel.visible=on

func setup_camera():
	var p=camera_panel
	shade.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.size=menu.size
	p.position=menu.position
	p.add_theme_stylebox_override("panel",box("f9efd9",23))
	p.hide()
	label(p,"镜头与画面",36,20,560,26)
	add_button(p,"返回",648,19,132,show_camera.bind(false))
	label(p,"抗锯齿",36,89,215)
	var aa=options(p,89,["自动","时域 · TAA","清晰 · 2× MSAA + FXAA","轻量 · FXAA"],aa_mode,set_aa)
	aa.position.x=263
	aa.size.x=508
	label(p,"自动随画质切换，流畅使用 FXAA，其余使用 SMAA。",36,136,746,16)
	label(p,"转动时细线闪烁可选时域，游鱼有拖影可换清晰。",36,167,746,16)
	label(p,"转向平滑",36,236,215)
	MouseLook.damping=clampi(int(option("damping",1)),0,2)
	var smooth=options(p,236,["直接响应","轻柔","舒缓"],MouseLook.damping,func(i):
		MouseLook.damping=i
		save("damping",i))
	smooth.position.x=263
	smooth.size.x=508
	MouseLook.sensitivity=camera_slider("转向灵敏度","sensitivity",310,25,200,100)
	MouseLook.head_motion=camera_slider("步行晃动","head_motion",384,0,100,35)
	label(p,"将晃动调至 0% 可保持视线平稳。",36,451,736,16)

func camera_slider(title,key,y,low,high,default_value):
	label(camera_panel,title,36,y,215)
	var slider=place(camera_panel,HSlider.new(),263,y,408)
	var value=label(camera_panel,"",694,y,90)
	slider.min_value=low
	slider.max_value=high
	slider.step=1
	slider.value=option(key,default_value)
	value.text="%d%%"%slider.value
	slider.value_changed.connect(func(v):
		value.text="%d%%"%v
		if key=="sensitivity": MouseLook.sensitivity=v*.01
		else: MouseLook.head_motion=v*.01
		save(key,v))
	return slider.value*.01

func set_aa(index):
	aa_mode=index
	apply_aa(quality.selected)
	save("aa",index)

func apply_aa(i):
	var viewport=get_viewport()
	var mode=aa_mode if aa_mode!=0 else (3 if i==0 else 4)
	viewport.set_meta("lighting_quality",i>0)
	viewport.use_taa=mode==1
	viewport.msaa_3d=Viewport.MSAA_2X if mode==2 else Viewport.MSAA_DISABLED
	viewport.screen_space_aa=Viewport.SCREEN_SPACE_AA_SMAA if mode==4 else Viewport.SCREEN_SPACE_AA_DISABLED if mode==1 else Viewport.SCREEN_SPACE_AA_FXAA

func set_steps(amount,value,persist=true):
	value.text="%d%%"%roundi(amount)
	AudioServer.set_bus_volume_db(step_bus,linear_to_db(maxf(.001,amount*.01)))
	AudioServer.set_bus_mute(step_bus,amount<=0.)
	if persist: save("footsteps",amount)

func box(c,r):
	var b=StyleBoxFlat.new()
	b.bg_color=Color(c)
	b.set_corner_radius_all(r)
	b.content_margin_left=10
	b.content_margin_right=10
	return b

func place(p,n,x,y,w):
	p.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,36)
	n.add_theme_font_size_override("font_size",17)
	for k in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: n.add_theme_color_override(k,Color("164439"))
	for k in ["normal","pressed","hover","focus"]: n.add_theme_stylebox_override(k,box("d2e6d5" if k=="normal" else "98dfc9",10))
	return n

func label(p,t,x,y,w,size=17):
	var n=Label.new()
	n.text=t
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	place(p,n,x,y,w)
	n.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	n.add_theme_font_size_override("font_size",size)
	return n

func add_button(p,t,x,y,w,fn):
	var n=place(p,Button.new(),x,y,w)
	n.text=t
	n.pressed.connect(fn)
	return n

func options(p,y,items,i,fn):
	var n=place(p,OptionButton.new(),172,y,205)
	for item in items: n.add_item(item)
	n.select(i)
	n.item_selected.connect(fn)
	return n

func set_fps(i,persist=true):
	Engine.max_fps=[0,30,60,90,120,144,165,200][i]
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	if persist: save("fps",i)

func set_volume(v,persist=true):
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,v*.01)))
	AudioServer.set_bus_mute(bus,v==0)
	percentage.text="%d%%"%v
	if persist: save("volume",v)

func set_quality(i,persist=true):
	var viewport=get_viewport()
	viewport.use_occlusion_culling=true
	apply_aa(i)
	viewport.use_debanding=i>=2
	if not get_window().size_changed.is_connected(render_scale): get_window().size_changed.connect(render_scale)
	render_scale(i)
	for lamp in get_tree().get_nodes_in_group("aquarium_sun"): lamp.shadow_enabled=i>0
	if persist: save("quality",i)

func render_scale(i=-1):
	if i<0: i=quality.selected
	var pixels=Vector2(get_window().size)
	var ratio=minf(2560./maxf(pixels.x,1.),1440./maxf(pixels.y,1.))
	get_viewport().scaling_3d_scale=clampf(ratio,1.,2.) if i==3 else [.72,.9,1.][i]

func set_language(i):
	TranslationServer.set_locale(LANG[i])
	language.select(i)
	get_tree().call_group("localized_hud","translate_hud")
	save("language",i)

func set_window(i,persist=true):
	var w=get_window()
	if DisplayServer.get_name()!="headless": DisplayServer.window_set_vsync_mode.call_deferred(DisplayServer.VSYNC_ENABLED)
	if i==SIZES.size(): w.mode=Window.MODE_FULLSCREEN
	else:
		var rect=DisplayServer.screen_get_usable_rect(w.current_screen)
		if i==4 and DisplayServer.screen_get_size(w.current_screen)==SIZES[i]:
			w.mode=Window.MODE_FULLSCREEN
			if persist: save("window",i)
			return
		w.mode=Window.MODE_WINDOWED
		w.size=SIZES[i].min(rect.size-Vector2i(16,44))
		w.position=rect.position+(rect.size-w.size)/2
	if persist: save("window",i)

func bind_key(k):
	if pending: buttons[pending].text=key_name(pending)
	pending=k
	if pending: buttons[k].text="请按键"

func reset_keys():
	bind_key(0)
	for k in ACTIONS:
		keys[k]=k
		save(str(k),k)
		buttons[k].text=key_name(k)

func toggle():
	if shade.visible: close()
	else:
		resume_mouse=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
		paused=get_tree().paused
		get_tree().paused=true
		shade.show()
		MouseLook.release()

func close():
	bind_key(0)
	shade.hide()
	show_camera(false)
	get_tree().paused=paused
	if resume_mouse:MouseLook.resume()
	resume_mouse=false

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST]:
		resume_mouse=false
		MouseLook.reset()

func _input(e):
	if not e is InputEventKey or not e.pressed or e.echo: return
	if e.keycode==KEY_F10: toggle()
	elif not shade.visible: return
	elif e.keycode==KEY_ESCAPE:
		if camera_panel.visible: show_camera(false)
		elif pending: bind_key(0)
		else: close()
	elif pending:
		var key=e.keycode
		if key in [KEY_TAB,KEY_ALT,KEY_B,KEY_C,KEY_R,KEY_K,KEY_L,KEY_G,KEY_N,KEY_T,KEY_H,KEY_F,KEY_1,KEY_2,KEY_3,KEY_4,KEY_F1,KEY_F10,KEY_NONE]:
			buttons[pending].text="保留键"
		else:
			var other=keys.find_key(key)
			if other:
				keys[other]=keys[pending]
				buttons[other].text=key_name(other)
				save(str(other),keys[other])
			keys[pending]=key
			save(str(pending),key)
			bind_key(0)
	else: return
	get_viewport().set_input_as_handled()
