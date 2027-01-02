extends RefCounted

# 85 × 55 square stamps. The original structural bed is always retained.
const W=85
const H=55
const STEP=.4
const RISE=.104
const LIMIT=18
var pen=preload("res://sand_brush.gd").new()
var r
var subtract=false
var dirty=false
var changed=false
var level=Image.create(W,H,false,Image.FORMAT_RF)
var texture_map=ImageTexture.create_from_image(level)
var buttons=[]
var flat=true

func setup(river):
	r=river
	for mat in [r.mats[0],r.shingle]:
		mat.set_shader_parameter("bank_map",texture_map)
	r.school.bank_height=height
	pen.setup(r.shop,r.layer,r.room.cam,r,height,W,H,STEP,STEP,LIMIT,true)
	for i in 2:
		buttons.append(r.action(["铺河砂","削低"][i],12+89*i,315,85,choose.bind(i)))
	r.action("整平",190,315,86,reset).tooltip_text="恢复平坦的原生砂床，可撤销"

func choose(i):
	r.selected=-1
	r.tool=-1
	subtract=i==1
	pen.show()
	r.view(2)

func stop():
	if not pen.visible: return
	end()
	pen.hide()

func reset():
	stop()
	if r.layout.banks.is_empty(): return
	r.record()
	r.layout.banks=[]
	r.rebuild()

func sync_panel():
	for i in 2: r.shop.paint(buttons[i],pen.visible and int(subtract)==i)
	if pen.visible:
		r.status.text="Shift 滚轮调范围 · Ctrl 滚轮调层数"

func height(p):
	if flat: return 0.
	# Heights at box vertices are the mean of adjacent texels.
	var x=clampf((p.x/33.98+.5)*W,0.,W-.0001)
	var z=clampf((p.z/21.98+.5)*H,0.,H-.0001)
	var ix=int(x)
	var iz=int(z)
	var a=maxi(ix-1,0)
	var b=mini(ix+1,W-1)
	var l=maxi(iz-1,0)
	var h=mini(iz+1,H-1)
	var middle=level.get_pixel(ix,iz).r
	var u=x-ix
	var v=z-iz
	var above=level.get_pixel(ix,l).r+lerpf(level.get_pixel(a,l).r,level.get_pixel(b,l).r,u)
	var below=level.get_pixel(ix,h).r+lerpf(level.get_pixel(a,h).r,level.get_pixel(b,h).r,u)
	return .25*(middle+lerpf(level.get_pixel(a,iz).r,level.get_pixel(b,iz).r,u)+lerpf(above,below,v))

func reload():
	var bank=r.layout.banks
	flat=bank.size()!=W*H
	level.fill(Color.BLACK)
	if not flat:
		for i in bank.size():
			if bank[i]: level.set_pixel(i%W,floori(float(i)/W),Color(bank[i]*RISE,0,0))
	texture_map.update(level)
	dirty=false

func stamp(pt,amount):
	var idx=pt.y*W+pt.x
	var bank=r.layout.banks
	var was=int(bank[idx]) if bank.size()==W*H else 0
	var value=clampi(was+(-amount if subtract else amount),0,LIMIT)
	if value==was: return
	if not changed:
		r.record()
		changed=true
		if bank.size()!=W*H:
			bank.resize(W*H)
			bank.fill(0)
	bank[idx]=value
	level.set_pixelv(pt,Color(value*RISE,0,0))
	flat=false
	dirty=true

func refresh():
	if not dirty: return
	texture_map.update(level)
	dirty=false
	for i in r.fitted.size():
		var part=r.garden.get_child(i)
		var item=r.layout.bed[i].duplicate()
		part.transform=r.adjust(item)
		r.fitted[i]=item
	r.shade_bed()

func end():
	if not pen.down: return
	pen.finish()
	refresh()
	if not changed: r.tell("已削至原生砂面" if subtract else "已达堆高上限")
	changed=false

func point(screen):
	var cam=r.room.cam
	var pos=Plane(Vector3.UP,r.SAND).intersects_ray(r.to_local(cam.project_ray_origin(screen)),r.global_basis.inverse()*cam.project_ray_normal(screen))
	return pen.cell(pos)

func update():
	if not pen.visible: return
	refresh()
	var c=point(pen.screen())
	pen.hover(c,subtract)
	c=pen.anchor
	if pen.valid(c):
		var count=0 if flat else int(r.layout.banks[c.x+c.y*W])
		r.current.text="河砂   ·   原生砂面 + %d / %d 层"%[count,LIMIT]
	else: r.current.text="左拖铺砂   ·   撤销可回退整笔"
	if r.elapsed>=r.notice_until: r.status.text="Shift 滚轮调范围 · Ctrl 滚轮调层数"

func event(e):
	if pen.wheel(e): return
	if e is InputEventKey and e.pressed and e.ctrl_pressed and e.keycode==KEY_Z:
		if not pen.down: r.undo()
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var c=point(e.position)
		if pen.valid(c):
			pen.begin()
			pen.sweep(c,stamp)
	elif e is InputEventMouseMotion and pen.down and e.button_mask&MOUSE_BUTTON_MASK_LEFT:
		pen.sweep(point(e.position),stamp)
