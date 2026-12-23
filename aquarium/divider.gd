extends Control

# The chord and a signed midpoint offset describe a quadratic arc.
# Continue horizontally in chord space outside the two end handles.
var g
var handles=[]
var drag=-1
var flip=1.
var picker=OptionButton.new()
var accept
var undo
var row=HBoxContainer.new()

func setup(garden):
	g=garden
	g.shop.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.offset_left=-460
	row.offset_right=460
	row.offset_top=-77
	row.offset_bottom=-23
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation",10)
	row.add_child(picker)
	g.shop.paint(picker,false)
	picker.custom_minimum_size.x=170
	picker.item_selected.connect(func(_i): preview())
	for item in [["换一侧",reverse_side],["重画",reset],["撤销上条",remove_last],["应用曲线",save],["退出",finish]]:
		var b=g.shop.btn(Button.new(),item[0],item[1],item[0]=="应用曲线")
		row.add_child(b)
		b.custom_minimum_size.x=130
		if item[0]=="应用曲线": accept=b
		if item[0]=="撤销上条": undo=b
	hide()

func start():
	g.select(6)
	g.tool=18
	g.studio.preset(1)
	g.toolbar.hide()
	g.backstep.hide()
	g.studio.rail.hide()
	g.studio.pad.hide()
	picker.clear()
	for id in g.shop.state.sands: picker.add_item(g.SANDS[int(id)][0],int(id))
	picker.select(maxi(0,picker.get_item_index(g.brush)))
	show()
	reset()

func finish():
	hide()
	reset()
	g.studio.rail.show()
	g.studio.pad.show()
	g.select(6)
	g.sync()

func reset():
	handles.clear()
	drag=-1
	flip=1.
	preview()

func reverse_side():
	flip=-flip
	preview()

func path_data():
	var a=handles[0]
	var b=handles[1]
	var n=(b-a).normalized().orthogonal()
	var h=n.dot(handles[2]-(a+b)*.5)
	return [a.x,a.y,b.x,b.y,h,flip,picker.get_selected_id()]

func preview():
	var paths=g.shop.state.dividers.duplicate()
	var full=paths.size()>=8
	accept.disabled=handles.size()!=3 or full
	undo.disabled=paths.is_empty()
	if not accept.disabled: paths.append(path_data())
	g.terrain.tint(g,paths)
	g.info.text="已达 8 条，请先撤销一条" if full else ["先在砂面点击起点","再点击终点","点击第三点拉出弧度","拖动圆点微调，换一侧可翻转铺砂方向"][handles.size()]+"   ·   只在已有砂面分色   ·   Esc 退出"
	queue_redraw()

func remove_last():
	if g.shop.state.dividers.is_empty(): return
	var before=g.shop.state.duplicate(true)
	g.shop.state.dividers.pop_back()
	if not g.shop.save_game(): g.shop.state=before
	reset()

func save():
	if accept.disabled: return
	var before=g.shop.state.duplicate(true)
	g.shop.state.dividers.append(path_data())
	if not g.shop.save_game():
		g.shop.state=before
		g.info.text="保存失败，请重试"
		return
	reset()

func screen(p):
	return g.overhead.unproject_position(Vector3(p.x,0,p.y))

func handle(e):
	if e.is_action_pressed("ui_cancel"):
		finish()
		return
	if not e is InputEventMouse: return
	var p=g.studio.ray(e.position)
	var q=Vector2(clampf(p.x,-4.14,4.14),clampf(p.z,-1.467,1.467))
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		drag=-1
		if not e.pressed: return
		for i in handles.size():
			if screen(handles[i]).distance_to(e.position)<15.:
				drag=i
				return
		if handles.size()==3 or (handles.size()==1 and handles[0].distance_to(q)<.21): return
		drag=handles.size()
		handles.append(q)
	elif e is InputEventMouseMotion and drag>=0 and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		if drag<2 and handles.size()>1 and handles[1-drag].distance_to(q)<.21: return
		handles[drag]=q
	else: return
	if handles.size()==3:
		var a=handles[0]
		var b=handles[1]
		var n=(b-a).normalized().orthogonal()
		handles[2]=(a+b)*.5+n*n.dot(handles[2]-(a+b)*.5)
	preview()

func _draw():
	if handles.size()>=2:
		var points=PackedVector2Array()
		var offset=handles[2]-(handles[0]+handles[1])*.5 if handles.size()==3 else Vector2.ZERO
		for j in 81:
			var t=j/80.
			points.append(screen(handles[0].lerp(handles[1],t)+4.*t*(1.-t)*offset))
		draw_polyline(points,Color("133c3f"),4.,true)
		draw_polyline(points,Color("fff5ad"),2.,true)
	for p in handles:
		draw_circle(screen(p),9.,Color("194b45"))
		draw_circle(screen(p),6.,Color("ffe683"))
