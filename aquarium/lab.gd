extends Node3D
const Catalog=preload("res://shop.gd")
const Family=preload("res://family.gd")
var school=[]
var cam=Camera3D.new()
var breed=OptionButton.new()
var sex=OptionButton.new()
var stage=OptionButton.new()
var fin_type=OptionButton.new()
var count=Label.new()
var focus=Button.new()
var pause=Button.new()
var zoomed=true
var frozen=false

func button(row,b,title,cb):
	row.add_child(b)
	b.text=title
	b.custom_minimum_size.y=43
	b.add_theme_font_size_override("font_size",17)
	if cb: b.pressed.connect(cb)
	var style=StyleBoxFlat.new()
	style.bg_color=Color("165363")
	style.set_corner_radius_all(10)
	style.content_margin_left=15
	style.content_margin_right=15
	b.add_theme_stylebox_override("normal",style)
	return b

func _ready():
	get_window().title="草缸模拟器  ·  小鱼测试缸"
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.environment=Environment.new()
	cam.environment.background_mode=Environment.BG_COLOR
	cam.environment.background_color=Color("092136")
	cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color=Color("e5faff")
	cam.environment.ambient_light_energy=.74
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-34,-27,0)
	sun.light_energy=1.38
	var ui=CanvasLayer.new()
	add_child(ui)
	var row=HBoxContainer.new()
	ui.add_child(row)
	row.position=Vector2(24,20)
	row.add_theme_constant_override("separation",9)
	count.custom_minimum_size.x=170
	count.add_theme_font_size_override("font_size",21)
	row.add_child(count)
	for b in [breed,sex,stage,fin_type]: button(row,b,"",null)
	for item in Catalog.STOCK: breed.add_item(item[0])
	breed.select(11)
	for name_ in ["公鱼","母鱼"]: sex.add_item(name_)
	for name_ in ["成鱼","亚成","幼苗"]: stage.add_item(name_)
	for name_ in ["原生鳍型","普通","小C","大C","粗C","长鳍","缎带"]: fin_type.add_item(name_)
	button(row,Button.new(),"放入",spawn)
	button(row,Button.new(),"全品种",all_fish)
	button(row,Button.new(),"清空",clear)
	var bar=HBoxContainer.new()
	ui.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bar.position=Vector2(24,get_viewport().get_visible_rect().size.y-68)
	bar.add_theme_constant_override("separation",12)
	button(bar,focus,"",toggle)
	button(bar,pause,"暂停",freeze)
	button(bar,Button.new(),"移出最后一条",remove_last)
	var note=Label.new()
	bar.add_child(note)
	note.text="   特写跟随最后放入的小鱼    /    不限数量    /    不读写游戏存档"
	spawn()

func spawn():
	var id=breed.selected
	var f=preload("res://fry.gd").new() if stage.selected==2 else preload("res://guppy.gd").new()
	f.palette=Catalog.STOCK[id].duplicate()
	f.palette.append(Family.FIN.get(id,"普通") if fin_type.selected==0 else fin_type.get_item_text(fin_type.selected))
	f.female=sex.selected==1
	f.subadult=stage.selected==1
	add_child(f)
	f.position=Vector3(randf_range(-2.7,2.7),randf_range(.96,2.7),randf_range(-.75,.75))
	f.scale=Vector3.ONE*[.8,.53,.08][stage.selected]
	f.choose_goal()
	f.set_process(not frozen)
	school.append(f)
	update_view()

func all_fish():
	var old=breed.selected
	zoomed=false
	for i in Catalog.STOCK.size():
		breed.select(i)
		spawn()
	breed.select(old)

func remove_last():
	if school: school.pop_back().queue_free()
	update_view()

func clear():
	for f in school: f.queue_free()
	school.clear()
	update_view()

func toggle():
	zoomed=not zoomed
	update_view()

func freeze():
	frozen=not frozen
	for f in school: f.set_process(not frozen)
	pause.text="继续" if frozen else "暂停"

func update_view():
	count.text="测试缸   /   %d 条"%school.size()
	focus.text="全缸游动" if zoomed else "侧面特写"
	for f in school:
		f.visible=not zoomed or f==school.back()
		f.courting=zoomed and f.visible
		if f.courting:
			f.rotation=Vector3.ZERO
			f.heading=0.
			f.pitch=0.
			f.steering=0.
			f.speed=.23
	cam.size=4.95
	cam.position=Vector3(0,1.8,8)
	if zoomed and school:
		var f=school.back()
		cam.size=f.scale.x*1.55
		cam.position=f.position+Vector3(-.26*f.scale.x,0,5)
