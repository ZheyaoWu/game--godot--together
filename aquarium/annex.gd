extends Node3D

# Continuous walkable spaces. The two openings are also used for collision.
const LEFT=-11.
const GATE=8.
const UNIT=6.8
var gallery
var shop
var back
var opening
var rack
var ward_center
var ward_half
var panels=[]
var slide=0.
var pond=Node3D.new()
var fish=[]
var court=preload("res://pond_court.gd").new()

func box(p,d,c,parent=self):
	return shop.get_parent().box(parent,p,d,c)

var brood=preload("res://brood_room.gd").new()
var right_edge

func sign_at(p,angle,title):
	var plaque=preload("res://room_plaque.gd").new()
	add_child(plaque)
	plaque.position=p
	plaque.rotation.y=angle
	plaque.build(title)

func setup(g):
	gallery=g
	shop=g.shop
	back=g.back_z()
	var ceiling=11.+g.taller
	var height=ceiling+5.1
	for ends in [Vector2(-8.,GATE-8.),Vector2(GATE+8.,back)]:
		if ends.y>ends.x:
			box(Vector3(LEFT,ceiling-height*.5,(ends.x+ends.y)*.5),Vector3(.23,height,ends.y-ends.x),"b8cabb")
	box(Vector3(LEFT,(ceiling+8.75)*.5,GATE),Vector3(.23,ceiling-8.75,16),"b8cabb")
	slider()
	build_yard()
	choose_opening()
	build_ward()
	build_nursery()

func slider():
	for y in [-5.03,8.69]:
		box(Vector3(LEFT,y,GATE),Vector3(.66,.16,16.36),"966541")
		for x in [-.15,.15]:
			box(Vector3(LEFT+x,y+.09,GATE),Vector3(.068,.061,16.1),"ffe3a3")
	for side in [-1,1]:
		box(Vector3(LEFT,1.84,GATE+side*8.),Vector3(.55,13.83,.34),"714932")
		for fixed in [true,false]:
			var frame=Node3D.new()
			add_child(frame)
			frame.position=Vector3(LEFT+(-.15 if fixed else .15),1.82,GATE+side*(6. if fixed else 2.))
			if not fixed:
				panels.append([frame,side])
				box(Vector3(0,-.55,-side*1.68),Vector3(.44,1.85,.102),"d49958",frame)
			var pane=box(Vector3.ZERO,Vector3(.04,13.52,3.94),"d9ffff09",frame)
			pane.material_override.roughness=.14
			for s in [-1,1]:
				box(Vector3(0,0,s*1.97),Vector3(.14,13.58,.104),"345052",frame)
				box(Vector3(0,6.72*s,0),Vector3(.14,.14,4.),"465a55",frame)
			for y in [-1.,-.81]:
				box(Vector3(0,y,0),Vector3(.06,.042,3.94),"fff9da70",frame)
	for side in [-1,1]:
		sign_at(Vector3(LEFT+side*.117,4.49,-3.32),side*PI*.5,"庭院鱼池" if side>0 else "鱼缸房间")

func build_yard():
	add_child(pond)
	pond.position=Vector3(-45.,-5.,GATE)
	pond.scale=Vector3.ONE*UNIT
	court.linked=true
	var theme=int(shop.state.vista)
	court.build(pond,false,theme)
	var rail=["6c5040","3b5158","e5cda6","845534"][theme]
	for s in [-1,1]:
		for h in [.17,.98]:
			court.block(Vector3(0,h,3.44*s),Vector3(10.,.07,.08),rail)
		for j in range(-10,11):
			court.block(Vector3(j*.49,.48,3.44*s),Vector3(.045,1.,.05),rail)
		for j in [-1,1]:
			court.lantern(Vector3(3.3*s,0,2.41*j))
	for x in [-4.88,4.88]:
		for s in [-1,1]:
			if x>0 and s<0: continue
			var z=1.75*s if x<0 else 2.89
			for h in [.18,.98]:
				court.block(Vector3(x,h,z),Vector3(.08,.07,3.5 if x<0 else 1.11),rail)
			for j in 8:
				court.block(Vector3(x,.48,z+(j-3.5)*(.45 if x<0 else .15)),Vector3(.05,1.,.05),rail)
	for j in 6:
		var p=Vector3(-4.43,.0,-2.76+j*1.09)
		court.block(p+Vector3.UP*.22,Vector3(.85,.52,1.02),["b57c56","62878a","d79877","976747"][theme])
		for i in 14:
			var q=p+Vector3(cos(i)*.32,.75+.22*sin(i*4),sin(i)*.39)
			court.stone(q,Vector3(.31,.73,.39),["456844","658941","9ca850"][i%3])
			if i%3==0: court.stone(q+Vector3.UP*.31,Vector3(.17,.2,.19),["fff4ca","ff8176","b37ccd"][j%3])
	if theme in [0,3]:
		court.block(Vector3(-9.,-.44,0.),Vector3(8.,.23,19.),"658054")
		for i in 15:
			var p=Vector3(-6.5-1.4*cos(i*2.6),0.,i-7.)
			court.block(p+Vector3.UP*1.1,Vector3(.23,3.,.23),"69513b")
			for j in 3:
				var q=p+Vector3(.5*cos(j*2.),2.35+.52*j+.41*sin(i*1.7),.6*sin(j*2.))
				court.stone(q,Vector3(2.3,1.81,2.2),["456844","658941","88a850"][j])
	if theme==0:
		var sky=preload("res://coast.gd").new()
		add_child(sky)
		sky.atmosphere(shop.state.cloud_seed)
		sky.sky.set_shader_parameter("inland",true)
		sky.tide(240.,1.,0.,0.)
	for e in shop.state.outdoor:
		var f=shop.Models.make(shop.STOCK[int(e.id)][0])
		f.palette=shop.family.palette(e)
		f.female=e.female
		f.courting=true
		pond.add_child(f)
		f.scale=Vector3.ONE*e.cm/(100.*shop.Models.span(f))
		f.speed=.35
		fish.append(f)

func choose_opening():
	# Prefer a free section of rear wall without moving existing furniture.
	opening=2.
	var best=INF
	for x in range(-4,int(gallery.extent)+5):
		var score=absf(x-4.)*.01
		for id in gallery.editor.kinds:
			if not id in gallery.editor.data: continue
			var bounds=Rect2(gallery.editor.point(id),Vector2.ZERO)
			for p in gallery.editor.corners(id): bounds=bounds.expand(p)
			if bounds.intersects(Rect2(x-5.6,back-5.,11.2,5.1)):
				score+=100. if gallery.editor.kinds[id] in [16,17] else 10.
		if score<best:
			best=score
			opening=float(x)

func build_ward():
	var ceiling=11.+gallery.taller
	var right=gallery.extent+11.
	for ends in [Vector2(LEFT,opening-5.),Vector2(opening+5.,right)]:
		var middle=(ends.x+ends.y)*.5
		var w=ends.y-ends.x
		var wall=box(Vector3(middle,(ceiling-5.1)*.5,back),Vector3(w,ceiling+5.1,.2),"e7d8b9")
		wall.reparent(gallery)
		gallery.rear_wall.append(wall)
		box(Vector3(middle,-4.68,back-.2),Vector3(w,.66,.21),"73472c")
	box(Vector3(opening,(ceiling+8.55)*.5,back),Vector3(10.,ceiling-8.55,.2),"e7d8b9")
	for s in [-1,1]:
		box(Vector3(opening+5.*s,1.79,back),Vector3(.36,13.83,.68),"986941")
		box(Vector3(opening+4.79*s,1.79,back),Vector3(.08,13.83,.71),"e3ae69")
	box(Vector3(opening,8.59,back),Vector3(10.36,.38,.72),"785033")
	var post=opening-8.35 if opening>LEFT+11. else opening+8.35
	sign_at(Vector3(post,4.49,back-.11),PI,"检疫室")
	sign_at(Vector3(opening+8.35,4.49,back+.11),0.,"鱼缸房间")
	shop.med.assign()
	rack=preload("res://ward.gd").new()
	add_child(rack)
	rack.setup(shop)
	rack.linked=true
	rack.rotation.y=PI
	var unit=.1/rack.UNIT
	rack.scale=Vector3.ONE*unit
	ward_half=maxf(22.,ceili(shop.med.layout.size()/2.)*8.*unit+3.)
	ward_center=maxf(opening,LEFT+ward_half)
	rack.position=Vector3(ward_center,-5.,back+31.)
	rack.rebuild()
	var top=maxf(ceiling,rack.rack_height*unit-2.)
	var width=2.*ward_half
	var mid=Vector3(ward_center,(top-5.1)*.5,back+20.)
	for s in [-1,1]:
		box(mid+Vector3.RIGHT*ward_half*s,Vector3(.26,top+5.1,40.),"87a6a3")
	box(mid+Vector3.BACK*20.,Vector3(width,top+5.1,.3),"b4cec6")
	if top>ceiling:
		box(Vector3(ward_center,(top+ceiling)*.5,back),Vector3(width,top-ceiling,.2),"e4dbc7")
	if ward_center+ward_half>right:
		var extra=ward_center+ward_half-right
		box(Vector3(right+extra*.5,mid.y,back),Vector3(extra,top+5.1,.2),"b4cec6")
	box(Vector3(mid.x,top,mid.z),Vector3(width,.22,40.),"ecece1")
	box(Vector3(mid.x,-5.2,mid.z),Vector3(width,.24,40.),"92aeac")
	for i in range(-floori(ward_half/5.),floori(ward_half/5.)+1):
		box(Vector3(mid.x+5.*i,-5.065,mid.z),Vector3(.045,.018,40.),"64827f")
	for i in 8:
		box(Vector3(mid.x,-5.063,back+i*5.),Vector3(width,.016,.045),"64827f")
	for x in [mid.x-width*.23,mid.x+width*.23]:
		var strip=box(Vector3(x,top-.24,mid.z),Vector3(1.,.17,22.),"ecffff")
		strip.material_override.emission_enabled=true
		strip.material_override.emission=Color("edffff")
	gallery.cam.make_current()

func build_nursery():
	right_edge=gallery.extent+11.
	var ceiling=11.+gallery.taller
	var z=brood.DOOR
	for ends in [Vector2(-8.,z-4.6),Vector2(z+4.6,back)]:
		box(Vector3(right_edge,(ceiling-5.1)*.5,(ends.x+ends.y)*.5),Vector3(.24,ceiling+5.1,ends.y-ends.x),"b8cabb")
	box(Vector3(right_edge,(ceiling+8.55)*.5,z),Vector3(.24,ceiling-8.55,9.2),"b8cabb")
	for side in [-1,1]:
		box(Vector3(right_edge,1.79,z+side*4.6),Vector3(.68,13.83,.36),"986941")
		box(Vector3(right_edge,1.79,z+side*4.39),Vector3(.71,13.83,.08),"e3ae69")
		sign_at(Vector3(right_edge+side*.13,4.49,z-7.98),side*PI*.5,"育苗室" if side<0 else "鱼缸房间")
	box(Vector3(right_edge,8.59,z),Vector3(.72,.38,9.56),"785033")
	add_child(brood)
	brood.position=Vector3(right_edge,-5.1,0)
	brood.build(shop)

func tick(dt,feet):
	var near=absf(feet.x-LEFT)<7.5 and absf(feet.z-GATE)<5.
	slide=move_toward(slide,1. if near else 0.,dt*2.4)
	for p in panels: p[0].position.z=GATE+p[1]*(2.+3.95*smoothstep(0.,1.,slide))
	for i in fish.size():
		var t=gallery.sky_time.playtime*(.47+.21/sqrt(i+1.))+i*2.37
		fish[i].position=Vector3(1.45*cos(t),-.25+.046*sin(t*2.),.74*sin(t))
		fish[i].heading=atan2(-.74*cos(t),-1.45*sin(t))

func can_walk(p):
	if p.x<LEFT-.85:
		var pos=pond.to_local(p)
		return pos.x> -4. and (pos.x<4.68 or absf(p.z-GATE)<3.31) and absf(pos.z)<3.12 and Vector2(pos.x/3.05,pos.z/2.16).length()>1.
	if p.x<LEFT+.85:
		return absf(p.z-GATE)<3.31 and slide>.73
	if p.x>right_edge-.85 and p.z<back:
		if p.x<right_edge+.85: return absf(p.z-brood.DOOR)<3.83
		return p.x<right_edge+brood.length-5. and p.z<15. and p.z> -5.9+brood.wide
	if p.z>back+.85:
		return p.z<back+22. and absf(p.x-ward_center)<ward_half-1.
	if p.z>back-.85:
		return absf(p.x-opening)<4.18
	return p.z>=-6.5 and p.x<=right_edge-.85 and not gallery.editor.obstructs(p,true)
