extends Node3D

# Continuous walkable spaces. The two openings are also used for collision.
const LEFT=-11.
const GATE=8.
const COURT_CENTER=Vector3(-54.52,-5.,3.24)
const GATE_RISE=2.7
const WARD_RISE=2.7
# A lower ceiling in the nursery leaves less room for the cornice.
const BROOD_RISE=1.85
const UNIT=6.8
var gallery
var shop
var back
var opening
var rack
var ward_center
var shore
var ward_top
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
	box(Vector3(LEFT,ceiling-height*.5,-4.),Vector3(.23,height,8.),"b8cabb")
	gallery_opening(LEFT,16.,back,ceiling,true)
	box(Vector3(LEFT,(ceiling+8.75+GATE_RISE)*.5,GATE),Vector3(.23,ceiling-8.75-GATE_RISE,16),"b8cabb")
	slider()
	await get_tree().process_frame
	await build_yard()
	await get_tree().process_frame
	choose_opening()
	build_ward()
	await get_tree().process_frame
	build_nursery()
	await get_tree().process_frame
	if g.coast_job: await g.coast_job.finish()
	await shore.build(self)
	add_child(shore)
	wall_occluders()

# Only solid architectural panels. Leave the glass, moving doors and openings clear.
func wall_occluders():
	for shell in [self,brood,gallery]:
		for panel in shell.get_children():
			if not (panel is MeshInstance3D and panel.mesh is BoxMesh): continue
			var d=panel.mesh.size
			var floor_panel=d.y<.45 and d.x>12. and d.z>12. and panel.position.y<0.
			var wall=d.y>9. and maxf(d.x,d.z)>4. and minf(d.x,d.z)<.4
			if not floor_panel and not wall: continue
			if not (panel.material_override is StandardMaterial3D and panel.material_override.albedo_color.a==1.) and not floor_panel: continue
			var block=OccluderInstance3D.new()
			block.occluder=BoxOccluder3D.new()
			block.occluder.size=d-Vector3.ONE*.035
			panel.add_child(block)

func gallery_opening(x,start,end,top,main):
	var span=shore.bay_limits(start,end,main)
	for edge in [Vector2(start,span.x),Vector2(span.y,end)]:
		box(Vector3(x,(top-5.1)*.5,(edge.x+edge.y)*.5),Vector3(.23,top+5.1,edge.y-edge.x),"e7d8b9")
	for part in [Vector2(-5.1,shore.SILL),Vector2(shore.HEAD,top)]:
		box(Vector3(x,(part.x+part.y)*.5,(span.x+span.y)*.5),Vector3(.23,part.y-part.x,span.y-span.x),"e7d8b9")

func slider():
	for y in [-5.03,8.69+GATE_RISE]:
		box(Vector3(LEFT,y,GATE),Vector3(.66,.16,16.36),"966541")
		for x in [-.15,.15]:
			box(Vector3(LEFT+x,y+.09,GATE),Vector3(.068,.061,16.1),"ffe3a3")
	for side in [-1,1]:
		box(Vector3(LEFT,1.84+GATE_RISE*.5,GATE+side*8.),Vector3(.55,13.83+GATE_RISE,.34),"714932")
		for fixed in [true,false]:
			var frame=Node3D.new()
			add_child(frame)
			frame.position=Vector3(LEFT+(-.15 if fixed else .15),1.82+GATE_RISE*.5,GATE+side*(6. if fixed else 2.))
			if not fixed:
				panels.append([frame,side])
				box(Vector3(0,-.55-GATE_RISE*.5,-side*1.68),Vector3(.44,1.85,.102),"d49958",frame)
			var pane=box(Vector3.ZERO,Vector3(.04,13.52+GATE_RISE,3.94),"d9ffff09",frame)
			pane.material_override.roughness=.14
			for s in [-1,1]:
				box(Vector3(0,0,s*1.97),Vector3(.14,13.58+GATE_RISE,.104),"345052",frame)
				box(Vector3(0,(6.72+GATE_RISE*.5)*s,0),Vector3(.14,.14,4.),"465a55",frame)
			for y in [-1.,-.81]:
				box(Vector3(0,y-GATE_RISE*.5,0),Vector3(.06,.042,3.94),"fff9da70",frame)
	for side in [-1,1]:
		sign_at(Vector3(LEFT+(.117 if side>0 else -.298),4.49,-3.32 if side>0 else -4.51),side*PI*.5,"庭院鱼池" if side>0 else "鱼缸房间")

func build_yard():
	await gallery.garden_job.finish()
	pond.position=COURT_CENTER
	pond.scale=Vector3.ONE*UNIT
	var theme=int(shop.state.vista)
	add_child(pond)
	await get_tree().process_frame
	var rail=["6c5040","3b5158","936d50","845534"][theme]
	# The rear opening remains centred over the original stairs at x=-45.
	var w=court.DECK.x-.06
	var d=court.DECK.y-.06
	for side in [-1.,1.]:
		if side<0: rail_run(Vector2(-w,-d),Vector2(w,-d),rail)
		else: rail_run(Vector2(-w,-d),Vector2(-w,d),rail)
		var end=1.4+.87*side if theme==2 else 0.
		rail_run(Vector2(side*w,d),Vector2(end,d),rail)
		for j in [-1.,1.]:
			court.lantern(Vector3((4.94 if side<0 else 4.25)*side,0,3.22*j))
	rail_run(Vector2(w,-d),Vector2(w,(-8.-COURT_CENTER.z)/UNIT),rail)
	for j in 6:
		var p=Vector3(-5.85,.0,-2.76+j*1.09)
		court.block(p+Vector3.UP*.22,Vector3(.85,.52,1.02),["b57c56","62878a","d79877","976747"][theme])
		court.block(p+Vector3.UP*.448,Vector3(.91,.065,1.07),"604c39")
		for level in [.09,.36]:
			court.block(p+Vector3.UP*level,Vector3(.88,.04,1.044),"af8a55")
	for e in shop.state.outdoor:
		add_resident(e)
		await get_tree().process_frame

func add_resident(e):
	var f=shop.Models.make(shop.STOCK[int(e.id)][0])
	f.palette=shop.family.palette(e)
	f.female=e.female
	f.courting=true
	pond.add_child(f)
	f.scale=Vector3.ONE*e.cm/(100.*shop.Models.span(f))
	f.speed=.35
	fish.append(f)

func rail_run(a,b,rail):
	var center=(a+b)*.5
	var span=(b-a).abs()
	for h in [.11,.98]:
		court.block(Vector3(center.x,h,center.y),Vector3(span.x+.067,.059,span.y+.067),rail)
	var n=ceili(span.length()/1.28)
	for i in n+1:
		var at=a.lerp(b,float(i)/n)
		court.block(Vector3(at.x,.49,at.y),Vector3(.049,.99,.049),"594e43")
	var pane=box(Vector3(center.x,.54,center.y),Vector3(span.x+.014,.85,span.y+.014),"9bd9e822",pond)
	pane.material_override.roughness=.16

func choose_opening():
	# Prefer a free section of rear wall without moving existing furniture.
	opening=2.
	var best=INF
	var footprints=[]
	for id in gallery.editor.kinds:
		if not id in gallery.editor.data: continue
		var bounds=Rect2(gallery.editor.point(id),Vector2.ZERO)
		for p in gallery.editor.corners(id): bounds=bounds.expand(p)
		if bounds.end.y>back-5. and bounds.position.y<back+.1:
			footprints.append([bounds,100. if gallery.editor.kinds[id] in [16,17] else 10.])
	for x in range(-4,int(gallery.extent)+5):
		var score=absf(x-4.)*.01
		var door=Rect2(x-5.6,back-5.,11.2,5.1)
		for piece in footprints:
			if piece[0].intersects(door): score+=piece[1]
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
	box(Vector3(opening,(ceiling+8.55+WARD_RISE)*.5,back),Vector3(10.,ceiling-8.55-WARD_RISE,.2),"e7d8b9")
	for s in [-1,1]:
		box(Vector3(opening+5.*s,1.79+WARD_RISE*.5,back),Vector3(.36,13.83+WARD_RISE,.68),"986941")
		box(Vector3(opening+4.79*s,1.79+WARD_RISE*.5,back),Vector3(.08,13.83+WARD_RISE,.71),"e3ae69")
	box(Vector3(opening,8.59+WARD_RISE,back),Vector3(10.36,.38,.72),"785033")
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
	ward_top=top
	var width=2.*ward_half
	var mid=Vector3(ward_center,(top-5.1)*.5,back+20.)
	gallery_opening(ward_center-ward_half,back,back+40.,top,false)
	box(mid+Vector3.RIGHT*ward_half,Vector3(.26,top+5.1,40.),"87a6a3")
	box(mid+Vector3.BACK*20.,Vector3(width,top+5.1,.3),"b4cec6")
	if top>ceiling:
		box(Vector3(ward_center,(top+ceiling)*.5,back),Vector3(width,top-ceiling,.2),"e4dbc7")
	if ward_center+ward_half>right:
		var extra=ward_center+ward_half-right
		box(Vector3(right+extra*.5,mid.y,back),Vector3(extra,top+5.1,.2),"b4cec6")
	box(Vector3(mid.x,top,mid.z),Vector3(width,.22,40.),"ecece1")
	var boards=box(Vector3(mid.x,-5.2,mid.z),Vector3(width,.24,40.),"bb9772")
	preload("res://floor_finish.gd").finish(boards,.96,"b58b66")
	gallery.cam.make_current()

func build_nursery():
	right_edge=gallery.extent+11.
	var ceiling=11.+gallery.taller
	var z=brood.DOOR
	for ends in [Vector2(-8.,z-4.6),Vector2(z+4.6,back)]:
		box(Vector3(right_edge,(ceiling-5.1)*.5,(ends.x+ends.y)*.5),Vector3(.24,ceiling+5.1,ends.y-ends.x),"b8cabb")
	box(Vector3(right_edge,(ceiling+8.55+BROOD_RISE)*.5,z),Vector3(.24,ceiling-8.55-BROOD_RISE,9.2),"b8cabb")
	for side in [-1,1]:
		box(Vector3(right_edge,1.79+BROOD_RISE*.5,z+side*4.6),Vector3(.68,13.83+BROOD_RISE,.36),"986941")
		box(Vector3(right_edge,1.79+BROOD_RISE*.5,z+side*4.39),Vector3(.71,13.83+BROOD_RISE,.08),"e3ae69")
		sign_at(Vector3(right_edge+side*.32,4.49,z-7.98),side*PI*.5,"育苗室" if side<0 else "鱼缸房间")
	box(Vector3(right_edge,8.59+BROOD_RISE,z),Vector3(.72,.38,9.56),"785033")
	if gallery.suite:
		sign_at(Vector3(gallery.suite.right-.58,5.49,gallery.suite.first+1.39),-PI*.5,"二层书房")
		sign_at(Vector3(gallery.suite.left+19.,33.24,gallery.suite.edge+7.55),PI,"观鱼书房")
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
	if gallery.suite and p.x>LEFT:
		if not gallery.suite.allowed(p): return false
		if p.y>5.461 or gallery.suite.on_run(p): return true
	if p.x<LEFT-.85:
		if p.z>=29.2 and shore and shore.sea: return shore.allowed(p)
		var pos=pond.to_local(p)
		if pos.x< -5.16 or absf(pos.z)>court.DECK.y-.31: return false
		if pos.x>court.DECK.x-.32 and absf(p.z-GATE)>=3.31: return false
		if shore.sea and p.z>25.5 and absf(p.x+45.)>5. and absf(p.x+45.)<23.: return false
		var lamp_x=-4.94 if pos.x<0. else 4.25
		if Vector2(pos.x-lamp_x,absf(pos.z)-3.22).length()<.41: return false
		return Vector2(pos.x/3.05,pos.z/2.16).length()>1.
	if p.x<LEFT+.85:
		return absf(p.z-GATE)<3.31 and slide>.73
	if p.x< -9.28 and p.z>16. and p.z<back and int(shop.state.finish)>=5: return false
	if int(shop.state.finish)==2 and right_edge-p.x<4. and p.x<right_edge and p.z>16. and p.z<back:
		var length=back-16.
		var step=(length-gallery.corner)/maxi(2,roundi(length/10.))
		if p.z>16.+step-.52 and p.z<16.+step*2.+.52: return false
	if p.x>right_edge-.85 and p.z<back:
		if p.x<right_edge+.85: return absf(p.z-brood.DOOR)<3.83
		if p.x<right_edge+8.47 and p.z>12.06: return false
		return p.x<right_edge+brood.length-5. and p.z<15. and p.z> -5.9+brood.wide
	if p.z>back+.85:
		if p.x>ward_center+ward_half-3.72 and p.z<back+22.: return false
		return p.z<back+22. and absf(p.x-ward_center)<ward_half-1.
	if gallery.corner>0. and right_edge-p.x+back-p.z<gallery.corner+2.1: return false
	if p.z>back-.85:
		return absf(p.x-opening)<4.18
	return p.z>=-5.96 and p.x<=right_edge-.85 and not gallery.editor.obstructs(p,true)
