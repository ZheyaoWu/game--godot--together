extends RefCounted

# A temporary bed is rendered beside the editor, without putting its
# materials or its coordinates in the simulation until the player accepts.
const Soak=preload("res://soak.gd")
const Hard=preload("res://hardscape.gd")
const Flora=preload("res://flora.gd")
const NAMES=["苔木幽径","云岭石谷","花溪草甸"]
const FIELDS=["decor","sand","strata","dividers","sands","shoots","scape_spares","gathered"]
var SANDS
var shop
var ground
var beds
var cols
var rows_z
var dx
var dz
var unit
var terrain=preload("res://bed.gd").new()
var invoice={}
var cost=0
var stock=[]
var plants=[]
var style=0
var old={}
var applied={}
var refund=0
var baseline={}
var preview_time=0.
var originals=[]

func snapshot(state):
	var result={}
	for k in FIELDS:
		result[k]=state.get(k,[] if k=="scape_spares" else {}).duplicate(true)
	return result

# Equipment changes growth timers continuously, even during previews.
# A manual edit (including harvesting) explicitly invalidates the refund.
func unchanged(state,prior):
	if not prior or state.decor.size()!=prior.decor.size(): return false
	var current=snapshot(state)
	for i in current.decor.size():
		if current.decor[i].kind>=4: current.decor[i].ready=prior.decor[i].ready
	return current==prior

func charge(label,value):
	if value<=0: return
	invoice[label]=invoice.get(label,0)+value
	cost+=value

func substrate(g):
	var s=shop.state
	for idx in [4,5]:
		if idx not in s.sands:
			s.sands.append(idx)
			charge(SANDS[idx][0],SANDS[idx][1])
	for x in cols:
		for z in rows_z:
			var u=(x+.5)/cols
			var v=(z+.5)/rows_z
			var bend=[.54+.091*sin(v*6.+.47),.51+.12*sin(v*4.5+1.8),.71-.32*v+.061*cos(v*6.)][style]
			var dist=absf(u-bend)
			var watercourse=dist<(.041+.106*v*v) or v>.95
			var lift=smoothstep(.05,.29,dist)*(.96-.76*v)*(.78+.19*cos(u*18.))
			if style==2: lift*=.58
			var key="%d,%d"%[x,z]
			s.sand[key]=4 if watercourse else 5
			var layers=roundi(lift*(6.+.59*g.shop.state.tier))
			if layers>0:
				var base=[]
				base.resize(layers)
				base.fill(5)
				s.strata[key]=base
	beds=s.sand
	terrain.sync(self)

func reuse(k,id,amount):
	var pick=-1
	var distance=INF
	for i in stock.size():
		var e=stock[i]
		if int(e.kind)!=k or e.get("model",0)!=id or e.get("sample","")!="": continue
		var limit=e.get("limit",e.get("factor",1.))
		var score=absf(limit-amount)+(10. if limit<amount else 0.)
		if score<distance:
			pick=i
			distance=score
	if pick<0: return {}
	return stock.pop_at(pick)

func structure(row):
	var s=shop.state
	var k=row[0]
	var id=row[1]
	var node=Node3D.new()
	var specimen=1087+style*997+s.decor.size()*233
	Hard.new().build(node,k,id,0,specimen)
	ground.add_child(node)
	node.rotation.y=deg_to_rad(row[5])
	var box=node.transform*node.get_child(0).mesh.get_aabb()
	var size=minf(row[4],minf(2.41/box.size.z,3.16/box.end.y))
	var factor=floorf(size/unit*100.)*.01
	size=factor*unit
	var x=clampf(row[2],-4.05-box.position.x*size,4.05-box.end.x*size)
	var z=clampf(row[3],-1.33-box.position.z*size,1.33-box.end.z*size)
	var pivot=Vector3(x,0,z)
	pivot.y=terrain.height(pivot)-.093
	node.position=pivot
	node.scale=Vector3.ONE*size
	var prev=reuse(k,id,factor)
	var cap=prev.get("limit",prev.get("factor",0.))
	var due=maxi(0,Hard.price(k,id,factor)-Hard.price(k,id,cap))
	charge(Hard.TYPES[k][id][0],due)
	var entry={"kind":k,"x":x,"z":z,"height":pivot.y,"rot":node.rotation.y,"form":0,"model":id,"specimen":specimen,
		"factor":factor,"unit":unit,"limit":maxf(cap,factor),"paid":prev.get("paid",0)+due,"ready":0,"burial":0,
		"anchor_id":"scape-"+str(s.decor.size())}
	if k==3:
		var now=preview_time
		entry.soaked=Soak.duration(prev,now) if prev else 0.
		Soak.resume(entry,now)
		node.get_child(0).set_instance_shader_parameter("wood_age",Soak.tone(entry,now))
	s.decor.append(entry)
	# Locate an exposed shoulder directly on the individual rock or root.
	if row.size()>6:
		var ref=Vector3(.0,.58*box.end.y,.15)
		var best=INF
		var site=Vector3.ZERO
		for v in node.get_meta("points"):
			var d=v.distance_squared_to(ref)
			if d<best and v.y>.13:
				site=node.transform*v
				best=d
		if best<INF: plants.append([row[6],site,entry.anchor_id,node])

func planting(g,row,idx):
	var s=shop.state
	var k=row[0]
	var point=row[1]
	var phase=idx%4
	var e=reuse(k,0,1.)
	var key=str(k)
	if e.is_empty():
		if s.shoots.get(key,0)>0: s.shoots[key]-=1
		else: charge(g.PLANTS[k],g.COST[k])
		e={"kind":k,"ready":g.shop.now()+ceili(g.TIME[k]*.32)}
	for tag in ["mount","supports","attached_y","established","cutting","anchor_id"]: e.erase(tag)
	e.x=point.x
	e.z=point.z
	e.rot=fposmod(idx*2.4,TAU)
	e.cutting=phase
	var obj=Node3D.new()
	ground.add_child(obj)
	obj.position=point
	obj.rotation.y=e.rot
	Flora.new().clump(obj,k,phase)
	if row.size()>2:
		e.supports=[row[2]]
		e.attached_y=point.y
		if k in Flora.MOSS:
			preload("res://carpet.gd").new().attach(obj,row[3],k,unit,phase)
	else: obj.position.y=terrain.height(point)
	var growth=clampf(1.-float(e.ready-g.shop.now())/g.TIME[k],0.,1.)
	e.patch=clampf(unit,.51,1.02)
	Flora.stage(obj,k,growth,e.patch)
	obj.scale.y=minf(obj.scale.y,maxf(.01,g.waterline()-obj.position.y)/obj.get_meta("crown"))
	if obj.has_meta("mat"):
		obj.scale*=lerpf(1.,.58,growth)
		obj.get_node("Carpet").basis=obj.basis.inverse()
		var mat=obj.get_meta("mat")
		mat.set_shader_parameter("progress",growth)
		mat.set_shader_parameter("ceiling",g.root.global_position.y+g.waterline())
		mat.set_shader_parameter("floor_level",g.root.global_position.y+.145)
	s.decor.append(e)

func arrange(g):
	var rocks=[
		[[3,1,-2.12,-.29,1.49,8.,19],[3,3,.05,-.12,1.08,-3.,4],[3,5,2.27,-.18,1.35,172.,20],[2,7,-2.62,.45,1.1,26.],[2,2,1.81,.58,.88,-167.],[2,0,-1.48,.84,.74,30.]],
		[[2,1,-1.97,-.36,1.93,-12.,19],[2,2,-2.66,.15,1.29,4.],[2,4,2.27,-.42,1.32,163.,4],
		[2,1,2.73,.18,.86,171.],[2,1,-1.44,.24,.98,-7.],[2,2,1.89,.37,.88,164.],[2,4,-2.8,.64,.68,12.],
		[2,4,-1.12,.68,.64,-23.],[2,1,-.81,.81,.31,-14.],[2,4,1.58,.56,.44,156.],[2,1,3.25,.37,.49,171.]],
		[[3,4,-1.31,-.18,1.16,-8.,4],[2,4,1.7,-.19,1.06,172.],[2,7,-2.43,.24,.85,-23.],[2,0,.93,.61,.77,21.],[2,0,-.59,.84,.67,2.]]
	]
	for row in rocks[style]: structure(row)
	# Compute the sand drape after the shoulders and anchors are known.
	terrain.sync(self)
	terrain.draw(self)
	var banks=[
		[[27,10,27,10,27],[26,29,25,26,29],[24,23,24,23,23]],
		[[10,27,10,27,10],[29,26,29,24,26],[23,24,23,23,24]],
		[[28,10,27,28,10],[25,26,25,29,26],[24,23,23,24,23]]
	]
	var count=[8,10,13,15,17,19,21][int(g.shop.state.tier)]
	for j in 3:
		for i in count:
			var x=7.49*((i+.5)/count-.5)+.097*sin(i*5.3+j)
			var z=-.89+.83*j+.14*sin(i*1.94+style+j*1.49)
			var point=Vector3(x,0,z)
			if beds[g.cell(point)]==4: continue
			var k=banks[style][j][floori(5.*i/count)]
			plants.append([k,point])
	# Low pockets spilling down each bank, interrupted by the sand channel.
	for sign_x in [-1.,1.]:
		for j in (3 if unit>=1. else 6):
			var x=sign_x*(3.62-.47*j+.085*cos(j*3.6+style))
			var point=Vector3(x,0,1.03+.102*sin(j*2.11+sign_x))
			if beds[g.cell(point)]!=4: plants.append([[23,24,23,23,24,23][j],point])
		plants.append([26,Vector3(sign_x*3.58,0,.23)])
	if style==1:
		for pt in [Vector3(-.71,0,-.83),Vector3(-.46,0,-.51),Vector3(1.13,0,-.67),Vector3(1.23,0,.38)]:
			if beds[g.cell(pt)]!=4: plants.append([24,pt])
	for i in plants.size(): planting(g,plants[i],i)

func compose(g,index):
	style=index
	SANDS=g.SANDS
	cols=g.cols
	rows_z=g.rows_z
	dx=g.dx
	dz=g.dz
	unit=g.unit
	ground=Node3D.new()
	preview_time=g.shop.state.playtime
	baseline=snapshot(g.shop.state)
	var s=baseline.duplicate(true)
	shop={"state":s}
	originals=s.decor
	stock=s.scape_spares+s.decor
	s.decor=[]
	s.sand={}
	s.strata={}
	s.dividers=[]
	cost=0
	invoice.clear()
	plants.clear()
	substrate(g)
	arrange(g)
	s.scape_spares=[]
	for item in stock:
		if item.kind==3: Soak.pause(item,preview_time)
		var sample=item.get("sample","")
		if sample!="": s.gathered[sample]=s.gathered.get(sample,0)+1
		else: s.scape_spares.append(item)
	return s

func reset_preview(g):
	if is_instance_valid(ground):
		ground.free()
		ground=null
	plants.clear()
	originals=[]
	g.root.show()

func dismiss(g):
	reset_preview(g)
	g.shade.hide()
	g.toolbar.show()
	g.info.show()
	g.studio.pad.show()
	g.studio.preset(0)

func refresh(g):
	g.beds.clear()
	for key in g.shop.state.sand: g.beds[key]=true
	g.queue_ground()
	g.transactions.clear()
	g.rebuild()
	g.shop.refresh()
	g.sync()

func accept(g):
	var state=g.shop.state
	if not state.wet or state.coins<cost or not is_instance_valid(ground): return
	if not unchanged(state,baseline):
		show_style(g,style)
		return
	for i in originals.size():
		if originals[i].kind>=4: originals[i].ready=state.decor[i].ready
	if state.decor==shop.state.decor and state.sand==shop.state.sand and state.strata==shop.state.strata:
		dismiss(g)
		return
	for item in shop.state.decor:
		if item.kind==3: item.wet_since=state.playtime
	var before=snapshot(state)
	var next=state.duplicate()
	next.merge(shop.state,true)
	next.coins-=cost
	next.saved_at=g.shop.now()
	if not g.shop.write_state(next):
		dismiss(g)
		g.tell("未能保存，已保留原景")
		return
	old=before
	refund=cost
	state.merge(shop.state,true)
	state.coins=next.coins
	applied=snapshot(state)
	dismiss(g)
	refresh(g)
	g.studio.preset(2)
	g.tell("已布景，材料费 %d 金币。本次编辑中，改动前可在预设中还原。"%cost)

func restore(g):
	var state=g.shop.state
	if not old or not unchanged(state,applied): return
	var next=state.duplicate()
	next.merge(old,true)
	next.coins+=refund
	next.saved_at=g.shop.now()
	if not g.shop.write_state(next):
		dismiss(g)
		g.tell("未能还原，已保留当前造景")
		return
	state.merge(old,true)
	state.coins=next.coins
	old={}
	applied={}
	dismiss(g)
	refresh(g)
	g.tell("已还原上次布景和材料费")

func show_style(g,index):
	reset_preview(g)
	g.select(6)
	var ui=g.shop
	var s=compose(g,index)
	g.tank.add_child(ground)
	g.root.hide()
	g.toolbar.hide()
	g.info.hide()
	g.studio.pad.hide()
	g.studio.azimuth=.0
	g.studio.focus=Vector3(0,.45,0)
	g.overhead.size=10.5
	g.set_view(13.)
	g.rows.clear()
	for n in g.shade.get_children():
		g.shade.remove_child(n)
		n.queue_free()
	g.shade.color=Color.TRANSPARENT
	g.shade.show()
	var box=ui.put(g.shade,Panel.new(),0,0,932,128)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM,Control.PRESET_MODE_KEEP_SIZE)
	box.position.y-=16
	box.add_theme_stylebox_override("panel",ui.style("123635f7","82af8a",18))
	for i in 3: ui.btn(ui.put(box,Button.new(),18+i*136,14,126,41),NAMES[i],show_style.bind(g,i),i==index)
	ui.btn(ui.put(box,Button.new(),432,14,88,41),"侧看",turn.bind(g))
	var back=ui.btn(ui.put(box,Button.new(),532,14,113,41),"还原上次",restore.bind(g))
	back.disabled=not old or not unchanged(ui.state,applied)
	ui.btn(ui.put(box,Button.new(),655,14,87,41),"取消",dismiss.bind(g))
	var buy=ui.btn(ui.put(box,Button.new(),752,14,162,41),"应用  ·  %d 金"%cost,accept.bind(g),true)
	buy.disabled=not ui.state.wet or ui.state.coins<cost
	var reason="请先注水" if not ui.state.wet else "还差 %d 金币"%(cost-ui.state.coins) if buy.disabled else "只购买缺少的材料"
	var sum_label=ui.caption(ui.put(box,Label.new(),12,56,908,32),"%s cm    /    %d 件    ·    %s    ·    余额 %d 金币    ·    悬停看明细"%[ui.gear.SIZE[int(ui.state.tier)],s.decor.size(),reason,ui.state.coins],16,"fce7ae")
	var lines=[]
	for key in invoice: lines.append("%s   ·   %d 金币"%[key,invoice[key]])
	sum_label.tooltip_text="\n".join(lines) if lines else "材料齐全"
	sum_label.mouse_filter=Control.MOUSE_FILTER_STOP
	ui.caption(ui.put(box,Label.new(),8,88,916,28),"替换本缸底床与造景，优先复用缸内材料和留苗。余料留在本缸供下次预设使用。",15,"d7e8d8")

func turn(g):
	g.studio.azimuth=fposmod(g.studio.azimuth+.56,TAU)
	g.studio.camera()
