extends Control

const MAX_POINTS=40
var sketch=[]
var pending=false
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
	sketch.clear()
	handles.clear()
	drag=-1
	flip=1.
	preview()

func reverse_side():
	flip=-flip
	preview()

func path_data():
	var a=handles[0]
	var b=handles[-1]
	var data=[a.x,a.y,b.x,b.y,0.,flip,picker.get_selected_id(),[]]
	for p in handles: data[7].append_array([p.x,p.y])
	return data

func _process(_dt):
	if pending: preview()

func preview():
	pending=false
	var paths=g.shop.state.dividers.duplicate()
	var full=paths.size()>=8
	accept.disabled=handles.size()<2 or handles[0].distance_to(handles[-1])<.03 or full
	undo.disabled=paths.is_empty()
	if not accept.disabled: paths.append(path_data())
	g.terrain.tint(g,paths)
	g.info.text="已达 8 条，请先撤销一条" if full else ("按住左键手绘，或逐点点击   ·   右键删点   ·   Esc 退出" if handles.size()<2 else "拖点微调，点线加点，右键删点   ·   %d / %d 点   ·   换一侧翻转分色"%[handles.size(),MAX_POINTS])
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

func nearest(pos):
	var best=13.
	var index=-1
	for i in handles.size():
		var d=screen(handles[i]).distance_to(pos)
		if d<best:
			best=d
			index=i
	return index

# Keep corners first, then subdivide long strokes for local edits.
func simplify():
	var ids=[0,sketch.size()-1]
	while ids.size()<MAX_POINTS:
		var best=1.
		var pick=-1
		var slot=0
		for k in range(1,ids.size()):
			var a=sketch[ids[k-1]]
			var b=sketch[ids[k]]
			for j in range(ids[k-1]+1,ids[k]):
				var p=sketch[j]
				var err=p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))/.032
				var score=maxf(err,minf(p.distance_to(a),p.distance_to(b))/.28)
				if score>best:
					best=score
					pick=j
					slot=k
		if pick<0: break
		ids.insert(slot,pick)
	handles.clear()
	for i in ids: handles.append(sketch[i])

func release():
	if pending: preview()
	drag=-1
	sketch.clear()

func handle(e):
	if e.is_action_pressed("ui_cancel"):
		finish()
		return
	if not e is InputEventMouse: return
	var p=g.studio.ray(e.position,0.)
	if p==null: return
	var q=Vector2(clampf(p.x,-4.14,4.14),clampf(p.z,-1.467,1.467))
	if e is InputEventMouseButton:
		if not e.pressed: return
		release()
		var i=nearest(e.position)
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if i>=0: handles.remove_at(i)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if i>=0:
				drag=i
				return
			if handles.size()>=MAX_POINTS or q.distance_to(Vector2(p.x,p.z))>.08: return
			drag=handles.size()
			if handles.is_empty(): sketch=[q]
			elif handles.size()>=2:
				var line=g.terrain.stroke(path_data())
				var best=11.
				for j in range(1,line.size()):
					var near=Geometry2D.get_closest_point_to_segment(q,line[j-1],line[j])
					var dist=screen(near).distance_to(e.position)
					if dist<best:
						best=dist
						drag=1+floori((j-1)/float(g.terrain.STEPS))
			handles.insert(drag,q)
		else: return
	elif e is InputEventMouseMotion and drag>=0 and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		if not sketch.is_empty():
			if sketch[-1].distance_to(q)<.035: return
			sketch.append(q)
			if sketch.size()>512: sketch=handles.duplicate()+[q]
			simplify()
		else: handles[drag]=q
		pending=true
		queue_redraw()
		return
	else: return
	preview()

func _draw():
	if handles.size()>=2:
		var points=PackedVector2Array()
		for p in g.terrain.stroke(path_data()): points.append(screen(p))
		draw_polyline(points,Color("133c3f"),4.,true)
		draw_polyline(points,Color("fff5ad"),2.,true)
	for p in handles:
		draw_circle(screen(p),7.,Color("194b45"))
		draw_circle(screen(p),4.5,Color("ffe683"))
