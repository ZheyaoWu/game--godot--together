extends Control
# Brush stamps work in cell coordinates in both editors. A pass takes
# the maximum of overlapping stamps, independent of frame rate and speed.
var rail=Panel.new()
var radius=HSlider.new()
var depth=HSlider.new()
var size_text=Label.new()
var depth_text=Label.new()
var edge
var soft=false
var cols
var rows
var step_x
var step_z
var ui
var cam
var floor_at
var space
var mask=[]
var anchor=Vector2i(-1,-1)
var last=Vector2i(-1,-1)
var used={}
var down=false
var erase=false
var pointer=null

func screen():
	return get_viewport().get_mouse_position() if pointer==null else pointer

func setup(shop,parent,camera,basis_node,sample,w,h,sx,sz,cap,giant=false):
	ui=shop
	cam=camera
	space=basis_node
	floor_at=sample
	parent.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(rail)
	rail.size=Vector2(756,52)
	rail.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP,Control.PRESET_MODE_KEEP_SIZE)
	rail.position+=Vector2(-148,10) if giant else Vector2(0,76)
	rail.add_theme_stylebox_override("panel",ui.style("123834fa","739687",12))
	for i in 2:
		var x=12+227*i
		var label=[size_text,depth_text][i]
		ui.caption(ui.put(rail,label,x,7,88,38),"",16,"ffe6af")
		var slider=[radius,depth][i]
		ui.put(rail,slider,x+90,7,124,38)
		slider.min_value=i
		slider.step=1
		slider.focus_mode=Control.FOCUS_NONE
		slider.tooltip_text=["Shift + 滚轮调直径，最小为单格","Ctrl + 滚轮调每笔铺设或擦除的层数"][i]
		slider.value_changed.connect(update_mask)
	for i in 3:
		var button=ui.btn(ui.put(rail,Button.new(),472+92*i,7,86,38),"",preset.bind(i))
		button.focus_mode=Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size",15)
		button.text=["柔边","打底","精修"][i]
		button.tooltip_text=["切换柔边与平铺，柔边会向外逐渐减薄","宽笔平铺四层","单格单层"][i]
		if i==0: edge=button
	configure(w,h,sx,sz,cap)
	radius.value=floori(h/8.)
	update_mask()
	hide()

func configure(w,h,sx,sz,cap):
	cols=w
	rows=h
	step_x=sx
	step_z=sz
	radius.max_value=ceili(h*.5)
	depth.max_value=cap
	update_mask()

func preset(i):
	if down: return
	if i==0: soft=not soft
	else:
		soft=false
		radius.value=ceili(rows*.22) if i==1 else 0
		depth.value=4 if i==1 else 1
	update_mask()

func update_mask(_v=0):
	var r=int(radius.value)
	size_text.text="直径 %d 格"%(2*r+1)
	depth_text.text="每笔 %d 层"%depth.value
	edge.text="柔边" if soft else "平铺"
	ui.paint(edge,soft)
	mask.clear()
	for z in range(-r,r+1):
		for x in range(-r,r+1):
			var d=Vector2(x*step_x,z*step_z).length()/minf(step_x,step_z)
			if d>r+.5: continue
			var t=1.-smoothstep(.12,1.,d/(r+.6)) if soft else 1.
			mask.append(Vector3i(x,z,maxi(1,roundi(depth.value*t))))
	queue_redraw()

func wheel(e):
	if not (e is InputEventMouseButton and e.pressed and (e.shift_pressed or e.ctrl_pressed)): return false
	if e.button_index not in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]: return false
	var slider=depth if e.ctrl_pressed else radius
	if not down: slider.value+=1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1
	return true

func cell(p):
	return Vector2i(floori(p.x/step_x+cols*.5),floori(p.z/step_z+rows*.5))

func valid(c):
	return c.x>=0 and c.y>=0 and c.x<cols and c.y<rows

func hover(c,remove):
	if rail.get_global_rect().has_point(screen()): c=Vector2i(-1,-1)
	var control=get_viewport().gui_get_hovered_control()
	if control and (control is BaseButton or control is Slider or control.mouse_filter==Control.MOUSE_FILTER_STOP): c=Vector2i(-1,-1)
	if not valid(c): last=Vector2i(-1,-1)
	if c==anchor and erase==remove: return
	anchor=c
	erase=remove
	queue_redraw()

func begin():
	used.clear()
	down=true
	last=Vector2i(-1,-1)
	radius.editable=false
	depth.editable=false

func finish():
	down=false
	radius.editable=true
	depth.editable=true
	used.clear()

func sweep(c,write):
	if not valid(c):
		last=Vector2i(-1,-1)
		return
	if last==c: return
	if not valid(last): last=c
	var delta=(c-last).abs()
	var steps=maxi(1,maxi(delta.x,delta.y))
	for i in range(1,steps+1):
		var mid=Vector2i(Vector2(last).lerp(Vector2(c),float(i)/steps).round())
		for v in mask:
			var pt=mid+Vector2i(v.x,v.y)
			if not valid(pt): continue
			var prev=used.get(pt,0)
			if prev<v.z:
				used[pt]=v.z
				write.call(pt,v.z-prev)
	last=c
	queue_redraw()

func project(x,z):
	var p=Vector3((x-cols*.5)*step_x,0,(z-rows*.5)*step_z)
	p.y=floor_at.call(p)+.009
	return cam.unproject_position(space.to_global(p))

func _draw():
	if not valid(anchor): return
	var tint=Color("ff956a") if erase else Color("afffcb")
	var ink=Color("ffe2c0") if erase else Color("fff3bd")
	var area={}
	for v in mask:
		var pt=anchor+Vector2i(v.x,v.y)
		if valid(pt): area[pt]=v.z
	var points={}
	for pt in area:
		var quad=PackedVector2Array()
		for shift in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]:
			var q=pt+shift
			if not points.has(q): points[q]=project(q.x,q.y)
			quad.append(points[q])
		var alpha=.12+.22*area[pt]/depth.value
		for i in 4:
			if not area.has(pt+[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT][i]):
				draw_line(quad[i],quad[(i+1)%4],ink,2.,true)
		# Draw a quad directly even when a bank is foreshortened.
		draw_primitive(quad,PackedColorArray([Color(tint,alpha)]),PackedVector2Array())
	var center=project(anchor.x+.5,anchor.y+.5)
	draw_circle(center,3.,ink)
