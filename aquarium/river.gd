extends "res://river_bank.gd"

const Models=preload("res://fish_models.gd")
const LIGHTS=["溪谷天光","黑水夕照","月下深潭"]
const TONES=["00868e","865127","095980"]
const BEAMS=["e6ffff","ffd58e","97d5ff"]
var room
var shop
const STYLES=["林间天窗","青峰峡谷","绯红草甸"]
var banks=preload("res://river_sand.gd").new()
var layout
var palette=OptionButton.new()
var estimate
var orbit_side=0

func composition(index):
	var rocks=[
		[[12,-5.1,-.71,.95,-13],[0,9.34,-1.35,.69,171],[13,-9.46,2.01,1.1,3],[13,8.3,-3.1,.84,163],[6,-9.86,-2.7,.79,-31],[6,7.84,2.3,.64,163],[7,-6.,-.6,.67,131],[7,6.6,-1.8,.63,28],[7,1.,2.5,.42,42],[3,4.,-4.,.81,0],[3,-5.,3.,.74,49],[3,-8.,-3.,.93,4]],
		[[7,-6.1,-1.85,1.24,-29],[14,-8.24,.73,1.42,-12,0],[17,-3.86,2.42,.93,-24,2],[15,-2.18,-2.68,1.04,14,0],
		[7,7.45,1.3,.79,153],[14,9.69,-1.2,.93,164,0],[17,4.87,-1.82,1.29,147,0],[15,6.31,3.42,.82,165,2],
		[14,-11.04,-1.62,.76,6,2],[3,7.13,.58,.77,0],[14,-2.52,3.44,.56,-4,0],[17,-1.56,3.94,.37,15,2],[14,-2.72,4.85,.32,-13,2],
		[14,3.96,-.21,.65,163,0],[17,2.52,-.35,.34,147,2]],
		[[6,-6.,0.,1.13,-22],[6,1.,.4,.76,159],[7,1.7,-1.,.61,36],[7,-5.7,1.,.53,14],[7,-2.,-1.6,.81,161],[3,-2.,-.5,1.23,57],[3,1.6,1.,.8,-15],[3,-5.5,-1.5,.95,126],[5,-1.,2.9,1.16,0],[5,2.,-3.,1.14,37]]
	]
	var out=rocks[index].duplicate(true)
	var rng_s=RandomNumberGenerator.new()
	rng_s.seed=2841+index
	# A low skirt on both banks. Cut sight lines across the saddle and
	# offset the back shore so the channels turn in plan as well as in profile.
	for side in [-1.,1.]:
		for j in 6:
			var x=-11.7+j*4.51+side*.75
			if index==1 and j==(3 if side<0 else 2): continue
			var z=side*(3.86+1.54*sin(j*2.+side))
			var mid=[[11,4,2,11,5,11],[10,4,11,2,11,10],[5,11,11,5,11,5]][index][j if side>0 else 5-j]
			var size=rng_s.randf_range(.62,1.21)
			if index==0: size*=.52 if mid==11 or side>0 else .75
			if index==1: size*=.68
			out.append([mid,x,z*.61,size,j*51.])
			out.append([8,x+.56,z,rng_s.randf_range(.55,1.02),j*85.])
			if index==2 or absf(x)>3.6:
				var ledge=index==1 and absf(x)<7.
				out.append([9,x+(.51*side if ledge else -.77),z+side*(3.45 if ledge else 2.13),rng_s.randf_range(.74,1.28),-j*32.])
				out.append([10,x+1.,z+side*1.9,rng_s.randf_range(.46,.82),j*77.])
			elif index==1: out.append([15,x*1.67,z*1.19,.48,j*62.,2])
			else: out.append([1,x*.75,z*1.11,.49,j*62.])
		for j in 4:
			out.append([[4,8,9,10][j],side*(11.+.76*j),-3.5+2.*j,.68,j*96.])
		if index==0:
			out.append([4,side*8.2,side*3.44,.68,161. if side>0 else -13.])
			out.append([11,side*9.4,-side*3.,.91,55.])
			out.append([8,side*8.7,side*4.8,1.12,98.])
		if index==1:
			var setback=1.17 if side>0 else .83
			out.append([17,side*3.64,side*5.36,.47*setback,154. if side>0 else -15.,2])
			out.append([14,side*5.56,side*6.21,.38*setback,166. if side>0 else -6.,2])
			out.append([17,side*2.63,side*5.85,.33,141. if side>0 else 11.,2])
			out.append([18,side*4.91,side*4.43,.68,153. if side>0 else -28.,0])
	return out

func preview_bed(index):
	banks.stop()
	record()
	layout.bed=composition(index)
	layout.wood_ids=wood_ids(layout.bed)
	selected=-1
	tool=-1
	drag=false
	rebuild()
	view(0)

# The original display is supplied with the house. Other purchases are
# reusable quantities, including pieces set aside when switching layouts.
func quantities(items):
	var counts=[]
	counts.resize(TYPES.size())
	counts.fill(0)
	for piece in items: counts[int(piece[0])]+=1
	return counts

func invoice():
	var r=shop.state.river
	var held=quantities(RIVER)
	var saved=quantities(r.bed)
	var want=quantities(layout.bed)
	var lines=[]
	var total_cost=0
	for i in TYPES.size():
		var stock=r.get("materials",[])
		var have=maxi(maxi(held[i],saved[i]),int(stock[i]) if i<stock.size() else 0)
		var extra=maxi(0,want[i]-have)
		held[i]=have+extra
		total_cost+=extra*COST[i]
		if extra: lines.append("%s × %d   ·   %d 金币"%[TYPES[i],extra,extra*COST[i]])
	var sand_bill=banks.bill(lines)
	return [total_cost+sand_bill[0],held,"\n".join(lines),sand_bill[1]]

func turn_view():
	orbit_side=(orbit_side+1)%4
	view(0)

func choose_material(i):
	pick(i-1)

var occupants=[]
var elapsed=0.
var active=false
var saved_cam
var saved_projection
var saved_near
var saved_size
var saved_fov
var resume=false
var selected=-1
var mode=0
var tool=-1
var history=[]
var panel=Panel.new()
var layer=CanvasLayer.new()
var cursor_ring=MeshInstance3D.new()
var controls=[]
var status
var current
var lighting
var drag=false
var start_drag
var lamps=[]

const Life=preload("res://river_life.gd")
const Feed=preload("res://feeding.gd")
const Gear=preload("res://equipment.gd")
const Stock=preload("res://shoal_store.gd")
var section=0
var pages=[]
var tabs=[]
var host_panel
var info=[]
var tracking=-1
var observe=OptionButton.new()
var natural_button
var food=OptionButton.new()
var buy_food
var serve_food
var media=[]
var equipment=[]
var flush_button
var flush_time=-1.
var grains=[]
var last_stamp=-1
var notice_until=0.
var water_fraction=1.

# Each reusable timber piece owns a slot. Keep IDs separate from the
# five-value bed records, so migrating a layout cannot move an anchor.
const Soak=preload("res://soak.gd")
const TIMBER=[0,6,12,13]
func wood_ids(bed):
	var used={}
	var ids=[]
	for item in bed:
		var k=int(item[0])
		ids.append(used.get(k,0) if k in TIMBER else -1)
		used[k]=used.get(k,0)+1
	return ids

func spare_slot(k):
	if k not in TIMBER: return -1
	var used={}
	for i in layout.bed.size():
		if int(layout.bed[i][0])==k: used[int(layout.wood_ids[i])]=true
	var id=0
	while used.has(id): id+=1
	return id

func draft():
	var r=shop.state.river
	var ids=r.get("wood_ids",[])
	if ids.size()!=r.bed.size(): ids=wood_ids(r.bed)
	return {"layers":r.get("layers",{}).duplicate(),"banks":r.get("banks",[]).duplicate(),"bed":r.bed.duplicate(true),"light":int(r.light),"wood_ids":ids.duplicate()}

func timber_stock():
	var r=shop.state.river
	if r.has("timber_stock"): return r.timber_stock
	# Existing material inventories, including the supplied bed, are seasoned.
	var stock={}
	for items in [RIVER,r.bed]:
		var counts=quantities(items)
		for k in TIMBER:
			var amounts=r.get("materials",[])
			var n=maxi(counts[k],int(amounts[k]) if amounts.size()>k else 0)
			var pieces=stock.get(str(k),[])
			while pieces.size()<n: pieces.append({})
			stock[str(k)]=pieces
	return stock

func settle_wood(now):
	var stock=timber_stock().duplicate(true)
	for pieces in stock.values():
		for piece in pieces: Soak.pause(piece,now)
	for i in layout.bed.size():
		var k=int(layout.bed[i][0])
		if k not in TIMBER: continue
		var pieces=stock[str(k)]
		var slot=int(layout.wood_ids[i])
		while pieces.size()<=slot: pieces.append({"soaked":0.})
		Soak.resume(pieces[slot],now)
	return stock

func color_wood():
	var now=room.sky_time.playtime
	var stock=timber_stock()
	for i in fitted.size():
		var k=fitted[i][0]
		if k not in TIMBER: continue
		var pieces=stock[str(k)]
		var slot=int(layout.wood_ids[i])
		var age=Soak.tone(pieces[slot],now) if slot<pieces.size() else 0.
		garden.get_child(i).set_instance_shader_parameter("wood_age",age)

const School=preload("res://river_school.gd")
var school=School.new()
var focused
var current_ids=[]

func detail(f,e):
	var fish=Models.make(shop.STOCK[int(e.id)][0])
	fish.palette=shop.family.palette(e)
	fish.female=e.female
	fish.tag_number=int(e.uid)
	fish.set_meta("record",e)
	fish.courting=true
	add_child(fish)
	fish.temperament(int(e.nature),e.stride)
	fish.scale=Vector3.ONE*f.scale.x
	fish.rhythm_offset=f.phase/TAU
	fish.phase=f.phase
	fish.position=f.position
	fish.heading=f.heading
	fish.rotation.y=f.heading
	f.model=fish

func populate():
	school.setup(self)
	occupants=school.members
	current_ids.clear()
	for i in occupants.size():
		var f=occupants[i]
		var e=shop.state.river.owned[i]
		current_ids.append(e.uid)
		if f.slot<0: detail(f,e)

func sync_stock():
	school.finish_plan()
	clear_focus()
	if current_ids!=shop.state.river.owned.map(func(e):return e.uid):
		for f in occupants:
			if f.model: f.model.queue_free()
		for batch in school.batches: batch[0].queue_free()
		school=School.new()
		populate()
		school.bed(fitted,spines)
		set_light()
		cruise(0.)
	list_fish()
	condition()

func list_fish():
	observe.clear()
	observe.add_item("跟看单鱼    ·    选择编号" if total() else "移入鱼只后可跟看单鱼")
	for e in shop.state.river.owned: observe.add_item(shop.family.label(e.uid))
	observe.disabled=not total()
	observe.get_popup().max_size=Vector2i(640,480)

# In macro view, promote the nearest neighbours gradually. Keep a wider
# exit radius so a pair swimming side by side doesn't swap meshes every beat.
var neighbours=[]
func resolve_neighbours():
	var aim=occupants[tracking]
	var radius=aim.scale.x*3.1
	for f in neighbours.duplicate():
		if f.position.distance_squared_to(aim.position)>radius*radius*2.25:
			f.model.queue_free()
			f.model=null
			neighbours.erase(f)
	if neighbours.size()>=12: return
	var best=radius*radius
	var pick=-1
	for i in occupants.size():
		var f=occupants[i]
		if f.model: continue
		var d=f.position.distance_squared_to(aim.position)
		if d<best and (f.position.z<aim.position.z or Vector2(f.position.x-aim.position.x,f.position.y-aim.position.y).length()>aim.scale.x*1.12):
			best=d
			pick=i
	if pick>=0:
		var f=occupants[pick]
		detail(f,shop.state.river.owned[pick])
		Models.light_skin(f.model,Vector4(-.47,.9,.31,.87),1.,Color(BEAMS[int(layout.light)]),true)
		neighbours.append(f)

func clear_focus():
	for f in neighbours:
		f.model.queue_free()
		f.model=null
	neighbours.clear()
	if focused:
		focused.model.queue_free()
		focused.model=null
		focused=null
	tracking=-1

func condition():
	school.finish_plan()
	var r=shop.state.river
	var speeds={}
	var stamp=shop.now()
	volume.material_override.set_shader_parameter("stain",Vector2(Gear.tint(r,stamp)*.01,r.waste*.01))
	for j in occupants.size():
		var f=occupants[j]
		var e=r.owned[j]
		f.familiar=clampf(float(e.get("hand_meals",0))/6.,0.,1.)
		if not speeds.has(e.id):
			speeds[e.id]=1.-minf(.22,absf(shop.Climate.comfort(int(e.id),r.temp))*.04)
		f.comfort=speeds[e.id]
		if not f.model: continue
		f.model.set_meta("record",e)
		f.model.pregnancy(clampf(1.-float(e.due-stamp)/maxf(1.,e.span),0.,1.) if e.due>0 else 0.)
		f.model.comfort_speed=f.comfort

const Grain=preload("res://ration_particle.gd")
var visitor=false
func sprinkle(i):
	school.finish_plan()
	var servings=Feed.portions(total())
	var amount=ceili((10.+servings*10.)*[1.,.69,1.04,1.19,.76][i])
	var passes=clampi(1+ceili(servings*.15),2,6)
	var span=lerpf(7.,14.5,smoothstep(1.,18.,servings))
	var duration=2.45+.25*servings
	school.splash_time=school.clock
	for j in amount:
		var u=(j+.33)/amount
		var pass_id=floori(u*passes)
		var at=pingpong(u*passes,1.)
		var x=lerpf(-span,span,at)+randf_range(-1.6,1.6)
		var z=2.72+3.56*sin(pass_id*2.4+at*2.)+randf_range(-2.4,2.4)
		var p=Vector3(x,WATER,z)
		grains.append(Grain.new().launch(self,i,p,u*duration,true,j%maxi(1,ceili(amount/44.))==0))

func bed_level(point):
	return SAND+.33+banks.height(point)

func sink(dt):
	if grains.is_empty(): return
	var pump=1. if shop.state.river.devices[0] else .13
	for bit in grains.duplicate():
		if bit.step(minf(.09,dt),elapsed,pump,bed_level):
			grains.erase(bit)
			bit.queue_free()

func flush(dt):
	flush_time+=dt
	var level=1.-smoothstep(1.,6.,flush_time)*(1.-smoothstep(13.2,18.4,flush_time))/3.
	water_fraction=level
	volume.scale.y=level
	volume.position.y=1.26+12.65*level
	water_top.position.y=1.26+25.3*level
	if flush_time>=19.8:
		flush_time=-1.
		care("change")
	else:
		flush_button.text="跳过动画   ·   %d%%"%roundi(flush_time*100./19.8)
		status.text=["排出旧水","调水除氯","缓慢补水"][0 if flush_time<6. else 1 if flush_time<13.2 else 2]

func change_water():
	if flush_time>=0.:
		flush(20.)
		return
	if mode==2 or tracking>=0: view(0)
	if grains:
		tell("请待本次投喂结束")
		return
	flush_time=0.

func care(kind,i=0):
	if flush_time>=0. or (kind=="feed" and not grains.is_empty()): return
	var msg=Life.care(shop,room.sky_time.playtime,kind,i)
	if kind=="feed" and msg.begins_with("已投喂"): sprinkle(i)
	tell(msg)
	refresh_care()
	condition()

func tell(msg):
	notice_until=elapsed+3.8
	status.text=msg

func manage_fish(incoming):
	if flush_time>=0.: return
	close(true)
	if active: return
	room.destination="river_in" if incoming else "river"
	room.back()

func page(index):
	if index==1 and section!=1 and grains.is_empty(): school.welcome(Vector3(0,9,11))
	if flush_time>=0.: return
	banks.stop()
	section=index
	for j in pages.size():
		pages[j].visible=j==index
		shop.paint(tabs[j],j==index)
	notice_until=0.
	if index!=3: tool=-1
	if (mode==2 and index!=3) or (tracking>=0 and index>=2): view(0)
	update_panel()

func refresh_care():
	var s=shop.state
	var r=s.river
	var day=Life.day(room.sky_time.playtime)
	var count=Feed.portions_today(r,day)
	var bill=Life.cost(r,room.sky_time.playtime)
	var score=clampf(100.-r.waste-r.chlorine,0.,100.)
	var info_text="第 %d 天    ·    %d 金币"%[day,s.coins]
	var family=shop.family
	var free=family.capacity()-s.fry.size()-family.reserved()
	var parents=r.owned.filter(func(e):return e.due>0)
	var pending="每窝预留 2 格" if not parents else "%d 尾待产"%parents.size()
	var note="从主缸或育苗区选鱼，幼鱼需成年"
	var kinds={}
	for e in r.owned: kinds[e.id]=true
	if total()>0: note="%d 种鱼   ·   水质 %.1f   ·   按体型占用"%[kinds.size(),score]
	info[0].text="%d 尾   ·   空间 %d / %d"%[total(),Stock.used(r.owned),Stock.RIVER_LIMIT]
	info[1].text=note
	info[2].text="共享育苗区余 %d 格  ·  "%free+pending
	info[3].text="水温 %.1f°C      负担 %d%%      今日 %d 餐"%[r.temp,r.burden,count]
	natural_button.text="孔雀鱼自然繁育     ·     "+("开" if r.natural else "关")
	var i=food.selected
	var entry=Feed.FOOD[i]
	info[4].text=info_text
	var need=Feed.portions(total())
	info[5].text="余 %d 份  ·  本餐 %d 份  ·  +%d 秒"%[s.food[i],need,entry[2]]
	info[6].text="今日 %d 餐  ·  负担 %d%%  ·  下餐 +%d"%[count,r.burden,bill]
	buy_food.text="购买 %d 份    ·    %d 金币"%[Feed.PORTIONS,entry[1]]
	serve_food.disabled=not total() or s.food[i]<need or not grains.is_empty() or bill+r.burden>=100
	serve_food.text="请先移入鱼只" if not total() else "请先用活性炭" if bill+r.burden>=100 else "鱼群进食中" if grains else "还差 %d 份"%(need-s.food[i]) if s.food[i]<need else "投喂 %d 份"%need
	info[7].text="水质 %.1f   ·   污物 %.1f   ·   余氯 %.1f"%[score,r.waste,r.chlorine]
	info[8].text="黄水 %.1f%%    负担 %d%%    %d 金币"%[Gear.tint(r,shop.now()),r.burden,s.coins]
	info[9].text="%.1f°C    /    目标 %d°C"%[r.temp,r.water_goal]
	info[10].text=shop.Climate.community(r) if total() else "暂无鱼只"
	for k in 2:
		equipment[k].text=["过滤","恒温"][k]+("  ·  开" if r.devices[k] else "  ·  关")
		media[k].text="使用%s  × %d"%[Gear.MEDIA[k],s.media[k]]
		media[k].disabled=s.media[k]<1 or (Gear.untreated(r)<.001 if k==0 else r.burden<=0)
	if flush_time<0.: flush_button.text="换水 1/3    ·    "+("今日首换 +60 金币" if day>s.reward_day else "今日已领奖")
	if elapsed>=notice_until and flush_time<0.:
		status.text=["转移前会保存当前造景","每天前两餐不增加负担","蛋白棉净黄水，活性炭减负担","点击沙底添加" if tool>=0 else "拖动金圈移位，滚轮缩放造景" if mode==2 else "选素材进入俯视，点沙底安放"][section]
		if section==2 and r.doses: status.text="蛋白棉净化中   ·   还需 %d 秒"%maxi(0,180+r.doses[-1].start-shop.now())

func install(host):
	room=host
	shop=host.shop
	position=room.suite.river_center()
	rotation.y=-PI*.5
	await get_tree().process_frame
	for x in [-8.,8.]:
		var lamp=OmniLight3D.new()
		lamp.position=Vector3(x,23.,3.)
		lamp.omni_range=26.
		lamp.omni_attenuation=.78
		lamp.light_specular=.11
		lamp.light_energy=3.4
		add_child(lamp)
		lamps.append(lamp)
	layout=draft()
	populate()
	await get_tree().process_frame
	await build_ui()
	await get_tree().process_frame
	rebuild()
	page(0)
	condition()

func adjust(item):
	item[0]=int(item[0])
	var k=item[0]
	prepare_form(k)
	var s=clampf(item[3],.32,[1.,1.89,1.88,1.66,2.,2.,1.39,1.55,1.91,1.76,1.87,1.87,1.,1.31,1.89,1.92,1.82,1.88,2.,1.99,1.85][k])
	var rot=Basis(Vector3.UP,deg_to_rad(item[4]))
	var box_bounds=mesh_for(item).get_aabb()
	if k in foliage: box_bounds=box_bounds.merge(foliage[k].get_aabb())
	var bounds=Transform3D(rot,Vector3.ZERO)*box_bounds
	s=minf(s,(WATER-SAND-.19)/bounds.end.y)
	s=minf(s,minf(33./bounds.size.x,21./bounds.size.z))
	item[3]=s
	item[1]=clampf(item[1],-16.71-s*bounds.position.x,16.71-s*bounds.end.x)
	item[2]=clampf(item[2],-10.73-s*bounds.position.z,10.73-s*bounds.end.z)
	var pivot=Vector3(item[1],0,item[2])
	var y=banks.height(pivot)
	# Sink a flat foundation into the downhill shoulder on steep slopes.
	if k>=14:
		var foot=RADIUS[k]*s
		for d in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
			var edge=banks.height(pivot+d*foot*.72)
			y=minf(y,edge+.035)
		y-=.06*s
	s=minf(s,(WATER-SAND-y-.19)/bounds.end.y)
	item[3]=s
	return Transform3D(rot.scaled(Vector3.ONE*s),Vector3(item[1],SAND-.06+y,item[2]))

func mesh_for(item):
	var k=int(item[0])
	if k>=14: return quarried(k,int(item[5]) if item.size()>5 else 0)
	return forms[k]

var fitted=[]

func rebuild():
	school.finish_plan()
	banks.reload()
	fitted.clear()
	for node in garden.get_children():
		garden.remove_child(node)
		node.queue_free()
	for item in layout.bed:
		var part=MeshInstance3D.new()
		# Fit to the glass on a copy so opening a custom bed never moves the saved anchors.
		var placed=item.duplicate()
		part.transform=adjust(placed)
		fitted.append(placed)
		var k=placed[0]
		part.mesh=mesh_for(placed)
		if k>=14: part.set_instance_shader_parameter("quarry",float(k-13))
		part.material_override=mats[2 if k in TIMBER else 4 if k in [7,8] or k>=14 else 1 if k==1 else 3]
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		garden.add_child(part)
		if k in foliage:
			var fern=MeshInstance3D.new()
			fern.mesh=foliage[k]
			fern.material_override=mats[3]
			fern.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.add_child(fern)
	color_wood()
	shade_bed()
	set_light()
	update_panel()
	cruise(.0)

func shade_bed():
	if banks.fit_stones(fitted):
		for i in fitted.size():
			var item=layout.bed[i].duplicate()
			garden.get_child(i).transform=adjust(item)
			fitted[i]=item
	school.bed(fitted,spines)
	var shades=PackedVector3Array()
	for item in fitted:
		var k=int(item[0])
		# Negative radius marks a solid base with a deeper contact shadow.
		var weight=-1. if k in [1,7,8] or k>=14 else 1.
		shades.append(Vector3(item[1],item[2],weight*RADIUS[k]*item[3]))
	shades.resize(CAP)
	mats[0].set_shader_parameter("bases",shades)
	mats[0].set_shader_parameter("count",layout.bed.size())

func set_light():
	var k=int(layout.light)
	var dye=Color(BEAMS[k])
	wash.material_override.set_shader_parameter("tint",Color(TONES[k]))
	for part in [volume,water_top]: part.material_override.set_shader_parameter("water",Color(TONES[k]))
	shingle.set_shader_parameter("light_dye",dye)
	for m in mats: m.set_shader_parameter("light_dye",dye)
	for lamp in lamps:
		lamp.light_color=dye
		lamp.light_energy=[4.6,3.2,2.7][k]
	for f in occupants:
		if f.model: Models.light_skin(f.model,Vector4(-.47,.9,.31,.87),1.,dye,true)

func _input(e):
	if active and e is InputEventMouse: banks.pen.pointer=e.position
	if active and e is InputEventMouseButton and not e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		banks.end()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and active: banks.end()

func _exit_tree():
	school.finish_plan()

func _process(dt):
	school.finish_plan()
	if not room or not room.built: return
	if active: banks.update()
	elapsed+=minf(.08,dt)
	if flush_time>=0.: flush(dt)
	sink(dt)
	var nearby=room.cam.position.distance_squared_to(position)<82.*82.
	if active or not grains.is_empty() or nearby: cruise(dt)
	if active and tracking>=0: follow_fish()
	if last_stamp!=shop.now():
		last_stamp=shop.now()
		color_wood()
		condition()
		if active: refresh_care()
	if not active and grains.is_empty() and nearby:
		school.preplan(water_top.position.y)

func cruise(dt):
	var pov=to_local(room.cam.global_position)
	var gap=(pov-pov.clamp(Vector3(-17.,0.,-11.),Vector3(17.,27.,11.))).length()
	if not active and gap>11.: visitor=false
	if not visitor and (gap<7. or active):
		visitor=true
		school.welcome(Vector3(0,9,11) if active else pov)
	if tracking>=0 and school.batches: resolve_neighbours()
	school.advance(dt,grains,water_top.position.y,occupants[tracking] if tracking>=0 else null,not active)

func hit(p,ray,distance):
	if not room.orbit and (room.feet.z>room.back_z() or room.in_nursery() or room.feet.x< -11.): return false
	var point=AABB(Vector3(-17.,1.,-11.),Vector3(34.,26.,22.)).intersects_ray(to_local(p),global_basis.inverse()*ray)
	return point!=null and point.distance_to(to_local(p))<distance

func open():
	school.finish_plan()
	if active or room.locked or room.editor.visible: return
	resume=room.following or room.alt_return
	room.alt_return=false
	saved_cam=room.cam.transform
	saved_fov=room.cam.fov
	saved_size=room.cam.size
	saved_near=room.cam.near
	saved_projection=room.cam.projection
	active=true
	banks.pen.pointer=null
	room.follow(false)
	room.ui.hide()
	layer.show()
	history.clear()
	selected=-1
	tool=-1
	orbit_side=0
	page(0)
	view(0)
	update_panel()

func close(save):
	if not active: return
	if flush_time>=0.: return
	banks.stop()
	if save:
		var bill=invoice()
		if bill[0]>0 and section!=3:
			page(3)
			tell("请在造景页核对材料费后保存")
			return
		if bill[0]>shop.state.coins:
			tell("还差 %d 金币，可撤销或取消"%(bill[0]-shop.state.coins))
			return
		var next=shop.state.duplicate()
		next.coins-=bill[0]
		next.river=shop.state.river.duplicate()
		next.river.materials=bill[1]
		next.river.bank_stock=bill[3]
		next.river.timber_stock=settle_wood(room.sky_time.playtime)
		next.river.merge(layout.duplicate(true),true)
		next.saved_at=shop.now()
		next.playtime=room.sky_time.playtime
		if not shop.write_state(next):
			tell("保存失败，请重试或取消")
			return
		shop.state.coins=next.coins
		shop.state.river=next.river
		shop.state.saved_at=next.saved_at
		shop.state.playtime=next.playtime
	else:
		layout=draft()
		selected=-1
		rebuild()
	clear_focus()
	active=false
	drag=false
	layer.hide()
	cursor_ring.hide()
	toggle_top(false)
	room.cam.h_offset=0.
	room.cam.near=saved_near
	room.cam.projection=saved_projection
	room.cam.size=saved_size
	room.cam.transform=saved_cam
	room.cam.fov=saved_fov
	room.ui.show()
	if resume and not room.orbit: room.follow(true)

func visit():
	for offset in [Vector3(-24.,10.54,39.),Vector3(-21.,10.54,34.),Vector3(0.,10.54,36.),Vector3(-29.,10.54,13.),Vector3(0.,10.54,17.)]:
		var spot=to_global(offset)
		if not room.annex.can_walk(spot): continue
		close(true)
		if active: return
		room.walk_from(spot,to_global(Vector3.UP*13.9))
		room.cam.fov=61.
		return
	status.text="观赏位被挡住了，可选保存返回"

func toggle_top(on):
	water_top.visible=not on
	canopy.visible=not on
	volume.visible=not on

func follow_fish():
	var f=occupants[tracking]
	var cam=room.cam
	var off=.5*panel.size.x*panel.scale.x/get_viewport().get_visible_rect().size.y
	var height=3.03*f.scale.x
	var aim=f.position
	var eye=Vector3(aim.x,aim.y,14.6)
	cam.near=.2
	cam.position=to_global(eye)
	cam.look_at(to_global(aim))
	cam.fov=rad_to_deg(2.*atan(.5*height/(eye.z-aim.z)))
	cam.h_offset=height*off

func watch(index):
	view(0)
	if index<1 or index>occupants.size(): return
	tracking=index-1
	if occupants[tracking].slot>=0:
		focused=occupants[tracking]
		detail(focused,shop.state.river.owned[tracking])
		set_light()
		condition()
	observe.select(index)
	follow_fish()
	var e=shop.state.river.owned[tracking]
	var profile=shop.state.book[e.uid]
	tell("第 %d 代  ·  %s  ·  %.1f cm"%[profile.gen,e.fin,e.cm])

func view(i):
	if i!=2: banks.stop()
	clear_focus()
	observe.select(0)
	mode=i
	drag=false
	toggle_top(i==2)
	var cam=room.cam
	var aspect=get_viewport().get_visible_rect().size.aspect()
	var off=.5*panel.size.x*panel.scale.x/get_viewport().get_visible_rect().size.y
	var aim=Vector3(0,13.55,0)
	var eye=[Vector3(0,13.55,43.),Vector3(-27.,11.,43.),Vector3(.0,40.,.001)][i]
	if i==0: eye=eye.rotated(Vector3.UP,orbit_side*PI*.5)
	if i==2: aim=Vector3(0,SAND,0)
	cam.near=(24. if orbit_side%2 else 30.) if i==0 else 14. if i==1 else 12.
	cam.position=to_global(eye)
	cam.look_at(to_global(aim))
	cam.fov=clampf(maxf([56.,55.,39.][i],rad_to_deg(2.*atan([19.,23.,19.][i]/((aspect-2.*off)*[32.,32.,38.][i])))),35.,99.)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL if i==2 else Camera3D.PROJECTION_PERSPECTIVE
	cam.size=maxf(28. if banks.pen.visible else 25.,36./(aspect-2.*off))
	cam.h_offset=cam.size*off if i==2 else 2.*tan(deg_to_rad(cam.fov*.5))*eye.distance_to(aim)*off
	update_panel()

func words(title,x,y,w,sz=15):
	return shop.caption(shop.put(host_panel,Label.new(),x,y,w,30),title,sz,"eff9ee")

func action(title,x,y,w,cb):
	var b=shop.btn(shop.put(host_panel,Button.new(),x,y,w,35),title,cb)
	b.add_theme_font_size_override("font_size",15)
	b.focus_mode=Control.FOCUS_NONE
	return b

func build_ui():
	layer.layer=35
	add_child(layer)
	layer.add_child(panel)
	panel.add_theme_stylebox_override("panel",shop.style("0d3335f7","64958b",16))
	panel.size=Vector2(288,609)
	resize_editor()
	get_viewport().size_changed.connect(resize_editor)
	host_panel=panel
	words("洄游   /   淡水巨缸",15,9,258,20)
	for i in 3: controls.append(action(["正面","斜看","俯视"][i],15+88*i,48,82,view.bind(i)))
	for i in 4:
		tabs.append(action(["鱼只","喂食","水质","造景"][i],15+66*i,93,60,page.bind(i)))
		var container=Control.new()
		container.mouse_filter=Control.MOUSE_FILTER_IGNORE
		shop.put(panel,container,0,138,288,360)
		pages.append(container)
	status=words("",8,504,272,14)
	status.add_theme_color_override("font_color",Color("f6dfa1"))
	host_panel=pages[0]
	info.append(words("",10,4,268,18))
	info.append(words("",10,41,268,14))
	shop.paint(action("移入鱼只",15,70,126,manage_fish.bind(true)),true)
	action("缸内鱼只",147,70,126,manage_fish.bind(false))
	shop.put(host_panel,observe,15,115,258,36)
	observe.fit_to_longest_item=false
	observe.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	observe.add_theme_font_size_override("font_size",15)
	shop.paint(observe,false)
	await get_tree().process_frame
	list_fish()
	await get_tree().process_frame
	observe.item_selected.connect(watch)
	info.append(words("",10,218,268,14))
	info.append(words("",10,275,268,14))
	natural_button=action("",15,167,258,care.bind("natural",0))
	words("喂食、换水和繁育设置即时保存",10,321,268,14)
	host_panel=pages[1]
	info.append(words("",10,6,268,17))
	shop.put(host_panel,food,15,55,258,40)
	shop.paint(food,false)
	for entry in Feed.FOOD: food.add_item(entry[0]+"   ·   "+entry[4])
	food.item_selected.connect(func(_i): refresh_care())
	info.append(words("",10,104,268))
	info.append(words("",10,231,268))
	buy_food=action("",15,154,258,func(): care("food",food.selected))
	serve_food=action("投喂",15,278,258,func(): care("feed",food.selected))
	shop.paint(serve_food,true)
	words("每 12 尾 1 份，超过 60 尾部分每 24 尾 1 份",5,325,278,13)
	host_panel=pages[2]
	info.append(words("",10,0,268,14))
	info.append(words("",10,32,268,14))
	info.append(words("",56,126,176,15))
	info.append(words("",8,164,272,14))
	action("−",15,124,43,care.bind("goal",-1))
	action("+",230,124,43,care.bind("goal",1))
	for i in 2:
		equipment.append(action("",15+132*i,78,126,care.bind("device",i)))
		media.append(action("",15,208+44*i,155,care.bind("use",i)))
		action("购入 %d 金币"%Gear.COST_MEDIA,177,208+44*i,96,care.bind("media",i))
	flush_button=action("换水",15,313,258,change_water)
	shop.paint(flush_button,true)
	host_panel=pages[3]
	current=words("",12,0,264)
	for i in 3:
		action(STYLES[i],12+89*i,36,85,preview_bed.bind(i)).tooltip_text="预览整缸 · 保存才扣除缺少的材料费"
	shop.put(host_panel,palette,12,80,180,35)
	palette.fit_to_longest_item=false
	palette.add_theme_font_size_override("font_size",15)
	shop.paint(palette,false)
	palette.add_item("＋ 添加木石或水草")
	for i in TYPES.size(): palette.add_item("%s   ·   %d 金 / 件"%[TYPES[i],COST[i]])
	palette.item_selected.connect(choose_material)
	action("选择",199,80,77,pick.bind(-1))
	for i in 4:
		action(["左转","右转","缩小","放大"][i],12+67*i,124,63,modify.bind(i))
	action("移除",12,166,84,modify.bind(4))
	action("撤销",102,166,84,undo)
	action("原景",192,166,84,restore)
	lighting=action("",12,209,176,cycle)
	action("换面",193,209,83,turn_view)
	estimate=words("",8,246,272)
	estimate.mouse_filter=Control.MOUSE_FILTER_STOP
	estimate.add_theme_color_override("font_color",Color("ffe1a7"))

	banks.setup(self)
	host_panel=panel
	action("取消",15,552,60,close.bind(false)).tooltip_text="放弃未保存的造景和光色"
	action("保存返回",81,552,82,close.bind(true))
	shop.paint(action("保存去缸边",169,552,104,visit),true)
	cursor_ring.mesh=TorusMesh.new()
	cursor_ring.mesh.inner_radius=.96
	cursor_ring.mesh.outer_radius=1.
	var gold=StandardMaterial3D.new()
	gold.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color=Color("fff3a1")
	gold.no_depth_test=true
	cursor_ring.material_override=gold
	cursor_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cursor_ring)
	layer.hide()

func resize_editor():
	var dims=get_viewport().get_visible_rect().size
	panel.scale=Vector2.ONE*minf(1.,(dims.y-18.)/panel.size.y)
	panel.position=Vector2(dims.x-panel.size.x*panel.scale.x-10.,(dims.y-panel.size.y*panel.scale.y)*.5)
	if active and tracking<0: view(mode)

func update_panel():
	for i in controls.size(): shop.paint(controls[i],i==mode)
	palette.select(tool+1)
	var bill=invoice()
	estimate.text="材料 %d 金    /    持有 %d 金"%[bill[0],shop.state.coins]
	estimate.tooltip_text=bill[2] if bill[0] else "已有材料足够"
	lighting.text="光色     ·     "+LIGHTS[int(layout.light)]+"     ›"
	refresh_care()
	cursor_ring.visible=section==3 and selected>=0
	if selected>=0:
		var item=fitted[selected]
		cursor_ring.position=Vector3(item[1],SAND+.45,item[2])
		cursor_ring.scale=Vector3.ONE*(1.32*item[3])
		current.text="%s    ·    %d%%    ·    %d°"%[TYPES[int(item[0])],item[3]*100.,item[4]]
	else: current.text="河床造景     %d / 72"%layout.bed.size()
	banks.sync_panel()

func pick(index):
	banks.stop()
	selected=-1
	tool=index
	view(2)

func record():
	history.append(layout.duplicate(true))
	if history.size()>48: history.pop_front()

func undo():
	if history.is_empty(): return
	layout=history.pop_back()
	selected=-1
	tool=-1
	rebuild()

func restore():
	banks.stop()
	record()
	layout.banks=[]
	layout.layers={}
	layout.bed=RIVER.duplicate(true)
	layout.wood_ids=wood_ids(layout.bed)
	selected=-1
	tool=-1
	rebuild()

func total():
	return shop.state.river.owned.size()

func cycle():
	record()
	layout.light=(int(layout.light)+1)%3
	set_light()
	update_panel()

func modify(i):
	if selected<0:
		status.text="先点「选择」，再点击造景根部"
		return
	record()
	var a=fitted[selected].duplicate()
	layout.bed[selected]=a
	match i:
		0,1: a[4]=fposmod(a[4]+(-15. if i==0 else 15.),360.)
		2,3: a[3]+=(-.1 if i==2 else .1)
		4:
			layout.bed.remove_at(selected)
			layout.wood_ids.remove_at(selected)
			selected=-1
	rebuild()

func event(e):
	if e is InputEventMouseButton and not e.pressed: drag=false
	if mode!=2 or section!=3: return
	if banks.pen.visible:
		banks.event(e)
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			modify(3 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 2)
			return
		if e.button_index!=MOUSE_BUTTON_LEFT: return
	elif not (e is InputEventMouseMotion and drag and e.button_mask&MOUSE_BUTTON_MASK_LEFT): return
	var cam=room.cam
	var pos=Plane(Vector3.UP,SAND).intersects_ray(to_local(cam.project_ray_origin(e.position)),global_basis.inverse()*cam.project_ray_normal(e.position))
	if pos==null or absf(pos.x)>17. or absf(pos.z)>11.: return
	if e is InputEventMouseButton:
		if tool>=0:
			if layout.bed.size()>=CAP:
				status.text="造景已满，请先移除一件"
				return
			record()
			selected=layout.bed.size()
			layout.wood_ids.append(spare_slot(tool))
			var addition=[tool,pos.x,pos.z,1.,0.]
			if tool>=14: addition.append(quantities(layout.bed)[tool]%3)
			layout.bed.append(addition)
			tool=-1
			rebuild()
		else:
			var gap=2.71
			selected=-1
			for j in layout.bed.size():
				var a=fitted[j]
				var d=Vector2(pos.x-a[1],pos.z-a[2]).length()
				if d<gap:
					selected=j
					gap=d
			update_panel()
		drag=selected>=0
		start_drag=pos
	elif selected>=0:
		if start_drag!=null:
			if start_drag.distance_to(pos)<.14: return
			start_drag=null
			record()
		var a=fitted[selected].duplicate()
		layout.bed[selected]=a
		a[1]=pos.x
		a[2]=pos.z
		garden.get_child(selected).transform=adjust(a)
		fitted[selected]=a.duplicate()
		shade_bed()
		update_panel()
