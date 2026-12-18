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
var chosen
var azimuth=0.
var elevation=0.
var holding=false
var dragging=false
var down=Vector2.ZERO
var since=0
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
	process_priority=5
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
	note.text="   点鱼跟踪   ·   滚轮缩放   ·   长按拖动环视   ·   右键回全缸"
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
	chosen=f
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
	if not school.has(chosen): chosen=null if school.is_empty() else school.back()
	azimuth=0.
	elevation=0.
	holding=false
	count.text="测试缸   /   %d 条"%school.size()
	focus.text="全缸游动" if zoomed else "跟踪特写"
	for f in school:
		f.visible=not zoomed or f==chosen
	cam.size=chosen.scale.x*1.65 if zoomed and chosen else 4.95
	_process(0)

func _process(_dt):
	var center=Vector3(0,1.8,0)
	var basis_view=Basis.IDENTITY
	if zoomed and chosen:
		basis_view=chosen.basis.orthonormalized()
		center=chosen.position-chosen.basis.x*.25
	basis_view=basis_view*Basis(Vector3.UP,azimuth)*Basis(Vector3.RIGHT,elevation)
	cam.transform=Transform3D(basis_view,center+basis_view.z*8.)

func pick(point):
	var best=INF
	var hit=null
	for f in school:
		if not f.visible: continue
		var a=cam.unproject_position(f.to_global(Vector3(.49,0,0)))
		var b=cam.unproject_position(f.to_global(Vector3(-.49,0,0)))
		var c=cam.unproject_position(f.to_global(Vector3(-.86,0,0)))
		var px=f.scale.x*get_viewport().get_visible_rect().size.y/cam.size
		var body=point.distance_to(Geometry2D.get_closest_point_to_segment(point,a,b))
		var tail=point.distance_to(c)
		var score=minf(body/maxf(8.,px*.23),tail/maxf(8.,px*(.24 if f.female else .41)))
		if score<=1. and score<best:
			best=score
			hit=f
	return hit

func _unhandled_input(event):
	if not event is InputEventMouseButton or not event.pressed: return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
			cam.size=clampf(cam.size*(.85 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.85),.045,8.)
		MOUSE_BUTTON_RIGHT:
			zoomed=false
			update_view()
		MOUSE_BUTTON_LEFT:
			if not zoomed:
				var fish=pick(event.position)
				if not fish: return
				chosen=fish
				zoomed=true
				update_view()
			holding=true
			dragging=false
			since=Time.get_ticks_msec()
			down=event.position

func _input(event):
	if not holding: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		holding=false
	elif event is InputEventMouseMotion:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			holding=false
			return
		if Time.get_ticks_msec()-since<220: return
		var delta=event.relative if dragging else event.position-down
		dragging=true
		azimuth=wrapf(azimuth-delta.x*.012,-PI,PI)
		elevation=wrapf(elevation+delta.y*.012,-PI,PI)
