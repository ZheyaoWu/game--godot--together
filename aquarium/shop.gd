extends CanvasLayer
const SalePrice=preload("res://shoal_store.gd")
const Models=preload("res://fish_models.gd")
const STOCK = preload("res://guppy.gd").COATS + [
	["红绿灯",1,22,0,"439ec1","dfd8c6","363d42"],
	["宝莲灯",2,38,1,"4388b3","dfd8c6","363d42"],
	["绿莲灯",2,35,1,"58a99a","dfd8c6","363d42"],
	["红鼻剪刀",1,32,0,"a3b0bd","dfd8c6","363d42"],
	["黑莲灯",2,29,1,"434952","dfd8c6","363d42"],
	["火焰灯",1,22,0,"ed6021","dfd8c6","363d42"],
	["黑裙鱼",2,38,1,"383942","dfd8c6","363d42"],
	["柠檬灯",2,40,1,"dacd69","dfd8c6","363d42"],
	["红眼灯",2,35,1,"9ca6b6","dfd8c6","363d42"],
	["刚果灯",4,115,3,"4985a4","dfd8c6","363d42"],
	["钻石灯",3,80,2,"938bae","dfd8c6","363d42"],
	["玻璃血鳍",3,69,2,"b4c6c9","dfd8c6","363d42"],
	["洛雷托灯",2,36,1,"ebc761","ef552d","302728"],
	["红扯旗",2,42,1,"de4329","fff0cf","251d26"],
	["宽鳍鱲",3,80,2,"339dad","fa7661","173d5e"],
	["子陵吻虾虎鱼",2,46,1,"bd995e","ebca86","463526"],
	["戴氏吻虾虎鱼",3,72,2,"927457","e09c57","423431"],
	["黄河鲤",5,135,3,"d69c39","f66126","563619"],
	["翘嘴鲌",5,145,3,"7bacc8","e4f9ff","23435c"],
	["七彩雷龙",2,185,1,"377690","f59147","152837"],
	["月鳢",3,280,2,"654943","abebff","241920"],
	["黄金眼镜蛇雷龙",5,590,3,"493831","ffbb43","271e16"],
	["乌鳢",4,320,2,"787454","e7cc8a","332d20"],
	["冰火雷龙",3,238,2,"26619b","ef5236","17243d"],
	["蓝月光雷龙",4,338,2,"39668a","bccbea","1a2731"],
	["巴卡雷龙",6,880,3,"629e92","192d33","e99f3b"],
	["七彩海象雷龙",5,460,3,"427891","efae34","151e25"],
	["鬼王雷龙",4,388,3,"7e9f9a","152028","3875bd"],
	["银燕神仙",2,115,0,"c2d6dc","92edfa","283049"],
	["金头神仙",2,168,1,"ffbd43","92edfa","283049"],
	["墨燕神仙",3,188,1,"273042","92edfa","283049"],
	["大理石神仙",3,218,2,"eaeee8","92edfa","283049"],
	["蓝神仙",4,245,2,"569eda","92edfa","283049"],
	["埃及神仙",5,420,3,"b3a68e","92edfa","283049"],
	["黑格尔七彩",5,380,3,"b48f6b","92edfa","283049"],
	["红松石七彩",3,285,1,"c6372e","92edfa","283049"],
	["蓝钻七彩",4,315,2,"2cbded","92edfa","283049"],
	["鸽子红七彩",4,335,2,"ed5028","92edfa","283049"],
	["红盖七彩",3,260,1,"e23120","92edfa","283049"],
	["豹点七彩",5,425,3,"fff5cf","ba2622","283049"],
	["鲫鱼",2,98,1,"b29865","92edfa","283049"],
	["白条",2,85,1,"abcdda","92edfa","283049"],
	["中华鳑鲏",3,116,2,"deb85b","43ceed","423751"],
	["麦穗鱼",2,62,1,"b4a676","ede4a9","362f28"],
	["红尾旗灯",3,92,2,"cf966c","fcc743","38272e"],
	["光唇鱼",3,138,2,"c89e62","ed7332","48362a"],
	["双斑吻虾虎鱼",3,104,2,"b88555","df532f","483131"],
	["周氏吻虾虎鱼",4,195,3,"d9b167","f34f30","624d36"],
	["紫身枝牙虾虎鱼",4,164,3,"29969e","54efdf","142c48"],
	["西蒙氏枝牙虾虎鱼",4,185,3,"387b88","37e0d4","213044"],
	["线纹平鳍鳅",3,142,2,"ceb56d","ffe087","2a2723"],
	["星点腹吸鳅",4,196,3,"282337","70b9eb","f2dc95"],
	["大斑小精灵",2,95,1,"b59b69","f9e9ae","382c24"]]
const RANK = ["普通","少见","稀有","珍稀"]
var sill_button=Button.new()
var shop_footer=Label.new()
var soundscape=preload("res://soundscape.gd").new()
var hatch=preload("res://hatchery.gd").new()
var quarantine_page=0
var upgrade_pool=Button.new()
var feeding=preload("res://feeding.gd").new()
var family=preload("res://family.gd").new()
var journal
var CAP = 3
var guide=preload("res://guide.gd").new()
var file := "user://shop_v1.json"
var state = {"coins":300,"wet":false,"owned":[],"xp":0,"day":"","daily":[]}
var clearance=preload("res://clearance.gd").new()
var garden=preload("res://garden.gd").new()
var gear=preload("res://equipment.gd").new()
var page := -1
var hud := Label.new()
var action := Button.new()
var skip_water=Button.new()
var modal := ColorRect.new()
var grid := GridContainer.new()
var hint := Label.new()
var notice := Label.new()
var tabs := []
var water:Node3D
var selling := -1
var last := -1
var diary
var previews := {}
var icons := HBoxContainer.new()

func now():
	return int(Time.get_unix_time_from_system())

func level():
	return 1+int(state.xp/50.0)

var preview=false
var creek_button
var drawer
var day_clock
var settings_button
var tank_picker
var tank_list
var photos
var room_button
var walking=false
var storage
var med=preload("res://medicine.gd").new()
const Climate=preload("res://climate.gd")
var equip_btn=Button.new()
const RiverLife=preload("res://river_life.gd")
var batches
var alerts
var batch_button=Button.new()
const COMMON=["home","home_level","style_levels","old_shells","batch_plans","care_log","care_unread","batch_fish","batch_serial","river","quiet_view","strand","window_ajar","tributaries","finish","finishes","fry","pools","lotus_pool","lotus_open","outdoor","records","huanghe","outfit","xiaogang","gathered","creek","meter","meter_live","climates","thermal_time","movable_views","furnishings","layouts","holding","pond_up","blue","coins","xp","day","daily","book","serial","journals","letters","gifts","step","done","born","playtime","vista","views","cloud_seed","food","media","sands","wards","bays","photo","look","amazon","reward_day","reward_date","tank_schema","order","racks","saved_at"]

# Active owned holds all patients plus the active tank residents. Inactive
# racks contain residents only. Remove old per-tank fields before snapshot().
func share_pools():
	state.merge({"batch_plans":{},"care_log":[],"care_unread":0,"fry":[],"pools":0,"batch_fish":[],"batch_serial":0})
	for plan in state.batch_plans.values():
		if plan.has("dest"): plan.dest=int(plan.dest)
	var known={}
	for e in state.batch_fish+state.owned+state.fry+state.get("holding",[])+state.get("outdoor",[])+state.get("lotus_pool",[])+state.get("river",{}).get("owned",[]):
		if e.has("uid"): known[e.uid]=true
	for rack in state.racks.values():
		for e in rack.owned:
			if e.inside and e.has("uid"): known[e.uid]=true
	for tank in [state]+state.racks.values():
		for e in tank.get("fry",[]):
			e.merge({"home_tier":int(tank.tier)})
		if is_same(tank,state): continue
		state.pools+=int(tank.get("pools",0))
		for key in ["fry","owned"]:
			for e in tank.get(key,[]):
				if key=="owned" and e.inside: continue
				if e.has("uid"):
					if known.has(e.uid): continue
					known[e.uid]=true
				state[key].append(e)
		tank.owned=tank.owned.filter(func(e): return e.inside)
		for key in ["fry","pools","wards","bays"]: tank.erase(key)

func tank_name():
	return str(state.order.find(int(state.tier))+1)+" 号缸"

func snapshot(tier,display=false):
	var result={}
	for key in COMMON:
		if key in state and key!="racks" and not (display and key in ["river","batch_fish"]): result[key]=state[key]
	result.racks={}
	var current=int(state.tier)
	if tier==current:
		if not display: return state.duplicate(true)
		var local=state.duplicate()
		local.erase("river")
		local.erase("batch_fish")
		local.racks={}
		return local.duplicate(true)
	result.merge(state.racks[str(tier)],true)
	result=result.duplicate(true)
	result.owned.append_array(state.owned.filter(func(e):return not e.inside).duplicate(true))
	return result

func switch_to(tier):
	if tier==int(state.tier): return true
	if not str(tier) in state.racks: return false
	var next=snapshot(tier)
	var local={}
	for key in state:
		if key not in COMMON: local[key]=state[key]
	local.owned=state.owned.filter(func(e):return e.inside)
	local.resting_since=state.saved_at
	next.racks=state.racks.duplicate(true)
	next.racks.erase(str(tier))
	next.racks[str(int(state.tier))]=local
	return write_state(next)

func setup_picker():
	photos=preload("res://tank_plan.gd").new()
	add_child(photos)
	tank_picker=Button.new()
	put(hud,tank_picker,2,5,129,47)
	tank_picker.flat=true
	tank_picker.focus_mode=Control.FOCUS_NONE
	tank_picker.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	tank_picker.tooltip_text="切换鱼缸"
	tank_picker.pressed.connect(open_picker)
	tank_list=PanelContainer.new()
	add_child(tank_list)
	tank_list.add_theme_stylebox_override("panel",style("163e39fa","86b592"))
	tank_list.hide()

func fill_picker():
	if tank_list.get_child_count():
		var previous=tank_list.get_child(0)
		tank_list.remove_child(previous)
		previous.queue_free()
	var choices=VBoxContainer.new()
	tank_list.add_child(choices)
	for i in state.order.size():
		var k=int(state.order[i])
		var active=k==int(state.tier)
		var b=btn(Button.new(),("✓ " if active else "   ")+"#%d    %s cm"%[i+1,gear.SIZE[k]],select_tank.bind(k),active)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		choices.add_child(b)
		b.custom_minimum_size=Vector2(371,65)
		photos.insert(b,state if active else state.racks[str(k)],229,3,134,59)

func open_picker():
	if tank_list.visible:
		tank_list.hide()
		return
	fill_picker()
	tank_list.position=Vector2(18,69)
	tank_list.show()
	tank_list.move_to_front()
	gear.display.hide()

func _input(e):
	if not tank_list or not tank_list.visible: return
	if e.is_action_pressed("ui_cancel"):
		tank_list.hide()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and not tank_list.get_global_rect().has_point(e.position) and not drawer.tab.get_global_rect().has_point(e.position):
		tank_list.hide()

func select_tank(k):
	k=int(k)
	tank_list.hide()
	if k==int(state.tier) or walking or viewing or page>=0 or elapsed>=0 or garden.editing or feeding.selected>=0: return
	if not save_game() or not switch_to(k):
		show_page(3,"保存失败，原缸已保留")
		return
	walking=true
	get_parent().process_mode=Node.PROCESS_MODE_DISABLED
	reload_view.call_deferred()

func reload_view(destination=""):
	var old=get_parent()
	var page=preload("res://passage.gd").show_on(old.get_parent(),"游向另一座鱼缸")
	page.replace_tank(old,destination)

func depart(local):
	show_page(-1)
	enter_creek(local)

func enter_creek(local=false):
	if walking or preview or elapsed>=0 or viewing or garden.editing or feeding.selected>=0 or page>=0: return
	if not save_game():
		show_page(3,"存档失败，请稍后重试")
		return
	walking=true
	var trip=preload("res://creek.gd").new()
	trip.shop=self
	trip.river=local is String and local=="yellow"
	if preload("res://watersheds.gd").SITES.has(local): trip.route=local
	trip.local=local is bool and local
	get_parent().get_parent().add_child(trip)

# A temporary visit keeps only navigation data. Never roll inventory back.
var room_return={}
var gallery_cache
var room_key
func gallery_key():
	var keys=[med.layout,state.get("sill",{}),state.order,state.vista,state.furnishings,state.layouts,state.get("home",0),state.wards,state.pools,state.outdoor,state.fry,state.get("finish",0)]
	for k in state.order:
		var d=state if k==int(state.tier) else state.racks[str(k)]
		keys.append([photos.signature(d),d.get("programs"),d.get("extras"),d.get("light_size"),d.get("filter_size"),d.get("layout")])
		for e in d.owned:
			if not e.inside: continue
			keys.append([e.uid,e.inside,e.get("slot"),e.get("colors"),e.get("plumage"),e.get("cm")])
	return hash(JSON.stringify(keys))

# Run after the button callback so embarking on a trip can take ownership first.
func return_to_room():
	if room_return and page<0 and not walking and not viewing:
		enter_room(room_return.focus)

func enter_room(focus=-1):
	if walking or preview or elapsed>=0 or garden.editing or feeding.selected>=0: return
	if viewing:
		viewing=false
		nursery=false
		show_page(-1)
	if not save_game():
		show_page(3,"无法保存当前鱼缸，请检查存储空间")
		return
	walking=true
	var selected=focus if focus in state.order else room_return.get("focus",int(state.tier))
	if selected not in state.order: selected=int(state.tier)
	if is_instance_valid(gallery_cache):
		med.assign()
		if room_key==gallery_key():
			gallery_cache.resume(selected)
			return
		gallery_cache.queue_free()
	var room=pending_room if pending_room else preload("res://gallery.gd").new()
	pending_room=null
	gallery_cache=room
	room.shop=self
	room.focus=selected
	get_parent().add_child(room)

func save_game():
	if preview or walking: return true
	if state.has("book"):
		for juvenile in state.fry: family.growth(juvenile)
	state.saved_at=now()
	return write_state(state)

func write_state(data):
	var f = FileAccess.open(file+".tmp",FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify(data))
	f.flush()
	if f.get_error()!=OK: return false
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(file+".tmp"),ProjectSettings.globalize_path(file)) == OK

func market_ids():
	return range(STOCK.size()).filter(func(id): return id not in [33,34] and (id<56 or id>=62))

func rotate_stock(day):
	if day == state.day: return
	var rng = RandomNumberGenerator.new()
	rng.seed = day.hash()
	var pool = market_ids()
	state.daily = []
	for slot in 3:
		var weights = PackedFloat32Array()
		for id in pool:
			weights.append([60,25,10,3][STOCK[id][3]])
		state.daily.append(pool.pop_at(rng.rand_weighted(weights)))
	state.day = day
	save_game()

func style(color,edge,r=14):
	var b = StyleBoxFlat.new()
	b.bg_color = Color(color)
	b.border_color = Color(edge)
	b.set_border_width_all(2)
	b.set_corner_radius_all(r)
	b.shadow_color = Color("152a2630")
	b.shadow_offset = Vector2(0,3)
	b.shadow_size = 3
	b.set_content_margin_all(8)
	return b

func put(parent,node,x,y,w,h):
	parent.add_child(node)
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)
	return node

func caption(node,s,sz=17,c="26463d"):
	node.text = s
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size",sz)
	node.add_theme_color_override("font_color",Color(c))
	return node

func paint(b,on):
	var accent=on and not b.text.is_empty()
	var normal=style("16685e" if accent else ("cef1df" if on else "fffaf0"),"10554f" if on else "dacdb2",12)
	var hover=style("217b70" if accent else "e1f5eb","79cbb5" if on else "78b4a4",12)
	var pressed=style("10544e" if accent else "c8e7db","195d55" if on else "609d90",12)
	var muted=style("eaece6","d1d8cd",12)
	var ring=style("00000000","e6ad50",12)
	for face in [normal,hover,pressed,muted,ring]:
		face.set_border_width_all(1)
		face.shadow_color=Color("173c3421")
		face.shadow_offset=Vector2(0,2)
		face.shadow_size=2
	normal.border_width_bottom=2
	hover.shadow_size=4
	for face in [pressed,ring,muted]: face.shadow_size=0
	ring.set_border_width_all(2)
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",hover)
	b.add_theme_stylebox_override("pressed",pressed)
	b.add_theme_stylebox_override("hover_pressed",pressed)
	b.add_theme_stylebox_override("disabled",muted)
	b.add_theme_stylebox_override("focus",ring)
	for key in ["font_color","font_pressed_color","font_hover_color","font_hover_pressed_color","font_focus_color"]:
		b.add_theme_color_override(key,Color("fffdf1" if accent else "214b45"))
	b.add_theme_color_override("font_disabled_color",Color("5c7069"))
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

func btn(b,s,cb,on=false):
	b.text = s
	b.add_theme_font_size_override("font_size",17)
	paint(b,on)
	b.pressed.connect(cb)
	return b

func gear_button(host,x,y):
	var b=btn(put(host,Button.new(),x,y,46,42),"",get_node("/root/Preferences").toggle)
	b.tooltip_text="设置  F10"
	b.accessibility_name="设置  F10"
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.draw.connect(func():
		var c=b.size*.5+Vector2(0,-1)
		var ink=Color("28524b")
		b.draw_arc(c,8.,0,TAU,32,ink,4.,true)
		for j in 8:
			var v=Vector2.RIGHT.rotated(j*TAU/8)
			b.draw_line(c+v*9.,c+v*12.,ink,4.,true)
		b.draw_circle(c,2.7,ink,true,-1.,true))
	return b

var pending_room
signal assembled
func _ready():
	var staged=get_parent().has_meta("staged")
	if not preview:
		room_button=Button.new()
		creek_button=Button.new()
		journal=preload("res://journal.gd").new()
		diary=preload("res://diary.gd").new()
	water = get_parent().water
	if not preview and file=="user://shop_v1.json":
		file="user://shop_v2.json"
		if not FileAccess.file_exists(file) and FileAccess.file_exists("user://shop_v1.json"):
			DirAccess.copy_absolute(ProjectSettings.globalize_path("user://shop_v1.json"),ProjectSettings.globalize_path(file))
	if preview or FileAccess.file_exists(file):
		var data = state if preview else JSON.parse_string(FileAccess.get_file_as_string(file))
		if data is Dictionary:
			state = data
			# Legacy tier zero was a 40 cm tank. Shift installed equipment just once.
			if not state.has("tank_schema"):
				for key in ["tier","filter_size","light_size"]:
					state[key]=int(state.get(key,0))+1
			for key in ["daily","extras","done"]:
				if state.has(key):
					for i in state[key].size(): state[key][i]=int(state[key][i])
	preload("res://field_kit.gd").initialize(state)
	state.merge({"tier":0,"tank_schema":2})
	state.merge({"racks":{},"order":[int(state.tier)]})
	for idx in state.order.size(): state.order[idx]=int(state.order[idx])
	CAP=gear.LIMIT[int(state.tier)]
	share_pools()
	state.merge({"due":0,"duration":180})
	for e in state.fry:
		e.merge({"sub_at":int(e.until)-45})
	for entry in state.owned:
		entry.merge({"female":false})
	state.merge({"playtime":0.,"vista":0,"views":[0],"cloud_seed":RandomNumberGenerator.new().randf_range(0.,850.)})
	for i in state.views.size(): state.views[i]=int(state.views[i])
	state.merge({"finish":0,"finishes":[0],"quiet_view":false})
	for i in state.finishes.size(): state.finishes[i]=int(state.finishes[i])
	RiverLife.init_tank(state)
	state.merge({"bays":3,"furnishings":[],"layouts":{}})
	if not state.has("wards"):
		state.wards=[]
		for j in maxi(1,ceili(state.bays/3.)): state.wards.append(0)
		state.wards.append_array([1,2])
		state.bays=state.wards.size()*3-3
	for i in state.furnishings.size(): state.furnishings[i]=int(state.furnishings[i])
	preload("res://home_plan.gd").migrate(state)
	var away=maxi(0,now()-int(state.get("saved_at",now())))
	state.merge({"climates":{},"thermal_time":state.playtime})
	state.playtime+=away
	if not preview:
		state.meter_live={}
		Climate.advance(state,state.playtime,false)
	hatch.init(self)
	add_child(family)
	feeding.init(self)
	state.merge({"lotus_open":false,"lotus_pool":[],"outdoor":[],"records":{}})
	family.init(self)
	for rack in state.racks.values():
		for other in rack.owned+rack.get("fry",[]):
			if other.has("uid") and state.book.has(other.uid): family.register(other)
	var catches=0 if preview else preload("res://creek_log.gd").receive(self)
	hatch.away_seconds=maxi(away,now()-int(state.get("resting_since",now())))
	state.erase("resting_since")
	if not preview and get_parent().has_meta("prepare_room"):
		pending_room=preload("res://gallery.gd").new()
		pending_room.prepare(self)
	var spawn_start=Time.get_ticks_usec()
	for i in state.owned.size():
		if state.owned[i].inside: spawn(i)
		if staged and Time.get_ticks_usec()-spawn_start>4600:
			await get_tree().process_frame
			spawn_start=Time.get_ticks_usec()
	put(self,hud,22,19,575,57)
	hud.add_theme_stylebox_override("normal",style("233f38f5","6d8065"))
	add_child(icons)
	icons.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	icons.offset_left = -493
	icons.offset_right = -22
	icons.offset_top = 18
	icons.offset_bottom = 76
	icons.add_theme_constant_override("separation",9)
	icons.add_child(btn(nursery_btn,"育苗区",toggle_nursery))
	nursery_btn.custom_minimum_size=Vector2(116,57)
	icons.add_child(btn(switcher,"检疫池",toggle_pool))
	switcher.custom_minimum_size = Vector2(120,57)
	for i in [2,0]:
		var b = btn(Button.new(),"仓库" if i==2 else "商店",show_page.bind(i))
		icons.add_child(b)
		b.custom_minimum_size = Vector2(89,57)
		var dark = style("304f44ef","879576")
		for k in ["normal","hover","pressed"]:
			b.add_theme_stylebox_override(k,dark if k=="normal" else style("52765a","efe8bc"))
		for k in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			b.add_theme_color_override(k,Color("fff6dd"))
		if i==0:
			var image = Image.new()
			image.load_svg_from_string(FileAccess.get_file_as_string("res://bag.svg"))
			b.icon = ImageTexture.create_from_image(image)
	add_child(action)
	action.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action.offset_left=-100
	action.offset_right=100
	action.offset_top=-80
	action.offset_bottom=-26
	btn(action,"",fill)
	add_child(skip_water)
	skip_water.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	skip_water.offset_left=-82
	skip_water.offset_right=82
	skip_water.offset_top=-136
	skip_water.offset_bottom=-93
	btn(skip_water,"跳过换水动画",skip_exchange,true)
	skip_water.hide()
	add_child(slots)
	slots.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	slots.offset_left=-426
	slots.offset_right=426
	slots.offset_top=-122
	slots.offset_bottom=-63
	slots.add_theme_constant_override("separation",12)
	add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	note.offset_left=-426
	note.offset_right=426
	note.offset_top=-55
	note.offset_bottom=-14
	var strip=style("163f3bf5","789f88")
	strip.content_margin_left=207
	strip.content_margin_right=249
	note.add_theme_stylebox_override("normal",strip)
	note.clip_text=true
	note.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	caption(note,"游戏检疫 5 分钟  ·  现实中需更长时间",16,"fff4d1")

	if staged: await get_tree().process_frame
	setup_breeding()
	add_child(garden)
	if staged: await garden.planted
	if pending_room: pending_room.prepare_view()
	add_child(gear)
	if staged: await gear.built
	add_child(med)
	if staged: await get_tree().process_frame
	if not staged or preview: get_parent().illuminate(state)
	if staged: await get_tree().process_frame
	add_child(guide)
	add_child(feeding)
	add_child(hatch)
	if preview: soundscape.free()
	elif not staged: add_child(soundscape)
	day_clock=preload("res://dayclock.gd").new()
	add_child(day_clock)
	add_child(clearance)
	var spawning=preload("res://spawning.gd").new()
	spawning.name="SpawnSite"
	spawning.shop=self
	water.add_child(spawning)
	add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.color = Color("09282999")
	var board = Panel.new()
	modal.add_child(board)
	board.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	board.offset_left=-465
	board.offset_right=465
	board.offset_top=-286
	board.offset_bottom=286
	board.add_theme_stylebox_override("panel",style("f6f2e6","abc4b7",22))
	for i in 8:
		tabs.append(btn(put(board,Button.new(),18+i*102,19,98,45),["常规商店","每日商店","我的仓库","设备","窗景","鱼食","繁殖设备","家具"][i],show_page.bind(i)))
	btn(put(board,Button.new(),837,19,69,45),"关闭",show_page.bind(-1))
	put(board,hint,20,68,890,32)
	var sc = put(board,ScrollContainer.new(),24,109,886,354)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(grid)
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",14)
	grid.add_theme_constant_override("v_separation",13)
	put(board,notice,15,470,900,45)
	caption(put(board,shop_footer,14,520,902,32),"新鱼检疫 5 分钟，不占主缸位置。期满可继续暂养，有空位时手动移入主缸。",16,"806c52")
	btn(put(board,batch_button,494,517,198,43),"批量检疫",func(): batches.manage())
	btn(put(board,sill_button,332,517,266,43),"主缸盆栽与日光",open_sill,true)
	btn(put(board,equip_btn,704,517,201,43),"野采装备室",open_outfit,true)
	if staged: await get_tree().process_frame
	if not get_parent().has_meta("portrait"): hatch.resume_game()
	if catches>0 or away>0 or not state.has("saved_at"): save_game()
	if pending_room: pending_room.prepare_shore()
	rotate_stock(day_key())
	show_page(-1)
	if preview:
		assembled.emit()
		return
	add_child(journal)
	if staged: await get_tree().process_frame
	add_child(diary)
	if staged: await get_tree().process_frame
	if has_node("/root/Preferences"):
		add_to_group("localized_hud")
		settings_button=gear_button(self,0,176)
		settings_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT,Control.PRESET_MODE_KEEP_SIZE)
		settings_button.position=Vector2(get_viewport().get_visible_rect().size.x-126,176)
	btn(put(self,room_button,708,90,115,46),"鱼缸房间",enter_room,true)
	move_child(room_button,journal.inbox.get_index())
	btn(put(self,creek_button,978,176,149,42),"寻鱼之旅",show_page.bind(8),true)
	move_child(creek_button,journal.inbox.get_index())
	if catches:
		gear.message="野采归来 · %d 尾检疫中"%catches
		gear.message_end=now()+8
	storage=preload("res://stockroom.gd").new()
	add_child(storage)
	batches=preload("res://batch_pool.gd").new()
	add_child(batches)
	alerts=preload("res://fish_alerts.gd").new()
	add_child(alerts)
	if staged: await get_tree().process_frame
	if staged: add_child(soundscape)
	creek_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT,Control.PRESET_MODE_KEEP_SIZE)
	creek_button.offset_left=-240
	creek_button.offset_right=-134 if settings_button else -91
	creek_button.offset_top=176
	creek_button.offset_bottom=218
	drawer=preload("res://tank_drawer.gd").new()
	add_child(drawer)
	setup_picker()
	assembled.emit()

func fish_scale(fish):
	return Models.size_for(fish,gear.LENGTH[int(state.tier)])

func spawn(i):
	var fish = Models.make(STOCK[int(state.owned[i].id)][0])
	fish.palette = family.palette(state.owned[i])
	fish.female=state.owned[i].female
	var entry=state.owned[i]
	fish.set_meta("record",entry)
	fish.tag_number=int(entry.uid)
	water.add_child(fish)
	fish.temperament(int(entry.nature),entry.stride)
	fish.scale=fish_scale(fish)
	var slot=i%25
	fish.position=Vector3((slot%5-2)*1.21,1.25+(int(slot/5.0)%5)*.37+.15*(slot%3),.32-(slot%3)*.32)
	if state.tier==0:
		fish.position=Vector3((i%3-1)*1.75,1.35+(i%3)*.52,.3-(i%3)*.3)
	fish.choose_goal()
	previews[i]=fish

var switcher := Button.new()
var slots := HBoxContainer.new()
var note := Label.new()
var viewing := false
var elapsed := -1.0
var cycle := 0

func unlock_bays():
	if nursery:
		family.expand()
		return
	med.room.open_menu()

func toggle_pool():
	if elapsed>=0: return
	viewing=not viewing or nursery
	if viewing:
		med.assign()
		quarantine_page=0
		for patient in state.owned:
			if not patient.inside:
				quarantine_page=floori(patient.bay_id/3.)
				break
	nursery=false
	show_page(-1)

func rebuild_pool():
	var saved=[]
	for sc in slots.get_children():
		if sc is ScrollContainer: saved.append(sc.scroll_vertical)
	babies.clear()
	next_group.hide()
	var pool=get_parent().pool
	for fish in pool.get_children():
		if fish.has_meta("patient"): fish.queue_free()
	for b in slots.get_children():
		slots.remove_child(b)
		b.queue_free()
	if nursery:
		build_fry(pool)
		if group_page==last_group: restore_pool.call_deferred(slots.get_children(),saved)
		last_group=group_page
		return
	med.assign()
	var pages=med.layout.size()
	quarantine_page%=pages
	next_group.show()
	next_group.text=tr("换组")+" %d/%d"%[quarantine_page+1,pages]
	upgrade_pool.text="检疫区扩容"
	upgrade_pool.disabled=false
	var k=int(med.layout[quarantine_page])
	note.text=("%s  %d cm · "+tr("体长")+" %s · "+tr("滚轮缩放"))%[tr(med.room.LABEL[k]),med.room.WIDTH[k],["≤12 cm","12–32 cm","＞32 cm"][k]]
	med.room.rebuild()
	for bay in med.room.COUNT[k]:
		var b=Button.new()
		slots.add_child(b)
		b.custom_minimum_size=Vector2(276,59)
		var entry=med.patient(bay)
		if not entry:
			btn(b,tr("空位")+"  %02d"%(quarantine_page*3+bay+1),func(): pass)
			b.disabled=true
			continue
		var i=state.owned.find(entry)
		b.set_meta("slot",i)
		btn(b,"",admit.bind(i),true)
	update_pool()

var last_group=-1
func restore_pool(nodes,saved):
	await get_tree().process_frame
	for i in mini(nodes.size(),saved.size()):
		if is_instance_valid(nodes[i]): nodes[i].scroll_vertical=saved[i]

func update_pool():
	if nursery:
		update_fry()
		return
	for b in slots.get_children():
		if not b.has_meta("slot"): continue
		var entry=state.owned[b.get_meta("slot")]
		var left=maxi(0,ceili(entry.until-now()))
		b.tooltip_text="出售单价 %d 金币"%SalePrice.quote(self,entry).total
		b.disabled=left>0
		b.text=tr(Models.title(STOCK[int(entry.id)][0]))+sex(entry)+"  ·  "+(tr("检疫")+" %02d:%02d"%[int(left/60.0),left%60] if left else "选择鱼缸")

func quarantine_count():
	return state.owned.size()-previews.size()

func main_full():
	return previews.size()>=CAP

func residents():
	return previews.values().filter(func(f): return f.visible)

func fill():
	if elapsed>=0 or viewing: return
	if not state.wet:
		state.wet=true
		for item in state.decor:
			if item.kind==3: preload("res://soak.gd").resume(item,state.playtime)
		state.tint_elapsed=0.
		if not save_game():
			state.wet=false
			for item in state.decor:
				if item.kind==3: preload("res://soak.gd").pause(item,state.playtime)
			state.tint_elapsed=0
		refresh()
		return
	gear.change_start=state.get("level",1.)
	elapsed=0
	garden.sync()
	gear.sync()
	guide.update()
	action.show()
	action.disabled=true
	skip_water.show()
	icons.hide()
	var tank=get_parent()
	tank.hose.show()
	var list=residents()
	list.shuffle()
	var curious=randi_range(0,mini(3,list.size()))
	var x=0.0
	if list.size():
		x=clampf(list[cycle%list.size()].position.x+.4,-1.1,1.1)
	tank.hose.position=Vector3(x,4.6,.26)
	for j in list.size():
		var f=list[j]
		f.react(Vector3(x,.81+j*.23,.26),j<curious)
	cycle+=1
	service(0)

func skip_exchange():
	if elapsed<0.: return
	service(20.-elapsed)

func service(dt):
	var previous=elapsed
	elapsed+=dt
	gear.exchange(previous,elapsed)
	var tank=get_parent()
	var initial=gear.change_start
	var ratio=initial*(1.-smoothstep(1.,6.,elapsed)/3.)
	ratio=lerpf(ratio,1.,smoothstep(13.2,18.4,elapsed))
	tank.water_height(ratio)
	tank.exchange(elapsed)
	if previous<11.8 and elapsed>=11.8:
		var list=residents()
		list.shuffle()
		var count=randi_range(0,mini(3,list.size()))
		for j in list.size():
			list[j].react(Vector3(1.86,1.8+j*.15,-.28),j<count)
	if (elapsed>=6.5 and elapsed<11.8) or elapsed>=18.8:
		for f in residents():
			if f.servicing:
				f.servicing=false
				f.approach=false
				f.choose_goal()
	for f in residents(): f.ceiling=tank.surface[1].position.y
	action.text=("抽水中" if elapsed<7.4 else ("添加稳定剂" if elapsed<11.8 else "补水中"))+"   %d%%"%roundi(ratio*100)
	if elapsed>=19.8:
		elapsed=-1
		skip_water.hide()
		for f in residents():
			f.servicing=false
			f.approach=false
			f.choose_goal()
		state.level=1.
		gear.complete_change(now(),game_day())
		tank.hose.hide()
		action.disabled=false
		icons.show()
		refresh()

func translate_hud():
	if walking: return
	if page>=0 and modal.visible: show_page(page)
	else: refresh()

func refresh():
	get_parent().room_size(20 if viewing else gear.LENGTH[int(state.tier)],state.get("sill",{}))
	water.visible = state.wet and not viewing
	get_parent().pool.visible=viewing and nursery
	if med.room.is_inside_tree():
		med.room.visible=viewing and not nursery
		if not med.room.visible and med.room.cam.current: get_parent().get_child(0).make_current()
	switcher.text="回主缸" if viewing and not nursery else tr("检疫池")+"  "+str(quarantine_count())
	slots.visible=viewing and page<0
	note.visible=slots.visible
	upgrade_pool.visible=slots.visible
	note.text="游戏检疫 5 分钟  ·  现实中需更长时间"
	slots.offset_top=-122
	if slots.visible: rebuild_pool()
	action.text = "换水" if state.wet else "注入清水"
	if elapsed<0: gear.water_status()
	action.visible = not viewing and page<0
	garden.sync()
	gear.sync()
	if garden.editing: water.hide()
	caption(hud,"#%d  %dcm ▾ Lv.%d"%[state.order.find(int(state.tier))+1,gear.LENGTH[int(state.tier)],level()],14,"fff2c8")
	hud.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	if not hud.has_node("Totals"):
		var totals=put(hud,Label.new(),241,0,326,57)
		totals.name="Totals"
	hud.get_node("Totals").visible=not viewing
	caption(hud.get_node("Totals"),tr("金币 %d    主缸 %d/%d    检疫 %d/%d")%[state.coins,previews.size(),CAP,quarantine_count(),state.bays],17)
	hud.get_node("Totals").add_theme_color_override("font_color",Color.WHITE)
	guide.update()
	if viewing: hud.text=(tr("检疫池")+"    %d/%d    ·    "+tr("金币")+" %d")%[quarantine_count(),state.bays,state.coins]
	if nursery: hud.text=(tr("育苗区")+"   %d/%d   ·   "+tr("金币")+" %d")%[state.fry.size(),family.capacity(),state.coins]
	tick_breeding()
	update_hint()

func update_hint():
	batch_button.text="批量检疫  ·  %d 尾"%state.batch_fish.size()
	if TranslationServer.get_locale() not in ["zh_CN","zh_TW"]:
		caption(hint,"Lv. %d   ·   XP %d/50      "%[level(),int(state.xp)%50]+hud.get_node("Totals").text,16)
		return
	caption(hint,"Lv. %d   ·   经验 %d/50     金币 %d     主缸 %d/%d    检疫 %d/%d      "%[level(),int(state.xp)%50,state.coins,previews.size(),CAP,quarantine_count(),state.bays]+["购鱼 +10 经验，首次入缸 +15","每次日出换新，稀有品系出现更少","检疫结束后可手动移入主缸","主缸设备","永久解锁窗景","每瓶 60 份，按缸内鱼数扣粮","卵生鱼繁殖缸专用","在鱼缸房间布置家具","寻鱼之旅 · 选择流域"][maxi(page,0)],16)

func open_sill():
	if preview or walking or viewing or garden.editing or elapsed>=0: return
	preload("res://sill_editor.gd").new().open(self)

func open_outfit():
	modal.hide()
	add_child(preload("res://field_kit.gd").new())

var scroll_positions={}
var cached_grids={}
var active_catalog=-1
var switch_id=0

func remember_scroll():
	if active_catalog>=0:
		scroll_positions[active_catalog]=grid.get_parent().scroll_vertical

func restore_scroll(id,p):
	await get_tree().process_frame
	if switch_id==id and page==p:
		grid.get_parent().scroll_vertical=scroll_positions.get(p,0)

# Keep built product models while the equipment configuration is unchanged.
# Live readings (temperature and water level) are refreshed separately.
func equipment_version():
	var fields=[state.order,Climate.tank_lamp(state),gear.available()>=.001,state.burden>0]
	for key in ["tier","blue","stored","devices","extras","sands","media","wet","lid","wand","ato",
			"daily_feed","heat_on","cool_fan","chiller","back_removed","hide_gear","concealed",
			"filter_size","light_size","filter_type","lamp_type","programs","timer","sunrise","sunset",
			"diffuser","gas_rate","gas_auto"]:
		fields.append(state.get(key))
	return fields.duplicate(true)

func select_catalog(p):
	var sc=grid.get_parent()
	var key=p if p in [0,1,3,4,5,7] else -1
	if not cached_grids: cached_grids[-1]=grid
	if not cached_grids.has(key):
		var next=GridContainer.new()
		next.add_theme_constant_override("h_separation",14)
		next.add_theme_constant_override("v_separation",13)
		sc.add_child(next)
		cached_grids[key]=next
	grid.hide()
	grid=cached_grids[key]
	grid.show()
	active_catalog=p
	var stamp=[TranslationServer.get_locale(),state.daily.duplicate() if p==1 else null,state.furnishings.duplicate() if p==7 else null]
	if p==3: stamp.append(equipment_version())
	if p==4: stamp.append([state.vista,state.views.duplicate(),state.cloud_seed])
	if p==5: stamp.append([state.food.duplicate(),state.sprinkles.duplicate()])
	if key!=-1 and grid.get_meta("version",[])==stamp:
		if p==0: update_unlocks()
		return true
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	grid.set_meta("version",stamp)
	return false

func update_unlocks():
	if grid.get_meta("level",-1)==level(): return
	grid.set_meta("level",level())
	for panel in grid.get_children():
		var id=panel.get_meta("stock_id",-1)
		if id<0 or panel.get_meta("locked",false)==(level()<STOCK[id][1]): continue
		var pos=panel.get_index()
		grid.remove_child(panel)
		panel.queue_free()
		card(id,id)
		grid.move_child(grid.get_child(-1),pos)

func show_page(p,msg=""):
	if p==2 and storage!=null:
		storage.open()
		return
	remember_scroll()
	switch_id+=1
	selling=-1
	page=p
	modal.visible = p>=0
	hud.visible = p<0
	icons.visible = p<0
	if p<0:
		active_catalog=-1
		refresh()
		if room_return and not viewing: return_to_room.call_deferred()
		return
	update_hint()
	action.hide()
	var reused=select_catalog(p)
	restore_scroll.call_deferred(switch_id,p)
	sill_button.visible=p==7 and not viewing and not walking
	equip_btn.visible=p in [0,1,3,8]
	shop_footer.size.x=666 if equip_btn.visible else 902
	shop_footer.visible=p<5
	shop_footer.text="点击设备图放大   ·   右键拖动旋转   ·   滚轮缩放" if p==3 else "新鱼检疫 5 分钟，不占主缸位置。期满可继续暂养，有空位时手动移入主缸。"
	if p==4: shop_footer.text="选择窗外风景   ·   切换后回到房间欣赏"
	batch_button.visible=p in [0,1]
	if batch_button.visible:
		shop_footer.size.x=470
		shop_footer.text="点鱼图看游姿   ·   批量购鱼独立检疫 5 分钟"
	for i in 8: paint(tabs[i],i==p)
	if msg=="" and p in [0,1] and quarantine_count()>=state.bays: msg="单尾检疫位已满，可选择批量购买，使用独立检疫池。"
	elif msg=="" and p in [0,1,2] and not state.wet: msg="可先购买并检疫，移入主缸前请注水。"
	elif msg=="" and p in [0,1] and main_full(): msg="主缸已满，仍可购鱼。检疫结束后可继续暂养。"
	elif msg=="" and p==2 and state.owned.is_empty(): msg="仓库里还没有鱼，去商店挑选第一条吧。"
	elif msg=="" and p==1: msg="今日特选不受等级限制，每个品系可重复购买。"
	caption(notice,msg,17,"955124")
	grid.columns=2 if p==8 else 3
	if p==3:
		notice.text=tr("当前主缸 %d cm   ·   向下滚动查看探测设备与新缸规格")%gear.LENGTH[int(state.tier)] if msg=="" else msg
		notice.text+="    ·    "+tr("成长与繁育")+" ×%.2f"%state.fish_rate
		if reused:
			gear.water_status()
			gear.update_thermal()
		else:
			med.offer()
			gear.cards()
		return
	if reused:
		if p==4: notice.text=msg if msg else "每款 500 金币，永久解锁。已购窗景可免费切换。"
		if p==5:
			notice.text=msg
			feeding.describe()
		if p==7: notice.text="右键拖动旋转家具   ·   购买后到房间布置"
		return
	if p==8:
		preload("res://creek_log.gd").atlas(self)
		return
	if p==7:
		preload("res://interior.gd").catalog(self)
		return
	if p==6:
		hatch.cards()
		return
	if p==5:
		feeding.cards(msg)
		return
	if p==4:
		window_cards(msg)
		return
	var ids = [market_ids(),state.daily,range(state.owned.size())][p]
	for key in ids:
		var id = int(state.owned[key].id) if p==2 else int(key)
		card(id,int(key))

func card(id,index):
	var item = family.palette(state.owned[index]) if page==2 else family.palette({"id":id})
	var locked = page==0 and level()<item[1]
	var panel = Panel.new()
	panel.custom_minimum_size = Vector2(278,166)
	panel.set_meta("stock_id",id)
	panel.set_meta("locked",locked)
	grid.add_child(panel)
	if page==0:
		# Keep a stable grid extent, but only build controls near the visible rows.
		var list=grid.get_parent()
		await get_tree().process_frame
		while is_instance_valid(panel) and panel.is_inside_tree():
			if not panel.is_visible_in_tree() or not list.get_global_rect().grow(182.).intersects(panel.get_global_rect()):
				await get_tree().create_timer(.10).timeout
			else: break
		if not is_instance_valid(panel) or not panel.is_inside_tree(): return
	var frame = style("eaeeee" if locked else "f4ffdf","acb4b2" if locked else "98d56b",18)
	frame.border_width_bottom = 5
	panel.add_theme_stylebox_override("panel",frame)
	var art = preload("res://portrait.gd").new()
	art.locked = locked
	art.palette = item
	art.female=page==2 and state.owned[index].female
	put(panel,art,7,28,264,85)
	caption(put(panel,Label.new(),4,4,270,26),"未解锁" if locked else tr(Models.title(item[0]))+"  ·  "+(sex(state.owned[index])+" #"+state.owned[index].uid if page==2 else (("6–8 cm" if item[0]=="刚果灯" else str(Models.cm(item[0]))+" cm") if item[0] in Models.SHAPE else tr(item[7]))),15)
	if id>=62 and not locked:
		panel.tooltip_text=preload("res://riffle.gd").NOTES[id-60]
	elif id in [31,32] and not locked:
		panel.tooltip_text=preload("res://riffle.gd").NOTES[id-31]
	elif id>=44 and id<58 and not locked:
		panel.tooltip_text=["Pterophyllum scalare · 银底纵带","P. scalare · 金额白身","P. scalare · 深墨鳞缘","P. scalare · 碎墨斑","P. scalare · 蓝色选育型","Pterophyllum altum · 高身长鳍","Symphysodon discus · 中央粗带","Symphysodon · 红底蓝绿曲纹","Symphysodon · 通体冰蓝","Symphysodon · 橙红白色网纹","Symphysodon · 红身浅面","Symphysodon · 珍珠底红豹点","Carassius auratus · 草岸寻底","Hemiculter leucisculus · 表层巡游"][id-44]
		if id<56: panel.tooltip_text+=("\n喜缓流和高草，留足上下空间" if id<50 else "\n同伴间松散结群，偶尔俯身觅食")
	if id in preload("res://lineage.gd").DRAGONS and not locked:
		panel.tooltip_text=(["Channa bleheri · 七彩雷龙 · 阿萨姆\n无腹鳍，双亲守护浮卵","Channa asiatica · 月鳢（珍珠赤雷龙）\n尾柄眼斑，双亲巡护","Channa aurantimaculata · 黄金眼镜蛇雷龙\n雄鱼口孵，领地性强","Channa argus · 乌鳢（黑鱼）\n草岸伏击，双亲护幼"]+preload("res://lineage.gd").CARDS)[id-35]+("\n防跳网必备 · 留足游动空间 · 体长不能超过缸长的 32%" if id==42 else "\n防跳网必备 · 建议单养 · 体长不能超过缸长的 32%")
		if page==2: panel.tooltip_text+="\n熟悉度 %d / 100"%state.owned[index].get("bond",0)
	if not locked:
		caption(put(panel,Label.new(),189,78,83,26),"%d–%d°C"%Climate.band(id),13,"236759")
		caption(put(panel,Label.new(),5,78,58,26),RANK[item[3]],13,"6b7a58")
	var b = put(panel,Button.new(),18,112,242,42)
	if page==2:
		btn(b,"",admit.bind(index),true)
		b.set_meta("slot",index)
		update_slot(b)
	else:
		if locked:
			btn(b,tr("Lv. %d 解锁")%item[1],func(): pass)
			b.disabled=true
		else:
			var hit=put(panel,Button.new(),7,28,264,83)
			preload("res://product_view.gd").decorate(hit,Models.title(item[0]),"查看游动模型")
			if panel.tooltip_text!="": hit.tooltip_text+="\n"+panel.tooltip_text
			hit.pressed.connect(func():
				var popup=preload("res://fish_inspector.gd").new()
				panel.add_child(popup)
				popup.inspect(self,art.palette,art.female))
			b.position.x=7
			b.size.x=87
			btn(b,tr("公鱼 %d")%item[2],func(): buy(id,false,panel.get_meta("royal",false)),true)
			var mother=btn(put(panel,Button.new(),97,112,87,42),tr("母鱼 %d")%item[2],func(): buy(id,true,panel.get_meta("royal",false)),true)
			var bulk=btn(put(panel,Button.new(),187,112,84,42),"批量购买",func(): batches.order(id,panel.get_meta("royal",false)))
			for button in [b,mother,bulk]:
				button.add_theme_font_size_override("font_size",15)
			if id in range(39,44):
				var pick=put(panel,Button.new(),6,31,63,29)
				paint(pick,false)
				pick.toggle_mode=true
				pick.text="精英"
				pick.tooltip_text="切换精英外观与售价 · "+preload("res://lineage.gd").TITLES[id-39]
				pick.add_theme_font_size_override("font_size",14)
				pick.toggled.connect(func(on):
					paint(pick,on)
					panel.set_meta("royal",on)
					art.palette=family.palette({"id":id,"elite":on})
					art.render()
					for button in [b,mother]:
						var sex_f=button==mother
						button.text=("母" if sex_f else "公")+("★ " if on else "鱼 ")+str(item[2]*(5 if on else 1))
				)
			mother.mouse_entered.connect(art.preview.bind(true))
			mother.mouse_exited.connect(art.preview.bind(false))

func update_slot(b):
	var entry = state.owned[b.get_meta("slot")]
	var left = maxi(0,int(entry.until)-now())
	if lid_lock(b,entry): return
	if entry.uid in state.suite:
		b.disabled=true
		b.text="繁殖缸   ·   已保留席位"
		return
	if not entry.inside and not left and main_full():
		b.disabled=true
		b.text="检疫完成 · 主缸已满，暂养中"
		return
	b.disabled = not entry.inside and left>0
	b.text = ("确认卖回  %d 金币" % SalePrice.quote(self,entry).total if selling==b.get_meta("slot") else "主缸   ·   卖回") if entry.inside else ("检疫中    %02d:%02d"%[int(left/60.0),left%60] if left else "移入主缸")

func buy(id,female=false,royal=false):
	var item = STOCK[id].duplicate()
	if royal and id in range(39,44): item[2]*=5
	elif royal: return
	if page==1 and state.day!=day_key():
		rotate_stock(day_key())
		show_page(1,"每日商店已刷新，请重新选择。")
		return
	if not ((page==0 and level()>=item[1]) or (page==1 and id in state.daily)): return

	if not med.fits(id,female,royal):
		notice.text="缺少合适尺寸的空缸，请到检疫区扩容"
		return
	if quarantine_count()>=state.bays:
		notice.text="单尾检疫位已满，可选择批量购买，使用独立检疫池。"
		return
	if state.coins<item[2]:
		notice.text="金币不足"
		return
	state.coins-=item[2]
	state.xp+=10
	var serial=state.serial
	state.owned.append({"id":id,"until":now()+300,"inside":false,"female":female})
	if royal: state.owned.back().elite=true
	family.register(state.owned.back(),"商店")
	if not save_game():
		state.book.erase(state.owned.pop_back().uid)
		state.serial=serial
		state.coins+=item[2]
		state.xp-=10
		notice.text="无法保存，本次购买已取消。"
		return
	soundscape.purchase()
	update_hint()
	if page==0: update_unlocks()
	notice.text=Models.title(item[0])+"已送检疫  ·  检疫位 %d / %d  ·  余 %d 金币"%[quarantine_count(),state.bays,state.coins]

const LID_NOTE="雷龙喜欢跳缸，请先在目标缸的设备页安装磁吸防跳网"
func needs_lid(e,dest):
	if int(e.id) not in preload("res://lineage.gd").DRAGONS: return false
	if dest<0: return dest in [storage.db.POND,storage.db.LOTUS]
	return not (state if dest==state.tier else state.racks.get(str(dest),{})).get("lid",false)

func lid_lock(b,entry):
	var locked=not entry.inside and needs_lid(entry,state.tier)
	b.tooltip_text=LID_NOTE if locked else ""
	if locked:
		b.disabled=true
		b.text="雷龙爱跳缸 · 请先装防跳网"
	return locked

func too_large(e,tier):
	return e.get("cm",Models.cm(STOCK[int(e.id)][0]) if int(e.id)>=35 else 0.)>gear.LENGTH[int(tier)]*.32

func admit(i):
	var entry = state.owned[i]
	if entry.inside:
		if entry.get("protected_sale",false):
			notice.text="请先在仓库解锁"
			return
		if entry.uid in state.suite or entry.due>0 or family.busy(entry.uid):
			notice.text="繁殖期间暂不能出售"
			return
		if selling!=i:
			selling=i
			var offer=SalePrice.quote(self,entry)
			notice.text=(offer.detail+" · 加价 %d 金币。"%offer.bonus if offer.bonus else "")+"卖回将删除日记，再次点击确认。"
			for panel in grid.get_children(): update_slot(panel.get_child(-1))
			return
		var price = SalePrice.quote(self,entry).total
		var before_sale=state.duplicate(true)
		clear_sold(entry)
		state.coins+=price
		state.owned.remove_at(i)
		if not save_game():
			state=before_sale
			notice.text="无法保存，卖回已取消。"
			return
		previews[i].queue_free()
		var remaining = {}
		for key in previews:
			if key!=i: remaining[key-1 if key>i else key]=previews[key]
		previews=remaining
		show_page(2,"卖回成功，获得 %d 金币。"%price)
		return
	if now()>=entry.until and elapsed<0: storage.choose_home(SalePrice.CHECK,[entry.uid])

func _process(_dt):
	if preview: return
	room_button.visible=page<0 and not viewing and not garden.editing and elapsed<0 and not journal.shade.visible and not diary.shade.visible and not feeding.death_layer.visible
	if settings_button: settings_button.visible=room_button.visible and feeding.selected<0
	if tank_picker:
		tank_picker.visible=room_button.visible and feeding.selected<0 and not drawer.closed
		if not tank_picker.visible or not hud.visible: tank_list.hide()
	creek_button.visible=room_button.visible and feeding.selected<0
	state.playtime+=_dt
	if not preview:
		Climate.advance(state,state.playtime)
		gear.level_step(_dt)
	if page==4:
		for panel in grid.get_children():
			panel.get_node("View").material.set_shader_parameter("motion",state.playtime)
	get_parent().illuminate(state)
	if viewing: get_parent().beams.hide()
	if elapsed>=0: service(_dt)
	if last==now(): return
	last=now()
	RiverLife.tick(self,state.playtime)
	feeding.recover(last)
	hatch.settle(last)
	if last%15==0: hatch.attempt(last)
	tick_breeding()
	if alerts and not walking: alerts.tick()
	if slots.visible: update_pool()
	if not state.wet and now()%15==0: save_game()
	var day = day_key()
	if day!=state.day:
		rotate_stock(day)
		if page==1: show_page(1,"每日商店已刷新")


func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel") and modal.visible and page>=0 and page!=2: show_page(-1)





var nursery := false
var nursery_btn := Button.new()


var babies := []
var choice := ConfirmationDialog.new()
var selected := -1

func sex(entry):
	return tr("母鱼") if entry.female else tr("公鱼")

func setup_breeding():

	note.add_child(upgrade_pool)
	upgrade_pool.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	upgrade_pool.offset_left=6
	upgrade_pool.offset_right=200
	upgrade_pool.offset_top=-20
	upgrade_pool.offset_bottom=20
	btn(upgrade_pool,"扩容",unlock_bays,true)
	upgrade_pool.add_theme_font_size_override("font_size",16)
	upgrade_pool.clip_text=true
	note.add_child(next_group)
	next_group.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	next_group.offset_left=-239
	next_group.offset_right=-135
	next_group.offset_top=-20
	next_group.offset_bottom=20
	btn(next_group,"换组",switch_group,true)
	next_group.add_theme_font_size_override("font_size",16)
	next_group.clip_text=true
	next_group.hide()
	add_child(choice)
	choice.title="育苗区 · 成鱼去向"
	choice.ok_button_text="选择鱼缸"
	choice.cancel_button_text="取消"
	choice.add_button("出售",true,"sell")
	choice.confirmed.connect(func():
		if selected>=0 and selected<state.fry.size(): storage.choose_home(SalePrice.FRY,[state.fry[selected].uid])
		selected=-1)
	choice.custom_action.connect(func(_key): sell_fry())

func toggle_nursery():
	if elapsed>=0: return
	group_page=0
	nursery=not nursery
	viewing=nursery
	show_page(-1)

func clock_text(seconds):
	return "%02d:%02d"%[int(seconds/60.0),int(seconds)%60]

func tick_breeding():
	if journal and journal.is_inside_tree(): family.tick()
	nursery_btn.text="回主缸" if nursery else tr("育苗区")+"  "+str(state.fry.size())

var next_group=Button.new()
var group_page=0
# Game seconds. New species can override the family defaults.
const GROWTH={"神仙鱼":[660,405],"七彩":[790,480],"溪鱼":[480,270],"孔雀鱼":[300,180],"灯鱼":[420,240],"雷龙鱼":[900,540]}
const FAMILY_BY_NAME={"双斑吻虾虎鱼":"溪鱼","周氏吻虾虎鱼":"溪鱼","紫身枝牙虾虎鱼":"溪鱼","西蒙氏枝牙虾虎鱼":"溪鱼","线纹平鳍鳅":"溪鱼","星点腹吸鳅":"溪鱼","大斑小精灵":"溪鱼","中华鳑鲏":"溪鱼","麦穗鱼":"溪鱼","光唇鱼":"溪鱼","红尾旗灯":"灯鱼","银燕神仙":"神仙鱼","金头神仙":"神仙鱼","墨燕神仙":"神仙鱼","大理石神仙":"神仙鱼","蓝神仙":"神仙鱼","埃及神仙":"神仙鱼","黑格尔七彩":"七彩","红松石七彩":"七彩","蓝钻七彩":"七彩","鸽子红七彩":"七彩","红盖七彩":"七彩","豹点七彩":"七彩","鲫鱼":"溪鱼","白条":"溪鱼","冰火雷龙":"雷龙鱼","蓝月光雷龙":"雷龙鱼","巴卡雷龙":"雷龙鱼","七彩海象雷龙":"雷龙鱼","鬼王雷龙":"雷龙鱼","七彩雷龙":"雷龙鱼","月鳢":"雷龙鱼","黄金眼镜蛇雷龙":"雷龙鱼","乌鳢":"雷龙鱼","黄河鲤":"溪鱼","翘嘴鲌":"溪鱼","宽鳍鱲":"溪鱼","子陵吻虾虎鱼":"溪鱼","戴氏吻虾虎鱼":"溪鱼","红绿灯":"灯鱼","宝莲灯":"灯鱼","绿莲灯":"灯鱼","红鼻剪刀":"灯鱼","黑莲灯":"灯鱼","火焰灯":"灯鱼","黑裙鱼":"灯鱼","柠檬灯":"灯鱼","红眼灯":"灯鱼","刚果灯":"灯鱼","钻石灯":"灯鱼","玻璃血鳍":"灯鱼","洛雷托灯":"灯鱼","红扯旗":"灯鱼"}
const SPECIES_TIMES={}

func new_fry(id,birth,home=null):
	if home==null: home=state
	var stock=STOCK[id]
	var family=FAMILY_BY_NAME.get(stock[0],"孔雀鱼")
	var span=SPECIES_TIMES.get(stock[0],GROWTH[family])
	var factor=[1.0,1.25,1.6,2.0][stock[3]]
	factor/=home.fish_rate
	var sub_at=birth+roundi(span[0]*factor)
	return {"id":id,"home_tier":int(home.tier),"female":randi()%2==0,"born_at":birth,"sub_at":sub_at,"until":birth+roundi((span[0]+span[1])*factor),"inside":true}

func switch_group():
	last_group=-1
	if nursery: group_page+=1
	else: quarantine_page+=1
	rebuild_pool()

func fry_groups():
	var groups={}
	for i in state.fry.size():
		var id=int(state.fry[i].id)
		if not groups.has(id): groups[id]=[]
		groups[id].append(i)
	var bays=[]
	for indices_group in groups.values():
		for start in range(0,indices_group.size(),6):
			bays.append(indices_group.slice(start,start+6))
	return bays

func build_fry(pool):
	var bays=fry_groups()
	var pages=maxi(1,ceili(bays.size()/3.0))
	group_page=group_page%pages
	next_group.visible=pages>1
	next_group.text="换组 %d/%d"%[group_page+1,pages]
	slots.offset_top=-163
	var price=family.expansion_price()
	upgrade_pool.text="育苗已满级" if not price else "育苗扩容 +6 · %d 金"%price
	upgrade_pool.disabled=not price or state.coins<price
	upgrade_pool.tooltip_text="金币不足" if price>state.coins else "每次增加 6 个育苗位"
	note.text="同种合养  ·  点击成体选缸或出售"
	for bay in 3:
		var scroll=ScrollContainer.new()
		slots.add_child(scroll)
		scroll.custom_minimum_size=Vector2(276,96)
		scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		var col=VBoxContainer.new()
		scroll.add_child(col)
		col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var n=group_page*3+bay
		if n>=bays.size():
			var empty=Button.new()
			col.add_child(empty)
			empty.custom_minimum_size.y=44
			btn(empty,"空池",func(): pass)
			empty.disabled=true
			continue
		var indices=bays[n]
		for row in indices.size():
			var i=indices[row]
			var b=Button.new()
			col.add_child(b)
			b.custom_minimum_size.y=44
			btn(b,"",pick_fry.bind(i),true)
			b.add_theme_font_size_override("font_size",16)
			babies.append([i,null,b,bay,row,-1])
		if indices.size()>2: note.text="滚轮翻看  ·  点击成体选缸或出售"
	update_fry()

func update_fry():
	var stamp=now()
	for pair in babies:
		var e=state.fry[pair[0]]
		var stage=0 if stamp<e.sub_at else (1 if stamp<e.until else 2)
		var stock=family.palette(e)
		if stage!=pair[5]:
			var f
			if stage==0:
				f=preload("res://fry.gd").new()
				f.family=FAMILY_BY_NAME.get(stock[0],"孔雀鱼")
			else:
				f=Models.make(stock[0])
				f.subadult=stage==1
			f.palette=stock
			f.female=e.female
			f.bay=pair[3]
			f.set_meta("patient_uid",e.uid)
			f.set_meta("patient",true)
			get_parent().pool.add_child(f)
			var row=pair[4]
			f.position=Vector3((f.bay-1)*2.78-.32+row%2*.64,1.25+(row%3)*.57,.3-row%2*.6)
			f.choose_goal()
			if pair[1]!=null:
				var old=pair[1]
				f.position=old.position
				f.heading=old.heading
				f.rotation=old.rotation
				f.goal=old.goal
				f.phase=old.phase
				f.speed=old.speed
				old.queue_free()
			f.scale=Models.size_for(f,48.)*[.1,2.0/3.0,1.0][stage]
			pair[1]=f
			pair[5]=stage
		var left=int(e.sub_at if stage==0 else e.until)-stamp
		pair[2].disabled=stage<2
		pair[2].text=family.label(e.uid)+" · "+["幼苗 ","亚成 ","成体"][stage]+(clock_text(left) if stage<2 else " · %d 金"%fry_price(e))
		pair[2].clip_text=true
		pair[2].tooltip_text=pair[2].text

func pick_fry(i):
	if i>=state.fry.size() or state.fry[i].until>now(): return
	selected=i
	var e=state.fry[i]
	choice.get_ok_button().disabled=false
	choice.dialog_text=STOCK[int(e.id)][0]+sex(e)+"已长成，可出售获得 %d 金币。\n出售将删除该鱼日记，想保留请送入仓库。"%fry_price(e)
	var offer=SalePrice.quote(self,e,true)
	if offer.bonus: choice.dialog_text+="\n"+offer.detail+" · 已含加价 %d 金币"%offer.bonus
	choice.popup_centered()

func fry_price(e):
	return SalePrice.quote(self,e,true).total

func clear_sold(e):
	state.journals.erase(e.uid)
	var record=state.book[e.uid]
	record.sold=true
	for field in ["playmates","pairings","arrived","born_at","sub_at","adult_at"]:
		record.erase(field)

func sell_fry():
	if selected<0 or selected>=state.fry.size(): return
	var e=state.fry[selected]
	selected=-1
	choice.hide()
	var problem=storage.db.move(SalePrice.FRY,[e.uid],SalePrice.SALE)
	if problem: note.text=problem

func game_day():
	return 1+floori(state.playtime/1200.)

func day_key():
	return "sunrise-"+str(game_day())

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and room_return: room_return.capture=false
	if not preview and not walking and what==NOTIFICATION_WM_CLOSE_REQUEST and state.has("playtime"):
		if diary and diary.is_inside_tree(): diary.save()
		save_game()

const VIEWS=["晴空","城市景","海景","森林景"]
const VIEW_PRICE=500
func window_cards(msg):
	notice.text=msg if msg else "每款 500 金币，永久解锁。已购窗景可免费切换。"
	for id in [1,2,3,0]:
		var active=state.vista==id
		var owned=id in state.views
		var b=gear.offer(VIEWS[id],"",VIEW_PRICE,"使用中" if active else "",choose_window.bind(id))
		if owned and not active: b.text="切换窗景"
		var preview=put(b.get_parent(),ColorRect.new(),10,39,258,56)
		preview.name="View"
		preview.material=ShaderMaterial.new()
		preview.material.shader=preload("res://postcard.gdshader")
		preview.material.set_shader_parameter("vista",id)
		preview.material.set_shader_parameter("seed_offset",state.cloud_seed)

func choose_window(id):
	var old=state.duplicate(true)
	if id not in state.views:
		if state.coins<VIEW_PRICE:
			notice.text="还差 %d 金币即可解锁%s"%[VIEW_PRICE-state.coins,VIEWS[id]]
			return
		state.coins-=VIEW_PRICE
		state.views.append(id)
	state.vista=id
	if not save_game():
		state=old
		notice.text="保存失败，已恢复原窗景与金币"
		return
	get_parent().illuminate(state)
	show_page(4,"已换上"+VIEWS[id])
