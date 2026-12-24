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
var comparison=Node3D.new()
var guide=Control.new()
var gallery=false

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
	button(row,Button.new(),"体长对照",compare)
	add_child(comparison)
	ui.add_child(guide)
	guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	guide.mouse_filter=Control.MOUSE_FILTER_IGNORE
	guide.hide()
	var bar=HBoxContainer.new()
	ui.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bar.position=Vector2(24,get_viewport().get_visible_rect().size.y-68)
	bar.add_theme_constant_override("separation",12)
	button(bar,focus,"",toggle)
	button(bar,pause,"暂停",freeze)
	button(bar,Button.new(),"移出最后一条",remove_last)
	button(bar,Button.new(),"同种 × 6",group_spawn)
	var note=Label.new()
	bar.add_child(note)
	note.text="   点鱼跟踪   ·   滚轮缩放   ·   长按拖动环视   ·   右键回全缸"
	spawn()

func compare():
	if gallery:
		update_view()
		return
	if not comparison.get_child_count():
		for i in 15:
			var id=i+16 if i<12 else (25 if i==14 else 0)
			var item=Catalog.STOCK[id]
			var f=Catalog.Models.make(item[0])
			f.palette=item.duplicate()
			f.female=i>=13
			comparison.add_child(f)
			f.courting=true
			f.scale=Catalog.Models.size_for(f,35.)
			var slot=[0,1,2,3,4,5,12,7,8,14,6,11,9,13,15][i]
			var x=(slot%4-1.5)*2.3
			var y=1.8+(1.5-floori(slot/4.))*1.12
			if id==25: y-=.045
			f.position=Vector3(x+.24*f.scale.x,y+.09,0)
			var title=Label.new()
			guide.add_child(title)
			title.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			title.grow_horizontal=Control.GROW_DIRECTION_END
			title.set_meta("offset",Vector2(x,-y+(2.33 if id in [22,25] else 2.22)))
			title.size=Vector2(238,28)
			title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			title.text=((item[0]+("母" if f.female else "公")) if id==25 else (item[0] if i<12 else ("孔雀鱼公" if i==12 else "孔雀鱼母")))+"   "+str(Catalog.Models.cm(item[0],f.female))+" cm"
	for f in school:
		f.hide()
		f.set_process(false)
	zoomed=false
	gallery=true
	comparison.show()
	guide.show()
	count.text="成体等比例"
	cam.size=6.05
	azimuth=0.
	elevation=0.

func spawn():
	var id=breed.selected
	var f=preload("res://fry.gd").new() if stage.selected==2 else Catalog.Models.make(Catalog.STOCK[id][0])
	f.palette=Catalog.STOCK[id].duplicate()
	if stage.selected==2 and id>=16: f.family=Catalog.FAMILY_BY_NAME.get(Catalog.STOCK[id][0],"灯鱼")
	f.palette.append(Family.FIN.get(id,"普通") if fin_type.selected==0 else fin_type.get_item_text(fin_type.selected))
	f.female=sex.selected==1
	f.subadult=stage.selected==1
	add_child(f)
	if f.has_method("temperament"): f.temperament(f.rng.randi_range(0,5),f.rng.randf_range(.88,1.14))
	f.position=Vector3(randf_range(-2.7,2.7),randf_range(.96,2.7),randf_range(-.75,.75))
	f.scale=Catalog.Models.size_for(f,36.)*[1.,2./3.,.1][stage.selected]
	f.choose_goal()
	f.set_process(not frozen)
	school.append(f)
	chosen=f
	update_view()

func group_spawn():
	zoomed=false
	for i in 6: spawn()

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
	if gallery: update_view()
	frozen=not frozen
	for f in school: f.set_process(not frozen)
	pause.text="继续" if frozen else "暂停"

func update_view():
	if gallery:
		for f in school: f.set_process(not frozen)
	gallery=false
	comparison.hide()
	guide.hide()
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

var social_clock=0.
func _process(_dt):
	if not frozen and not gallery and not zoomed:
		social_clock-=_dt
		if social_clock<=0.:
			social_clock=.12
			var adults=school.filter(func(f): return f.has_method("temperament"))
			for f in adults: preload("res://clearance.gd").habits(f,adults,[])
	if gallery:
		var screen=get_viewport().get_visible_rect().size
		cam.size=maxf(6.05,10.*screen.y/screen.x)
		for title in guide.get_children():
			title.position=title.get_meta("offset")*screen.y/cam.size+screen*.5-Vector2(119,14)
	fin_type.disabled=breed.selected>=16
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
	if gallery:
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT: update_view()
		return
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
