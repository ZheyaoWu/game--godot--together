extends Node3D
const WIDTH=[42.,108.,270.]
const COUNT=[3,2,1]
const LABEL=["小型","中型","大型"]
const PRICE=[100,220,420]
const UNIT=.052
var cam=Camera3D.new()
var shop
var swimmers=[]
var places={}
var focus=Vector3.ZERO
var distance=10.
var wide=false
var zoom=1.
var menu=PopupMenu.new()
var elapsed=0.

func setup(s):
	shop=s
	position.y=120.
	add_child(cam)
	cam.fov=40.
	add_child(menu)
	for k in 3:
		menu.add_item("",k)
	menu.id_pressed.connect(expand)

func open_menu():
	for k in 3:
		menu.set_item_text(k,"%s   %d cm × %d     %d %s"%[tr(LABEL[k]),WIDTH[k],COUNT[k],PRICE[k],tr("金币")])
	menu.popup_centered()

func expand(k):
	var s=shop.state
	if s.coins<PRICE[k]:
		shop.note.text="金币不足"
		return
	var old=s.duplicate(true)
	s.coins-=PRICE[k]
	s.wards.append(k)
	s.bays+=COUNT[k]
	if not shop.family.persist(old): return
	shop.quarantine_page=s.wards.size()-1
	shop.refresh()

func box(p,d,c):
	return shop.get_parent().box(self,p,d,c)

var linked=false
var rack_height=0.
func rebuild():
	for node in get_children():
		if node!=cam and node!=menu and not node.has_meta("persistent"): node.queue_free()
	places.clear()
	swimmers.clear()
	var racks=shop.med.layout
	var selected=shop.quarantine_page
	var columns=ceili(racks.size()/(2. if linked else 3.))
	var span=columns*16.
	if not linked:
		box(Vector3(0,-.21,4),Vector3(span+20,.4,45),"718588")
		box(Vector3(0,10,-4.8),Vector3(span+20,24,.3),"b2ceca")
		for side in [-1,1]:
			box(Vector3(side*(span*.5+6),10,4),Vector3(.3,24,44),"789191")
	var heights=[]
	var widest=[]
	for n in columns:
		heights.append(.66)
		widest.append(Vector2.ZERO)
	var pages=range(racks.size())
	if linked: pages.sort_custom(func(a,b): return int(racks[a])>int(racks[b]))
	for index in pages.size():
		var page=pages[index]
		var k=int(racks[page])
		var col=index%columns
		var x=(col-(columns-1)*.5)*16.
		if linked and index<columns: heights[col]+=[1.95,1.42,.42][k]
		var y=heights[col]
		var length_cm=WIDTH[k]
		for j in COUNT[k]:
			var e=shop.med.by_slot(page*3+j)
			if e: length_cm=maxf(length_cm,e.cm*3.1)
		var w=length_cm*UNIT
		var h=w*[.66,.49,.4][k]
		var d=w*.5
		var span_x=(w+.18)*COUNT[k]
		widest[col]=widest[col].max(Vector2(span_x,d))
		heights[col]+=h+1.4
		if linked and index<columns:
			box(Vector3(x,y*.5-.14,0),Vector3(span_x+.2,y-.28,d+.21),"3c5c63")
			for sign_x in [-1,1]:
				box(Vector3(x+sign_x*span_x*.246,y*.5-.14,d*.5+.13),Vector3(span_x*.48,y-.37,.084),"557981")
		box(Vector3(x,y-.16,0),Vector3(span_x+.49,.28,d+.54),"25404b")
		box(Vector3(x,y+h+.42,0),Vector3(span_x+.49,.19,d+.54),"29444d")
		var bar=box(Vector3(x,y+h+.29,.12),Vector3(span_x,.065,.25),"ffeed4")
		bar.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if linked:
			box(Vector3(x,y-.085,d*.5+.27),Vector3(span_x,.058,.036),"ca9d62")
			box(Vector3(x,y+h+.35,d*.5+.272),Vector3(span_x,.049,.043),"ceaa72")
			if index<columns:
				for side in [-1.,1.]:
					box(Vector3(x+side*.42,y*.62,d*.5+.23),Vector3(.47,.074,.114),"d9af68")
		for a in [-1,1]:
			for b in [-1,1]:
				box(Vector3(x+a*(span_x+.27)*.5,y+h*.5,b*(d+.27)*.5),Vector3(.16,h+1.4,.16),"345763")
		for j in COUNT[k]:
			var center=Vector3(x+(j-(COUNT[k]-1)*.5)*(w+.18),y+h*.5,0)
			var id=page*3+j
			places[id]=[center,w,h,d]
			preload("res://tank_lining.gd").back(box(center-Vector3.BACK*d*.5,Vector3(w,h,.06),"24636c"),false)
			box(center-Vector3.UP*h*.5,Vector3(w,.065,d),"b1d4c9")
			box(center,Vector3(w,h*.92,d),"4ccad81c")
			preload("res://tank_lining.gd").top(box(center+Vector3.UP*h*.46,Vector3(w,.025,d),"7de3ee62"))
			for a in [-1,1]:
				box(center+Vector3.RIGHT*w*.5*a,Vector3(.04,h,d),"bcf7ff77")
				box(center+Vector3(w*.5*a,0,d*.5),Vector3(.028,h,.028),"c7f4ee")
			var e=shop.med.by_slot(id)
			if not e: continue
			var f=shop.Models.make(shop.STOCK[int(e.id)][0])
			f.set_meta("patient_uid",e.uid)
			f.palette=shop.family.palette(e)
			f.female=e.female
			f.courting=true
			add_child(f)
			f.scale=Vector3.ONE*e.cm*UNIT/shop.Models.span(f)
			f.position=center
			var key=to_global(center+Vector3(1,h*.61,d*.39))
			shop.Models.light_skin(f,Vector4(key.x,key.y,key.z,1.),shop.Models.saved_glow(shop.state))
			swimmers.append([f,center,w,id])
		if page==selected:
			focus=Vector3(x,y+h*.5,0)
			distance=maxf(span_x*1.05,h*2.9)+d*.5
	for col in columns:
		var x=(col-(columns-1)*.5)*16.
		var h=heights[col]-.36
		rack_height=maxf(rack_height,h)
		var width=widest[col].x+.82
		for side in [-1,1]:
			for sign_z in [-1,1]:
				box(Vector3(x+side*width*.5,h*.5,sign_z*(widest[col].y+.61)*.5),Vector3(.18,h,.19),"1e393f")
			box(Vector3(x,h-.15,side*(widest[col].y+.61)*.5),Vector3(width+.18,.25,.23),"25404b")
		var fill=OmniLight3D.new()
		add_child(fill)
		fill.position=Vector3(x,h*.64,5.)
		fill.omni_range=22. if linked else 14.
		fill.light_energy=3.
		fill.light_color=Color("d4f6ff")
	if linked: return
	var light=OmniLight3D.new()
	add_child(light)
	light.position=focus+Vector3(0,3,4)
	light.omni_range=15.
	light.light_energy=5.6
	cam.make_current()
	zoom=1.
	frame()

func frame():
	var center=Vector3(0,5.,0.) if wide else focus
	cam.position=center+Vector3(0,.13,1.)*((maxf(24.,16.*ceili(shop.med.layout.size()/3.)) if wide else distance)*zoom)
	cam.look_at(to_global(center))

func _unhandled_input(e):
	if linked or not visible or not is_visible_in_tree() or shop.page>=0 or not e is InputEventMouseButton or not e.pressed: return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom=clampf(zoom*(.89 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.12),.52,1.65)
		frame()
	if e.button_index==MOUSE_BUTTON_LEFT and wide:
		var ray=cam.project_ray_normal(e.position)
		for id in places:
			var q=places[id]
			if AABB(q[0]-Vector3(q[1],q[2],q[3])*.5,Vector3(q[1],q[2],q[3])).intersects_ray(cam.position,ray)!=null:
				shop.quarantine_page=floori(id/3.)
				wide=false
				shop.rebuild_pool()
				break

func _process(dt):
	if not visible: return
	elapsed+=dt
	for entry in swimmers:
		var f=entry[0]
		var w=entry[2]
		var t=elapsed*(.47+.21/sqrt(w))+entry[3]*2.37
		f.position=entry[1]+w*Vector3(.262*cos(t),.041*sin(t*2.),.064*sin(t))
		f.heading=atan2(-.064*cos(t),-.262*sin(t))
		f.speed=.21+.38*absf(sin(t))
		f.steering=.65*pow(absf(cos(t)),8.)
