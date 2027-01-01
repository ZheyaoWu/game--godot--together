extends "res://coast.gd"

var forest=false
var meadow=false
var beacons=[]
var metro
var ferry
var river
const BRIDGE_LIFT=5.6
var rotors=[]
var receivers=[]
var materials=[]
var flecks
var quiet=false

func material(shader):
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("quiet",1. if quiet else 0.)
	materials.append(mat)
	return mat

# World-space recess in both the full gallery and the scaled pond scene.
func recess(mat):
	if terrace:
		mat.set_shader_parameter("deck",Vector4(0,0,6.35,4.15))
	elif not quiet:
		var center=preload("res://annex.gd").COURT_CENTER
		var half=preload("res://pond_court.gd").DECK*preload("res://annex.gd").UNIT
		mat.set_shader_parameter("deck",Vector4(center.x,center.z,half.x-.18,half.y-.18))
	return mat

func install(span,seed_value):
	quiet=span<30.
	atmosphere(seed_value,false)
	sky.set_shader_parameter("inland",true)
	sky.set_shader_parameter("metro",not meadow and not forest)
	sky.set_shader_parameter("cloud_seed",fmod(seed_value,39.))
	var half=span*.5
	if meadow or forest:
		preload("res://valley.gd").build(self,half)
	if not quiet and not terrace:
		rain_curtain(span)
		shower.position.z=-24.
		shower.amount=1250
	if meadow:
		if not terrace: window(span)
		preload("res://hillside.gd").build(self)
		return
	if terrace:
		if forest: woods()
		else: city()
		return
	if forest:
		window(span)
		cabin(half)
		woods()
	else:
		curtains_at(half)
		for y in [-4.9,window_head+.41]:
			bar(self,Vector3(0,y,-8),Vector3(span,.85,.6),"333642")
		for x in [-1.,-.65,.65,1.]:
			jamb(x*(half-.12),-8,.134,.32,"242937", -4.5)
		bar(self,Vector3(0,-4.37,-8),Vector3(span,.16,.7),"616776")
		if not quiet:
			furnish(half)
			for y in [-4.9,window_head+.41]:
				bar(self,Vector3(half,y,-1.25),Vector3(.6,.85,13.6),"333642")
			for z in [-1.,5.5]:
				jamb(half,z,.23,.23,"262934",-4.5)
		city()

func tide(phase,day,gold,rain):
	super.tide(phase,day,gold,rain)
	if city_skin:
		var sun=cos(PI*phase/720.)
		var frame=district.global_transform
		for mat in street_materials:
			mat.set_shader_parameter("district",Vector4(frame.origin.x,frame.origin.y,frame.origin.z,frame.basis.y.length()))
			mat.set_shader_parameter("sun_x",sun)
	if ferry: ferry.sail(phase,river)
	if metro: metro.fly(phase,day)
	for rotor in rotors: rotor.rotate_z(-get_process_delta_time()*.34)
	if flecks: flecks.set_shader_parameter("sun",day*(1.-rain*.89))
	for mat in materials:
		mat.set_shader_parameter("day",day)
		mat.set_shader_parameter("gold",gold)
		mat.set_shader_parameter("rain",rain)

# One instanced draw per material and mesh, even for distant streets.
func batch(mesh,mat,entries):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=entries.size()
	for i in entries.size():
		mm.set_instance_transform(i,entries[i][0])
		mm.set_instance_custom_data(i,entries[i][1])
	var node=MultiMeshInstance3D.new()
	node.multimesh=mm
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func piece(group,p,size,data,rot=Basis.IDENTITY):
	group.append([Transform3D(rot*Basis.from_scale(size),p),data])

func strip(mode,p,size):
	var mat=material(preload("res://avenue.gdshader"))
	mat.set_shader_parameter("mode",mode)
	var plane=PlaneMesh.new()
	plane.size=size
	if mode==1:
		plane.subdivide_depth=171
		mat.set_shader_parameter("lift",BRIDGE_LIFT)
	if mode==2: river=mat
	shape(self,plane,p,Vector3.ONE,mat)

var district
func city():
	# District geometry is in street units. Keep building floors at room scale.
	district=Node3D.new()
	add_child(district)
	var first=get_child_count()
	build_city()
	ferry=preload("res://river_cruise.gd").new()
	add_child(ferry)
	ferry.build(self)
	metro=preload("res://airway.gd").new()
	add_child(metro)
	metro.build(self)
	for i in range(first,get_child_count()):
		get_child(first).reparent(district,false)
	district.scale=Vector3.ONE*5.
	district.position.y=-21.84

var street_materials=[]
var city_skin
func build_city():
	var blocks=[]
	var facade=material(preload("res://blocks.gdshader"))
	city_skin=facade
	var streets=preload("res://streets.gd").new(self)
	strip(2,Vector3(0,-43.2,-106),Vector2(970,53))
	for z in [-68.,-140.,-224.]:
		strip(0,Vector3(0,-42.8,z),Vector2(980,6.))
	for x in [-81.,9.,99.]:
		strip(1,Vector3(x,-41.5,-158),Vector2(6.,344))
		for z in [-127.,-85.]:
			piece(blocks,Vector3(x,-40.,z),Vector3(4.8,8.,1.55),Color(.4,.2,.1,.48))
		for side in [-1.,1.]:
			var last
			for i in 173:
				var z=-330.+2.*i
				var y=-41.51+BRIDGE_LIFT*(1.-smoothstep(23.,51.,absf(z+106.)))
				var end=Vector3(x+side*2.96,y-.25,z)
				if i>0 and z> -158. and z<= -54. and side>0.:
					var mid=(end+last)*.5
					piece(blocks,Vector3(x,mid.y,mid.z),Vector3(5.91,.48,2.06),Color(.23,.24,.22,.48),Basis(Vector3.RIGHT,-atan2(end.y-last.y,2.)))
				if i>0:
					beam(blocks,last,end,.6,Color(.3,.27,.2,0))
					beam(blocks,last+Vector3.UP*.34,end+Vector3.UP*.34,.145,Color(.14,.23,.31,.48))
				last=end
	for row in 27:
		var z=29.-row*18.
		if z==-61.: z=-57.
		if absf(z+106)<42. or absf(z+224)<11.: continue
		for col in range(-23,24):
			var x=col*18.+rng.randf_range(-1.3,1.3)
			if z>-10 and absf(x)<42.: continue
			var w=rng.randf_range(6.,11.)
			if absf(x-9.)<11. or absf(x-99.)<11. or absf(x+81.)<11.: w=minf(w,8.4)
			var h=rng.randf_range(5.,22.) if z>-70 else rng.randf_range(9.,44.)
			if z<-150 and rng.randf()<.089: h+=rng.randf_range(13.,35.)
			if z==-151. and col in [-3,2]: h=66. if col==-3 else 58.
			if z==-187. and col==5: h=78.
			if z==-151. and col==-1: h=8.
			if col< -4 and z> -67.:
				h+=31.+11.*sin(col*1.45+row*2.14)
			var d=rng.randf_range(8.,13.)
			var data=Color(rng.randf(),rng.randf(),rng.randf(),0.)
			var shift=col*18.
			if shift-9. in [-81.,9.,99.]:x=maxf(x,shift-.54)
			if shift+9. in [-81.,9.,99.]:x=minf(x,shift+.54)
			if z==-43. or z==-57.:d=minf(d,9.)
			if z==-151.:d=minf(d,11.3)
			streets.lot(col,x,z,w,d,h,data)
			piece(blocks,Vector3(x,h*.5-44,z),Vector3(w,h,d),data)
			var roof=h-44.
			# Near roofs are seen from above. Recess the roof deck and break
			# up the front elevation with terraces, louvers and corner piers.
			if absf(x)<131. and z>=-190.:
				var trim=Color(.24,.31,.38,.48)
				var shade=Color(.075,.115,.16,.48)
				for sign_x in [-1,1]:
					piece(blocks,Vector3(x+sign_x*(w-.14)*.5,roof+.14,z),Vector3(.15,.33,d),trim)
					piece(blocks,Vector3(x,roof+.14,z+sign_x*(d-.14)*.5),Vector3(w,.33,.15),trim)
					if data.b>.49:
						piece(blocks,Vector3(x+sign_x*w*.404,roof-.5*h,z+.51*d),Vector3(.24,h,.42),trim)
				if data.b>.49 and h>25.:
					for k in 4:
						var rib_x=x+w*(k-1.5)*.207
						piece(blocks,Vector3(rib_x,roof-.5*h,z+d*.5+.06),Vector3(.082,h,.173),trim)
					for k in range(1,int(h/9.)):
						piece(blocks,Vector3(x,roof-k*9.,z),Vector3(w+.19,.21,d+.23),shade)
				if data.b<=.49 and not streets.detailed(x,z):
					for k in range(1,mini(9,int(h/2.))):
						var level=Vector3(x,roof-1.82*k,z+d*.5+.21)
						piece(blocks,level,Vector3(.76*w,.135,.64),trim)
						piece(blocks,level+Vector3(0,.23,.24),Vector3(.76*w,.34,.052),shade)
				if z> -67.:
					for j in 3:
						var hvac=Vector3(x-w*.303,roof+.19,z+(j-1)*.136*d)
						piece(blocks,hvac,Vector3(.99,.43,1.),trim)
						piece(blocks,hvac+Vector3.UP*.223,Vector3(.78,.036,.74),shade)
					for j in 4:
						piece(blocks,Vector3(x+w*.293,roof+.14,z+(j-1.5)*.096*d),Vector3(.16*w,.116,.087*d),Color(.028,.11,.19,.48),Basis(Vector3.RIGHT,.17))
			if h>24. and z< -100. and z>=-265. and absf(x)<240.:
				crown(blocks,x,z,w,d,roof,data)
			elif z> -67.:
				var silver=Color(.37,.5,.7,.48)
				piece(blocks,Vector3(x,roof+.41,z),Vector3(.31*w,.8,.56*d),silver)
				for k in 3:
					piece(blocks,Vector3(x+(k-1)*.09*w,roof+.87,z),Vector3(.054*w,.15,.38*d),Color(.2,.24,.27,.48))
			if z> -67. and data.r>.72:
				for side in [-1,1]:
					piece(blocks,Vector3(x+side*w*.39,roof+.23,z),Vector3(.139,.28,d*.86),Color(.24,.56,.78,.32))
			if h>52. and (data.g>.57 or (z==-151. and col==-3)):
				for j in 3:
					var width=w*(.83-.23*j)
					piece(blocks,Vector3(x,roof+1.62,z),Vector3(width,3.25,d*width/w),data)
					if j==0: piece(blocks,Vector3(x,roof,z),Vector3(w+.08,.32,d+.08),Color(.7,data.g,.5,.7))
					roof+=3.23
				piece(blocks,Vector3(x,roof+2.5,z),Vector3(.38,5.,.38),data)
				piece(blocks,Vector3(x,roof+5.,z),Vector3(.62,.65,.62),Color(data.b,0.,0.,1.))
			elif h>47.:
				var trim=Color(.7,data.g,.5,.7)
				for j in (3 if data.r>.65 else 1):
					piece(blocks,Vector3(x,roof-.31-j*2.,z),Vector3(w+.05,.24,d+.05),trim)
				piece(blocks,Vector3(x,roof+1.,z),Vector3(w*.65,2.,d*.62),data)
			elif data.g>.42:
				piece(blocks,Vector3(x,roof+.58,z),Vector3(w*.48,1.2,d*.47),data)
			if (z==-151. and col in [-3,2]) or (z==-187. and col==5):
				# Anchor the pair on a deck at the actual randomised front edge.
				var mount=Vector3(x,h-43.8,z+d*.48)
				piece(blocks,mount,Vector3(w*.91,.29,1.38),Color(.21,.29,.37,.48))
				beacons.append([mount+Vector3.UP*.265,w*.336])
	# Wrap the skyline around the open garden side. A separate seed keeps
	# promenade trees and the original waterfront unchanged.
	var west=RandomNumberGenerator.new()
	west.seed=337
	for col in 13:
		for row in 17:
			var x=-74.-col*19.+west.randf_range(-2.,2.)
			var z=46.+row*18.
			var height=west.randf_range(18.,46.)+minf(16.,col*3.)
			if west.randf()<.17: height+=west.randf_range(7.,22.)
			var w=west.randf_range(8.,13.)
			var d=west.randf_range(9.,14.)
			var data=Color(west.randf(),west.randf(),west.randf(),0.)
			piece(blocks,Vector3(x,height*.5-44.,z),Vector3(w,height,d),data)
			if data.g>.35:
				var trim=Color(data.r,data.g,.56,.32)
				for k in 3:
					piece(blocks,Vector3(x,height-44.-k*1.41,z),Vector3(w+.27,.32,d+.27),trim)
				piece(blocks,Vector3(x,height-42.,z),Vector3(w*.66,4.,d*.67),data)
			for side in [-1.,1.]:
				if data.b>.48:
					piece(blocks,Vector3(x+w*.5,height*.5-44.,z+side*d*.49),Vector3(.39,height,.34),Color(.2,data.r,.85,.32))
	# Continue the district behind the roof garden. Leave an open plaza
	# beneath the villa so no tower can intersect the expanded wings.
	for row in 16:
		for col in range(-3,18):
			var z=47.+row*18.
			var x=col*18.+west.randf_range(-1.4,1.4)
			if z<66. and absf(x)<42.: continue
			var height=west.randf_range(13.,44.)+clampf((z-59.)*.108,0.,19.)
			var w=west.randf_range(7.,12.8)
			var d=west.randf_range(8.,13.)
			var tint=Color(west.randf(),west.randf(),west.randf(),0.)
			piece(blocks,Vector3(x,height*.5-44.,z),Vector3(w,height,d),tint)
			piece(blocks,Vector3(x,height-43.,z),Vector3(w*.7,2.25,d*.64),tint)
			if col%2==0:
				piece(blocks,Vector3(x,height-40.8,z),Vector3(.26,4.8,.26),tint)
				piece(blocks,Vector3(x,height-38.4,z),Vector3.ONE*.48,Color(.61,.4,.52,1.))
	# A low observation deck and a lit lattice mast break up the roofline.
	var spire=[]
	var steel=Color(.3,.33,.54,0.)
	for side in [-1,1]:
		piece(blocks,Vector3(-18.+side*2.,-12.,-151.),Vector3(1.43,64.,1.43),steel,Basis(Vector3.BACK,side*.04))
	piece(blocks,Vector3(-18.,20.,-151.),Vector3(1.,24.,1.),steel)
	piece(blocks,Vector3(-18.,32.,-151.),Vector3(.7,.88,.7),Color(.4,.2,.7,1.))
	for i in 2:
		var radius=10.-i*5.
		var y=7.+i*15.
		piece(spire,Vector3(-18.,y,-151.),Vector3(radius,radius*.85,radius),steel)
		piece(spire,Vector3(-18.,y,-151.),Vector3(radius*1.02,.85,radius*1.02),Color(.3,.23,.6,.73))
	# Observation rings and the trussed needle share the facade light batch.
	for i in 2:
		var r=5.14-2.51*i
		var y=7.+i*15.
		for j in 32:
			var a=TAU*j/32.
			var b=TAU*(j+1)/32.
			var p=Vector3(-18.,y,-151.)
			var edge=Vector3(cos(a),0.,sin(a))
			var next=Vector3(cos(b),0.,sin(b))
			for s in [-1.,1.]:
				beam(blocks,p+edge*r+Vector3.UP*s*.62,p+next*r+Vector3.UP*s*.62,.25,Color(.4,.2+.45*i,.9,.32))
			beam(blocks,p+edge*r+Vector3.DOWN*.63,p+edge*r+Vector3.UP*.63,.09,Color(.4,.4,.4,.48))
	for s in [-1.,1.]:
		beam(blocks,Vector3(-18.+s*2.4,-41.,-150.),Vector3(-18.+s*.91,9.,-150.),.29,Color(.7,.14,.3,.32))
	street_materials=streets.build()
	bind_street(facade)
	waterfront(blocks)
	batch(orb,facade,spire)
	batch(BoxMesh.new(),facade,blocks)

func bind_street(mat):
	for key in ["buildings","tree_shade"]:
		mat.set_shader_parameter(key,street_materials[0].get_shader_parameter(key))
	street_materials.append(mat)

func beam(group,a,b,width,c):
	var d=b-a
	var rot=Basis(Quaternion(Vector3.UP,d.normalized()))
	piece(group,(a+b)*.5,Vector3(width,d.length()+width*.32,width),c,rot)

# Double fins, stepped penthouses and light rails break up the office grid.
func crown(blocks,x,z,w,d,roof,data):
	var trim=Color(data.r,data.g,data.b,.32)
	var face=z+d*.5+.09
	if data.r<.38:
		for s in [-1,1]:
			var foot=Vector3(x+s*(w*.5-.28),-42.,face)
			var tip=Vector3(foot.x,roof+2.7+s*1.48,face)
			beam(blocks,foot,tip,.36,trim)
			beam(blocks,tip,tip-Vector3.BACK*d,.34,trim)
		for k in 3:
			piece(blocks,Vector3(x,roof-k*1.04,face),Vector3(w,.23,.29),trim)
	elif data.r<.8:
		for j in 5:
			var y=roof-j*(roof+43.)*.187
			piece(blocks,Vector3(x,y,z),Vector3(w+.36,.38,d+.36),trim)
		piece(blocks,Vector3(x,roof+1.25,z),Vector3(w*.72,2.52,d*.71),data)
	else:
		for s in [-1,1]:
			for j in 5:
				var a=Vector3(x+s*.47*w,lerpf(-43.,roof,j/5.),face)
				var b=Vector3(x-s*.47*w,lerpf(-43.,roof,(j+1)/5.),face)
				beam(blocks,a,b,.175,trim)

# Layered, off-centre branch pads, all in the existing two batches.
func street_tree(random,parts,crowns,p):
	var habit=random.randi_range(0,3)
	var h=random.randf_range(2.18,4.9)
	var breadth=h*[.41,.16,.34,.49][habit]
	var shade=Color(["397555","557944","8a903f","387566"][habit]).lerp(Color("dac15c"),random.randf()*.25)
	var bark=Color(.103,.068,.049,0.)
	var fork=p+Vector3(random.randf_range(-.31,.31),h*.34,random.randf_range(-.2,.2))
	beam(parts,p,fork,h*.045,bark)
	var count=random.randi_range(5,9)
	for j in count:
		var t=float(j)/count
		var a=j*2.4+p.x
		var dir=Vector3(cos(a),0,sin(a))
		var radius=breadth*(1.-t)*random.randf_range(.48,1.04)
		var top=fork+dir*radius+Vector3.UP*h*(.2+t*(.28 if habit==3 else .53)+random.randf_range(-.09,.07))
		beam(parts,fork,top,h*.027,bark)
		var size=Vector3(breadth*1.37,h*[.34,.47,.41,.22][habit],breadth*1.06)*random.randf_range(.72,1.17)
		var col=shade.darkened(.24*(1.-t)).srgb_to_linear()
		var rot=Basis(Vector3.UP,-a)*Basis(Vector3.BACK,.31*sin(2.*a))
		piece(crowns,top,size,col,rot)
		piece(crowns,top+dir*size.x*.41+Vector3.UP*size.y*.15,size*.61,col*1.19,rot)

func waterfront(lights):
	var paint_mat=material(preload("res://landscape.gdshader"))
	paint_mat.set_shader_parameter("distance_scale",.2)
	var iron=Color("387172").srgb_to_linear()
	var cream=Color("ffdba4").srgb_to_linear()
	var lamps=Color(.4,.4,.3,.75)
	var parts=[]
	var crowns=[]
	var grove=RandomNumberGenerator.new()
	grove.seed=74211
	for z in [-75.3,-134.5]:
		var side=-1. if z>-100. else 1.
		piece(parts,Vector3(0,-43.24,z),Vector3(850,.74,5.7),Color(.24,.29,.28,0.))
		piece(parts,Vector3(0,-42.88,z+side*2.72),Vector3(850,.24,.23),iron)
		piece(parts,Vector3(0,-44.2,z-side*182.),Vector3(900,.36,358.),Color(.093,.131,.15,0.))
		var x=-318.
		while x<310.:
			x+=grove.randf_range(7.7,14.6) if grove.randf()>.26 else grove.randf_range(19.,32.)
			if absf(fposmod(x-9.+45.,90.)-45.)<6.: continue
			street_tree(grove,parts,crowns,Vector3(x,-42.89,z+grove.randf_range(-1.42,1.18)))
		for j in range(-32,33):
			x=j*10.
			if absf(fposmod(x-9.+45.,90.)-45.)<4.: continue
			var foot=Vector3(x,-42.87,z+side*2.26)
			piece(parts,foot+Vector3.UP*.91,Vector3(.082,1.83,.082),iron)
			piece(parts,foot+Vector3(0,1.89,-.16*side),Vector3(.24,.08,.54),iron)
			piece(lights,foot+Vector3(0,1.8,-.23*side),Vector3(.21,.109,.31),lamps)
	for k in [-1.,1.]:
		for z in [-120.,-92.]:
			piece(parts,Vector3(9.+k*3.16,-40.,z),Vector3(1.39,7.7,2.37),iron)
	var bridge_start=parts.size()
	var light_start=lights.size()
	for k in [-1,1]:
		var x=9.+k*3.16
		for z in [-120.,-92.]:
			piece(parts,Vector3(x,-34.6,z),Vector3(.78,17.3,.98),cream)
			piece(parts,Vector3(x,-26.,z),Vector3(1.,.73,1.13),iron)
			piece(lights,Vector3(x,-25.54,z),Vector3(.91,.24,1.1),lamps)
			if k==1:
				for y in [-28.,-36.]:
					piece(parts,Vector3(9.,y,z),Vector3(6.4,.65,.62),cream)
		var prev
		for j in 29:
			var off=j*2.-28.
			var h=12.4*pow(off/14.,2.) if absf(off)<14. else 12.4*(2.-absf(off)/14.)
			var tip=Vector3(x,-39.+h,-106.+off)
			if j>0: beam(parts,prev,tip,.25,cream)
			beam(parts,tip,Vector3(x,-41.5,tip.z),.116,cream)
			piece(lights,tip,Vector3.ONE*.42,lamps)
			if prev: beam(lights,prev,tip,.133,Color(.9,.69,.1,.32))
			prev=tip
		piece(parts,Vector3(x,-41.31,-106.),Vector3(.25,.52,58.),iron)
	# Lift only the suspension span. The promenade stays at water level.
	for item in parts.slice(bridge_start):
		item[0].origin.y+=BRIDGE_LIFT
	for item in lights.slice(light_start):
		item[0].origin.y+=BRIDGE_LIFT
	batch(BoxMesh.new(),paint_mat,parts)
	batch(preload("res://copse.gd").spray(4),paint_mat,crowns)

func cabin(half):
	flecks=ShaderMaterial.new()
	flecks.shader=preload("res://sunfleck.gdshader")
	for part in receivers: part.material_override.next_pass=flecks
	for side in [-1,1]:
		jamb(side*half*.69,-7.78,.176,.42,"614637")
	bar(self,Vector3(0,-2.8,-7.99),Vector3(half*2.,2.6,.48),"925936")
	bar(self,Vector3(0,-1.45,-7.84),Vector3(half*2.,.26,1.12),"ca935f")

func woods():
	var detail=preload("res://forest_detail.gd").new(self)
	var trunks=[]
	var stems=[]
	var canopy=[]
	var blades=[]
	var foliage=[]
	var leaves=[]
	var bark=CylinderMesh.new()
	bark.radial_segments=8
	bark.top_radius=.32
	bark.bottom_radius=.56
	bark.height=1.
	var puff=SphereMesh.new()
	puff.radial_segments=9
	puff.rings=5
	for row in 9:
		for col in range(-8,9):
			var x=col*10.+rng.randf_range(-4.4,4.4)
			var z=-26.-row*7.+rng.randf_range(-3.,3.)
			if rng.randf()<(.55 if row<4 else .38): continue
			if row<2 and absf(x)<14.: continue
			if row<4 and absf(x-3.)<10.: continue
			var h=rng.randf_range(29.,72.) if row>0 else rng.randf_range(28.,51.)
			var r=h*rng.randf_range(.024,.046)
			var spread=rng.randf_range(.95,1.67)
			var breadth=rng.randf_range(.78,1.29)
			var base=Vector3(x,preload("res://hillside.gd").level(x,z,true)-.32,z)
			var tilt=rng.randf_range(-.14,.14)
			var rot=Basis(Vector3.BACK,tilt)
			var hue=rng.randf()
			detail.tree(base,rot.y,h,r,hue)
			piece(stems,base+rot.y*h*.5,Vector3(r,h,r),Color(hue,0,0,1),rot)
			# Crown clusters follow the leaning trunk, with a separate deterministic pattern.
			var crown=base+rot.y*h
			piece(canopy,crown,Vector3(7.3*breadth,7.4,6.7*breadth)*spread,Color(hue,1,0,0))
			for branch in 5:
				var a=h+branch*2.4
				var axis=Basis(Vector3.UP,a)*Basis(Vector3.BACK,.74)
				var start=crown-rot.y*(3.2+branch*.45)*spread
				piece(trunks,start+axis.y*2.5*spread,Vector3(r*.42,5.1*spread,r*.42),Color(hue,0,0,0),axis)
				var end=start+axis.y*5.*spread
				piece(canopy,end,Vector3(6.3*breadth,5.3,6.*breadth)*spread,Color(.47+.42*cos(a),1,0,0))
				if row<4:
					for j in 8:
						var u=a+j*2.4
						piece(foliage,end+Vector3(2.5*cos(u),1.28*sin(3.*u),2.42*sin(u)),Vector3(2.46,1.13,1.76),Color(.5+.45*sin(u),1,0,0),Basis(Vector3.BACK,u))
			for j in 4:
				var fork=base+rot.y*h*(.42+j*.116)
				var dir=Basis(Vector3.UP,j*2.+h)*Basis(Vector3.BACK,.85)
				piece(trunks,fork+dir.y*2.55,Vector3(.33*r,5.5,.33*r),Color(hue,0,0,0),dir)
				var tip=fork+dir.y*5.
				tip.z=minf(tip.z,-13.5)
				for k in 3:
					var off=Vector3(rng.randf_range(-2.,2.),rng.randf_range(-1.,1.),rng.randf_range(-2.,2.))
					piece(canopy,tip+off,Vector3(2.7,1.66,2.72),Color(rng.randf(),1,0,0))
					if row<4:
						for m in 8:
							var a=rng.randf()*TAU
							var b=tip+off+Vector3(1.88*cos(a),rng.randf_range(-1.24,.15),1.82*sin(a))
							piece(foliage,b,Vector3(1.73,1.11,1.58),Color(rng.randf(),1,0,0),Basis(Vector3.BACK,a*.35))
			for j in 6:
				var b=base+Vector3(rng.randf_range(-3.,3.),1.,rng.randf_range(-2.,2.))
				var size=Vector3(2.,rng.randf_range(.68,1.99),1.96)
				var shade=Color(rng.randf(),1,0,0)
				if row<6: detail.undergrowth(b)
				else: piece(canopy,b,size,shade)
	for i in 600:
		var p=Vector3(rng.randf_range(-38.,38.),-5.45,rng.randf_range(-32.,-9.))
		if not quiet and p.z> -17.: continue
		var rot=Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.BACK,rng.randf_range(.1,1.))
		piece(blades,p,Vector3(.42,rng.randf_range(.8,2.6),.13),Color(rng.randf(),1,0,0),rot)
	# Distances, half-width, fireflies, leaves, perspective compensation.
	for layer in [[15.,24.,26.,64,33,1.],[24.,39.,36.,112,57,1.32],[39.,62.,46.,116,69,1.78]]:
		for i in layer[3]+layer[4]:
			var bug=i<layer[3]
			var z=-rng.randf_range(layer[0],layer[1])
			var x=rng.randf_range(-layer[2],layer[2])
			if i%5==0: x=3.*sin(z*.18)+rng.randf_range(-3.,3.)
			var y=-4.8+7.7*pow(rng.randf(),1.6) if bug else 0.
			var size=Vector3.ONE*.101 if bug else Vector3(.186,.088,.048)
			var rot=Basis(Vector3.BACK,rng.randf_range(-.85,.85))
			piece(leaves,Vector3(x,y,z),size*layer[5],Color(rng.randf(),0,.36 if bug else 1,0),rot)
	var mat=material(preload("res://canopy.gdshader"))
	batch(bark,mat,trunks)
	var trunk=bark.duplicate()
	trunk.radial_segments=17
	trunk.rings=31
	batch(trunk,mat,stems)
	batch(preload("res://copse.gd").spray(5),mat,canopy)
	batch(detail.build(mat),mat,foliage)
	var floor_plants=material(preload("res://landscape.gdshader"))
	floor_plants.set_shader_parameter("forest",true)
	preload("res://hillside.gd").flowers(self,floor_plants,true)
	batch(puff,mat,blades)
	var drift=batch(puff,mat,leaves)
	drift.custom_aabb=AABB(Vector3(-50,-7,-64),Vector3(100,22,51))
