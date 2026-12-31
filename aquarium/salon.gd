extends RefCounted

const NAMES=["日光原木","法式奶油","蕨影温室","岩石胡桃"]
const PRICES=[0,360,540,720]
# boards, walnut, limewash, lining, brass, foliage
const INKS=[
	["b88051","8c5635","ead9bd","a5bca4","deb273","59764b"],
	["d4aa7c","9c6945","fff0d4","d5d6b9","c49756","6c904c"],
	["936447","64452c","d4d7bd","275846","d29b5e","33774e"],
	["665043","422d26","c3afa0","595856","cb9960","42644a"]]
const DESC=["蜂蜜木地板 · 暖白灯槽","香槟线脚 · 乳白吊灯","绿植壁龛 · 垂藤花架","深木格栅 · 岩灰墙板"]
var room
var shop
var panel=Control.new()
var buttons=[]
var credit
var index=0
var palette
var packs={}
var zone
var design=Node3D.new()
var timber=[]
var walls=[]
var prior=false
var selected=-1

func setup(host):
	room=host
	shop=room.shop
	room.add_child(design)
	room.shell.append(design)
	for part in room.receivers:
		if part.material_override is ShaderMaterial:
			timber.append([part.material_override,part.material_override.get_shader_parameter("honey"),part.material_override.shader==preload("res://joinery.gdshader")])
	for piece in room.rear_wall+room.annex.get_children()+room.annex.brood.get_children():
		if piece is MeshInstance3D and piece.mesh is BoxMesh and piece.mesh.size.y>8. and maxf(piece.mesh.size.z,piece.mesh.size.x)>4.:
			walls.append([piece.material_override,piece.material_override.albedo_color])
	apply(int(shop.state.finish))
	room.ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	var box=Panel.new()
	shop.put(panel,box,0,0,674,402)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	box.add_theme_stylebox_override("panel",shop.style("fff5df","b99468",21))
	credit=shop.caption(shop.put(box,Label.new(),20,14,500,42),"",21)
	shop.btn(shop.put(box,Button.new(),541,15,109,41),"完成",close)
	for i in 4:
		var y=70+i*78
		var b=shop.put(box,Panel.new(),20,y,634,69)
		b.add_theme_stylebox_override("panel",shop.style("f6e9cd","ead7b3",11))
		for j in 4:
			var chip=shop.put(b,Panel.new(),16+20*j,16,17,37)
			chip.add_theme_stylebox_override("panel",shop.style(INKS[i][j],INKS[i][j],5))
		shop.caption(shop.put(b,Label.new(),101,13,121,43),NAMES[i],18)
		shop.caption(shop.put(b,Label.new(),211,13,215,43),DESC[i],15)
		buttons.append(shop.btn(shop.put(b,Button.new(),436,12,182,45),"",choose.bind(i)))
	panel.hide()

func open():
	prior=room.following
	room.follow(false)
	selected=-1
	update()
	panel.show()

func close():
	panel.hide()
	if prior and not room.orbit: room.follow(true)

func update():
	var s=shop.state
	credit.text="房间装潢     ·     %d 金币     ·     解锁后可随时换装"%s.coins
	for i in 4:
		var installed=int(s.finish)==i
		var owned=i in s.finishes
		var btn=buttons[i]
		btn.disabled=installed or (not owned and s.coins<PRICES[i])
		btn.text="使用中" if installed else ("换装" if owned else (("确认解锁" if selected==i else "解锁")+" · %d 金"%PRICES[i]))
		shop.paint(btn,installed or selected==i)

func choose(i):
	var s=shop.state
	if i==int(s.finish): return
	var owned=i in s.finishes
	if not owned and s.coins<PRICES[i]: return
	if not owned and selected!=i:
		selected=i
		update()
		return
	var before=s.finish
	if not owned:
		s.coins-=PRICES[i]
		s.finishes.append(i)
	s.finish=i
	if not shop.write_state(s):
		s.finish=before
		if not owned:
			s.coins+=PRICES[i]
			s.finishes.erase(i)
		credit.text="保存失败，已退还金币"
		return
	selected=-1
	apply(i)
	update()

func apply(i):
	index=i
	palette=INKS[i]
	for piece in design.get_children(): piece.queue_free()
	for item in timber:
		var tint=item[1]
		if i: tint=Color(palette[0 if item[2] else 1]).lerp(tint,.19)
		item[0].set_shader_parameter("honey",tint)
	for item in walls: item[0].albedo_color=Color(palette[2]) if i else item[1]
	var a=room.annex
	var x=a.right_edge
	start(Vector3(x,-5.1,0))
	wing(a.brood.length,16.,24.,true)
	bake()
	var h=maxf(11.+room.taller,a.rack.rack_height*a.rack.scale.x-2.)
	start(Vector3(a.ward_center-a.ward_half,-5.1,a.back))
	wing(a.ward_half*2.,h+5.1,40.,false)
	bake()
	start(Vector3.ZERO)
	var back=room.back_z()-.17
	var top=10.81+room.taller
	for y in [top-.18,top-.49]:
		box(Vector3(room.extent*.5,y,back),Vector3(room.extent+21.7,.13,.29),palette[1] if y>top-.4 else "fff1c1",y<top-.4)
	for side in [-1.,1.]:
		var edge=-10.88 if side<0 else x-.12
		var span=absf(edge-a.opening)-10.1
		if span<5.: continue
		var cx=edge-side*span*.5
		var p=Vector3(cx,2.8,back-.12)
		var w=minf(span-.4,16.)
		box(p,Vector3(w,13.8,.22),palette[3])
		if i==1:
			for gap in [.36,.61]:
				for j in [-1.,1.]:
					box(p+Vector3(j*(w*.5-gap),0,-.17),Vector3(.083,13.8-gap*2.,.1),palette[2])
					box(p+Vector3(0,j*(6.9-gap),-.17),Vector3(w-gap*2.,.083,.1),palette[2])
		elif i!=0:
			for j in int(w/.47):
				box(p+Vector3(.24+j*.47-w*.5,0,-.15),Vector3(.25,13.8,.15),palette[1])
		if w>8.:
			medallion(p+Vector3(0,1.25,-.33),2.7)
			if i==2:
				for j in 7: vine(p+Vector3(-w*.44+j*w*.14,6.82,-.44),j)
	pendants(Vector3(x-3.,top,room.back_z()-3.),3)
	dress_lounge(x,top,back)
	bake()

# Static batches split by room for culling. No extra draw per leaf or trim.
func start(pos):
	zone=Node3D.new()
	design.add_child(zone)
	zone.position=pos
	packs.clear()

func piece(type,p,s,c,rot=Vector3.ZERO,lit=false):
	var key=type+int(lit)*10
	if not packs.has(key): packs[key]=[]
	packs[key].append([Transform3D(Basis.from_euler(rot).scaled_local(s),p),Color(c)])

func box(p,s,c,lit=false): piece(0,p,s,c,Vector3.ZERO,lit)

func bake():
	for key in packs:
		var mesh
		match key%10:
			0: mesh=BoxMesh.new()
			1:
				mesh=SphereMesh.new()
				mesh.radial_segments=12
				mesh.rings=6
			2:
				mesh=CylinderMesh.new()
				mesh.top_radius=.49
				mesh.bottom_radius=.36
				mesh.height=1.
				mesh.radial_segments=24
			3:
				mesh=SphereMesh.new()
				mesh.radial_segments=48
				mesh.rings=22
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.61
		if key>=10: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material=mat
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.use_colors=true
		mm.instance_count=packs[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,packs[key][i][0])
			mm.set_instance_color(i,packs[key][i][1])
		var batch=MultiMeshInstance3D.new()
		zone.add_child(batch)
		batch.multimesh=mm
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pendants(p,n):
	for i in n:
		var a=i*2.4
		var stem=p+Vector3(cos(a),0,sin(a))
		var h=1.14+.51*i
		box(stem-Vector3.UP*h*.5,Vector3(.04,h,.04),palette[1])
		var end=stem-Vector3.UP*h
		piece(2,end,Vector3(.4,.43,.4),palette[4])
		piece(3,end-Vector3.UP*.68,Vector3.ONE*1.22,"ffe8b6",Vector3.ZERO,true)

func vine(p,seed):
	var count=9+posmod(seed*7,17)
	for j in count:
		var q=p+Vector3(.18*sin(j*.53+seed),-.18*j,.17*cos(j*.4))
		box(q,Vector3(.039,.28,.04),"50673c")
		var side=1 if j%2 else -1
		piece(1,q+Vector3.RIGHT*.146*side,Vector3(.29,.59,.095),[palette[5],"50843d","92b74b","639048"][(j+seed)%4],Vector3(.37,seed,.69*side))

func medallion(p,r):
	for i in 3:
		piece(3,p-Vector3.BACK*i*.078,Vector3(r*2.-i*.18,r*2.-i*.18,.16),[palette[1],palette[4],"24564e"][i])
	piece(3,p+Vector3(-.28,.29,-.11)*r,Vector3(r*.57,r*.57,.1),"ffdc90",Vector3.ZERO,true)
	for i in 3:
		var side=i-1
		var q=p+Vector3(side*r*.35,-r*(.04+i*.11),-.36-i*.066)
		piece(3,q,Vector3(r*(1.1 if not side else .84),.36*r,.11),["63867a","84b4a2","c6d6ab"][i],Vector3(0,0,.13*(1-i)))

func wing(w,h,d,nursery):
	var z0=-8. if nursery else 0.
	var accent="819d76" if nursery else "487475"
	var trim=palette[1]
	var brass=palette[4]
	var edge=z0+d-.23
	var centre=Vector3(w*.5,h-.23,z0+d*.49)
	# Luminous ceiling lantern with a recessed timber coffer.
	var span=w*.72
	box(centre,Vector3(span,.18,d*.46),trim)
	box(centre-Vector3.UP*.105,Vector3(span-.45,.09,d*.46-.5),"fff3cf" if nursery else "e5f9f4",true)
	for i in 9:
		box(centre+Vector3((i-4)*span*.125,-.22,0),Vector3(.105,.19,d*.46),brass)
	for side in [-1.,1.]:
		box(centre+Vector3(0,-.34,side*d*.23),Vector3(span+.54,.44,.34),trim)
		box(centre+Vector3(0,-.58,side*d*.23),Vector3(span+.41,.08,.24),"ffdc8f",true)
	for j in 2:
		var z=edge if j else z0+.21
		if not nursery and not j: continue
		for i in ceili(w/.49):
			box(Vector3(.23+i*.49,h*.5,z),Vector3(.28,h,.21),trim)
		for y in [.41,h-.77]:
			box(Vector3(w*.5,y,z),Vector3(w,.62,.38),trim)
			box(Vector3(w*.5,y-.27,z),Vector3(w,.041,.42),"ffdf9f",true)
		var inward=-1. if j else 1.
		for i in int(w/7.):
			var x=3.4+7.*i
			var anchor=Vector3(x,h-1.46,z+inward*.48)
			box(anchor,Vector3(6.95,.27,.87),accent)
			for k in 4: vine(anchor+Vector3(1.77*k-2.62,0,inward*.44),i*4+k)
	if nursery:
		var p=Vector3(w*.39,7.6,edge-.2)
		box(p,Vector3(10.2,9.4,.35),palette[2])
		medallion(p-Vector3.BACK*.32,3.6)
		pendants(Vector3(w*.24,h-.1,-2.),3)
	else:
		for side in [-1.,1.]:
			var x=w*.5+side*(w*.5-.32)
			for j in 5:
				var p=Vector3(x,7.46,3.9+j*4.44)
				box(p,Vector3(.16,12.9,4.31),accent)
				box(p+Vector3(0,.0,-2.),Vector3(.41,12.9,.12),brass)
				box(p+Vector3(-.11*side,1.,.0),Vector3(.19,7.8,.136),"fff1c2",true)
				vine(p+Vector3(-side*.42,6.16,.8),j+4)
			pendants(Vector3(x-side*3.,h,17.),3)
			for i in 4:
				var pot=Vector3(x-side*1.28,1.,4.+i*5.)
				piece(2,pot,Vector3(1.84,2.,1.84),palette[2])
				for k in 21:
					var angle=2.4*k
					var tip=Vector3(cos(angle),0,sin(angle))*(.43+.39*sin(k))
					piece(1,pot+tip+Vector3.UP*(1.94+.4*cos(k)),Vector3(.51,3.16,.185),[palette[5],"7eab46","347855"][k%3],Vector3(.35,angle,.52+.34*cos(k)))
	var glow=OmniLight3D.new()
	zone.add_child(glow)
	glow.position=Vector3(w*.5,h-3.,z0+d*.62)
	glow.omni_range=maxf(21.,w*.71)
	glow.light_color=Color("ffe1ac" if nursery else "e2faf5")
	glow.light_energy=4.4

func dress_lounge(x,top,back):
	var mid=(x-11.)*.5
	var span=x+11.
	for side in [-1.,1.]:
		var edge=-10.78 if side<0. else x-.22
		for layer in 3:
			var tint=[palette[1],palette[2],"ffdf9d"][layer]
			box(Vector3(edge,top-.56+.22*layer,(back-8.)*.5),Vector3(.56+.3*layer,.22,back+8.),tint,layer==2)
		# Paired arched wall panels with cap mouldings and opal sconces.
		var count=maxi(2,roundi((back-16.)/10.))
		var step=(back-16.)/count
		for j in count:
			var z=16.+step*(j+.5)
			var r=step*.39
			var cap=top-2.1-r
			for k in 19:
				var a=PI*k/18.
				piece(0,Vector3(edge,cap+sin(a)*r,z+cos(a)*r),Vector3(.24,r*.186,.21),palette[2],Vector3(-a,0,0))
			for signum in [-1,1]:
				box(Vector3(edge,(cap-4.7)*.5,z+signum*r),Vector3(.22,cap+4.7,.19),palette[2])
			for y in [-4.66,-.27,.03]:
				box(Vector3(edge,y,z),Vector3(.28,.19,step),palette[1] if y<0 else palette[4])
			if j%2==0:
				var p=Vector3(edge-side*.38,6.38,z)
				piece(3,p,Vector3(1.,2.1,2.1),palette[4])
				piece(3,p-Vector3.RIGHT*side*.46,Vector3.ONE*1.43,"ffe2a0",Vector3.ZERO,true)
				if j==0:
					var glow=OmniLight3D.new()
					zone.add_child(glow)
					glow.position=p-Vector3.RIGHT*side*1.4
					glow.light_color=Color("ffbf7c")
					glow.omni_range=9.
					glow.light_energy=1.27
			else:
				var p=Vector3(edge-side*.37,6.7,z)
				box(p,Vector3(1.,.36,r*1.65),palette[1])
				for k in 3: vine(p+Vector3(-side*.46,.2,(k-1)*r*.55),k+j)
	for y in [10.52,top-.52]:
		box(Vector3(mid,y,-7.58),Vector3(span,.36,.65),palette[1])
		box(Vector3(mid,y+.23,-7.27),Vector3(span,.095,.22),"ffe3ab",true)
	for j in int(span/1.19):
		box(Vector3(-10.+j*1.19,(10.52+top)*.5,-7.69),Vector3(.23,top-10.84,.42),palette[0])
	# Shelf of trailing foliage above the glazing.
	for side in [-1.,1.]:
		var anchor=Vector3(mid+side*(span*.5-6.),11.67,-6.86)
		box(anchor,Vector3(10.7,.39,1.58),palette[1])
		for k in 4:
			var p=anchor+Vector3(2.39*k-3.62,.9,0)
			piece(2,p,Vector3(1.7,1.38,1.7),[palette[4],"b96040",palette[2]][k%3])
			for n in 11:
				piece(1,p+Vector3(.61*cos(n*2.4),1.,.61*sin(n*2.4)),Vector3(.62,1.68,.29),[palette[5],"719244","356349"][n%3],Vector3(.75,n*2.4,.28))
			vine(p+Vector3(0,.6,.86),k)
