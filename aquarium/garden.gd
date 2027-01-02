extends Node
var book=preload("res://scape_book.gd").new()
var studio=preload("res://studio.gd").new()
var shop
var tank
var root := Node3D.new()
var overhead := Camera3D.new()
var tool := -1
var editing := false
var toolbar := HBoxContainer.new()
var info := Label.new()
var open := Button.new()
var cursor := Node3D.new()
var moving := -1
var yaw := 0.0
var sprig
const Flora=preload("res://flora.gd")
const ROOTED=[10,11,12,14,17,23,24,25,26,27,28,29,30,31]
const GROUPS=[[4,19,20,21,22,5,13],[23,24,25,26,12,29],[10,11,14,15,16,27,28]]
var cutting=0
var gathered_key=""
const ATTACHED=[4,5,13,19,20,21,22]
var species=0
var support=-1
var depth=HSlider.new()
var depth_label=Label.new()
var care_header
var twisting=false
var plant_point=Vector3.ZERO

func clear_sprig():
	twisting=false
	studio.diagram.queue_redraw()
	if sprig:
		sprig.queue_free()
		sprig=null
	if moving>=0 and moving<models.size(): models[moving].show()

var mount_type=0
var wall_side=0
const Nursery=preload("res://nursery.gd")

func prepare(obj,k,variation,mode):
	var crop=Nursery.build(obj,mode,unit,k,variation) if mode else obj
	plant(crop,k,variation)

func preview_plant(k):
	species=k
	support=-1
	clear_sprig()
	if moving>=0:
		mount_type=int(shop.state.decor[moving].get("mount",0))
		if mount_type==2: wall_side=roundi(shop.state.decor[moving].rot/(PI*.5))
		sprig=models[moving].duplicate()
		if sprig.has_node("Carpet"): sprig.get_node("Carpet").free()
		models[moving].hide()
	else:
		sprig=Node3D.new()
		cutting=randi_range(0,3)
		prepare(sprig,k,cutting,mount_type)
		if mount_type: grow_mount(sprig,k,0.)
		elif k in Flora.GUIDE: Flora.stage(sprig,k,0.,1.)
		elif k==11: sprig.scale.y=.45
		else:
			sprig.scale=Vector3.ONE*.83
			sprig.get_node("Shoot").hide()
	if moving<0 and not mount_type: sprig.scale*=unit
	sprig.set_meta("initial_height",sprig.scale.y)
	root.add_child(sprig)

var beds := {}
var models := []
var message := ""
var until := 0
var care=Button.new()
var shade=ColorRect.new()
var brush=0
var tick=0.0
var rows=[]
const SANDS=[
	["河岸砂",0,"dfb681","b58352","ffdb98","eee1bf"],
	["雨林砂",45,"89543d","422d28","bc7952","73452f"],
	["黄金砂",60,"edaa39","c37a20","ffda68","fff2ae"],
	["黑金砂",85,"2e3035","17191e","dca952","525256"],
	["化妆沙",55,"f8ebd4","e0cbb3","fffaf1","f4dac4"],
	["水草泥",30,"403731","433833","483e36","3b322d"]]
const PLANTS={4:"爪哇莫斯",5:"铁皇冠",10:"绿宫廷",11:"迷你红蝴蝶",12:"日本天胡荽",13:"小水榕",14:"螺旋苦草",15:"亚马逊浮萍",16:"红根浮萍",17:"溪岸莎草",19:"圣诞莫斯",20:"垂泪莫斯",21:"火焰莫斯",22:"尖叶莫斯",23:"蒙特卡洛",24:"迷你牛毛毡",25:"迷你血心兰",26:"叉柱花",27:"小宝塔",28:"超级红丁香",29:"小星星",30:"轮叶黑藻",31:"菹草"}
const TOOLS=["底砂 ▾","擦除砂","石景 ▾","沉木 ▾","水草 ▾","铁皇冠 40","移动","移除","打理水草","完成","绿宫廷 30"]
const COST=[0,0,0,0,20,40,0,0,0,0,30,48,35,42,32,26,38,0,0,36,42,45,39,38,33,54,35,38,55,46,0,0]
const TIME=[0,0,0,0,120,300,0,0,0,0,180,240,150,360,210,140,175,240,0,245,220,295,190,155,180,300,210,135,210,280,145,215]
const SALE=[0,0,0,0,8,15,0,0,0,0,12,19,13,17,12,10,14,10,0,14,16,18,15,14,12,21,13]

var cols=24
var rows_z=9
var dx=.345
var dz=.326
var unit=1.

func setup_grid(s):
	var tier=int(s.tier)
	cols=12*(tier+1)
	rows_z=shop.gear.ROWS_Z[tier]
	dx=8.28/cols
	dz=2.934/rows_z
	unit=40./shop.gear.LENGTH[tier]
	if pen.is_inside_tree(): pen.configure(cols,rows_z,dx,dz,layer_limit())
	if not s.has("grid_version"):
		var old=s.sand
		s.sand={}
		for x in cols:
			for z in rows_z:
				var key="%d,%d"%[floori((x+.5)*24/cols),floori((z+.5)*9/rows_z)]
				if old.has(key): s.sand["%d,%d"%[x,z]]=old[key]
		# Keep even a single patch under an existing plant when downsampling.
		for key in old:
			var pair=key.split(",")
			var dest=cell(Vector3((int(pair[0])-11.5)*.345,0,(int(pair[1])-4)*.326))
			if not s.sand.has(dest): s.sand[dest]=old[key]
		s.grid_version=1

func wood_unit():
	return shop.state.decor[target].get("unit",1.) if target>=0 else unit

signal planted
func _ready():
	shop=get_parent()
	tank=shop.get_parent()
	shop.state.merge({"dividers":[],"strata":{},"sand":{},"decor":[],"sands":[0],"shoots":{}})
	for i in shop.state.sands.size(): shop.state.sands[i]=int(shop.state.sands[i])
	if 4 in shop.state.get("extras",[]) and 5 not in shop.state.sands:
		shop.state.sands.append(5)
		for i in 24:
			for j in 9:
				var tile="%d,%d"%[i,j]
				if not shop.state.sand.has(tile): shop.state.sand[tile]=5
	setup_grid(shop.state)
	tank.add_child(root)
	root.add_child(ground)
	root.add_child(relief)
	relief.hide()
	tank.add_child(overhead)
	overhead.projection=Camera3D.PROJECTION_ORTHOGONAL
	overhead.keep_aspect=Camera3D.KEEP_WIDTH
	overhead.size=10.0
	overhead.position=Vector3(0,10,0)
	overhead.rotation.x=-PI/2
	overhead.environment=tank.get_viewport().get_camera_3d().environment
	root.add_child(cursor)
	setup_shape()
	add_child(studio)
	tank.box(cursor,Vector3.ZERO,Vector3(dx,.018,dz),"eaff7eaa")
	cursor.hide()
	shop.add_child(open)
	open.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	open.offset_left=118
	open.offset_right=256
	open.offset_top=-80
	open.offset_bottom=-26
	shop.btn(open,"水草造景",toggle,true)
	shop.add_child(toolbar)
	toolbar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toolbar.offset_left=-512
	toolbar.offset_right=512
	toolbar.offset_top=-78
	toolbar.offset_bottom=-24
	for i in TOOLS.size():
		var b=shop.btn(Button.new(),TOOLS[i],select.bind(i))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		toolbar.add_child(b)
	toolbar.move_child(toolbar.get_child(10),6)
	for i in TOOLS.size():
		toolbar.get_child(i).name="T"+str([0,1,2,3,4,5,10,6,7,8,9][i])
		toolbar.get_child(i).add_theme_font_size_override("font_size",15)
	for j in [5,10]: toolbar.get_node("T"+str(j)).hide()
	var recipes=shop.btn(Button.new(),"预设",book.show_style.bind(self,0),true)
	recipes.add_theme_font_size_override("font_size",15)
	toolbar.add_child(recipes)
	var basket=shop.btn(Button.new(),"野采篮",field_bag,true)
	toolbar.add_child(basket)
	basket.add_theme_font_size_override("font_size",15)
	shop.add_child(care)
	care.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	care.offset_left=268
	care.offset_right=400
	care.offset_top=-80
	care.offset_bottom=-26
	shop.btn(care,"打理水草",show_care)
	shop.add_child(info)
	info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	info.offset_left=-510
	info.offset_right=510
	info.offset_top=-130
	info.offset_bottom=-87
	info.add_theme_stylebox_override("normal",shop.style("22443ef5","86ac85"))
	shop.caption(info,"",16,"fff6dd")
	pen.setup(shop,shop,overhead,root,height_at,cols,rows_z,dx,dz,layer_limit())
	pen.rail.size.x+=104
	pen.rail.position.x-=52
	fill_sand=shop.btn(shop.put(pen.rail,Button.new(),748,7,102,38),"铺满空地",fill_gaps,true)
	fill_sand.add_theme_font_size_override("font_size",15)
	fill_sand.focus_mode=Control.FOCUS_NONE
	fill_sand.tooltip_text="按当前层数填满空格，保留已有砂层。可整笔撤销。"
	shop.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color=Color("10282188")
	shade.hide()
	divider.setup(self)
	for key in shop.state.sand:
		if typeof(shop.state.sand[key])==TYPE_BOOL: shop.state.sand[key]=0
		beds[key]=true
	if tank.has_meta("staged"):
		await get_tree().process_frame
		await rebuild(true)
	else: rebuild()
	sync()
	planted.emit()

func sync():
	root.visible=not shop.viewing and not is_instance_valid(book.ground)
	open.visible=not editing and not shop.viewing and shop.page<0 and shop.elapsed<0
	care.visible=open.visible
	toolbar.visible=editing and studio.mount<0 and not is_instance_valid(book.ground)
	info.visible=editing and not is_instance_valid(book.ground)
	backstep.visible=editing
	if editing:
		shop.hud.hide()
		shop.action.hide()
		shop.icons.hide()


func toggle():
	pen.pointer=null
	finish_soil()
	pen.hide()
	if is_instance_valid(book.ground): book.dismiss(self)
	book.old.clear()
	book.applied.clear()
	clear_sprig()
	moving=-1
	transactions.clear()
	shade.hide()
	editing=not editing
	shop.guide.update()
	shop.gear.sync()
	if editing:
		overhead.make_current()
		tank.water.hide()
		select(6)
	else:
		close_shape()
		overhead.clear_current(false)
		tank.get_child(0).make_current()
		cursor.hide()
		shop.show_page(-1)
	studio.show_tools(editing)
	sync()

func select(i,chosen=false):
	finish_soil()
	pen.hide()
	clear_sprig()
	moving=-1
	close_shape()
	if i==9:
		toggle()
		return
	shade.hide()
	if not chosen and i in [2,3,4]:
		tool=6
		catalog(i)
		return
	if i==0:
		sand_menu()
		return
	if i==8:
		show_care()
		return
	tool=i
	mount_type=0
	wall_side=0
	if i in [2,3]: open_shape(i)
	if i in PLANTS: preview_plant(i)
	until=0
	for j in TOOLS.size(): shop.paint(toolbar.get_node("T"+str(j)),(i==j or (i in PLANTS and j==4)))

var ground=Node3D.new()
var ground_dirty=false
var terrain=preload("res://bed.gd").new()
var pen=preload("res://sand_brush.gd").new()
var prior={}
var fill_sand
var protected_cells={}
var soil_changed=false
var refresh_soil=false
var relief=MeshInstance3D.new()
var wet_map:Image
var draft_tex:ImageTexture
var plot_changed=false

func soil_texel(pt,key):
	var state=shop.state
	var kind=state.sand.get(key,-1)
	var h=.15 if kind<0 else .275+.09*state.strata.get(key,[]).size()
	var origin=0 if state.strata.has(key) else terrain.origins.get(key,0)
	wet_map.set_pixelv(pt,Color((kind+1.)/255.,h/3.,origin/255.))

func init_relief():
	if wet_map==null or wet_map.get_size()!=Vector2i(cols,rows_z):
		wet_map=Image.create(cols,rows_z,false,Image.FORMAT_RGBA8)
		var plane=PlaneMesh.new()
		plane.size=Vector2(8.28,2.934)
		plane.subdivide_width=cols*2-1
		plane.subdivide_depth=rows_z*2-1
		relief.mesh=plane
		relief.material_override=terrain.material
		relief.extra_cull_margin=3.
		relief.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		draft_tex=ImageTexture.create_from_image(wet_map)
		plot_changed=true
	if plot_changed:
		wet_map.fill(Color(0,.05,0))
		for key in beds:
			var parts=key.split(",")
			soil_texel(Vector2i(int(parts[0]),int(parts[1])),key)
		plot_changed=false


func sand_active():
	return editing and tool in [0,1] and not (divider.visible or shade.visible or bar.visible or is_instance_valid(book.ground) or studio.mount>=0)

func capture_soil():
	var s=shop.state
	var poses=[]
	for piece in s.decor: poses.append([piece.get("height"),piece.get("attached_y")])
	return {"sand":s.sand.duplicate(),"strata":s.strata.duplicate(true),"dividers":s.dividers.duplicate(true),"poses":poses}

func restore_soil(data):
	var s=shop.state
	for field in ["sand","strata","dividers"]: s[field]=data[field]
	for i in mini(s.decor.size(),data.poses.size()):
		for j in 2:
			var field=["height","attached_y"][j]
			var value=data.poses[i][j]
			if value==null: s.decor[i].erase(field)
			else: s.decor[i][field]=value
	beds.clear()
	for key in s.sand: beds[key]=true
	queue_ground()
	rebuild()

func fill_gaps():
	if not sand_active() or tool!=0 or pen.down: return
	begin_soil()
	for z in rows_z:
		for x in cols:
			if not beds.has("%d,%d"%[x,z]):
				write_soil(Vector2i(x,z),int(pen.depth.value))
	finish_soil()

func begin_soil():
	finish_soil()
	pen.begin()
	prior=capture_soil()
	protected_cells.clear()
	for e in shop.state.decor:
		if not e.get("mount",0) and int(e.kind) in ROOTED:
			protected_cells[cell(Vector3(e.x,0,e.z))]=true
	init_relief()

func soil_point(screen):
	return studio.floor_hit(screen,terrain)

func write_soil(pt,amount):
	var key="%d,%d"%[pt.x,pt.y]
	var state=shop.state
	var stack=state.strata.get(key,[])
	var layers=stack.size()+int(beds.has(key))
	if tool==0:
		var count=mini(amount,layer_limit()-layers)
		if count<=0: return
		if layers>0: stack.append(state.sand[key])
		for j in count-1: stack.append(brush)
		if not stack.is_empty(): state.strata[key]=stack
		state.sand[key]=brush
		beds[key]=true
	else:
		var count=mini(amount,layers-int(protected_cells.has(key)))
		if count<=0: return
		if count==layers:
			state.sand.erase(key)
			beds.erase(key)
			for a in state.dividers:
				if a.size()>8: a[8].erase(key)
		else:
			state.sand[key]=stack[layers-count-1]
			stack.resize(layers-count-1)
		if count==layers or stack.is_empty(): state.strata.erase(key)
	soil_texel(pt,key)
	soil_changed=true
	refresh_soil=true

func preview_soil():
	if not refresh_soil: return
	refresh_soil=false
	# Until release keep the collision surface stable. Re-sample the
	# tiny elevation texture on the GPU instead of rebuilding each cell.
	draft_tex.update(wet_map)
	terrain.material.set_shader_parameter("cells",draft_tex)
	terrain.material.set_shader_parameter("live",true)
	ground.hide()
	relief.show()

func finish_soil():
	if not pen.down: return
	pen.finish()
	if not soil_changed:
		prior={}
		tell("已达层数上限" if tool==0 else "没有可擦除的砂层，扎根草下保留一层")
		return
	soil_changed=false
	refresh_soil=false
	terrain.material.set_shader_parameter("live",false)
	ground.show()
	relief.hide()
	terrain.sync(self)
	queue_ground()
	plot_changed=false
	pen.queue_redraw()
	if tool==1: settle_beds()
	if shop.save_game():
		book.old.clear()
		book.applied.clear()
		transactions.append(prior)
		if transactions.size()>20: transactions.pop_front()
		for i in models.size():
			var e=shop.state.decor[i]
			if not models[i].has_meta("points") and not e.has("attached_y") and e.kind not in [15,16]:
				models[i].position.y=height_at(models[i].position)
	else:
		restore_soil(prior)
		tell("保存失败，已还原这笔底砂")
	prior={}

func soil_hover(screen):
	var c=pen.cell(soil_point(screen))
	pen.hover(c,tool==1)
	c=pen.anchor
	var key="%d,%d"%[c.x,c.y]
	var here=shop.state.strata.get(key,[]).size()+int(beds.has(key))
	var keep=0
	if tool==1 and here:
		for e in shop.state.decor:
			if not e.get("mount",0) and int(e.kind) in ROOTED and cell(Vector3(e.x,0,e.z))==key:
				keep=1
				break
	var after=mini(layer_limit(),here+int(pen.depth.value)) if tool==0 else maxi(keep,here-int(pen.depth.value))
	var label=("当前 %d"%here if pen.down else "%d → %d"%[here,after])+" / %d 层"%layer_limit() if pen.valid(c) else "左键拖动"
	var hint="%s    ·    %s    ·    Shift 滚轮调范围    ·    Ctrl 滚轮调层数    ·    Ctrl Z 撤销"%[SANDS[brush][0] if tool==0 else "擦除",label]
	info.text=message if Time.get_ticks_msec()<until else hint


var divider=preload("res://divider.gd").new()

const LAYERS=[12,12,14,16,18,20,22]

func layer_limit():
	return LAYERS[int(shop.state.tier)]

func height_at(p):
	return terrain.height(p)

func sand(key):
	beds[key]=true
	queue_ground()

func queue_ground():
	plot_changed=true
	if ground_dirty: return
	ground_dirty=true
	rebuild_ground.call_deferred()

func rebuild_ground():
	ground_dirty=false
	if not is_instance_valid(root): return
	for child in ground.get_children(): child.free()
	if beds.is_empty(): return
	if not terrain.width: terrain.sync(self)
	terrain.draw(self)
	if relief.visible: terrain.material.set_shader_parameter("cells",draft_tex)

func cell(p):
	return "%d,%d"%[clampi(floori(p.x/dx+cols*.5),0,cols-1),clampi(floori(p.z/dz+rows_z*.5),0,rows_z-1)]

var films=preload("res://periphyton.gd").new()
static func bake_plants(jobs):
	for job in jobs: job[1].call()

func rebuild(staged=false):
	var jobs=[]
	for n in models: n.queue_free()
	models.clear()
	terrain.sync(self)
	if not beds.is_empty(): queue_ground()
	var planting_start=Time.get_ticks_usec()
	for e in shop.state.decor:
		if staged and Time.get_ticks_usec()-planting_start>4500:
			await get_tree().process_frame
			planting_start=Time.get_ticks_usec()
		var obj=Node3D.new()
		var background=staged and (int(e.kind) in [2,3] or (int(e.kind) in Flora.GUIDE and not e.get("mount",0)))
		if not background: root.add_child(obj)
		models.append(obj)
		obj.position=Vector3(e.x,.15,e.z)
		obj.position.y=height_at(obj.position)
		obj.rotation.y=e.rot
		var k=int(e.kind)
		if k in [2,3]:
			obj.position.y=e.get("height",obj.position.y)
			obj.rotation=Vector3(e.get("tilt",0.),e.rot,e.get("roll",0.))
			var model=int(e.get("model",0))
			if not e.has("specimen") and (k==3 or model==0):
				# Older layouts get stable individual identities, even before the next save.
				e.specimen=1+hash("%d:%d:%d:%.5f:%.5f"%[k,model,models.size(),e.x,e.z])%2147483646
				if k==3 and model==0: e.form=int(e.specimen)%3
			var builder=Hard.new()
			var build=builder.build.bind(obj,k,model,int(e.get("form",0)),int(e.get("specimen",0)))
			if background:
				jobs.append([obj,build,builder])
			else:
				build.call()
			obj.scale=Vector3.ONE*e.get("factor",1.)*e.get("unit",1.)
		else:
			if k in Flora.GUIDE and not e.has("cutting"): e.cutting=models.size()%4
			if background:
				var flora=Flora.new()
				jobs.append([obj,flora.clump.bind(obj,k,int(e.cutting)),flora])
			else:
				prepare(obj,k,int(e.get("cutting",0)),int(e.get("mount",0)))
			if e.has("attached_y"): obj.position.y=e.attached_y
			if k in [15,16]: obj.position.y=waterline()
	# Keep the builders alive and retain the same specimen order on one worker.
	if jobs:
		await preload("res://scene_work.gd").run(self,bake_plants.bind(jobs))
		planting_start=Time.get_ticks_usec()
		for job in jobs:
			root.add_child(job[0])
			if Time.get_ticks_usec()-planting_start>4000:
				await get_tree().process_frame
				planting_start=Time.get_ticks_usec()
	# Old anchors were sampled on individual tubes. Project only their
	# rendered roots onto the new skin, preserving the saved coordinates.
	var support_by_id={}
	for i in models.size():
		var e=shop.state.decor[i]
		if int(e.kind) in [2,3] and e.has("anchor_id"): support_by_id[e.anchor_id]=models[i]
	for i in models.size():
		var e=shop.state.decor[i]
		if not e.has("attached_y") or not e.get("supports",[]): continue
		var wood=support_by_id.get(e.supports[0])
		if not wood: continue
		var p=wood.transform.affine_inverse()*models[i].position
		var best=INF
		for v in wood.get_meta("points"):
			var d=p.distance_squared_to(v)
			if d<best:
				best=d
				models[i].position=wood.transform*v
		if int(e.kind) in Flora.MOSS:
			preload("res://carpet.gd").new().attach(models[i],wood,int(e.kind),unit,int(e.cutting))
	update_growth()
	films.signature=[]
	films.draw(self)

func tell(s):
	message=s
	until=Time.get_ticks_msec()+2200

func nearest(p):
	var best=.43
	var found=-1
	for i in models.size():
		var obj=models[i]
		var d=Vector2(p.x-obj.position.x,p.z-obj.position.z).length()
		for cap in obj.get_meta("caps",[]):
			var a=obj.transform*cap[0]
			var b=obj.transform*cap[1]
			var point=Vector2(p.x,p.z)
			var dist=point.distance_to(Geometry2D.get_closest_point_to_segment(point,Vector2(a.x,a.z),Vector2(b.x,b.z)))
			d=minf(d,maxf(0.,dist-cap[2]*obj.scale.x)+.19)
		if d<best:
			best=d
			found=i
	return found

var plant_warning=""

func placement_issue(p,k):
	var key=cell(p)
	var state=shop.state
	if not mount_type and k in ROOTED and (not beds.has(key) or terrain.kind_at(self,p)<0):
		return PLANTS[k]+"需要底砂或水草泥"
	if not mount_type and k in ATTACHED and (support<0 or support>=models.size() or not models[support].has_meta("points")):
		return PLANTS[k]+"请附着在石头或沉木上，保持根茎露出"
	var pad=[0,0,.48,.65,.28,.42,0,0,0,0,.31,.42,.42,.45,.39,.46,.41,.34,0,.46,.46,.32,.5,.51,.44,.5,.5,.42,.38,.37,.36,.43][k]*unit
	if mount_type==1:
		pad=.2*unit
		if p.y+.27*unit>waterline():
			return "请把育苗杯放在水下"
	if mount_type==2:
		if absf(p.x)>4.1 or absf(p.z)>1.43:
			return "请对准所选缸壁"
		pad=.016
		if p.y+.7<height_at(p)+.35 or p.y+.48>waterline():
			return "这格尚未浸没或被底砂挡住"
	if abs(p.x)>4.15-pad or abs(p.z)>1.48-pad:
		return "请离玻璃稍远一点"
	for j in models.size():
		if j==moving: continue
		if state.decor[j].get("mount",0)==2 or mount_type==2:
			if mount_type==2 and state.decor[j].get("mount",0)==2 and models[j].position.distance_to(p)<.5:
				return "这格已有莫斯片"
			continue
		if (not mount_type and k in ATTACHED and models[j].has_meta("points")): continue
		if (k in [15,16])!=(state.decor[j].kind in [15,16]): continue
		if mount_type==1 and Vector2(p.x,p.z).distance_to(Vector2(models[j].position.x,models[j].position.z))<.39*unit:
			return "请给杯口留一点空间"
		if models[j].position.distance_to(Vector3(p.x,p.y if k in ATTACHED or k in [15,16] else .22,p.z))<.29*unit:
			return "这里已经有东西了"
	if moving<0 and not state.wet: return "请先给主缸注水再种植"
	return ""

func apply(p):
	if tool in [2,3] or bar.visible: return
	if tool<2:
		begin_soil()
		pen.sweep(pen.cell(p),write_soil)
		finish_soil()
		return
	var state=shop.state
	var idx=picked if picked>=0 else nearest(p)
	picked=-1
	var before=state.duplicate(true)
	if tool==7:
		if idx<0: return
		if studio.holds(idx):
			tell("请先移开附生草或上方木石")
			return
		var k=int(state.decor[idx].kind)
		var key_found=state.decor[idx].get("sample","")
		if key_found!="":
			state.gathered[key_found]=state.gathered.get(key_found,0)+1
		else: state.coins+=int(state.decor[idx].get("paid",COST[k])*.5)
		state.decor.remove_at(idx)
	elif tool==6 and moving<0:
		if idx>=0:
			if int(state.decor[idx].kind) in [2,3]:
				open_shape(int(state.decor[idx].kind),idx)
				return
			moving=idx
			yaw=state.decor[idx].rot
			preview_plant(int(state.decor[idx].kind))
		return
	else:
		var k=int(state.decor[moving].kind) if moving>=0 else tool
		var reason=placement_issue(p,k)
		if reason!="":
			tell(reason)
			return
		var planting=moving if moving>=0 else state.decor.size()
		if moving>=0:
			var e=state.decor[moving]
			e.x=p.x
			e.z=p.z
			e.rot=yaw
			clear_sprig()
			moving=-1
		else:
			if k>=4 and not state.wet:
				tell("请先给主缸注水再种植")
				return
			var sample_key=str(k)+"-0"
			var wild=k in [17,30,31] and state.get("gathered",{}).get(sample_key,0)>0
			if wild: state.gathered[sample_key]-=1
			elif state.shoots.get(str(k),0)>0:
				state.shoots[str(k)]-=1
			elif k in [17,30,31]:
				tell(PLANTS[k]+"用完了，请野采或留苗")
				return
			elif state.coins<COST[k]:
				tell("金币不足")
				return
			else: state.coins-=COST[k]
			state.decor.append({"x":p.x,"z":p.z,"rot":yaw,"kind":k,"ready":shop.now()+TIME[k]})
			if k in Flora.GUIDE: state.decor.back().cutting=cutting
			if wild: state.decor.back().sample=sample_key
		if mount_type:
			state.decor[planting].mount=mount_type
			if mount_type==2:
				state.decor[planting].attached_y=p.y
				state.decor[planting].rot=wall_side*PI*.5
		elif k in ATTACHED:
			var base=state.decor[support]
			if not base.has("anchor_id"): base.anchor_id=str(Time.get_ticks_usec())+"-"+str(support)
			if state.decor[planting].get("supports",[])!=[base.anchor_id] and state.decor[planting].get("established",false):
				state.decor[planting].erase("established")
				state.decor[planting].ready=shop.now()+TIME[k]
			state.decor[planting].supports=[base.anchor_id]
			state.decor[planting].attached_y=p.y
	commit(before,true,tool==7 and idx>=0 and int(before.decor[idx].kind) in [2,3])

func commit(before,full=true,wood_edit=false):
	book.old.clear()
	book.applied.clear()
	if not shop.save_game():
		full=true
		shop.state=before
		queue_ground()
		beds.clear()
		for id in before.sand: sand(id)
		terrain.sync(self)
		tell("保存失败，已撤销操作")
	elif wood_edit:
		transactions.append([before.decor.duplicate(true),before.coins-shop.state.coins,before.get("gathered",{}).duplicate(true)])
	elif before.decor!=shop.state.decor:
		transactions.clear()
	if full: rebuild()
	else:
		for n in models:
			if not n.has_meta("points") and not shop.state.decor[models.find(n)].has("attached_y") and shop.state.decor[models.find(n)].kind not in [15,16]: n.position.y=height_at(n.position)
	shop.refresh()
	tank.water.hide()
	sync()

func _process(_dt):
	pen.visible=sand_active()
	fill_sand.disabled=tool!=0 or pen.down or beds.size()>=cols*rows_z
	if pen.down and not pen.visible: finish_soil()
	preview_soil()
	for i in models.size():
		var e=shop.state.decor[i]
		if e.kind in [15,16]:
			var t=shop.state.playtime*1.65+e.x*5.+e.z
			models[i].position=Vector3(e.x+.023*sin(t*.47),waterline()+.009*sin(t),e.z+.016*cos(t*.54))
			models[i].rotation.z=.033*sin(t)

	tick+=_dt
	if tick>=.5:
		tick=0
		update_growth()
	if divider.visible or shade.visible:
		cursor.hide()
		return
	if not editing: return
	if studio.mount>=0:
		cursor.hide()
		backstep.disabled=studio.history.is_empty()
		return
	backstep.disabled=drafts.is_empty() if bar.visible else transactions.is_empty()
	if held>=0 and Time.get_ticks_msec()-held>=460:
		var idx=picked
		held=-1
		if idx>=0:
			open_shape(int(shop.state.decor[idx].kind),idx)
			begin_turn(overhead.get_viewport().get_mouse_position(),true)
	if bar.visible:
		cursor.hide()
		info.text=message if Time.get_ticks_msec()<until else studio.reason+"   /   左拖移动 · 右拖旋转 · Shift 右拖侧倾 · Alt 右拖环绕 · 滚轮调大小"
		return

	if pen.visible:
		cursor.hide()
		soil_hover(pen.screen())
		return
	var p=studio.floor_hit(overhead.get_viewport().get_mouse_position())
	cursor.visible=abs(p.x)<4.14 and abs(p.z)<1.47
	if sprig:
		if not twisting: plant_point=plant_at(overhead.get_viewport().get_mouse_position())
		cursor.visible=absf(plant_point.x)<4.14 and absf(plant_point.z)<1.47
		sprig.position=plant_point
		plant_warning=placement_issue(plant_point,species)
		studio.diagram.queue_redraw()
		if mount_type:
			if cursor.visible: grow_mount(sprig,species,0.)
		elif species in Flora.GUIDE or species in [12,13,14]:
			var crown=sprig.get_meta("crown") if sprig.has_meta("crown") else sprig.get_child(0).mesh.get_aabb().end.y
			sprig.scale.y=minf(sprig.get_meta("initial_height"),maxf(.02,waterline()-plant_point.y)/crown)
		sprig.rotation.y=wall_side*PI*.5 if mount_type==2 else yaw
		sprig.visible=twisting or cursor.visible
		cursor.hide()
	cursor.position=studio.snap(p)
	cursor.position.y=height_at(cursor.position)+.036
	cursor.rotation.y=yaw
	var idx=nearest(p)
	var tip="点木石编辑   ·   右拖环绕   ·   滚轮缩放   ·   R 旋转   ·   移除返还半价"
	if sprig and moving<0 and species not in [15,16]:
		tip=PLANTS[species]+"  ·  "+["原植 · "+habitat(species),"育苗杯 · 可裸缸放置","莫斯片 · G 换墙 · 点墙铺设 · %s"%["后壁","左壁","右壁"][wall_side]][mount_type]+"  ·  V 切换"+("原植 / 杯 / 墙" if species in Flora.MOSS else "杯栽")+"  ·  Esc 取消"
	elif sprig: tip=PLANTS[species]+"   ·   "+habitat(species)+"   ·   右拖旋转   ·   Esc 取消"
	elif tool in PLANTS: tip=PLANTS[tool]+"   ·   点击种植，优先使用幼苗   ·   右拖旋转   ·   Esc 取消"
	elif idx>=0 and shop.state.decor[idx].kind>=4:
		var e=shop.state.decor[idx]
		var k=int(e.kind)
		var left=maxi(0,ceili(e.ready-shop.now()))
		tip=PLANTS[k]+"   ·   "+(method(k)+"倒计时 "+shop.clock_text(left) if left else "打开「打理水草」可"+method(k)+"或出售")
	if sprig:
		if plant_warning: tip=plant_warning+("  ·  V 切换种植方式" if moving<0 and species not in [15,16] else "")
		if mount_type!=2: tip+="  ·  Shift 自由摆放"
	info.text=message if Time.get_ticks_msec()<until else tip

func _unhandled_input(event):
	if shade.visible:
		if event.is_action_pressed("ui_cancel"): shade.hide()
		return
	if not editing: return
	if divider.visible:
		divider.handle(event)
		return
	if bar.visible and event is InputEventMouseButton and event.pressed and not event.ctrl_pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		remember()
		factor.value+=5 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -5
		get_viewport().set_input_as_handled()
		return
	if bar.visible and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and not event.alt_pressed:
		rotating=true
		moved_right=false
		turning=false
		get_viewport().set_input_as_handled()
		return
	if sprig:
		if mount_type==2 and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_G:
			wall_side={0:1,1:-1,-1:0}[wall_side]
			return
		if moving<0 and species not in [15,16] and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V:
			mount_type=(mount_type+1)%(3 if species in Flora.MOSS else 2)
			preview_plant(species)
			return
		if event.is_action_pressed("ui_cancel"):
			select(6)
			return
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT and not event.alt_pressed:
			twisting=true
			return
	if sand_active():
		if pen.wheel(event): return
		if event is InputEventKey and event.pressed and event.ctrl_pressed and event.keycode==KEY_Z:
			if not pen.down: undo()
			return
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			var c=pen.cell(soil_point(event.position))
			if pen.valid(c):
				begin_soil()
				pen.sweep(c,write_soil)
			return
		if event is InputEventMouseMotion and pen.down and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			pen.sweep(pen.cell(soil_point(event.position)),write_soil)
			return
	if studio.unhandled(event): return
	if bar.visible:
		if event.is_action_pressed("ui_cancel"):
			select(6)
		elif event is InputEventKey and event.pressed and event.keycode==KEY_R:
			remember()
			angle.value=fmod(angle.value+15,360)
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			begin_turn(event.position,false)
		return
	if event.is_action_pressed("ui_cancel"):
		toggle()
		return
	if event is InputEventKey and event.pressed and event.keycode==KEY_R: yaw+=PI/4

	var click=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if click:
		var p=studio.floor_hit(event.position)
		if sprig and click:
			apply(plant_at(event.position))
			return
		picked=pick_item(event.position) if click and tool in [6,7] and moving<0 else -1
		if picked>=0 or (abs(p.x)<4.14 and abs(p.z)<1.47):
			var hit=picked if picked>=0 else nearest(p)
			if click and tool in [6,7] and moving<0 and hit>=0 and int(shop.state.decor[hit].kind) in [2,3]:
				picked=hit
				held=Time.get_ticks_msec()
				press=p
			else: apply(p if tool in [6,7] and moving<0 else studio.snap(p))



func _input(event):
	if not editing: return
	if event is InputEventMouse: pen.pointer=event.position
	if event is InputEventMouseButton and not event.pressed and event.button_index==MOUSE_BUTTON_LEFT: finish_soil()
	if is_instance_valid(book.ground):
		if event.is_action_pressed("ui_cancel"):
			book.dismiss(self)
			get_viewport().set_input_as_handled()
		return
	if divider.visible:
		if event is InputEventMouseButton and not event.pressed: divider.release()
		elif event is InputEventMouseMotion and divider.drag>=0:
			divider.handle(event)
			get_viewport().set_input_as_handled()
		return
	if held>=0 and event is InputEventMouseMotion and Time.get_ticks_msec()-held<460 and studio.ray(event.position).distance_to(press)>.09:
		var idx=picked
		held=-1
		if tool==6 and idx>=0:
			open_shape(int(shop.state.decor[idx].kind),idx)
			if ghost:
				begin_turn(event.position,false)
				remember()
				rotated=true
				spinning=false
				locate(event.position)
		return
	if twisting:
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw+=event.relative.x*.013
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed:
			twisting=false
			return
	if rotating and ghost:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed:
			rotating=false
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseMotion:
			if not (event.button_mask & MOUSE_BUTTON_MASK_RIGHT):
				rotating=false
				return
			if not moved_right: remember()
			moved_right=true
			var cam=overhead.global_basis
			var delta=event.relative*.011
			if absf(delta.y)<absf(delta.x)*.18: delta.y=0.
			var spin=Basis(cam.z,-delta.x+delta.y) if event.shift_pressed else Basis(Vector3.UP,delta.x)*Basis(cam.x,delta.y)
			ghost.basis=(spin*ghost.basis).orthonormalized()*wood_unit()*factor.value*.01
			angle.set_value_no_signal(fposmod(rad_to_deg(ghost.rotation.y),360.))
			update_preview()
			get_viewport().set_input_as_handled()
			return
	if studio.input(event):
		get_viewport().set_input_as_handled()
		return
	if bar.visible and turning:
		if event is InputEventMouseMotion:
			if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				turning=false
				return
			var delta=event.position-anchor
			if delta.length()>3 or rotated:
				if not rotated:
					remember()
					spinning=event.shift_pressed
				rotated=true
				if spinning:
					angle.set_value_no_signal(fposmod(initial_angle+delta.x*.75,360.))
					var axis=2 if event.shift_pressed else 0
					ghost.rotation[axis]=initial_rot[axis]+delta.y*.009
					adjust(0)
				else: locate(event.position)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
			turning=false
			if not rotated and Time.get_ticks_msec()<deadline:
				remember()
				locate(event.position)
			get_viewport().set_input_as_handled()
		return
	if held>=0 and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		held=-1
		if editing and not bar.visible: apply(press)

func method(k):
	if k in Flora.MOSS: return "疏剪"
	return "打头" if k in [10,11,25,26,27,28,30] else "分株"

func grow_mount(holder,k,t):
	var crop=holder.get_node("Crop")
	if holder.has_meta("sheet"):
		var center=holder.position.y
		var low=maxf(center-.71,height_at(holder.position)-.012)
		var high=minf(center+.71,waterline()-.065)
		# Only the rim of the panel is buried on a sloped substrate.
		holder.scale.y=clampf((high-low)/1.42,.18,1.)
		var shift=((high+low)*.5-center)/holder.scale.y
		for node in holder.get_children():
			if not node.has_meta("base_y"): node.set_meta("base_y",node.position.y)
			node.position.y=node.get_meta("base_y")+shift
		holder.get_node("Fronds").scale.z=.46+.54*t
		Flora.stage(crop,k,t,1.)
		crop.scale*=Vector3(.71,.17,.72)
		return
	if k in Flora.GUIDE: Flora.stage(crop,k,t,1.)
	else:
		crop.scale=Vector3(1.,.45+t*1.28,1.) if k==11 else Vector3.ONE*(.83+.22*t)
		if crop.has_node("Shoot"):
			crop.get_node("Shoot").visible=t>.2
			crop.get_node("Shoot").scale=Vector3.ONE*maxf(.01,t-.2)
	crop.scale*=Vector3(.46,.68,.46)
	var h=crop.get_meta("crown") if crop.has_meta("crown") else crop.get_child(0).mesh.get_aabb().end.y
	crop.scale.y=minf(crop.scale.y,maxf(.02,(waterline()-holder.position.y)/unit-.23)/maxf(h,.01))

var plant_light=preload("res://plant_light.gd").new()

func update_growth():
	var now=shop.now()
	var s=shop.state
	var devices=s.get("devices",[false,false,false])
	var light=shop.Climate.intensity(s) if s.wet and devices[2] else 0.
	var activity=clampf((s.get("co2",3.)-3.)*.08,0.,1.)*light
	var current=(.57+.21*s.get("filter_type",0)) if devices[0] and s.wet else 0.
	for i in models.size():
		var e=shop.state.decor[i]
		var k=int(e.kind)
		if k==3:
			var age=Soak.tone(e,s.playtime) if s.wet else -.2
			models[i].get_child(0).set_instance_shader_parameter("wood_age",age)
		if k<4: continue
		var progress=clampf(1.0-float(e.ready-now)/TIME[k],0,1)
		var obj=models[i]
		for leaf in obj.get_children():
			if leaf is MeshInstance3D and leaf.material_override is ShaderMaterial and leaf.material_override.shader==preload("res://macrophyte.gdshader"):
				leaf.material_override.set_shader_parameter("activity",activity)
				leaf.material_override.set_shader_parameter("flow",current if s.wet else -0.36)
		if e.get("mount",0): grow_mount(obj,k,progress)
		elif k in Flora.GUIDE:
			Flora.stage(obj,k,progress,e.get("patch",unit))
			obj.scale.y=minf(obj.scale.y,maxf(.02,waterline()-obj.position.y)/obj.get_meta("crown"))
			if obj.has_meta("mat"):
				# Shoots stay fixed in tank space while the mother tuft regrows.
				obj.scale*=lerpf(1.,.58,progress)
				var mat=obj.get_meta("mat")
				obj.get_node("Carpet").basis=obj.basis.inverse()
				mat.set_shader_parameter("progress",progress)
				mat.set_shader_parameter("cut",1. if e.get("established",false) else 0.)
				mat.set_shader_parameter("ceiling",root.global_position.y+waterline())
				mat.set_shader_parameter("floor_level",root.global_position.y+.145)
		elif k==11:
			obj.scale=Vector3(1.,.45+progress*1.28,1.)*unit
		else:
			obj.scale=Vector3.ONE*unit*(.83+.22*progress)
			if k in [12,13,14]: obj.scale.y=minf(obj.scale.y,maxf(.02,waterline()-obj.position.y)/obj.get_child(0).mesh.get_aabb().end.y)
			var shoot=obj.get_node("Shoot")
			shoot.visible=progress>.2
			shoot.scale=Vector3.ONE*maxf(.01,progress-.2)
		# Pass the local horizontal axes after growth, independent of the room transform.
		if k in PLANTS and not e.get("mount",0) and not k in [15,16]:
			for blade in obj.get_children():
				if not blade is MeshInstance3D or not blade.material_override is ShaderMaterial: continue
				if blade.material_override.shader!=preload("res://macrophyte.gdshader"): continue
				var xf=obj.transform*blade.transform
				if blade.visible: plant_light.include_shoot(blade,xf)
				blade.set_instance_shader_parameter("bed_x",Vector3(xf.basis.x.x,xf.basis.z.x,xf.origin.x))
				blade.set_instance_shader_parameter("bed_z",Vector3(xf.basis.x.z,xf.basis.z.z,xf.origin.z))
	plant_light.bake()
	if shade.visible:
		for row in rows:
			if row[0]>=shop.state.decor.size(): continue
			var left=maxi(0,ceili(shop.state.decor[row[0]].ready-now))
			row[1].text=shop.clock_text(left) if left else "已成熟"
			row[2].disabled=left>0
			row[3].disabled=left>0
			row[4].disabled=left>0
			if left: row[4].button_pressed=false

func dialog(title,h):
	rows.clear()
	shade.color=Color("10282188")
	for n in shade.get_children():
		shade.remove_child(n)
		n.queue_free()
	shade.show()
	var box=shop.put(shade,Panel.new(),0,0,710,h)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	box.add_theme_stylebox_override("panel",shop.style("fff9e9","9abf96",22))
	shop.caption(shop.put(box,Label.new(),20,12,670,42),title+"     ·     %d 金币"%shop.state.coins,22)
	shop.btn(shop.put(box,Button.new(),626,14,64,40),"关闭",shade.hide)
	return box

func sand_menu(confirm=false):
	var box=dialog("底砂工坊",377)
	shop.btn(shop.put(box,Button.new(),22,310,661,44),"曲线铺砂   ·   画线选一侧，空地铺砂、已有砂面换色",divider.start,true).disabled=confirm
	shop.caption(shop.put(box,Label.new(),12,53,686,32),"选砂后可调直径与层数，最高 %d 层。水草泥加速扎根草生长 15%%。"%layer_limit(),16)
	for i in SANDS.size():
		var data=SANDS[i]
		var x=18+i*113
		var swatch=shop.put(box,ColorRect.new(),x,96,106,68)
		swatch.material=ShaderMaterial.new()
		swatch.material.shader=preload("res://sand_sample.gdshader")
		swatch.material.set_shader_parameter("kind",i)
		swatch.material.set_shader_parameter("tint",Color(data[2]).srgb_to_linear())
		shop.caption(shop.put(box,Label.new(),x,164,106,32),data[0])
		var owned=i in shop.state.sands
		var b=shop.btn(shop.put(box,Button.new(),x,198,106,44),"使用" if owned else "%d 金币"%data[1],choose.bind(i),owned)
		b.disabled=not owned and shop.state.coins<data[1]
	if confirm:
		shop.caption(shop.put(box,Label.new(),15,256,380,42),"清除全部底砂？保留水草、摆件和解锁记录",16)
		shop.btn(shop.put(box,Button.new(),410,256,126,42),"取消",sand_menu)
		shop.btn(shop.put(box,Button.new(),548,256,126,42),"确认清砂",clear_sand)
	else:
		shop.btn(shop.put(box,Button.new(),22,256,322,42),"局部擦除   ·   拖动清砂",select.bind(1))
		shop.btn(shop.put(box,Button.new(),361,256,322,42),"整缸清砂",sand_menu.bind(true)).disabled=beds.is_empty()

func choose(i):
	var s=shop.state
	if i not in s.sands:
		if s.coins<SANDS[i][1]: return
		var before=s.duplicate(true)
		s.coins-=SANDS[i][1]
		s.sands.append(i)
		if not shop.save_game():
			shop.state=before
			shade.hide()
			tell("保存失败，已撤销购买")
			return
		shop.refresh()
	brush=i
	select(1)
	tool=0
	shop.paint(toolbar.get_node("T1"),false)
	shop.paint(toolbar.get_node("T0"),true)

func protected_bed(key):
	for e in shop.state.decor:
		if not e.get("mount",0) and int(e.kind) in ROOTED and cell(Vector3(e.x,0,e.z))==key:
			tell("这格有扎根草，请先移栽或直接换砂")
			return true
	return false

func clear_sand():
	for key in beds:
		if protected_bed(key):
			shade.hide()
			return
	var before=shop.state.duplicate(true)
	queue_ground()
	beds.clear()
	transactions.clear()
	shop.state.sand.clear()
	shop.state.strata.clear()
	shop.state.dividers.clear()
	terrain.sync(self)
	settle_beds()
	select(1)
	commit(before,false)

func show_film():
	var s=shop.state
	if not s.has("film"): s.film=films.initial()
	var a=s.film
	var box=dialog("藻相观察",551)
	shop.btn(shop.put(box,Button.new(),16,14,114,40),"回到打理",show_care)
	shop.caption(shop.put(box,Label.new(),10,61,690,32),"湿缸 %.1f 天   ·   近期等效光照 %.1f h   ·   肥度 %d   ·   植被抑制 %d%%"%[a.age,a.dose,roundi(100*a.food),roundi(100*a.shade)],17)
	for i in 8:
		var y=98+i*50
		shop.caption(shop.put(box,Label.new(),12,y,175,42),"%s  %d%%"%[films.NAMES[i],roundi(a.mass[i]*100)],16)
		shop.caption(shop.put(box,Label.new(),181,y,390,42),films.NOTES[i],16)
		if i<7:
			var b=shop.btn(shop.put(box,Button.new(),575,y,114,38),["擦洗","刮除","擦洗","卷丝","刷除","修剪","虹吸"][i],clean_film.bind(i))
			b.disabled=a.mass[i]<.005
	shop.caption(shop.put(box,Label.new(),8,506,694,30),"按当前缸运行时间估算，数值为游戏指数。适当减光、控饵，培育成片水草。",15)

func clean_film(i):
	var a=shop.state.film
	var before=a.mass[i]
	a.mass[i]*=.14
	if not shop.save_game(): a.mass[i]=before
	films.draw(self)
	show_film()

func show_care():
	clear_sprig()
	tool=6
	if not editing: toggle()
	moving=-1
	var box=dialog("打理水草",506)
	care_header=box.get_child(0)
	shop.btn(shop.put(box,Button.new(),18,14,134,40),"藻相观察",show_film,true)
	shop.caption(shop.put(box,Label.new(),10,58,690,30),"仅处理成熟的新苗，保留母株。未勾选时批量处理当前品种全部成熟苗。",16)
	var list=shop.put(box,ScrollContainer.new(),20,101,670,246)
	var col=VBoxContainer.new()
	list.add_child(col)
	for i in models.size():
		var e=shop.state.decor[i]
		var k=int(e.kind)
		if k<4: continue
		var line=Control.new()
		line.custom_minimum_size=Vector2(644,53)
		col.add_child(line)
		var zone=("左" if e.x<-1 else ("右" if e.x>1 else "中"))+("前" if e.z>0 else "后")
		if e.get("mount",0): zone="墙" if e.mount==2 else "杯"
		var tick=shop.put(line,CheckBox.new(),0,7,34,38)
		shop.caption(shop.put(line,Label.new(),34,3,149,45),"%02d %s · %s"%[i+1,PLANTS[k],zone],13)
		var clock=shop.caption(shop.put(line,Label.new(),183,3,112,45),"")
		var cut=shop.btn(shop.put(line,Button.new(),310,3,148,45),method(k)+"留苗",harvest.bind(i,false),true)
		var sell=shop.btn(shop.put(line,Button.new(),470,3,166,45),"出售 +%d 金币"%SALE[k],harvest.bind(i,true))
		rows.append([i,clock,cut,sell,tick])
	if rows.is_empty():
		shop.caption(shop.put(box,Label.new(),10,148,690,100),"还没有水草。先注水，再点击下方品种，选个位置种下吧。")
	var types=shop.put(box,OptionButton.new(),20,360,171,46)
	shop.paint(types,false)
	types.add_item("全部水草",0)
	for k in PLANTS: types.add_item(PLANTS[k],k)
	types.item_selected.connect(func(idx):
		var kind_id=types.get_item_id(idx)
		for row in rows:
			row[4].button_pressed=false
			row[4].get_parent().visible=idx==0 or shop.state.decor[row[0]].kind==kind_id)
	shop.btn(shop.put(box,Button.new(),199,360,153,46),"全选 / 取消",func():
		var available=rows.filter(func(r):return r[4].get_parent().visible and not r[4].disabled)
		var all_on=available.all(func(r):return r[4].button_pressed)
		for row in available: row[4].button_pressed=not all_on)
	shop.btn(shop.put(box,Button.new(),360,360,155,46),"一键留苗",harvest.bind(-1,false),true)
	shop.btn(shop.put(box,Button.new(),523,360,167,46),"一键出售",harvest.bind(-1,true))
	shop.btn(shop.put(box,Button.new(),203,432,304,46),"挑选水草与幼苗",catalog.bind(4),true)
	update_growth()

func harvest(i,sell):
	var chosen=rows.any(func(r):return r[4].button_pressed)
	var before=shop.state.duplicate(true)
	var count=0
	for row in rows:
		if i>=0 and row[0]!=i: continue
		if i<0 and (not row[4].get_parent().visible or (chosen and not row[4].button_pressed)): continue
		var e=shop.state.decor[row[0]]
		if e.ready>shop.now(): continue
		var k=int(e.kind)
		if sell: shop.state.coins+=SALE[k]
		else: shop.state.shoots[str(k)]=shop.state.shoots.get(str(k),0)+1
		e.ready=shop.now()+TIME[k]
		if k in Flora.MOSS: e.established=true
		count+=1
	if not count: return
	commit(before,false)
	care_header.text="打理水草     ·     %d 金币"%shop.state.coins
	update_growth()

const Soak=preload("res://soak.gd")
const Hard=preload("res://hardscape.gd")
var bar=Panel.new()
var menu=OptionButton.new()
var angle=HSlider.new()
var form=0
var specimen=0
var picks=RandomNumberGenerator.new()

func choose_piece(_id):
	var previous=specimen
	while specimen==previous: specimen=picks.randi_range(1,2147483646)
	form=picks.randi_range(0,2)

var change=Button.new()
var factor=HSlider.new()
var quote=Label.new()
var ghost
var kind=2
var target=-1
var picked=-1
var held=-1
var press=Vector3.ZERO

func setup_shape():
	shop.put(shop,backstep,0,0,158,43)
	backstep.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT,Control.PRESET_MODE_KEEP_SIZE)
	backstep.offset_left=-190
	backstep.offset_right=-32
	backstep.position.y=24
	shop.btn(backstep,"撤销上一步",undo)
	backstep.hide()
	for slider in [angle,factor,depth]:
		slider.drag_started.connect(remember)
		slider.gui_input.connect(func(event):
			if event is InputEventKey and event.pressed: remember())
	shop.put(shop,bar,0,0,1052,78)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP,Control.PRESET_MODE_KEEP_SIZE)
	bar.position.y=83
	bar.add_theme_stylebox_override("panel",shop.style("183e39","83b799"))
	var depth_box=shop.put(bar,Panel.new(),341,80,370,42)
	depth_box.add_theme_stylebox_override("panel",shop.style("183e39","83b799"))
	shop.caption(shop.put(depth_box,depth_label,5,2,162,37),"",15,"fff1cf")
	shop.put(depth_box,depth,171,6,183,29)
	depth.step=5
	depth.value_changed.connect(func(_v):
		if ghost: update_preview())
	shop.put(bar,menu,13,16,169,45)
	shop.paint(menu,false)
	menu.item_selected.connect(func(id):
		remember()
		choose_piece(id)
		replace_shape(id))
	shop.put(bar,angle,203,43,178,25)
	angle.step=.001
	angle.max_value=360
	shop.put(bar,factor,409,43,175,25)
	factor.min_value=50
	factor.max_value=165
	factor.step=5
	shop.caption(shop.put(bar,quote,192,5,554,31),"",16,"fff1cf")
	angle.value_changed.connect(adjust)
	factor.value_changed.connect(adjust)
	shop.btn(shop.put(bar,change,748,16,94,45),"",cycle)
	shop.btn(shop.put(bar,Button.new(),850,16,97,45),"确认",purchase,true)
	shop.btn(shop.put(bar,Button.new(),953,16,86,45),"取消",select.bind(6))
	bar.hide()

func close_shape():
	gathered_key=""
	change.disabled=false
	rotating=false
	turning=false
	drafts.clear()
	studio.marker.hide()
	picked=-1
	studio.diagram.queue_redraw()
	if tool in [2,3]: tool=6
	held=-1
	if target>=0 and target<models.size(): models[target].show()
	target=-1
	bar.hide()
	if ghost:
		ghost.queue_free()
		ghost=null

func cycle():
	if not ghost: return
	remember()
	choose_piece(menu.selected)
	var rot=ghost.rotation
	replace_shape(menu.selected)
	ghost.rotation=rot
	adjust(0)

func open_shape(k,index=-1,model=0):
	if index>=0 and studio.holds(index):
		tell("请先移开附生草或上方木石")
		return
	close_shape()
	tool=k if index<0 else 6
	moving=-1
	kind=k
	target=index
	menu.clear()
	for item in Hard.TYPES[k]: menu.add_item("%s · %d 金币"%item)
	menu.disabled=index>=0
	var e=shop.state.decor[index] if index>=0 else {}
	factor.max_value=maxf(165.,ceilf(e.get("limit",1.)*100.))
	factor.min_value=minf(50.,floorf(e.get("factor",1.)*100.))
	angle.set_value_no_signal(fposmod(rad_to_deg(e.get("rot",0)),360))
	factor.set_value_no_signal(e.get("factor",minf(1.,1./unit) if index<0 else 1.)*100)
	depth.set_value_no_signal(e.get("burial",0.))
	form=int(e.get("form",0))
	menu.select(int(e.get("model",model)))
	gathered_key=e.get("sample","")
	specimen=int(e.get("specimen",0))
	if index<0: choose_piece(model)
	change.disabled=false
	if index>=0: models[index].hide()
	bar.show()
	studio.survey()
	replace_shape(menu.selected)
	ghost.rotation=Vector3(e.get("tilt",0.),deg_to_rad(angle.value),e.get("roll",0.))
	adjust(0)

func replace_shape(id):
	current_model=id
	var pos=models[target].position if target>=0 else Vector3(dx*.5,.15,0)
	if ghost:
		pos=ghost.position
		ghost.queue_free()
	ghost=Node3D.new()
	root.add_child(ghost)
	ghost.position=pos
	change.text="换一块"
	change.tooltip_text="可反复换形，撤销可找回上一块"
	Hard.new().build(ghost,kind,id,form,specimen)
	if kind==3:
		var s=shop.state
		var age=Soak.tone(s.decor[target],s.playtime) if target>=0 else 0.
		ghost.get_child(0).set_instance_shader_parameter("wood_age",age if s.wet else -.2)
	adjust(0)

func price():
	if gathered_key!="": return 0
	var cost=Hard.price(kind,menu.selected,factor.value*.01)
	if target<0: return cost
	var e=shop.state.decor[target]
	return maxi(0,cost-Hard.price(kind,menu.selected,e.get("limit",e.get("factor",1.))))

func adjust(_v):
	if not ghost: return
	ghost.rotation.y=deg_to_rad(angle.value)
	update_preview()

func update_preview():
	depth_label.text="埋入底砂    %d%%"%depth.value
	ghost.scale=Vector3.ONE*wood_unit()*factor.value*.01
	studio.balance()
	quote.text="角度 %d°                       大小 %d%%                 %s %d 金币"%[angle.value,factor.value,"补差" if target>=0 else "售价",price()]

func purchase():
	studio.balance()
	if not studio.valid: return
	var state=shop.state
	var cost=price()
	if state.coins<cost:
		tell("金币不足，可以试试更小的尺寸")
		return
	var before=state.duplicate(true)
	var e=state.decor[target] if target>=0 else {"kind":kind,"ready":0}
	if target<0 and kind==3:
		e.soaked=0.
		if state.wet: Soak.resume(e,state.playtime)
	if target<0 and gathered_key!="":
		if state.gathered.get(gathered_key,0)<=0: return
		state.gathered[gathered_key]-=1
		e.sample=gathered_key
	studio.stack_data(e)
	e.burial=depth.value
	e.x=ghost.position.x
	e.z=ghost.position.z
	e.rot=ghost.rotation.y
	e.model=menu.selected
	e.form=form
	e.specimen=specimen
	e.unit=wood_unit()
	e.factor=factor.value*.01
	e.limit=maxf(e.get("limit",1. if target>=0 else 0.),e.factor)
	e.paid=e.get("paid",0)+cost
	state.coins-=cost
	if target<0: state.decor.append(e)
	select(6)
	commit(before,true,true)

var backstep=Button.new()
var drafts=[]
var transactions=[]
var current_model=0
var turning=false
var rotated=false
var deadline=0
var initial_angle=0.
var initial_view=0.
var anchor=Vector2.ZERO
var elevation=90.

func set_view(degrees):
	elevation=degrees
	studio.camera()

var initial_rot=Vector3.ZERO
var spinning=false
var rotating=false
var moved_right=false
func locate(point):
	var p=studio.snap(studio.ray(point))
	ghost.position=p.clamp(Vector3(-4.14+dx*.5,0,-1.467+dz*.5),Vector3(4.14-dx*.5,0,1.467-dz*.5))
	studio.balance()

func begin_turn(point,from_hold):
	if not ghost: return
	initial_rot=ghost.rotation
	turning=true
	rotated=false
	deadline=Time.get_ticks_msec()+(0 if from_hold else 320)
	anchor=point
	initial_angle=angle.value
	initial_view=elevation

func remember():
	if not ghost: return
	var data=[current_model,ghost.position,angle.value,factor.value,elevation,ghost.rotation,form,depth.value,specimen]
	if drafts.is_empty() or drafts.back()!=data: drafts.append(data)

func undo():
	if studio.mount>=0:
		if studio.history:
			studio.draft=studio.history.pop_back()
			studio.preview_mount()
		return
	turning=false
	if bar.visible:
		if drafts.is_empty(): return
		var data=drafts.pop_back()
		menu.select(data[0])
		depth.set_value_no_signal(data[7])
		form=data[6]
		specimen=data[8]
		replace_shape(data[0])
		ghost.position=data[1]
		angle.value=data[2]
		factor.value=data[3]
		ghost.rotation=data[5]
		update_preview()
		return
	if transactions.is_empty(): return
	var action=transactions.back()
	if action is Dictionary:
		var current=capture_soil()
		restore_soil(action)
		if not shop.save_game():
			restore_soil(current)
			tell("保存失败，未撤销")
			return
		transactions.pop_back()
		tell("已撤销上一笔底砂")
		return
	var s=shop.state
	if s.coins+action[1]<0:
		tell("金币不足，无法退回移除款项")
		return
	var before=s.duplicate(true)
	var plants=s.decor.filter(func(e):return e.kind>=4)
	s.decor=action[0].duplicate(true)
	for i in s.decor.size():
		if s.decor[i].kind>=4: s.decor[i]=plants.pop_front()
	s.coins+=action[1]
	s.gathered=action[2].duplicate(true)
	if not shop.save_game():
		shop.state=before
		tell("保存失败，未撤销")
		return
	transactions.pop_back()
	select(6)
	rebuild()
	shop.refresh()
	tell("已撤销木石改动并恢复差价")

func plant(obj,k,variation=0):
	if k in Flora.GUIDE: Flora.new().clump(obj,k,variation)
	else: preload("res://leaves.gd").new().grow(obj,k)

func field_bag():
	select(6)
	var box=dialog("流域 · 野采篮",422)
	shop.caption(shop.put(box,Label.new(),8,65,694,40),"各缸共用 · 选取后免费摆放，移除野采原件可收回。",16)
	for i in 9:
		var k=[2,2,2,3,3,3,17,30,31][i]
		var key=str(k)+"-"+str(i%3 if i<6 else 0)
		var n=int(shop.state.get("gathered",{}).get(key,0))
		if k in PLANTS: n+=int(shop.state.shoots.get(str(k),0))
		var label=PLANTS[k]+"及留苗" if k in PLANTS else Hard.TYPES[k][0][0]+"  "+["Ⅰ","Ⅱ","Ⅲ"][i%3]
		var b=shop.btn(shop.put(box,Button.new(),31+220*(i%3),123+72*(i/3),206,56),label+"  ×"+str(n),place_sample.bind(k,key,i%3),n>0)
		b.disabled=n==0
	shop.caption(shop.put(box,Label.new(),14,345,682,52),"黑藻扎根浅滩，剪顶再插。菹草喜缓流，浅埋分株。水草需底砂。",16)

func place_sample(k,key,variant):
	shade.hide()
	if k in PLANTS:
		select(k,true)
		return
	open_shape(k,-1,0)
	gathered_key=key
	menu.disabled=true
	change.disabled=false
	form=variant
	replace_shape(0)
	adjust(0)

func catalog(k,page=0):
	var box=dialog({2:"石景图册",3:"沉木图册",4:"水草图册"}[k],536)
	if k==4: shop.caption(shop.put(box,Label.new(),15,13,190,38),"选草后 V 切换杯栽 / 莫斯墙",13)
	var items=GROUPS[page] if k==4 else range(Hard.TYPES[k].size())
	for i in items.size():
		var id=items[i]
		var columns=3 if k==4 else 4
		var x=17+(225 if k==4 else 170)*(i%columns)
		var y=63+(142 if k==4 else 210)*floori(float(i)/columns)
		var obj=Node3D.new()
		var label=""
		if k==4:
			plant(obj,id)
			var count=shop.state.shoots.get(str(id),0)
			label=PLANTS[id]+(" ×%d"%count if count else "  %d 金"%COST[id])
		else:
			Hard.new().build(obj,k,id)
			label="%s  %d 金"%Hard.TYPES[k][id]
		var b=shop.btn(shop.put(box,Button.new(),x,y,218 if k==4 else 164,137 if k==4 else 201),label,pick.bind(k,id))
		b.text=""
		if k==4 and id in Flora.GUIDE:
			var d=Flora.GUIDE[id]
			b.tooltip_text="%s  ·  %s cm\n%s光  ·  CO₂ 需求%s\n%s"%[d[1],d[2],d[3],d[4],d[5]]
		shop.caption(shop.put(b,Label.new(),0,82 if k==4 else 157,218 if k==4 else 164,37),label+("\n"+habitat(id) if k==4 else ""),14).mouse_filter=Control.MOUSE_FILTER_IGNORE
		b.add_theme_font_size_override("font_size",16)
		var view=shop.put(b,SubViewportContainer.new(),69 if k==4 else 6,5,80 if k==4 else 152,80 if k==4 else 152)
		view.mouse_filter=Control.MOUSE_FILTER_IGNORE
		view.stretch=true
		var vp=SubViewport.new()
		vp.own_world_3d=true
		vp.transparent_bg=true
		vp.msaa_3d=Viewport.MSAA_4X
		view.add_child(vp)
		vp.add_child(obj)
		var bounds=AABB()
		for mesh in obj.find_children("*","MeshInstance3D",true,false):
			bounds=bounds.merge(mesh.global_transform*mesh.get_aabb())
		var cam=Camera3D.new()
		vp.add_child(cam)
		cam.environment=Environment.new()
		cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		cam.environment.ambient_light_color=Color("e5f3ff")
		cam.environment.ambient_light_energy=.47
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.size=bounds.size[bounds.size.max_axis_index()]*1.3
		cam.position=bounds.get_center()+Vector3(1,5. if id in [15,16] else (2.6 if k==4 else 1.6),5)
		cam.look_at(bounds.get_center())
		for sign_x in [-1,1]:
			var sun=DirectionalLight3D.new()
			vp.add_child(sun)
			sun.rotation_degrees=Vector3(-38,sign_x*39,0)
			sun.light_energy=1.1 if sign_x<0 else .47
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	if k==4:
		for i in GROUPS.size():
			shop.btn(shop.put(box,Button.new(),17+i*156,486,148,40),["莫斯与附生","前景与草坪","茎草与浮草"][i],catalog.bind(4,i),page==i)
		shop.caption(shop.put(box,Label.new(),488,488,205,36),"悬停看习性 · 优先用幼苗",14)
	else: shop.caption(shop.put(box,Label.new(),10,492,690,26),"沉木和石景可反复换一块，撤销可回到上一块，确认时按尺寸计价。",15)

func pick(k,id):
	shade.hide()
	if k==4: select(id,true)
	else: open_shape(k,-1,id)

func habitat(k):
	if k in Flora.GUIDE:
		var d=Flora.GUIDE[k]
		return "%s · %s cm · %s光"%["附木石" if k in ATTACHED else "扎根",d[2],d[3]]
	if k in [15,16]: return "漂浮在水面"
	if k in ATTACHED: return "附着在沉木或石头上"
	return "扎根于底砂或水草泥"

func waterline():
	return tank.surface[1].position.y

func pick_item(screen):
	var best=.22*unit
	var result=-1
	for i in models.size():
		if shop.state.decor[i].kind<4: continue
		var pos=models[i].position
		if shop.state.decor[i].get("mount",0)==2:
			var inv=models[i].transform.affine_inverse()
			var dir=inv.basis*overhead.project_ray_normal(screen)
			var origin=inv*overhead.project_ray_origin(screen)
			if absf(dir.z)>.001:
				var hit=origin-dir*(origin.z/dir.z)
				if absf(hit.x)<.41 and absf(hit.y)<.71: return i
		var dst=studio.ray(screen,pos.y).distance_to(pos)
		if dst<best:
			best=dst
			result=i
	return result if result>=0 else studio.pick(screen)

func plant_at(screen):
	support=-1
	if species in [15,16]:
		var water=studio.ray(screen,waterline())
		if not Input.is_key_pressed(KEY_SHIFT): water=studio.snap(water)
		water.y=waterline()
		return water
	var point=studio.floor_hit(screen)
	if not Input.is_key_pressed(KEY_SHIFT) or mount_type==2: point=studio.snap(point)
	point.y=height_at(point)
	if mount_type==2:
		var origin=overhead.project_ray_origin(screen)
		var dir=overhead.project_ray_normal(screen)
		var plane=Plane(Vector3.RIGHT,-4.085*wall_side) if wall_side else Plane(Vector3.BACK,-1.414)
		if absf(plane.normal.dot(dir))>.18:
			var hit=plane.intersects_ray(origin,dir)
			if hit==null or hit.y<.15 or hit.y>tank.surface[1].position.y: return Vector3(9.,0.,9.)
			var h=2.54 if hit.y>1.83 else 1.12
			if wall_side: return Vector3(-4.085*wall_side,h,snappedf(hit.z,.82))
			return Vector3((floorf(hit.x/.82)+.5)*.82,h,-1.414)
		var h=2.54 if point.z>0 else 1.12
		if wall_side:
			return Vector3(-4.085*wall_side,h,(clampi(floori((point.x+4.14)/2.76),0,2)-1)*.82)
		return Vector3((floorf(point.x/.82)+.5)*.82,h,-1.414)
	if not mount_type and species in ATTACHED:
		var from=overhead.project_ray_origin(screen)
		var dir=overhead.project_ray_normal(screen)
		var best=INF
		var i=studio.pick(screen)
		if i<0: return point
		var obj=models[i]
		for v in obj.get_meta("points"):
			var p=obj.transform*v
			var diff=p-from
			var distance=diff.dot(dir)
			var lateral=diff-dir*distance
			if lateral.length_squared()>.009 or p.y<.16: continue
			var cost=distance+15.*lateral.length_squared()
			if cost<best:
				best=cost
				point=p
				support=i
	return point

# Lower each group as a unit when its substrate is removed.
func settle_beds():
	var drops={}
	for i in models.size():
		var e=shop.state.decor[i]
		if e.kind>=4 or e.get("supports",[]): continue
		var drop=3.
		var obj=models[i]
		for v in obj.get_meta("points"):
			var p=obj.transform*v
			drop=minf(drop,p.y-height_at(p))
			if drop<.0001: break
		drops[i]=maxf(0.,drop)
	for pass_id in models.size():
		var changed=false
		for i in models.size():
			var refs=shop.state.decor[i].get("supports",[])
			if not refs: continue
			var group=[i]
			for j in models.size():
				if shop.state.decor[j].get("anchor_id","") in refs: group.append(j)
			var amount=4.
			for j in group: amount=minf(amount,drops.get(j,4.))
			if amount>=4.: continue
			for j in group:
				if drops.get(j,1.)!=amount:
					drops[j]=amount
					changed=true
		if not changed: break
	for i in drops:
		if drops[i]<.0001: continue
		var e=shop.state.decor[i]
		models[i].position.y-=drops[i]
		if e.kind<4: e.height=models[i].position.y
		else: e.attached_y=models[i].position.y

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		finish_soil()
		held=-1
		twisting=false
		rotating=false
		divider.release()
