extends Node3D

# Door at the right wall of the gallery. Local zero is the floor.
const DOOR=10.7
var shop
var length=27.
var swimmers=[]
var elapsed=0.
var next_stage=INF
var wide=0.

func box(parent,p,d,c):
	return shop.get_parent().box(parent,p,d,c)

func plan(shop_data):
	var groups=shop_data.fry_groups()
	var small=[]
	var along=[]
	for group in groups:
		var width=6.36
		for i in group: width=maxf(width,shop_data.state.fry[i].cm*.32)
		if width<=6.36 and small.size()<6: small.append(group)
		else: along.append([group,width])
	while small.size()<6: small.append([])
	while small.size()+along.size()<shop_data.family.capacity()/6: along.append([[],6.36])
	var run=8.
	for pair in along: run+=pair[1]+1.2
	length=maxf(27.,run)
	return [small,along]

func build(s):
	shop=s
	var layout=plan(shop)
	var small=layout[0]
	var along=layout[1]
	for i in 3:
		stand(Vector3(length-2.5,0,11.1-i*7.2),-PI*.5,6.36,[small[i],small[3+i]],i+1)
	var x=3.
	for i in along.size():
		var w=along[i][1]
		wide=maxf(wide,w*.39)
		stand(Vector3(x+w*.5,0,-6.9+w*.195),0.,w,[along[i][0]],7+i)
		x+=w+1.2
	var mid=length*.5
	var boards=box(self,Vector3(mid,-.095,4.),Vector3(length,.18,24.),"c8996d")
	preload("res://floor_finish.gd").finish(boards,.85,"bf956e")
	for z in [-8.,16.]:
		if z<0.:
			box(self,Vector3(mid,8.,z),Vector3(length,16.,.21),"e8e0c6")
		else:
			box(self,Vector3(mid,2.,z),Vector3(length,4.,.21),"e8e0c6")
			box(self,Vector3(mid,14.4,z),Vector3(length,3.2,.21),"e8e0c6")
			var pane=box(self,Vector3(mid,8.4,z),Vector3(length,8.8,.043),"97d9e226")
			pane.material_override.roughness=.13
			var bays=ceili(length/7.9)
			for i in bays+1:
				box(self,Vector3(i*length/bays,8.4,z),Vector3(.18,8.83,.36),"41565a")
			for y in [4.,10.99,12.8]:
				box(self,Vector3(mid,y,z),Vector3(length,.14,.39),"4b6565")
			box(self,Vector3(mid,3.91,z-.34),Vector3(length,.21,1.16),"bd9566")
		box(self,Vector3(mid,.45,z-signf(z)*.17),Vector3(length,.89,.18),"936849")
	box(self,Vector3(length,8.,4.),Vector3(.19,16.,24.),"97b9a3")
	box(self,Vector3(mid,16.,4.),Vector3(length,.21,24.),"ffefd6")
	for i in 3:
		var center=Vector3(length-.165,13.22,11.1-i*7.2)
		box(self,center,Vector3(.13,3.13,5.72),"654936")
		box(self,center-Vector3.RIGHT*.08,Vector3(.052,3.,5.59),"fff4db")
		var print_mesh=box(self,center-Vector3.RIGHT*.114,Vector3(5.31,2.72,.036),"fff4db")
		print_mesh.rotation.y=-PI*.5
		var art=ShaderMaterial.new()
		art.shader=preload("res://brocade.gdshader")
		art.set_shader_parameter("panel_index",float(i+3))
		art.set_shader_parameter("canvas_size",Vector2(5.31,2.72))
		print_mesh.material_override=art
	for i in ceili(length/20.):
		var glow=OmniLight3D.new()
		add_child(glow)
		glow.position=Vector3(length-10.-20.*i,11.,5.)
		glow.omni_range=23.
		glow.light_color=Color("fff3df")
		glow.light_energy=3.1

func stand(p,yaw,w,groups,number):
	var shelf=Node3D.new()
	add_child(shelf)
	shelf.position=p
	shelf.rotation.y=yaw
	var depth=w*.39
	var h=clampf(w*.46,3.,8.6)
	var base=4.15
	box(shelf,Vector3(0,2.,0),Vector3(w+.2,4.,depth+.28),"875a39")
	for side in [-1,1]:
		preload("res://floor_finish.gd").finish(box(shelf,Vector3(w*.25*side,2.,depth*.5+.15),Vector3(w*.49,3.75,.09),"b6865b"),1.,"ad744e")
		for y in [.42,3.54]:
			box(shelf,Vector3(w*.25*side,y,depth*.5+.224),Vector3(w*.425,.067,.069),"d7ac69")
		box(shelf,Vector3(.45*side,2.8,depth*.5+.24),Vector3(.53,.14,.14),"eacf96")
		for end in [-1,1]:
			var tall=base+groups.size()*(h+.9)
			box(shelf,Vector3((w*.5+.13)*side,tall*.5,(depth*.5+.14)*end),Vector3(.18,tall,.18),"375449")
	for row in groups.size():
		var group=groups[row]
		var c=Vector3(0,base+h*.5,0)
		box(shelf,c+Vector3.DOWN*(h*.5+.13),Vector3(w+.53,.26,depth+.55),"35504b")
		box(shelf,c+Vector3.DOWN*(h*.5),Vector3(w,.11,depth),"d9c894")
		preload("res://tank_lining.gd").back(box(shelf,c+Vector3.FORWARD*depth*.5,Vector3(w,h,.08),"235856"),true)
		box(shelf,c,Vector3(w,h*.89,depth),"5dd9bb20")
		preload("res://tank_lining.gd").top(box(shelf,c+Vector3.UP*h*.445,Vector3(w,.035,depth),"95ffee87"))
		for side in [-1,1]:
			box(shelf,c+Vector3.RIGHT*w*.5*side,Vector3(.05,h,depth),"bdfff699")
			box(shelf,c+Vector3(w*.5*side,0.,depth*.5),Vector3(.035,h,.035),"def5ed")
		box(shelf,c+Vector3.UP*(h*.5+.33),Vector3(w+.49,.24,depth+.49),"365451")
		var lamp=box(shelf,c+Vector3.UP*(h*.5+.16),Vector3(w*.91,.08,.47),"ffffdf")
		lamp.material_override.emission_enabled=true
		lamp.material_override.emission=Color("fff6bf")
		var filter=Vector3(w*.4,base+.57,-depth*.31)
		for j in 6:
			box(shelf,filter+Vector3.UP*(j*.16-.44),Vector3(.62,.13,.56),"233d3c")
		box(shelf,filter+Vector3.UP*(h*.35),Vector3(.12,h*.76,.13),"c4ead6")
		var tag=Label3D.new()
		shelf.add_child(tag)
		tag.position=Vector3(0,base-.16,depth*.5+.39)
		tag.font_size=48
		tag.pixel_size=.009
		tag.outline_size=4
		tag.text="%02d  ·  "%(number+row*3)+("待用" if group.is_empty() else "%s × %d"%[shop.STOCK[int(shop.state.fry[group[0]].id)][0],group.size()])
		for j in group.size():
			var e=shop.state.fry[group[j]]
			swimmers.append([shelf,c,w,j,e,null,-1])
		base+=h+.9

func grow(staged=false):
	var batch_start=Time.get_ticks_usec()
	next_stage=INF
	var stamp=shop.now()
	for unit in swimmers:
		var e=unit[4]
		var stage=0 if stamp<e.sub_at else (1 if stamp<e.until else 2)
		if stage<2: next_stage=minf(next_stage,e.sub_at if stage==0 else e.until)
		if stage==unit[6]: continue
		if staged and Time.get_ticks_usec()-batch_start>4500:
			await get_tree().process_frame
			batch_start=Time.get_ticks_usec()
		if unit[5]!=null: unit[5].queue_free()
		var stock=shop.family.palette(e)
		var f
		if stage==0:
			f=preload("res://fry.gd").new()
			f.family=shop.FAMILY_BY_NAME.get(stock[0],"孔雀鱼")
		else:
			f=shop.Models.make(stock[0])
			f.subadult=stage==1
		f.palette=stock
		f.female=e.female
		f.courting=true
		unit[0].add_child(f)
		f.scale=Vector3.ONE*e.cm*.1*[.1,2./3.,1.][stage]/shop.Models.span(f)
		unit[5]=f
		unit[6]=stage

func _process(dt):
	elapsed+=dt
	if next_stage==INF and swimmers.is_empty(): return
	if next_stage<=shop.now() or swimmers[0][5]==null: grow()
	for unit in swimmers:
		var f=unit[5]
		var t=elapsed*(.52+.04*unit[3])+unit[3]*2.4
		f.position=unit[1]+Vector3(.249*unit[2]*cos(t),.39*(unit[3]%3-1)+.09*sin(t*2.),.26*sin(t))
		f.heading=atan2(-.26*cos(t),-.249*unit[2]*sin(t))
		f.speed=.17+.3*absf(sin(t))
		f.steering=.65*pow(absf(cos(t)),8.)
