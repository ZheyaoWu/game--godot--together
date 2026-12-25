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
var side_button
var row=HBoxContainer.new()
var highlight=ColorRect.new()
var overlay=ShaderMaterial.new()

func setup(garden):
	g=garden
	g.shop.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	overlay.shader=preload("res://sand_preview.gdshader")
	highlight.material=overlay
	highlight.mouse_filter=MOUSE_FILTER_IGNORE
	highlight.show_behind_parent=true
	add_child(highlight)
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
	for item in [["换一侧",reverse_side],["重画",reset],["撤销上条",remove_last],["铺满选侧",save],["退出",finish]]:
		var b=g.shop.btn(Button.new(),item[0],item[1],item[0]=="铺满选侧")
		row.add_child(b)
		b.custom_minimum_size.x=130
		if item[0]=="铺满选侧": accept=b
		if item[0]=="撤销上条": undo=b
		if item[0]=="换一侧": side_button=b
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
	if handles.is_empty():
		var paths=g.shop.state.dividers
		if paths.is_empty() or paths.back().size()<8: return
		var a=paths.back()
		for i in range(0,a[7].size(),2):
			handles.append(Vector2(a[7][i],a[7][i+1]))
		flip=a[5]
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
	if visible and highlight.visible:
		var a=screen(Vector2(-4.14,-1.467))
		highlight.position=a
		highlight.size=screen(Vector2(4.14,1.467))-a

func preview():
	pending=false
	var paths=g.shop.state.dividers.duplicate()
	var full=paths.size()>=8
	accept.disabled=handles.size()<2 or handles[0].distance_to(handles[-1])<.03 or full
	undo.disabled=paths.is_empty()
	var reuse=handles.is_empty() and not paths.is_empty() and paths.back().size()>7
	side_button.text="铺另一侧" if reuse else "换一侧"
	side_button.disabled=full or (not reuse and handles.size()<2)
	highlight.visible=not accept.disabled
	if highlight.visible:
		var index=paths.size()
		paths.append(path_data())
		g.terrain.tint(g,paths)
		# Keep the draft out of the bed shader and out of plant simulation.
		g.terrain.material.set_shader_parameter("cuts",index)
		overlay.set_shader_parameter("masks",g.terrain.atlas)
		overlay.set_shader_parameter("slot",float(index))
		overlay.set_shader_parameter("flip",flip)
		overlay.set_shader_parameter("sand_color",Color(g.SANDS[picker.get_selected_id()][2]))
		g.info.text="斜纹区将铺%s   ·   右键点区域选侧，右键点圆点删除   ·   拖点微调，点线加点"%g.SANDS[picker.get_selected_id()][0]
	elif full: g.info.text="已达 8 条，请先撤销一条"
	elif handles.size()>1: g.info.text="请拉开曲线的两个端点，才能分出两侧"
	else: g.info.text="左下选砂 → 左键手绘或逐点画线 → 右键选侧 → 铺满选侧   ·   Esc 退出"
	queue_redraw()

func refresh_bed(before,removing):
	var state=g.shop.state
	g.beds.clear()
	for key in state.sand: g.beds[key]=true
	g.terrain.sync(g)
	if removing: g.settle_beds()
	var saved=g.shop.save_game()
	if not saved:
		g.shop.state=before
		g.beds.clear()
		for key in before.sand: g.beds[key]=true
	else:
		g.transactions.clear()
	g.rebuild()
	g.queue_ground()
	if not saved:
		preview()
		g.info.text="保存失败，已恢复原砂面，请重试"
		return false
	reset()
	return true

func remove_last():
	var state=g.shop.state
	if state.dividers.is_empty(): return
	var before=state.duplicate(true)
	var last=state.dividers.back()
	if last.size()>8:
		for key in last[8]:
			if state.strata.has(key): continue
			if g.protected_bed(key):
				g.info.text="这片砂上有扎根水草，请先移栽再撤销"
				return
		for key in last[8]:
			if not state.strata.has(key): state.sand.erase(key)
	state.dividers.pop_back()
	if refresh_bed(before,true): g.info.text="已撤销上一条铺砂   ·   可继续画线或退出"

func save():
	if pending: preview()
	if accept.disabled: return
	var state=g.shop.state
	var path=path_data()
	var keys=g.terrain.filled_cells(g,state.dividers.size(),flip)
	var added=[]
	for key in keys:
		if not state.sand.has(key): added.append(key)
	var name_sand=g.SANDS[path[6]][0]
	if keys.is_empty():
		g.info.text="选区在缸外，请换一侧或调整曲线"
		return
	if added.is_empty():
		var same=state.dividers.is_empty()
		for key in keys:
			if int(state.sand[key])!=path[6]:
				same=false
				break
		if not state.dividers.is_empty():
			var last=state.dividers.back()
			same=last.size()>7 and last[5]==flip and last[6]==path[6] and last[7]==path[7]
		if same:
			g.info.text="选区已是%s，未重复铺砂   ·   请在左下角换一种砂"%name_sand
			return
	var before=state.duplicate(true)
	for key in added: state.sand[key]=path[6]
	path.append(added)
	state.dividers.append(path)
	if refresh_bed(before,false):
		g.info.text="已铺满选侧 · %s   ·   新增 %d 格底砂，已有砂层高度不变   ·   可换砂铺另一侧"%[name_sand,added.size()]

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
			elif not accept.disabled and q.distance_to(Vector2(p.x,p.z))<.01:
				var x=floori((q.x/8.4+.5)*g.terrain.W)
				var y=floori((q.y/3.+.5)*g.terrain.H)
				flip=1. if g.terrain.masks.get_pixel(x,g.shop.state.dividers.size()*g.terrain.H+y).r>.5 else -1.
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
