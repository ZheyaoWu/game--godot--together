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
const Deposits=preload("res://deposition.gd")
const SANDS=preload("res://garden.gd").SANDS
var coats=Image.create(W,H*(LIMIT+1),false,Image.FORMAT_RG8)
var palette=ImageTexture.create_from_image(coats)
var picker=OptionButton.new()
var brush=0
var skim=false
var raw=Image.create(W,H,false,Image.FORMAT_RF)
var shelf=PackedFloat32Array()
var stones=[]
var scree=MultiMesh.new()
var gravel_rng=RandomNumberGenerator.new()
var undulation=PackedFloat32Array()

func setup(river):
	r=river
	var chips=MultiMeshInstance3D.new()
	var pebble=SphereMesh.new()
	pebble.radial_segments=7
	pebble.rings=3
	scree.transform_format=MultiMesh.TRANSFORM_3D
	scree.use_colors=true
	scree.use_custom_data=true
	scree.mesh=pebble
	scree.instance_count=r.CAP*48
	scree.visible_instance_count=0
	scree.custom_aabb=AABB(Vector3(-17.,1.,-11.),Vector3(34.,4.,22.))
	chips.multimesh=scree
	chips.material_override=r.shingle
	chips.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(chips)
	for mat in [r.mats[0],r.shingle]:
		mat.set_shader_parameter("bank_map",texture_map)
		mat.set_shader_parameter("coats",palette)
	var colors=PackedColorArray()
	for row in SANDS: colors.append(Color(row[2]).srgb_to_linear())
	r.mats[0].set_shader_parameter("minerals",colors)
	r.shingle.set_shader_parameter("minerals",colors)
	r.school.bank_height=height
	pen.setup(r.shop,r.layer,r.room.cam,r,height,W,H,STEP,STEP,LIMIT,true)
	r.shop.put(r.host_panel,picker,12,277,141,34)
	picker.fit_to_longest_item=false
	picker.focus_mode=Control.FOCUS_NONE
	picker.add_theme_font_size_override("font_size",15)
	r.shop.paint(picker,false)
	for row in SANDS: picker.add_item(row[0])
	picker.item_selected.connect(select_sand)
	picker.tooltip_text="选砂后左拖铺设。保存时每种砂仅解锁一次，悬停金额查看明细"
	r.action("铺满空地",158,277,118,fill).tooltip_text="只填未加铺的格子，保留所有已铺层"
	for i in 3:
		buttons.append(r.action(["铺砂","削低","换砂"][i],12+67*i,316,63,choose.bind(i)))
	buttons[2].tooltip_text="只换最上层，不加高。空地铺一层"
	r.action("整平",213,316,63,reset).tooltip_text="恢复平坦的原生砂床，可撤销"

func select_sand(i):
	brush=i
	choose(2 if skim else 0)

func choose(i):
	end()
	r.selected=-1
	r.tool=-1
	subtract=i==1
	skim=i==2
	pen.show()
	r.view(2)

func fill():
	choose(0)
	pen.begin()
	for z in H:
		for x in W:
			if r.layout.banks.is_empty() or not r.layout.banks[x+z*W]:
				stamp(Vector2i(x,z),int(pen.depth.value))
	end()

# One digit per layer from base to surface. Omit pure river sand
# columns to keep older height-only saves valid and compact.
func bill(lines):
	var owned=r.shop.state.river.get("bank_stock",[0]).duplicate()
	var cost=0
	var used={}
	for stack in r.layout.layers.values():
		for i in stack.length(): used[int(stack[i])]=true
	for k in SANDS.size():
		if k==0 or k in owned or not used.has(k): continue
		cost+=SANDS[k][1]
		owned.append(k)
		lines.append("%s · 本缸解锁 %d 金币"%[SANDS[k][0],SANDS[k][1]])
	return [cost,owned]

func stop():
	if not pen.visible: return
	end()
	pen.hide()

func reset():
	stop()
	if r.layout.banks.is_empty(): return
	r.record()
	r.layout.banks=[]
	r.layout.layers={}
	r.rebuild()

func sync_panel():
	for i in 3: r.shop.paint(buttons[i],pen.visible and (2 if skim else int(subtract))==i)
	var owned=r.shop.state.river.get("bank_stock",[0])
	for i in SANDS.size():
		picker.set_item_text(i,SANDS[i][0]+("  ·  已有" if i in owned else "  ·  %d 金"%SANDS[i][1]))
	picker.select(brush)
	if pen.visible: r.status.text="换砂只改表层，空地铺一层" if skim else "Shift 滚轮调范围 · Ctrl 滚轮调层数"

func height(p):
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

func coat(i,stack):
	var x=i%W
	var y=floori(float(i)/W)
	var count=stack.length()
	coats.set_pixel(x,y,Color((1.+(int(stack[-1]) if count else 0))/255.,count/255.,0))
	for j in count:
		coats.set_pixel(x,y+(j+1)*H,Color((int(stack[j])+1.)/255.,0,0))
	raw.set_pixel(x,y,Color(count*RISE,0,0))

func reload():
	var bank=r.layout.banks
	coats.fill(Color(1./255.,0,0))
	raw.fill(Color.BLACK)
	if bank.size()==W*H:
		for i in bank.size():
			if not bank[i]: continue
			var stack=r.layout.layers.get(str(i),"")
			if stack.length()==int(bank[i]): coat(i,stack)
			else: coat(i,"0".repeat(int(bank[i])))
	if undulation.is_empty():
		undulation.resize(W*H)
		for j in H:
			for i in W:
				undulation[j*W+i]=.062*Deposits.ripple((i-42)*.28,(j-27)*.28)
	shelf=undulation.duplicate()
	stones=[]
	scree.visible_instance_count=0
	settle()

# Loose fragments collect in a few sheltered pockets. Use a separate
# sequence so moving or turning an outcrop carries its scatter with it.
func scatter(a,radius,offset):
	var k=int(a[0])
	gravel_rng.seed=k*397+17+(int(a[5])*109 if a.size()>5 else 0)
	var warm=k in [1,16,19]
	var angular=k not in [1,16]
	var slab=k in [15,18]
	var colors=["604f3e","a2886a","cfb792","8a7056"] if warm else ["34383a","616568","8a8c86","525657"]
	var origin=Vector2(a[1],a[2])
	var turn=-deg_to_rad(a[4])
	for cluster in 4:
		var angle=cluster*1.58+gravel_rng.randf_range(-.58,.58)
		var reach=gravel_rng.randf_range(.84,1.32)
		for j in 12:
			var t=gravel_rng.randf()
			var radial=Vector2.from_angle(angle+gravel_rng.randfn(0.,.11+.23*t))
			var d=radius*(reach+.45*t*t+gravel_rng.randfn(0.,.078))
			var pt=origin+(radial*Vector2(1.,.78)).rotated(turn)*d
			var w=(.075+.39*pow(1.-t,2.))*clampf(radius*.62,.54,1.22)
			var orient=Basis(Vector3.UP,gravel_rng.randf()*TAU)
			var scale_v=Vector3(w,w*gravel_rng.randf_range(.47,.86),w*gravel_rng.randf_range(.47,.89))
			if angular:
				orient=Basis(Vector3.UP,-turn+gravel_rng.randfn(0.,.37))
				scale_v*=Vector3(1.3,.54,.87) if slab else Vector3(1.09,1.11,.91)
			var hue=Color(colors[gravel_rng.randi()%4]).srgb_to_linear()
			if absf(pt.x)+w*.92>16.96 or absf(pt.y)+w*.92>10.96: continue
			scree.set_instance_transform(offset,Transform3D(orient.scaled_local(scale_v),Vector3(pt.x,r.SAND-.013*w,pt.y)))
			scree.set_instance_color(offset,hue)
			scree.set_instance_custom_data(offset,Color(float(angular),float(slab),0.,0.))
			offset+=1
	return offset

func fit_stones(items):
	var next=[]
	for a in items:
		var k=int(a[0])
		if k in [1,7,8] or k>=14: next.append(a.duplicate())
	if next==stones: return false
	stones=next
	var heaps=PackedFloat32Array()
	heaps.resize(W*H)
	var fragments=0
	for a in stones:
		var radius=r.RADIUS[a[0]]*a[3]
		fragments=scatter(a,radius,fragments)
		Deposits.apron(heaps,W,H,STEP,STEP,a[1],a[2],deg_to_rad(a[4]),radius,minf(.4,radius*.152))
	scree.visible_instance_count=fragments
	shelf=undulation.duplicate()
	for i in shelf.size(): shelf[i]+=heaps[i]
	settle()
	return true

# Two scales of creep round a steep bank without altering the saved layers.
# Refit once on release, retaining the inexpensive live preview during a pass.
func settle():
	var near_map=raw.duplicate()
	near_map.resize(43,28,Image.INTERPOLATE_BILINEAR)
	near_map.resize(W,H,Image.INTERPOLATE_BILINEAR)
	var far_map=near_map.duplicate()
	far_map.resize(17,11,Image.INTERPOLATE_BILINEAR)
	far_map.resize(W,H,Image.INTERPOLATE_BILINEAR)
	var out=raw.get_data().to_float32_array()
	var near_samples=near_map.get_data().to_float32_array()
	var far_samples=far_map.get_data().to_float32_array()
	for i in out.size():
		var slip=smoothstep(.12,.79,absf(out[i]-far_samples[i]))
		out[i]=shelf[i]+lerpf(lerpf(out[i],near_samples[i],.28+.42*slip),far_samples[i],.065+.27*slip)
	level.set_data(W,H,false,Image.FORMAT_RF,out.to_byte_array())
	texture_map.update(level)
	palette.update(coats)
	dirty=false

func stamp(pt,amount):
	var idx=pt.y*W+pt.x
	var bank=r.layout.banks
	var was=int(bank[idx]) if bank.size()==W*H else 0
	var value=clampi(was+(-amount if subtract else amount),0,LIMIT)
	var key=str(idx)
	var stack=r.layout.layers.get(key,"0".repeat(was))
	if skim:
		value=maxi(1,was)
		if was and int(stack[-1])==brush: return
		stack=stack.left(value-1)+str(brush)
	elif value==was: return
	elif subtract: stack=stack.left(value)
	else: stack+=str(brush).repeat(value-was)
	if not changed:
		r.record()
		changed=true
		if bank.size()!=W*H:
			bank.resize(W*H)
			bank.fill(0)
	bank[idx]=value
	if stack=="0".repeat(value): r.layout.layers.erase(key)
	else: r.layout.layers[key]=stack
	coat(idx,stack)
	level.set_pixelv(pt,Color(value*RISE+shelf[idx],0,0))
	dirty=true

func refresh():
	if not dirty: return
	texture_map.update(level)
	palette.update(coats)
	dirty=false
	align()

func align():
	for i in r.fitted.size():
		var part=r.garden.get_child(i)
		var item=r.layout.bed[i].duplicate()
		part.transform=r.adjust(item)
		r.fitted[i]=item
	r.shade_bed()

func end():
	if not pen.down: return
	pen.finish()
	if changed:
		settle()
		align()
		r.update_panel()
	if not changed: r.tell("已削至原生砂面" if subtract else "选区已铺好，无需重复操作")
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
		var count=0 if r.layout.banks.is_empty() else int(r.layout.banks[c.x+c.y*W])
		r.current.text="%s   ·   %s   ·   %d / %d 层"%[SANDS[brush][0],"换面" if skim else "削低" if subtract else "铺砂",count,LIMIT]
	else: r.current.text="左拖铺砂   ·   撤销可回退整笔"
	if r.elapsed>=r.notice_until: r.status.text="换砂只改表层，空地铺一层" if skim else "Shift 滚轮调范围 · Ctrl 滚轮调层数"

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
