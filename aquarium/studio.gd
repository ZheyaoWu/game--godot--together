extends Node
var g
var shop
var mount=-1
var draft=[]
var history=[]
var rail=HBoxContainer.new()
var pad=Node3D.new()
var azimuth=0.
var focus=Vector3.ZERO
var orbit=false
var dragging=false
var offset=Vector3.ZERO
var badge=Label.new()
var wall_button
var marker
var valid=true
var reason=""
var touched=[]
var floor_map={}
var diagram=Control.new()
var contact_path=PackedVector3Array()
var pivot=Vector3.ZERO

func _ready():
	g=get_parent()
	shop=g.shop
	shop.add_child(diagram)
	diagram.mouse_filter=Control.MOUSE_FILTER_IGNORE
	diagram.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	diagram.draw.connect(draw_support)
	g.root.add_child(pad)
	for i in g.cols+1:
		g.tank.box(pad,Vector3((i-g.cols*.5)*g.dx,.294,0),Vector3(.011,.006,2.94),"fff4b579")
	for i in g.rows_z+1:
		g.tank.box(pad,Vector3(0,.294,(i-g.rows_z*.5)*g.dz),Vector3(8.28,.006,.011),"fff4b579")
	marker=g.tank.box(pad,Vector3.ZERO,Vector3(g.dx,.017,g.dz),"98f5bbbc")
	marker.hide()
	pad.hide()
	shop.put(shop,rail,0,0,466,46)
	rail.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP,Control.PRESET_MODE_KEEP_SIZE)
	rail.position.y=21
	rail.alignment=BoxContainer.ALIGNMENT_CENTER
	rail.add_theme_constant_override("separation",8)
	for i in 3:
		var b=shop.btn(Button.new(),["环景","俯视","复位"][i],preset.bind(i))
		b.custom_minimum_size.x=96
		rail.add_child(b)
		var icon=preload("res://studio_icon.gd").new()
		shop.put(b,icon,7,10,24,24)
		icon.mode=i
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.text="    "+b.text
	rail.hide()
	shop.put(shop,badge,0,0,300,43)
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT,Control.PRESET_MODE_KEEP_SIZE)
	badge.position=Vector2(24,22)
	badge.add_theme_stylebox_override("normal",shop.style("143f40","91baa1"))
	shop.caption(badge,"",16,"ffe7ac")
	badge.hide()

func show_tools(on):
	pad.visible=on
	rail.visible=on
	badge.visible=on
	shop.hud.visible=not on and shop.page<0
	for plant in g.tank.plants: plant.visible=not on
	if on: preset(0)
	else:
		orbit=false
		dragging=false
		marker.hide()

func preset(i):
	azimuth=.32 if i==0 else 0.
	focus=Vector3.ZERO
	g.overhead.size=12. if i==0 else 10.6
	g.set_view([31.,90.,20.][i])

func camera():
	g.pen.queue_redraw()
	diagram.queue_redraw()
	var cam=g.overhead
	cam.rotation=Vector3(-deg_to_rad(g.elevation),azimuth,0)
	cam.position=cam.basis.z*13.+focus+Vector3.UP*(2.05 if mount>=0 else 1.21)*cos(deg_to_rad(g.elevation))
	badge.text="涟漪工坊   /   %d°   ·   %d%%"%[posmod(roundi(rad_to_deg(azimuth)),360),roundi(1200./cam.size)]

func ray(point,y=.15):
	var cam=g.overhead
	return Plane(Vector3.UP,y).intersects_ray(cam.project_ray_origin(point),cam.project_ray_normal(point))

func floor_hit(screen,surface=null):
	var p=ray(screen)
	if surface==null:
		if shop.state.strata.is_empty(): return p
		surface=g.terrain
	if surface.peak<.2: return p
	# Find the first surface facing the editor camera, including steep banks.
	var top=maxf(.31,surface.peak)
	var step=ray(screen,top)-p
	var samples=ceili((top-.15)/.02)
	for i in range(samples,-1,-1):
		var q=p+step*(float(i)/samples)
		if absf(q.x)<=4.14 and absf(q.z)<=1.467 and q.y<=surface.height(q)+.001: return q
	return p

func snap(p):
	return Vector3(snappedf(p.x-g.dx*.5,g.dx)+g.dx*.5,0,snappedf(p.z,g.dz))

func install(i):
	if shop.elapsed>=0: return
	shop.viewing=false
	shop.nursery=false
	shop.show_page(-1)
	g.toggle()
	mount=i
	history.clear()
	draft=shop.state.mounts[i].duplicate()
	g.toolbar.hide()
	preset(0)
	g.overhead.size=15.7
	camera()
	wall_button=Button.new()
	rail.add_child(wall_button)
	shop.btn(wall_button,"换壁",cycle_wall)
	rail.add_child(shop.btn(Button.new(),"固定",save_mount,true))
	rail.add_child(shop.btn(Button.new(),"取消",cancel))
	rail.get_child(0).custom_minimum_size.x=96
	rail.get_child(1).hide()
	rail.get_child(2).hide()
	preview_mount()

func remember():
	if history.is_empty() or history.back()!=draft: history.append(draft.duplicate())

func cycle_wall():
	remember()
	draft[0]=(int(draft[0])+(2 if mount==2 else 1))%4
	preview_mount()

func draw_support():
	if not g.editing: return
	var cam=g.overhead
	if mount>=0:
		var d=shop.gear.devices[mount]
		var p=cam.unproject_position(d.position+Vector3.UP*[3.45,2.4,4.2,2.35,2.6,2.6,2.6,4.56,3.2][mount]+d.basis.z*.18)
		var tint=Color("ffdf88" if valid else "ff8268")
		diagram.draw_arc(p,21,0,TAU,40,Color("153a44"),5,true)
		diagram.draw_arc(p,21,0,TAU,40,tint,2.5,true)
		for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			diagram.draw_line(p+v*15,p+v*26,tint,3,true)
	elif g.sprig and g.sprig.visible and not g.shade.visible:
		var p=cam.unproject_position(g.plant_point)
		var tint=Color("fb8866" if g.plant_warning else "a0ffb2")
		var radius=clampf(105.*g.unit/cam.size,10.,34.)
		diagram.draw_arc(p,radius,0.,TAU,48,Color("103536"),5.,true)
		diagram.draw_arc(p,radius,0.,TAU,48,tint,2.5,true)
		var tip=cam.unproject_position(g.plant_point+Vector3.BACK.rotated(Vector3.UP,g.sprig.rotation.y))
		diagram.draw_line(p,p+p.direction_to(tip)*radius,tint,2.5,true)
	elif g.ghost and contact_path.size()>=2:
		var pts=PackedVector2Array()
		for point in contact_path: pts.append(cam.unproject_position(point))
		var tint=Color("b5fa93" if valid else "ff8558")
		diagram.draw_polyline(pts,Color("143f40"),4,true)
		diagram.draw_polyline(pts,tint,2,true)
		var p=cam.unproject_position(pivot)
		diagram.draw_circle(p,5,Color("183333"))
		diagram.draw_circle(p,3,tint)

func preview_mount(fine=true):
	diagram.queue_redraw()
	var wall=int(draft[0])
	var span=4.18 if wall%2==0 else 1.5
	var half=shop.gear.half_width(mount)
	draft[1]=clampf(snappedf(draft[1],.025 if fine else .15),half-span,span-half)
	var limit=[0.,.48,0.,.86,.86,.86,0.,0.,0.][mount]
	draft[2]=clampf(snappedf(draft[2],.025 if fine else .1),-limit,limit)
	shop.gear.place(mount,draft)
	wall_button.text=["后壁","左壁","前壁","右壁"][wall]+" ↻"
	var d=shop.gear.devices[mount]
	valid=clear_mount(d)
	rail.get_child(4).disabled=not valid
	marker.visible=true
	marker.position=d.position+Vector3.UP*.34+d.basis.z*.2
	marker.material_override.albedo_color=Color("a9ef95" if valid else "f77857")
	g.info.text=("方向键微调   ·   R 换边   ·   " if valid else "设备与造景或其他设备重叠，请移开   ·   ")+"右拖环绕   ·   滚轮缩放"

func clear_mount(d):
	var fixtures=shop.gear.devices.duplicate()
	# Reserve the inlet for the fixed top-up unit, even before purchase.
	fixtures.append(shop.gear.pump)
	var boxes=[]
	var envelope=AABB()
	for m in d.find_children("*","MeshInstance3D",true,false):
		var bounds=m.global_transform*m.get_aabb()
		envelope=bounds if boxes.is_empty() else envelope.merge(bounds)
		boxes.append(bounds)
	for other in fixtures:
		if other==d or (other!=shop.gear.pump and not shop.gear.owned(shop.gear.devices.find(other))): continue
		for m in other.find_children("*","MeshInstance3D",true,false):
			var obstacle=m.global_transform*m.get_aabb()
			if not envelope.intersects(obstacle): continue
			for b in boxes:
				if b.intersects(obstacle): return false
	for i in boxes.size(): boxes[i]=boxes[i].grow(.025)
	for obj in g.models:
		if obj.position.distance_to(d.position)>5.: continue
		for point in obj.get_meta("points",[]):
			var p=obj.transform*point
			for b in boxes:
				if b.has_point(p): return false
	return true

func save_mount():
	if not valid: return
	var old=shop.state.duplicate(true)
	shop.state.mounts[mount]=draft.duplicate()
	if shop.family.persist(old): cancel()
	else: g.info.text="保存失败，请重试"

func cancel():
	mount=-1
	dragging=false
	for i in 3:
		var b=rail.get_child(3)
		rail.remove_child(b)
		b.queue_free()
		rail.get_child(i).custom_minimum_size.x=96
		rail.get_child(i).show()
	g.toggle()
	shop.show_page(3)

func input(e):
	if mount>=0 and e is InputEventKey and e.pressed and e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		remember()
		var axis=1 if e.keycode in [KEY_LEFT,KEY_RIGHT] else 2
		draft[axis]+=(.025 if not e.shift_pressed else .15)*(1. if e.keycode in [KEY_RIGHT,KEY_UP] else -1.)
		preview_mount(true)
		get_viewport().set_input_as_handled()
		return true
	if e is InputEventMouseButton and not e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT: orbit=false
		if e.button_index==MOUSE_BUTTON_LEFT: dragging=false
	if not e is InputEventMouseMotion: return false
	if orbit:
		azimuth-=e.relative.x*.008
		g.set_view(clampf(g.elevation+e.relative.y*.31,12.,90.))
		return true
	if dragging and mount>=0:
		var axis=shop.gear.devices[mount].basis.x
		var cam=g.overhead
		var step=cam.size/get_viewport().get_visible_rect().size.x
		var projected=Vector2(axis.dot(cam.basis.x),-axis.dot(cam.basis.y))
		draft[1]=offset.x+(e.position-offset_to_screen).dot(projected)*step/maxf(.1,projected.length_squared())
		draft[2]=offset.y-(e.position.y-offset_to_screen.y)*step/maxf(.4,cos(deg_to_rad(g.elevation)))
		preview_mount(e.shift_pressed)
		return true
	return false

var offset_to_screen=Vector2.ZERO
func unhandled(e):
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_RIGHT:
			orbit=true
			return true
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var old=ray(e.position)
			g.overhead.size=clampf(g.overhead.size*(.86 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.86),1.3 if g.sand_active() else 3.,16.)
			focus=(focus+old-ray(e.position)).clamp(Vector3(-4,0,-2),Vector3(4,0,2))
			camera()
			return true
		if mount>=0 and e.button_index==MOUSE_BUTTON_LEFT:
			remember()
			dragging=true
			offset_to_screen=e.position
			offset=Vector3(draft[1],draft[2],0)
	if mount>=0:
		if e.is_action_pressed("ui_cancel"): cancel()
		elif e is InputEventKey and e.pressed and e.keycode==KEY_R: cycle_wall()
		return true
	return false

# Project surface samples onto a fine XZ grid. A stable footprint surrounds
# the estimated mass centre and spans several distinct contact patches.
func key(p):
	return Vector2i(roundi(p.x/.075),roundi(p.z/.075))

func pick(screen):
	var from=g.overhead.project_ray_origin(screen)
	var dir=g.overhead.project_ray_normal(screen)
	var best=INF
	var found=-1
	for i in g.models.size():
		var obj=g.models[i]
		for cap in obj.get_meta("caps",[]):
			var pts=Geometry3D.get_closest_points_between_segments(from,from+dir*25.,obj.transform*cap[0],obj.transform*cap[1])
			if pts[0].distance_to(pts[1])>cap[2]*obj.scale.x: continue
			var dist=pts[0].distance_squared_to(from)
			if dist<best:
				best=dist
				found=i
	return found

func survey():
	floor_map.clear()
	for i in g.models.size():
		if i==g.target: continue
		var obj=g.models[i]
		for vertex in obj.get_meta("points",[]):
			var p=obj.transform*vertex
			var k=key(p)
			if not floor_map.has(k) or p.y>floor_map[k][0]: floor_map[k]=[p.y,i]

func holds(i):
	var id=shop.state.decor[i].get("anchor_id","")
	if id=="": return false
	for e in shop.state.decor:
		if id in e.get("supports",[]): return true
	return false

func balance():
	var obj=g.ghost
	var lift=-100.
	var contacts=[]
	var center=Vector2.ZERO
	var count=0
	var ceiling=0.
	var issue=""
	var obstacles=[]
	for d in shop.gear.devices:
		if not d.visible: continue
		for m in d.get_children():
			if m is MeshInstance3D and m.position.y<3.8:
				obstacles.append((m.global_transform*m.get_aabb()).grow(.02))
	for v in obj.get_meta("points"):
		var p=obj.basis*v+Vector3(obj.position.x,0,obj.position.z)
		if absf(p.x)>4.14 or absf(p.z)>1.47: issue="超出缸壁"
		var k=key(p)
		var top=g.height_at(p)
		var bed=lerpf(top,.15,g.depth.value*.01)
		var base=floor_map.get(k,[bed,-1])
		if base[0]<bed: base=[bed,-1]
		var gap=base[0]-p.y
		lift=maxf(lift,gap)
		ceiling=maxf(ceiling,p.y)
		var q=Vector2(p.x,p.z)
		if gap>=lift-.10: contacts.append([q,gap,base[1]])
		# Sand surrounding a buried point supports it as well as the tip.
		if top>bed: contacts.append([q,top-p.y,-1])
		center+=q
		count+=1
	obj.position.y=lift
	center/=maxi(1,count)
	# Fine tip meshes have many samples but contribute very little mass.
	if g.kind==3 and g.current_model==2:
		var mass=0.
		var weighted=Vector3.ZERO
		for cap in obj.get_meta("caps"):
			var weight=cap[0].distance_to(cap[1])*cap[2]*cap[2]
			mass+=weight
			weighted+=(cap[0]+cap[1])*.5*weight
		if mass>0.:
			var pivot_world=obj.transform*(weighted/mass)
			center=Vector2(pivot_world.x,pivot_world.z)
	if ceiling+lift>g.waterline()-.02: issue="高出水面"
	touched.clear()
	var patch=PackedVector2Array()
	var seen={}
	var margin=.048*obj.scale.x
	for hit in contacts:
		if hit[1]<lift-margin: continue
		if not seen.has(hit[0]):
			seen[hit[0]]=true
			patch.append(hit[0])
		if hit[2]>=0 and not touched.has(hit[2]): touched.append(hit[2])
	var hull=Geometry2D.convex_hull(patch)
	contact_path.clear()
	for pt in hull: contact_path.append(Vector3(pt.x,lift,pt.y))
	pivot=Vector3(center.x,lift,center.y)
	diagram.queue_redraw()
	var area=0.
	for j in range(1,hull.size()): area+=hull[j-1].cross(hull[j])
	if issue=="" and (absf(area)<.018*obj.scale.x**2 or hull.size()<4 or not Geometry2D.is_point_in_polygon(center,hull)):
		issue="支撑不足，请调整角度或位置"
	if issue=="":
		for v in obj.get_meta("points"):
			var p=obj.transform*v
			for b in obstacles:
				if b.has_point(p):
					issue="与设备重叠"
					break
			if issue!="": break
	valid=issue==""
	reason=issue if not valid else ("叠放稳定" if touched else "落底稳定")+" · %d 个接触点"%patch.size()
	marker.show()
	marker.position=Vector3(center.x,lift+.028,center.y)
	marker.material_override.albedo_color=Color("9df07e" if valid else "ff765c")
	g.bar.get_child(g.bar.get_child_count()-2).disabled=not valid
	g.quote.add_theme_color_override("font_color",Color("fff1cf" if valid else "ffab88"))

func stack_data(e):
	e.supports=[]
	for i in touched:
		var base=shop.state.decor[i]
		if not base.has("anchor_id"): base.anchor_id=str(Time.get_ticks_usec())+"-"+str(i)
		e.supports.append(base.anchor_id)
	e.height=g.ghost.position.y
	e.tilt=g.ghost.rotation.x
	e.roll=g.ghost.rotation.z
