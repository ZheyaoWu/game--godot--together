extends Node3D
const Art=preload("res://field_models.gd")
const TITLES=["岸蟹","海星","紫海胆","寄居蟹","卵石","流木"]
var room
var island
var specimens=[]
var target
var line
var basket
var message=""
var hold=0.
var swash=AudioStreamPlayer.new()
var cycle=0.
var plumes=[]
var foam=ShaderMaterial.new()
var day=-1
var rng=RandomNumberGenerator.new()

# Fractured outcrops, shared triangle surface, sloping strata and dark wet feet.
var reef=SurfaceTool.new()
func split_edge(a,b):
	var p=(a+b)*.5
	var offset=Vector3(sin(8.*p.y+1.9*p.z),cos(p.x*4.1-p.z*5.),sin(p.y*3.+p.x*1.4))
	return p+offset*a.distance_to(b)*.083

func shard(a,b,c,split):
	var ab=split_edge(a,b)
	var bc=split_edge(b,c)
	var ca=split_edge(c,a)
	if split:
		for tri in [[a,ab,ca],[ab,b,bc],[ca,bc,c],[ab,bc,ca]]:
			shard(tri[0],tri[1],tri[2],false)
	else:
		for v in [a,ab,ca,ab,b,bc,ca,bc,c,ab,bc,ca]: reef.add_vertex(v)

func basalt(p,r):
	var rings=[]
	var twist=rng.randf_range(-.26,.26)
	var shear=rng.randf_range(-.2,.2)
	var scale_z=rng.randf_range(.6,1.34)
	var widths=[]
	for j in 9: widths.append(rng.randf_range(.76,1.18))
	for layer in 5:
		var ring=[]
		for j in 9:
			var a=j*TAU/9.+twist
			var h=[-1.13,-.065,.21,.43,.51][layer]
			var span=widths[j]*[.66,.77,.69,.42,.0][layer]*rng.randf_range(.92,1.1)
			var rough=rng.randf_range(-.091,.091) if layer<4 else 0.
			ring.append(p+r*Vector3(cos(a)*span+shear*h,h+sin(a)*span*.27+rough,sin(a)*span*scale_z))
		rings.append(ring)
	for layer in 4:
		for j in 9:
			var k=(j+1)%9
			var a=rings[layer][j]
			var b=rings[layer][k]
			var c=rings[layer+1][k]
			var d=rings[layer+1][j]
			var tint=Color(["484848","646464","797979","818181"][layer]).lerp(Color("717171"),rng.randf_range(.0,.36))
			reef.set_color(tint.srgb_to_linear())
			shard(a,b,c,r>2.6)
			if layer<3: shard(a,c,d,r>2.6)

func build(shore,g):
	room=g
	island=shore
	rng.seed=85071
	room.shop.state.merge({"strand":{"bag":[0,0,0,0],"seen":[0,0,0,0],"found":{}},"gathered":{}})
	line=g.nav.words(g.ui,"",0,0,690,36,17,"fff6dc")
	basket=g.nav.words(g.ui,"",0,0,720,33,15,"ccffe9")
	for l in [line,basket]:
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		g.nav.outline(l)
		l.hide()
	add_child(swash)
	swash.stream=preload("res://soundscape.gd").recording("res://swash.ogg")
	await preload("res://scene_work.gd").run(g,build_reef)

func build_reef():
	foam.shader=preload("res://tidal.gdshader")
	var rocks=[]
	var vegetation=preload("res://garden_detail.gd").new(island)
	for center in island.POOLS:
		var surface=PlaneMesh.new()
		surface.size=Vector2(17.,15.)
		surface.subdivide_width=52
		surface.subdivide_depth=46
		var water=art(surface,Vector3(center.x,-53.62,center.y))
		water.material_override=foam
		for j in 39:
			var a=j*2.4
			var radius=rng.randf_range(5.6,7.5)
			var x=center.x+cos(a)*radius*1.16
			var z=center.y+sin(a)*radius
			var p=Vector3(x,island.land(x,z)-.16,z)
			var r=rng.randf_range(.52,1.86)
			rocks.append([p,r])
			if j%4==0:
				vegetation.rosette(p,r*.74+.38,true)
		for k in 6:
			var a=k*TAU/6.+center.x
			var loc=Vector3(center.x+3.95*sin(a),-54.69,center.y+3.36*cos(a))
			var node=Node3D.new()
			add_child(node)
			node.position=loc
			node.rotation.y=a
			animal(node,k)
			specimens.append([node,k,loc])
	reef.begin(Mesh.PRIMITIVE_TRIANGLES)
	vegetation.finish()
	var resume=rng.state
	for rock in island.outcrops:
		var p=rock[0]
		var r=rock[1]
		basalt(p-Vector3.UP*r*.14,r*1.29)
		for i in 3:
			var a=p.x+i*2.4
			var q=p+Vector3(cos(a),0,sin(a))*r*.94
			q.y=island.land(q.x,q.z)-.078*r
			if absf(q.x-island.lane(q.z))>7.9 and absf(q.y-p.y)<r:
				basalt(q,r*(.39+.18*i))
	for rock in rocks:
		basalt(rock[0],rock[1]*.75)
	for center in island.POOLS:
		for j in 12:
			var a=j*2.4
			var q=center+Vector2(cos(a)*1.2,sin(a))*rng.randf_range(6.45,7.77)
			basalt(Vector3(q.x,island.land(q.x,q.y)-.28,q.y),rng.randf_range(.7,1.9))
	rng.state=resume
	for j in 10:
		var p=Vector3(-107.+j*9.8,-57.,179.+3.5*sin(j*4.))
		for k in 6:
			var offset=Vector3(rng.randf_range(-4.,4.),-.67,rng.randf_range(-4.,4.))
			var size=rng.randf_range(2.,6.2)
			basalt(p+offset,size)
		var spray=art(PlaneMesh.new(),p+Vector3(0,1.,-1.))
		spray.mesh.size=Vector2(15.,15.)
		spray.mesh.subdivide_width=16
		spray.mesh.subdivide_depth=16
		var surf=foam.duplicate()
		surf.set_shader_parameter("breaker",true)
		surf.set_shader_parameter("shift",sin(j*4.)*.35)
		spray.material_override=surf
		var plume=Node3D.new()
		add_child(plume)
		plume.position=p+Vector3(0,1.,-2.4)
		for i in 14:
			var b=MeshInstance3D.new()
			b.mesh=SphereMesh.new()
			plume.add_child(b)
			b.mesh.rings=3
			b.mesh.radial_segments=6
			b.material_override=StandardMaterial3D.new()
			b.material_override.albedo_color=Color("d6f6ed")
			b.set_meta("flight",Vector3(rng.randf_range(-6.,6.),rng.randf_range(3.,7.),rng.randf_range(-5.,-.5)))
		plumes.append([plume,surf,sin(j*4.)*.35])

	reef.generate_normals()
	reef.index()
	var cliffs=art(reef.commit(),Vector3.ZERO)
	cliffs.material_override=ShaderMaterial.new()
	cliffs.material_override.shader=preload("res://basalt.gdshader")
	reef=null

func art(mesh,p):
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.position=p
	add_child(n)
	return n

func animal(o,k):
	if k==4:
		var stones=preload("res://shingle.gd")
		var pebble=MeshInstance3D.new()
		pebble.mesh=stones.shape(12)
		pebble.scale=Vector3(1.59,.76,1.04)
		pebble.material_override=stones.finish()
		pebble.material_override.set_shader_parameter("specimen",true)
		o.add_child(pebble)
	elif k==5:
		Art.bar(o,Vector3(-1.27,0,0),Vector3(1.2,.19,.17),.25,"824923",.13)
		Art.bar(o,Vector3.ZERO,Vector3(.61,.33,-.79),.19,"9e6336",.05)
	elif k==1:
		Art.oval(o,Vector3.ZERO,Vector3(1.,.38,1.),"ff9b37")
		for i in 5:
			var d=Vector3(cos(i*TAU/5.),0,sin(i*TAU/5.))
			Art.bar(o,d*.24,d*1.24,.34,"ff762d",.075)
			for j in 3: Art.oval(o,d*(.39+.26*j)+Vector3.UP*(.32-.071*j),Vector3.ONE*.111,"fff494")
	elif k==2:
		Art.oval(o,Vector3.ZERO,Vector3(1.2,.75,1.2),"532548")
		for i in 49:
			var d=Vector3(cos(i*2.4),rng.randf_range(-.2,1.6),sin(i*2.4)).normalized()
			Art.bar(o,d*.31,d*.96,.067,"763f85" if i%3 else "c36aac",.007)
	else:
		Art.oval(o,Vector3.ZERO,Vector3(1.22,.66,.9),"ce542b")
		for s in [-1.,1.]:
			for j in 3:
				var a=Vector3(.84*s,.18,j*.35-.3)
				Art.bar(o,Vector3.ZERO,a,.091,"db7035",.067)
				Art.bar(o,a,a+Vector3(.21*s,-.44,-.21),.094,"f09241",.016)
			Art.oval(o,Vector3(.65*s,.11,.56),Vector3(.44,.37,.54),"f48041")
			Art.oval(o,Vector3(.23*s,.3,.33),Vector3.ONE*.18,"242222")
		if k==3:
			for j in 4:
				Art.oval(o,Vector3(.11*j,.48+.14*j,-.32),Vector3.ONE*(1.09-.17*j),"e3ac70" if j%2 else "bb613e")

func collect(release):
	var state=room.shop.state
	var order=state.strand.get("order",[])
	if release:
		if order.is_empty(): return
		target=specimens[int(order.back())]
	elif not target: return
	var k=target[1]
	var key=str(specimens.find(target))
	var prior=state.strand.duplicate(true)
	var bag=state.strand.bag
	var item="2-0" if k==4 else "3-0"
	var count=int(state.gathered.get(item,0))
	if release:
		if k>3 or bag[k]<1: return
		order.pop_back()
		bag[k]-=1
		state.strand.found.erase(key)
		message=TITLES[k]+" 已放归"
	else:
		if state.strand.found.has(key): return
		if k<4:
			order.append(int(key))
			bag[k]+=1
			state.strand.seen[k]+=1
		else: state.gathered[item]=count+1
		state.strand.found[key]=day
		message=TITLES[k]+(" 已收入暂养篮" if k<4 else " 已收入造景野采篮")
	state.strand.order=order
	state.playtime=room.sky_time.playtime
	if not room.shop.write_state(state):
		state.strand=prior
		state.gathered[item]=count
		message="保存失败，请重试"
	else: target[0].visible=release
	target=null
	hold=1.42

func tick(dt,active):
	line.hide()
	basket.hide()
	target=null
	var p=room.feet
	var t=room.sky_time.playtime
	var data=room.shop.state.strand
	var today=floori(t/room.shop.Climate.DAY)
	if day!=today:
		day=today
		for i in specimens.size():
			var hidden=int(data.found.get(str(i),-1))==day or float(i) in data.get("order",[]) or i in data.get("order",[])
			specimens[i][0].visible=not hidden
			if not hidden: data.found.erase(str(i))
	if not active or p.x>=-11.:
		swash.volume_db=-66.
		return
	var near=smoothstep(76.,159.,p.z)
	cycle+=dt
	if cycle>=6.4:
		cycle-=6.4
		if near>.01 and swash.stream: swash.play()
	swash.volume_db=lerpf(-56.,-14.,near)
	if near>.01:
		for pair in plumes:
			var phase=cycle-4.05-pair[2]
			pair[1].set_shader_parameter("phase",cycle)
			pair[0].visible=phase>0. and phase<1.44
			if not pair[0].visible: continue
			for b in pair[0].get_children():
				var u=clampf(phase*.88-b.get_index()*.014,0.,1.)
				var v=b.get_meta("flight")
				b.position=Vector3(v.x*u,4.*v.y*u*(1.-u),u*v.z)
				b.rotation.z=-atan2(v.x,4.*v.y*(1.-2.*u))
				b.scale=Vector3(.22,.47,.2)*maxf(.001,sin(u*PI))
	var size=room.get_viewport().get_visible_rect().size
	line.position=Vector2((size.x-line.size.x)*.5,size.y-96)
	basket.position=Vector2((size.x-basket.size.x)*.5,size.y-62)
	hold-=dt
	if p.z<137.:
		line.text="沿木径下坡去赶海     ·     G 回屋"
		line.visible=p.z>20. and not room.nav.hint_off and not room.nav.closed
		return
	var score=.942
	for i in specimens.size():
		var e=specimens[i]
		var o=e[0]
		var k=e[1]
		if k in [0,3]:
			o.position=e[2]+Vector3(.61*sin(t+i),.04*sin(t*7.),.17*cos(t+i))
			o.rotation.y=.5*sin(t*.97+i)
		if not o.visible: continue
		var delta=o.position-room.cam.position
		if delta.length()>17.: continue
		var dot=-room.cam.basis.z.dot(delta.normalized())
		if dot>score:
			score=dot
			target=e
	line.text="低头靠近潮池，瞄准后左键采集    ·    G 回屋"
	if target:
		line.text="左键采集  "+TITLES[target[1]]
		var q=room.cam.unproject_position(target[0].position)
		line.position=Vector2(clampf(q.x,120.,size.x-120.)-line.size.x*.5,clampf(q.y-54.,90.,size.y-130.))
	if hold>0.: line.text=message
	basket.text="暂养篮    岸蟹 %d    海星 %d    紫海胆 %d    寄居蟹 %d     ·    右键放归最近一只"%data.bag
	basket.visible=not room.nav.closed
	line.visible=not room.nav.closed
