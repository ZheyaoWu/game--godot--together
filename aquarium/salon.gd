extends RefCounted

const Plan=preload("res://home_plan.gd")
const NAMES=Plan.NAMES
# boards, walnut, limewash, lining, brass, foliage
const INKS=[
	["876750","715143","e1d5c2","859687","deb273","59764b"],
	["d4aa7c","9c6945","fff0d4","d5d6b9","c49756","6c904c"],
	["936447","64452c","d4d7bd","275846","d29b5e","33774e"],
	["665043","422d26","c3afa0","595856","cb9960","42644a"],
	["9a7355","53352c","d8c1a5","35404b","d7a155","50755b"],
	["1c3451","75452b","ceb89e","223140","c89255","365448"],
	["1e1d20","342823","e6decc","153e31","cba66a","204337"]]
const DESC=["长窗观鱼台 · 炉边阅读","拱廊会客厅 · 云朵双圆几","玻璃天窗 · 林下茶席","书房长廊 · 围合屏风","双坡天窗 · 胡桃木会客厅","蓝金石厅 · 对坐沙龙","墨玉花吧 · 弧光穹顶"]
var costs=[]
var confirm
var prompt
var reset_button
var cards=[]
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
var main_light
var base_energy=0.
var diffuser
var skylight
var prior=false
var selected=-1

var decorated=false
var screen_sites=[]
var partitions=[]
var partition_button
var staircase
var cut
var shades
var home=0
var homes=[]

func setup(host):
	room=host
	staircase=room.suite
	screen_sites=room.editor.sites.duplicate()
	cut=room.corner
	shop=room.shop
	room.shell.append(design)
	for part in room.receivers:
		if part.material_override is ShaderMaterial and part.material_override.shader!=preload("res://mineral.gdshader"):
			timber.append([part.material_override,part.material_override.get_shader_parameter("honey"),part.material_override.shader==preload("res://joinery.gdshader")])
	for node in [room.annex,room.annex.brood]:
		for part in node.get_children():
			if part is MeshInstance3D and part.material_override is ShaderMaterial and part.material_override.shader==preload("res://joinery.gdshader"):
				timber.append([part.material_override,part.material_override.get_shader_parameter("honey"),true])
	for piece in room.rear_wall+room.annex.get_children()+room.annex.brood.get_children():
		if piece is MeshInstance3D and piece.material_override is StandardMaterial3D and piece.material_override.albedo_color.a<1.: continue
		if piece is MeshInstance3D and piece.mesh is BoxMesh and piece.mesh.size.y>8. and maxf(piece.mesh.size.z,piece.mesh.size.x)>4.:
			var lime=ShaderMaterial.new()
			lime.shader=preload("res://lime.gdshader")
			lime.set_shader_parameter("height",piece.mesh.size.y*.5)
			piece.material_override=lime
			walls.append([lime])
	await apply(int(shop.state.finish))
	room.add_child(design)
	sync_partitions()
	align_shades()
	room.ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter=Control.MOUSE_FILTER_STOP
	var scrim=ColorRect.new()
	panel.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color=Color("09252680")
	var box=Panel.new()
	shop.put(panel,box,0,0,828,612)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	box.add_theme_stylebox_override("panel",shop.style("fff7e7","bb9966",21))
	credit=shop.caption(shop.put(box,Label.new(),22,13,653,42),"",21)
	credit.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	partition_button=shop.btn(shop.put(box,Button.new(),524,14,159,41),"",toggle_partitions)
	partition_button.tooltip_text="仅调整当前居所的通顶隔断，保留家具摆放，免费切换"
	shop.btn(shop.put(box,Button.new(),696,14,109,41),"完成",close)
	for h in Plan.HOMES.size():
		var button=shop.btn(shop.put(box,Button.new(),20+h*265,60,257,49),"",preview_home.bind(h))
		button.tooltip_text=["紧凑客厅和独立阅读角","斜角庭厅、弧沙发和茶座","增设洄游巨缸、观鱼席与长廊"][h]+" · 解锁后可随时切换"
		homes.append(button)
	for i in NAMES.size():
		var b=shop.put(box,Panel.new(),20,117+i*60,788,58)
		cards.append(b)
		for j in 4:
			var chip=shop.put(b,Panel.new(),14+18*j,7,15,44)
			chip.add_theme_stylebox_override("panel",shop.style(INKS[i][j],INKS[i][j],5))
		shop.caption(shop.put(b,Label.new(),91,1,118,38),NAMES[i],21)
		shop.caption(shop.put(b,Label.new(),209,1,260,38),DESC[i],16)
		costs.append(shop.caption(shop.put(b,Label.new(),96,28,483,29),"",15,"78532d"))
		costs[i].horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		buttons.append(shop.btn(shop.put(b,Button.new(),581,5,189,48),"",choose.bind(i)))
	shop.caption(shop.put(box,Label.new(),18,540,562,61),"先选户型，再选风格。房价、装潢与缺少的家具合并结算。\n大户型含小户型。每套按窗景单独保存，换房保留鱼只。",16)
	reset_button=shop.btn(shop.put(box,Button.new(),601,549,203,48),"还原当前风格",ask_reset)
	confirm=ColorRect.new()
	box.add_child(confirm)
	confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm.color=Color("12352fd1")
	var card=shop.put(confirm,Panel.new(),129,148,570,226)
	card.add_theme_stylebox_override("panel",shop.style("fff8e8","b89b6f",18))
	prompt=shop.caption(shop.put(card,Label.new(),14,14,542,126),"",18)
	shop.btn(shop.put(card,Button.new(),79,151,186,48),"保留我的布置",cancel_reset)
	shop.btn(shop.put(card,Button.new(),305,151,186,48),"确认还原",restore,true)
	confirm.hide()
	panel.hide()
	decorated=true

func align_shades():
	if not shades: return
	shades.hide()
	for id in room.editor.nodes:
		if room.editor.kinds[id]!=54 or not id in room.editor.data: continue
		var table=room.editor.nodes[id]
		# Under the mezzanine use the built-in downlights.
		if table.position.x>staircase.left-9. and table.position.z>staircase.edge-9.: return
		shades.position=Vector3(table.position.x,0,table.position.z)
		shades.rotation.y=table.rotation.y
		shades.show()
		return

func open():
	prior=room.following
	room.follow(false)
	home=int(shop.state.home)
	selected=-1
	update()
	panel.show()

func close():
	if confirm.visible:
		cancel_reset()
		return
	panel.hide()
	if prior and not room.orbit: room.follow(true)

func ask_reset():
	selected=-1
	update()
	prompt.text="还原「%s」在当前景观下的初始布局？\n\n本套的自定义摆放将被覆盖，额外家具收回布置菜单。\n其他风格、已购家具和缸内内容都不会改变。"%NAMES[int(shop.state.finish)]
	confirm.show()

func cancel_reset():
	confirm.hide()
	reset_button.grab_focus()

func restore():
	if confirm.visible:
		confirm.hide()
		home=int(shop.state.home)
		install_plan(int(shop.state.finish),true)

func preview_home(h):
	home=h
	selected=-1
	update()

func sync_partitions():
	for i in partitions.size():
		partitions[i].visible=room.editor.ScreenPlan.bases(screen_sites[i])[0] in room.editor.occupied

func toggle_partitions():
	if room.locked or not partitions or home!=shop.state.home: return
	var editor=room.editor
	var enable=editor.occupied.is_empty()
	if enable:
		for site in screen_sites:
			if not editor.wall_fits(site):
				credit.text="隔断位置已有家具或吊饰，请先移开"
				return
			for base in editor.ScreenPlan.bases(site):
				if base.grow(1.2).has_point(Vector2(room.feet.x,room.feet.z)):
					credit.text="请先离开隔断位置，再安装"
					return
	var next=shop.state.duplicate()
	next.room_screens=next.get("room_screens",{}).duplicate()
	next.room_screens[Plan.key(next)]=enable
	next.playtime=room.sky_time.playtime
	next.saved_at=shop.now()
	if not shop.write_state(next):
		credit.text="保存失败，房间保持原样"
		return
	shop.state.room_screens=next.room_screens
	editor.plan_walls()
	sync_partitions()
	update()

func update():
	var s=shop.state
	reset_button.disabled=home!=s.home
	partition_button.visible=not partitions.is_empty() and home==s.home
	partition_button.text="装回通顶隔断" if room.editor.occupied.is_empty() else "撤下通顶隔断"
	credit.text="居所装潢   /   %s   ·   %s      %d 金币"%[Plan.HOMES[s.home],NAMES[int(s.finish)],s.coins]
	for h in homes.size():
		var cost=maxi(0,Plan.LICENSE[h]-Plan.LICENSE[s.home_level])
		homes[h].text=("✓ " if home==h else "")+Plan.HOMES[h]+"  ·  "+(("%d 金"%cost) if cost else ("当前" if h==s.home else "已解锁"))
		shop.paint(homes[h],h==home)
	for i in NAMES.size():
		var installed=int(s.finish)==i and home==s.home
		var q=Plan.quote(s,i,home,room.editor.ITEMS)
		var price=q[3]
		var btn=buttons[i]
		var active=installed or selected==i
		cards[i].add_theme_stylebox_override("panel",shop.style("def1df" if active else "f6ebd4","69a58a" if active else "ead7b3",12))
		btn.disabled=installed or s.coins<price
		btn.text="使用中" if installed else ("一键入住" if not price else (("确认购买" if selected==i else "配齐")+" · %d 金"%price))
		var units=[]
		for item in Plan.suite(i,home): units.append(room.editor.ITEMS[item[0]][0])
		btn.tooltip_text="配套家具\n"+"\n".join(units)
		var loc=Plan.address(s,i,home)
		var label="原尺寸布置" if loc in s.old_shells else ("我的布置" if loc in s.layouts else "初始布局")
		var term="户型 %d  +  装潢 %d  +  家具 %d 金"%q.slice(0,3) if price else label+"  ·  已配齐"
		costs[i].text="%d 件配套家具   ·   %s"%[units.size(),term]
		shop.paint(btn,active)

func choose(i):
	var s=shop.state
	if room.locked or confirm.visible or (i==int(s.finish) and home==s.home): return
	var cost=Plan.quote(s,i,home,room.editor.ITEMS)[3]
	if s.coins<cost: return
	if cost and selected!=i:
		selected=i
		update()
		return
	install_plan(i,false)

func install_plan(i,reset):
	if room.locked: return
	var s=shop.state
	var next=s.duplicate()
	var fields=["finish","finishes","home","home_level","style_levels","old_shells","furnishings","layouts","movable_views","playtime","saved_at","coins"]
	for field in fields:
		if s[field] is Array or s[field] is Dictionary: next[field]=s[field].duplicate()
	next.playtime=room.sky_time.playtime
	next.saved_at=shop.now()
	if not Plan.purchase(next,i,home,room.editor.ITEMS): return
	if reset:
		next.layouts.erase(Plan.key(next))
		next.movable_views.erase(Plan.key(next))
		next.old_shells.erase(Plan.key(next))
	if not shop.write_state(next):
		credit.text="保存失败，金币和房间保持原样"
		return
	for field in fields:
		s[field]=next[field]
	room.locked=true
	panel.hide()
	room.refit.call_deferred()

func apply(i):
	index=i
	palette=INKS[i]
	for piece in design.get_children(): piece.queue_free()
	for item in timber:
		var tint=item[1]
		if item[2]: item[0].set_shader_parameter("cut",[1,2,3,1,3,2,1][i])
		tint=Color(palette[0 if item[2] else 1]).lerp(tint,.16 if i or item[2] else .48)
		item[0].set_shader_parameter("honey",tint)
	for item in walls: item[0].set_shader_parameter("wash",Color(palette[2] if i!=3 else "51463f"))
	var a=room.annex
	var layout={"right_edge":a.right_edge,"length":a.brood.length,"ward_center":a.ward_center,"ward_half":a.ward_half,"back":a.back,"opening":a.opening}
	var h=maxf(11.+room.taller,a.rack.rack_height*a.rack.scale.x-2.)
	if not design.is_inside_tree():
		await preload("res://scene_work.gd").run(room,decorate.bind(layout,h,room.extent,room.back_z(),room.taller))
	else:
		decorate(layout,h,room.extent,room.back_z(),room.taller)

func decorate(a,h,extent,rear,taller):
	var i=index
	var x=a.right_edge
	start(Vector3(x,-5.1,0))
	wing(a.length,16.,24.,true)
	bake()
	start(Vector3(a.ward_center-a.ward_half,-5.1,a.back))
	wing(a.ward_half*2.,h+5.1,40.,false)
	bake()
	start(Vector3.ZERO)
	var back=rear-.17
	var top=10.81+taller
	preload("res://cornice.gd").new().dress(self,Vector3(extent*.5,top,(rear-8.)*.5),extent+22.,rear+8.,true)
	for side in [-1.,1.]:
		var edge=-10.88 if side<0 else x-.12
		var span=absf(edge-a.opening)-10.1
		if span<5.: continue
		var cx=edge-side*span*.5
		# Finish behind the stepped cornice, even after a ceiling upgrade.
		# Keep the objects on the wall anchored to the floor.
		var bottom=-4.1
		var height=top-bottom
		var p=Vector3(cx,bottom+height*.5,back-.12)
		var furniture=Vector3(cx,3.84,p.z)
		var w=minf(span-.4,16.)
		box(p,Vector3(w,height,.22),palette[3])
		if i==1:
			for gap in [.36,.61]:
				for j in [-1.,1.]:
					box(p+Vector3(j*(w*.5-gap),0,-.17),Vector3(.083,height-gap*2.,.1),palette[2])
					box(p+Vector3(0,j*(height*.5-gap),-.17),Vector3(w-gap*2.,.083,.1),palette[2])
		elif i!=0:
			for j in int(w/.47):
				box(p+Vector3(.24+j*.47-w*.5,0,-.15),Vector3(.25,height,.15),palette[1])
		if w>8.:
			# Keep new trim inside the clear span on either side of the doorway.
			for s in [-1.,1.]:
				var at=p+Vector3(s*(w*.5-.09),0,-.16)
				piece(4,at,Vector3(.105,height,.127),palette[4])
				if span>w+3.:
					for slat in 6:
						var rib=p+Vector3(s*(w*.5+.21+slat*.21),0,.03)
						box(rib,Vector3(.13,height,.19),palette[1])
				if s<0.:
					box(p+Vector3(0,-height*.5,-.02),Vector3(w,.15,.35),palette[1])
					box(p+Vector3(0,-height*.5-.10,.024),Vector3(w-.24,.052,.105),"ffcf92",true)
				var width=(span-w)*.5
				if width>5.:
					var center=cx+s*(w*.5+width*.5)
					var panels=ceili(width/9.)
					for j in panels:
						var u=center-width*.5+width*(j+.5)/panels
						box(Vector3(u,-2.7,back),Vector3(width/panels-.069,3.83,.091),palette[2])
					box(Vector3(center,-.694,back-.052),Vector3(width,.084,.13),palette[4])
					box(Vector3(center,-4.76,back-.053),Vector3(width,.37,.124),palette[1])
			medallion(furniture+Vector3(0,1.25,-.33),3.17,(side<0.)!=(i==1 or i==3))
			console(furniture,w)

	preload("res://atelier.gd").new().light(self,top)
	preload("res://salon_bays.gd").dress(self,x,top,rear,a.opening)
	dress_lounge(x,top,back)
	partitions.clear()
	for site in screen_sites:
		var screen=Node3D.new()
		zone.add_child(screen)
		preload("res://room_screen.gd").new().install(screen,site,palette,16.01+taller)
		partitions.append(screen)
	preload("res://house_lights.gd").new().dress(self,x,top,back,a.opening)
	bake()

# Static batches split by room for culling. No extra draw per leaf or trim.
func start(pos):
	zone=Node3D.new()
	design.add_child(zone)
	zone.position=pos
	packs.clear()

func piece(type,p,s,c,rot=Vector3.ZERO,lit=false):
	var key=type+int(lit)*10
	# Small relief beads and petals share a lighter sphere. Keep large opals smooth.
	if key==3 and maxf(s.x,maxf(s.y,s.z))<.92: key=7
	if not packs.has(key): packs[key]=[]
	packs[key].append([Transform3D(Basis.from_euler(rot).scaled_local(s),p),Color(c)])

func box(p,s,c,lit=false): piece(0,p,s,c,Vector3.ZERO,lit)

func bake():
	for key in packs:
		var mesh
		match key%10:
			0,4: mesh=BoxMesh.new()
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
			5:
				mesh=CylinderMesh.new()
				mesh.height=1.
				mesh.radial_segments=96
				mesh.rings=1
			6:
				mesh=folded_linen()
			9:
				mesh=CylinderMesh.new()
				mesh.height=1.
				mesh.radial_segments=16
				mesh.rings=1
			8:
				mesh=foliage_mesh()
			7:
				mesh=SphereMesh.new()
				mesh.radial_segments=18
				mesh.rings=8
			3:
				mesh=SphereMesh.new()
				mesh.radial_segments=48
				mesh.rings=22
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.61
		if key in [4,9]:
			mat.roughness=.32
			mat.metallic=.68
		if key>=10:
			var opal=ShaderMaterial.new()
			opal.shader=preload("res://opal.gdshader")
			if mesh is ArrayMesh: mesh.surface_set_material(0,opal)
			else: mesh.material=opal
		if key in [19,11,13] and diffuser and zone.position==Vector3.ZERO:
			mesh.material=diffuser
		elif key>=20:
			var relief=ShaderMaterial.new()
			relief.shader=preload("res://plaster.gdshader")
			mesh.material=relief
		elif key in [0,4]:
			var finish=ShaderMaterial.new()
			finish.shader=preload("res://villa_finish.gdshader")
			finish.set_shader_parameter("kind",0 if key==4 else 2)
			mesh.material=finish
		elif key==8:
			var leaf=ShaderMaterial.new()
			leaf.shader=preload("res://pothos.gdshader")
			mesh.surface_set_material(0,leaf)
		elif key==5:
			var painting=ShaderMaterial.new()
			painting.shader=preload("res://harbour.gdshader")
			mesh.material=painting
		elif key<10: mesh.material=mat
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.use_colors=true
		mm.instance_count=packs[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i,packs[key][i][0])
			mm.set_instance_color(i,packs[key][i][1].srgb_to_linear())
		var batch=MultiMeshInstance3D.new()
		zone.add_child(batch)
		batch.multimesh=mm
		if key>=10 or key in [0,4]: batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pendants(p,n):
	preload("res://luminaire.gd").new().cluster(zone,p,n)

# A folded, heart-shaped blade with a tapered tip and a curved midrib.
func foliage_mesh():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		for j in 4:
			for at in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]:
				var t=(i+at.y)*.125
				var u=(j+at.x)*.5-1.
				var w=pow(maxf(.0001,sin(PI*pow(t,.71))),.67)*(.68-.32*t)
				var y=.43-.97*t+.136*sin(PI*absf(u))*exp(-7.*t)
				var z=.38*sin(PI*t)-.32*absf(u)*w+.18*u*t
				st.set_uv(Vector2(u,t))
				st.set_normal(Vector3(.42*u,.2-.36*t,1).normalized())
				st.add_vertex(Vector3(u*w,y,z))
	st.index()
	return st.commit()

func trailing(at,yaw,width,depth,number,label):
	preload("res://living_wall.gd").new().spilling(self,at,yaw,width,depth,number,label)

func medallion(p,r,koi=false):
	for i in 3:
		piece(3,p-Vector3.BACK*i*.078,Vector3(r*2.-i*.18,r*2.-i*.18,.16),[palette[1],palette[4],"473122"][i])
	piece(5,p-Vector3.BACK*.245,Vector3(2.*r-.43,.07,2.*r-.43),"00ffff" if koi else "ffffff",Vector3(-PI*.5,0,0))

func folded_linen():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 97:
		var angle=i*TAU/96.
		var d=Vector3(cos(angle),0,sin(angle))
		var r=.51 if i%2 else .47
		for j in 2:
			st.set_normal((d.rotated(Vector3.UP,.22 if i%2 else -.22)+Vector3.UP*.32).normalized())
			st.add_vertex(d*r*(.61 if j else 1.)+Vector3.UP*(j-.5))
		if i:
			for n in [0,2,3,0,3,1]: st.add_index((i-1)*2+n)
	return st.commit()

func pool_of_light(p,dye,radius,energy):
	var bulb=OmniLight3D.new()
	zone.add_child(bulb)
	bulb.position=p
	bulb.light_color=Color(dye)
	bulb.omni_range=radius
	bulb.light_energy=energy
	bulb.light_specular=.14
	bulb.omni_attenuation=.88

func lamp(p):
	for y in [.05,.18,1.18,1.46,1.61]:
		var width=.83 if y<1. else .31
		piece(3,p+Vector3.UP*y,Vector3(width,.11,width),palette[4])
	piece(3,p+Vector3.UP*.68,Vector3(.83,1.09,.83),palette[2])
	for i in 26:
		var a=TAU*i/26.
		piece(3,p+Vector3(.35*cos(a),.68,.35*sin(a)),Vector3(.15,.82,.15),palette[2])
	piece(2,p+Vector3.UP*1.56,Vector3(.129,.96,.129),palette[4])
	piece(6,p+Vector3.UP*2.37,Vector3(1.67,1.24,1.67),"ffdda2",Vector3.ZERO,true)
	piece(3,p+Vector3.UP*2.98,Vector3(1.02,.044,1.02),palette[4])
	piece(3,p+Vector3.UP*3.05,Vector3.ONE*.123,palette[4])
	pool_of_light(p+Vector3(.0,1.67,-.42),"ffc080",6.5,2.17)

func wing(w,h,d,nursery):
	var z0=-8. if nursery else 0.
	var accent="819d76" if nursery else "907056"
	var trim=palette[1]
	var brass=palette[4]
	var edge=z0+d-.23
	preload("res://cornice.gd").new().dress(self,Vector3(w*.5,h-.15,z0+d*.5),w,d)
	for j in 2:
		var z=edge if j else z0+.21
		if not nursery and not j: continue
		if nursery and j:
			for i in ceili(w/.52):
				box(Vector3(.24+i*.52,1.91,z),Vector3(.28,3.8,.21),trim)
			var bay=minf(7.2,w*.26)
			preload("res://living_wall.gd").new().build(self,Vector3(.51+bay*.5,0,z-.42),PI,bay,13.17,true)
			continue
		for i in ceili(w/.49):
			if i%16>=5: continue
			box(Vector3(.23+i*.49,h*.5,z),Vector3(.28,h,.21),trim)
		for y in [.41,h-.77]:
			box(Vector3(w*.5,y,z),Vector3(w,.62,.38),trim)
			box(Vector3(w*.5,y-.27,z),Vector3(w,.041,.42),"ffdf9f",true)
	if nursery:
		pendants(Vector3(4.5,h-.15,-3.5),3)
	else:
		preload("res://living_wall.gd").new().build(self,Vector3(w-.24,0,12.1),-PI*.5,18.4,14.38)
		for side in [-1.,1.]:
			pendants(Vector3(w*.5+side*(w*.5-4.92),h-.15,17.),3)
	var glow=OmniLight3D.new()
	zone.add_child(glow)
	glow.position=Vector3(w*.5,h-3.,z0+d*.62)
	glow.omni_range=maxf(21.,w*.71)
	glow.light_color=Color("ffe1ac" if nursery else "ffdfb6")
	glow.light_energy=4.4

# Narrow console under the relief. Stays within the wall margin.
func console(p,w):
	var length_v=minf(w*.83,12.6)
	var anchor=p+Vector3(0,-4.85,-.689)
	box(anchor,Vector3(length_v,1.41,1.17),palette[1])
	box(anchor+Vector3(0,.77,-.04),Vector3(length_v+.21,.15,1.39),palette[2])
	box(anchor+Vector3(0,-.73,-.59),Vector3(length_v-.27,.049,.085),"ffcf84",true)
	for j in 3:
		var drawer=anchor+Vector3((j-1)*length_v/3.,0,-.624)
		box(drawer,Vector3(length_v/3.-.053,1.30,.088),palette[0])
		piece(4,drawer+Vector3(0,.36,-.077),Vector3(.96,.065,.12),palette[4])
	var ledge=anchor+Vector3(0,.848,.0)
	lamp(ledge+Vector3(length_v*.345,0.,0.))
	for i in 4:
		var center=ledge+Vector3(.41+.041*sin(2.*i),.097+.194*i,-.017)
		var cover=["773c2c","f7e4b8","314a4c","bd8748"][i]
		var width=1.42-.09*i
		var rot=Vector3(0,.103*cos(i*2.34),0)
		piece(0,center,Vector3(width-.032,.151,.719),"ead9b6",rot)
		for sign_y in [-1.,1.]: piece(0,center+Vector3.UP*sign_y*.085,Vector3(width,.023,.78),cover,rot)
		piece(0,center+Basis.from_euler(rot)*Vector3(0,0,-.378),Vector3(width,.185,.049),cover,rot)
	pool_of_light(anchor+Vector3(0,-1.08,-.56),"ffc07b",7.9,1.72)
	pool_of_light(p+Vector3(0,4.32,-2.6),"ffe2b6",9.9,5.3)
	bouquet(anchor+Vector3(-length_v*.36,.84,0))

func bouquet(vase):
	var side=-1.
	for k in 2:
		var h=1.04 if k==0 else .63
		var base=vase+Vector3(-side*.71*k,0.,0.)
		piece(3,base+Vector3.UP*.37*h,Vector3(.69,.85*h,.63),palette[2 if k==0 else 5])
		piece(2,base+Vector3.UP*.84*h,Vector3(.25,.43*h,.25),palette[2 if k==0 else 5])
		piece(3,base+Vector3.UP*1.06*h,Vector3(.26,.048,.26),palette[4])
	for j in 3:
		var axis=Vector3(.34*side*(j-1),1.,.026).normalized()
		var rot=Vector3(0,0,-atan2(axis.x,axis.y))
		var stem=vase+Vector3.UP*1.04
		for k in 7:
			var a=k*2.4
			piece(3,stem+axis*1.39+Vector3(.17*cos(a),.146*sin(a),-.094),Vector3(.23,.35,.23),"fff4dc",Vector3(.27,a,a))
		piece(0,stem+axis*.67,Vector3(.028,1.4,.028),"695232",rot)
		for n in 5:
			var sign_x=1 if n%2 else -1
			piece(8,stem+axis*(.47+n*.21)+Vector3(.129*sign_x,0.,0.),Vector3(.15,.39,.075),palette[5],Vector3(.2,j*.32,sign_x*-.87))

func dress_lounge(x,top,back):
	var fill=OmniLight3D.new()
	zone.add_child(fill)
	skylight=fill
	fill.position=Vector3((x-11.)*.5,5.,-5.)
	fill.omni_range=34.
	fill.light_color=Color("d6eaff")
	fill.light_energy=6.
	fill.omni_attenuation=.72
	fill.light_specular=.31
	var mid=(x-11.)*.5
	var span=x+11.
	for side in [-1.,1.]:
		if side<0. or staircase.has_river: continue
		var edge=x-.22
		# Paired arched wall panels with cap mouldings and opal sconces.
		var count=maxi(2,roundi((back-16.)/10.))
		var step=(back-16.-cut)/count
		for j in count:
			var z=16.+step*(j+.5)
			var r=step*.39
			var cap=top-2.1-r
			if index==1: preload("res://boiserie.gd").new().build(self,edge,side,z,r,cap)
			else:
				box(Vector3(edge,cap*.5,z),Vector3(.135,cap,step-.38),palette[2 if index==0 else 3])
				for offset in [-.47,.47]:
					box(Vector3(edge-.13,(top-5.)*.5,z+offset*step),Vector3(.21,top+5.,.175),palette[1])
			for y in [-4.66,-.27,.03]:
				box(Vector3(edge,y,z),Vector3(.28,.19,step),(palette[1] if index==3 else palette[2]) if y<0 else palette[4])
			if index==2 and j==1:
				preload("res://living_wall.gd").new().build(self,Vector3(edge-.34,-5.08,z),-PI*.5,step-.61,14.7,true)
			elif j%2==0:
				var p=Vector3(edge-side*.38,6.38,z)
				piece(4,p+Vector3(side*.18,0,0),Vector3(.14,4.38,.49),palette[1])
				for s in [-1.,1.]:
					piece(4,p+Vector3(side*.07,s*1.39,0),Vector3(.15,1.72,.13),palette[4])
					piece(3,p+Vector3(side*.09,s*2.24,0),Vector3(.18,.18,.18),palette[4])
				piece(3,p,Vector3(.43,1.89,1.89),palette[4])
				piece(3,p-Vector3.RIGHT*side*.095,Vector3(.41,1.69,1.69),palette[1])
				piece(3,p-Vector3.RIGHT*side*.185,Vector3(.38,1.5,1.5),palette[4])
				piece(3,p-Vector3.RIGHT*side*.46,Vector3(.95,1.32,1.32),"ffe2a0",Vector3.ZERO,true)
				for k in 24:
					var a=k*TAU/24.
					piece(4,p+Vector3(-side*.346,.72*sin(a),.72*cos(a)),Vector3(.091,.045,.152),palette[4],Vector3(-a,0,0))
				if j==0:
					var glow=OmniLight3D.new()
					zone.add_child(glow)
					glow.position=p-Vector3.RIGHT*side*1.4
					glow.light_color=Color("ffbf7c")
					glow.omni_range=9.
					glow.light_energy=2.84
					glow.omni_attenuation=.94
			else:
				var p=Vector3(edge-side*.49,6.7,z)
				box(p,Vector3(1.,.36,r*1.65),palette[1])
				for k in 3:
					var pot=p+Vector3(0,.59,(k-1)*r*.55)
					piece(2,pot,Vector3(.83,.84,.83),["b99679","d6c9b8","726559"][k])
					piece(5,pot+Vector3.UP*.42,Vector3(.86,.068,.86),"ad8d65")
					piece(5,pot+Vector3.UP*.466,Vector3(.748,.037,.748),"39281b")
					trailing(pot+Vector3.UP*.48,-side*PI*.5,.57,.56,1,k+j*3)
	# Recessed track tucked under the outer step of the ceiling.
	box(Vector3(mid,top-.53,-7.49),Vector3(span,.21,.74),palette[1])
	box(Vector3(mid,top-.57,-7.102),Vector3(span,.047,.043),palette[4])
	box(Vector3(mid,top-.47,-7.056),Vector3(span,.045,.072),"ffe3ba",true)
