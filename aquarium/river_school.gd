extends RefCounted

const Models=preload("res://fish_models.gd")
const SHOAL=0
const SURFACE=1
const BED=2
const AMBUSH=3
const DISC=4
const STREAM=5
const CRUISER=6
const STEP=.05

class Swimmer:
	var tag_number:int
	var id:int
	var kind:int
	var model
	var position:Vector3
	var goal:Vector3
	var speed:Vector3
	var separation:Vector3
	var scale:Vector3
	var offset:Vector3
	var heading:=0.
	var pitch:=0.
	var phase:float
	var curiosity:float
	var watch:float
	var route:float
	var spread_rate:float
	var travel_rate:float
	var forage_rate:float
	var forage_z:float
	var response:float
	var habits=[]
	var pace:float
	var comfort:=1.
	var slot:=-1
	var bold:=0.
	var familiar:=0.
	var pursuit
	var lock_until:=0.
	var next_bite:=0.
	var alertness:=0.
	var cluster:=Vector3.ZERO
	var align:=Vector3.ZERO
	var nearby:=0
	var density:=0.
	var current:=Vector3.ZERO
	var toward:=Vector3.ZERO
	var confidence:=0.
	var wing:=0.
	var lag:=0.
	var spread:=0.
	var spacing:=Vector3.ZERO
	var bank:=0.
	var effort:=.42
	var stroke:=0.
	var beat_rate:=0.
	var planned:=Vector3.ZERO
	var previous:=Vector3.ZERO
	var glide:=Vector3.ZERO
	var lean:=0.
	var angular:=0.
	var power:=.42
	var recoil:=Vector3.ZERO
	var approach:=false

var members:Array[Swimmer]=[]
var obstacles:Array[Vector4]=[]
var layers:Array[PackedVector4Array]=[]
var batches=[]
var accumulator:=0.
var initialized=false
var clock:=0.
var hash_shift:=0.
const Grain=preload("res://ration_particle.gd")
var wood_cells={}
var circuit:=Curve3D.new()
var loop_length:=0.
var pursuing:=false

func build_circuit():
	# Smooth rising run past the wood, with a deeper return via the far bank.
	# Baked length keeps the school moving at the same pace through corners.
	var path=[Vector3(-11,6.8,5.3),Vector3(-3.2,8.4,6.4),Vector3(9.4,12.,5.1),
		Vector3(12.16,14.2,3.5),Vector3(8.6,16.1,2.41),Vector3(-4.2,17.8,3.48),
		Vector3(-10.6,19.,1.34),Vector3(-10.,21.3,-2.31),Vector3(-1.,22.,-5.52),
		Vector3(9.,19.84,-5.41),Vector3(13.41,14.76,-3.62),Vector3(10.51,9.5,.32),
		Vector3(2.08,6.43,1.58),Vector3(-7.7,5.46,3.66)]
	circuit.bake_interval=.135
	for j in path.size()+1:
		var i=j%path.size()
		var tangent=path[i-1].direction_to(path[(i+1)%path.size()])
		var span=minf(path[i].distance_to(path[i-1]),path[i].distance_to(path[(i+1)%path.size()]))
		circuit.add_point(path[i],-tangent*span*.39,tangent*span*.39)

func setup(owner_tank):
	build_circuit()
	loop_length=circuit.get_baked_length()
	var shop=owner_tank.shop
	var count={}
	var lod={}
	for e in shop.state.river.owned:
		var f=Swimmer.new()
		f.id=int(e.id)
		f.tag_number=int(e.uid)
		# Independent rhythms for cruising, noticing a visitor and searching.
		# The original golden-angle phase coincided with the boldness ranks.
		f.phase=fposmod(f.tag_number*2.399963,TAU)
		f.curiosity=fposmod(f.tag_number*.41421356,1.)
		f.watch=TAU*fposmod(f.tag_number*.73205081,1.)
		f.stroke=f.phase
		f.familiar=clampf(float(e.get("hand_meals",0))/6.,0.,1.)
		f.bold=clampf(fposmod(f.tag_number*.618034+.217,1.)*.92+[.06,.14,.08,.04,-.05,.11][int(e.nature)],.02,1.)
		var name_text=shop.STOCK[f.id][0]
		f.kind=SHOAL
		if f.id<16: f.kind=SURFACE
		elif f.id in [31,32] or f.id>=62: f.kind=BED
		elif f.id in range(35,44): f.kind=AMBUSH
		elif f.id in range(44,56): f.kind=DISC
		elif f.id in [33,34,56]: f.kind=CRUISER
		elif f.id in [30,57,58,59,61]: f.kind=STREAM
		f.response=Models.SHAPE[name_text][6] if name_text in Models.SHAPE else .39
		if f.id>=16 and f.id<=29:
			f.habits=preload("res://schooling.gd").HABITS[f.id-16]
		var group=-1 if f.kind==SURFACE else f.id
		var j=count.get(group,0)
		count[group]=j+1
		var size=[82,24,1,1,11,35,4][f.kind]
		var pack=floori(j/float(size))
		var slot=j%size
		f.route=fposmod(group*2.71+pack*2.39996,TAU)
		f.spread_rate=.446+.043*cos(f.route)
		f.travel_rate=.187+.008*sin(f.route*4.)
		if f.habits:
			f.forage_rate=TAU/f.habits[0]
			f.forage_z=cos(f.phase)*1.6
		# Neighbours along the arc peel off in small bands, with the
		# change in formation rippling from the leaders to the tail.
		f.wing=sin(floorf(slot/9.)*2.4+f.route*2.)
		f.lag=(.5-slot/float(size))*1.03+.13*sin(f.phase)
		var angle=slot*2.4+f.route
		var width=sqrt((slot+.33)/size)
		var spread=lerpf(1.51,.91,f.response)
		f.offset=Vector3(sin(slot*1.79)*5.5,cos(angle)*3.15*width,sin(angle)*3.11*width)*spread
		if f.kind==SHOAL and shop.state.river.owned.size()>44:
			# A longer arc rather than a vertical stack at either end.
			f.offset=Vector3((slot/81.-.5)*19.+sin(angle)*.85,cos(angle)*1.14*width,sin(angle)*1.53*width)*spread
		f.pace=[.26,.173,.14,.102,.112,.33,.151][f.kind]*(1.+.18*sin(f.route*7.))
		if f.kind in [BED,AMBUSH]: f.pace*=e.stride
		var visual=clampf(.38*sqrt(e.cm),.57,3.25)
		f.scale=Vector3.ONE*visual
		members.append(f)
		if shop.state.river.owned.size()<=44 or (f.kind in [DISC,AMBUSH,CRUISER] and members.size()<=60):
			continue
		var form=0 if f.id>=16 else 1 if e.female else 2
		if not lod.has(form): lod[form]=[]
		f.slot=lod[form].size()
		lod[form].append([f,e])
	for form in lod:
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.use_custom_data=true
		m.mesh=hull(form)
		m.instance_count=lod[form].size()
		m.custom_aabb=AABB(Vector3(-19,0,-13),Vector3(38,28,26))
		var data:=PackedFloat32Array()
		data.resize(m.instance_count*20)
		for row in lod[form]:
			var f=row[0]
			var e=row[1]
			var coat=e.get("colors",shop.STOCK[f.id].slice(4))
			var stripe=Color(coat[0]).srgb_to_linear()
			var fin=Color(coat[1]).srgb_to_linear()
			if e.female and f.id<16: stripe=stripe.lerp(Color(.42,.39,.31),.74)
			var at:int=f.slot*20
			data[at+12]=stripe.r
			data[at+13]=stripe.g
			data[at+14]=stripe.b
			data[at+16]=fin.r
			data[at+17]=fin.g
			data[at+18]=fin.b
			if form==0:
				var spec=Models.SHAPE.get(shop.STOCK[f.id][0])
				if spec: f.scale.y*=clampf(spec[1]/.20,.58,2.55)
		var node=MultiMeshInstance3D.new()
		node.multimesh=m
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		owner_tank.add_child(node)
		batches.append([node,lod[form],data])

# Ring sections and membranes for the distant school. Every fish still has a
# transform, its own pigment, and a full-resolution model when followed.
func hull(form):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile=[Vector2(.56,.012),Vector2(.43,.131),Vector2(.22,.19),Vector2(.02,.204),Vector2(-.29,.134),Vector2(-.55,.062)]
	for i in profile.size()-1:
		for k in 8:
			for idx in [0,1,3,0,3,2]:
				var p=profile[i+idx%2]
				var a=(k+floori(idx*.5))*TAU/8.
				st.set_normal(Vector3((profile[i+1].y-profile[i].y)/(profile[i].x-profile[i+1].x),cos(a),sin(a)/.58).normalized())
				st.set_uv(Vector2(p.x,0.))
				st.add_vertex(Vector3(p.x,p.y*cos(a),p.y*.58*sin(a)))
	st.set_normal(Vector3.BACK)
	for side in [-1.,1.]:
		for j in 7:
			for k in [-1,j,j+1]:
				if k<0:
					st.set_uv(Vector2(0.,1.))
					st.add_vertex(Vector3(-.49,0.,0.))
				else:
					var t=k/7.
					var height=[.23,.285,.462][form]
					var x=-.87-.19*t if form==0 else -.56-.53*cos(t*1.13)
					st.set_uv(Vector2(t,1.))
					st.add_vertex(Vector3(x,side*sin(t*1.56)*height,.029*sin(14.*t)))
	for p in [Vector3(.02,.17,0),Vector3(-.33,.11,0),Vector3(-.38,.31 if form<2 else .43,.05),Vector3(.09,-.13,0),Vector3(-.2,-.12,0),Vector3(-.24,-.30,.03)]:
		st.set_uv(Vector2(.22,1.))
		st.add_vertex(p)
	var material=ShaderMaterial.new()
	material.shader=preload("res://river_swim.gdshader")
	st.set_material(material)
	return st.commit()

var bank_height:Callable

func bed(items,spines={}):
	wood_cells.clear()
	obstacles.clear()
	for item in items:
		var k=int(item[0])
		var raise=bank_height.call(Vector3(item[1],0,item[2])) if bank_height.is_valid() else 0.
		if k in [0,6,12,13] and spines:
			var rot=Basis(Vector3.UP,deg_to_rad(item[4]))
			var base=Vector3(item[1],1.68+raise,item[2])
			for v in spines[k if k>=12 else k==0]:
				var point=base+rot*Vector3(v.x,v.y,v.z)*item[3]
				var radius=v.w*1.16*item[3]
				var span=Vector3.ONE*(radius+2.6)
				var lo=Vector3i(((point-span)/4.).floor())
				var hi=Vector3i(((point+span)/4.).floor())
				for x in range(lo.x,hi.x+1):
					for y in range(lo.y,hi.y+1):
						for z in range(lo.z,hi.z+1):
							var cell=Vector3i(x,y,z)
							if not wood_cells.has(cell): wood_cells[cell]=[]
							wood_cells[cell].append(Vector4(point.x,point.y,point.z,radius))
			obstacles.append(Vector4(base.x,base.z,1.8+raise+2.7*item[3],3.32*item[3]))
			continue
		if k==7:
			# Model the lean, leaving the water above shorter companion rocks open.
			var axis=Vector2.RIGHT.rotated(-deg_to_rad(item[4]))
			for level in 4:
				var c=Vector2(item[1],item[2])+axis*level*.75*item[3]
				obstacles.append(Vector4(c.x,c.y,1.71+raise+(4.+3.35*level)*item[3],(2.71-.54*level)*item[3]))
			continue
		var h=[21.,2.8,3.,11.8,4.,5.,13.,14.,1.74,.54,1.12,6.9,21.,6.,8.4,6.5,5.1,6.42,2.3,6.86,4.3][k]*item[3]+2.2+raise
		var reach=[3.83,2.27,1.35,1.38,1.4,1.41,2.75,2.21,2.47,1.92,1.48,1.18,4.21,3.34,2.82,2.74,2.52,2.91,3.39,2.61,2.67][k]*item[3]
		obstacles.append(Vector4(item[1],item[2],h,reach))

	# A target can move sideways after hitting a rock. Cull only by the
	# lower endpoint's height and retain the order of overlapping obstacles.
	layers.clear()
	for y in 28:
		var layer=PackedVector4Array()
		for block in obstacles:
			if block.z>=y or y==0: layer.append(block)
		layers.append(layer)

func route(f:Swimmer)->Vector3:
	var a:=f.route+clock*f.pace
	var wave:=clock*.78+f.phase
	var off:=f.offset
	var bend:=1.-f.response*.64
	if f.kind==SHOAL or f.kind==STREAM:
		var beat:=clock*f.spread_rate+2.*f.route+f.lag
		var opening:=smoothstep(-.41,.84,sin(beat)+.39*sin(beat*1.63+f.route))
		var crowd:=smoothstep(.75,4.6,f.density)
		f.spread=clampf(.84*opening+.28*crowd+.073*f.bold,0.,1.)
		var width:=lerpf(.62,1.54,f.spread)
		var branch:=f.wing*f.spread*f.spread
		off.y=off.y*width+branch*1.55
		off.z=off.z*width+branch*1.63*cos(.33*clock+f.route)
		off.x*=.74+.33*f.spread
	# Use the same species-specific excursion and turning data as the small tanks.
	var q:=a+off.x*.074+.13*sin(wave*.61)*bend
	if f.habits:
		var forage:=maxf(0.,cos(clock*f.forage_rate+f.phase))
		forage*=forage*forage
		forage*=forage
		q-=f.habits[2]*f.pace*(off.x+5.5)
		off.y-=forage*f.habits[1]*3.1
		off.z+=forage*f.forage_z
	if f.kind==SHOAL and members.size()>44:
		var travel:=clock*f.travel_rate+.109*sin(clock*.53+f.route)
		var progress:=f.route+travel+.086*off.x+.051*sin(f.phase+clock*.51)
		var u:=fposmod(progress+.097*sin(progress*2.+clock*.32),TAU)/TAU
		var point:=circuit.sample_baked(u*loop_length,true)
		var turn:=sin(progress*3.+clock*.32)
		point.z+=off.z+.37*sin(wave*.71)+.49*cos(progress+clock*.38)
		point.y+=off.y+.18*sin(wave)+.74*sin(2.*progress+clock*.47)
		point.x+=.34*cos(wave*.8)+.54*off.z*turn
		return point
	var x:=11.72*sin(q)+1.3*sin(q*2.+f.route)
	var z:=2.74+3.88*cos(q)+off.z+.5*cos(wave*.7)
	var y:=13.+3.9*sin(q*1.91+f.route)+off.y+.61*sin(wave)*bend
	match f.kind:
		SURFACE:
			x+=1.34*sin(wave*.71)
			y=18.23+off.y+2.33*cos(q*1.78)+1.19*sin(wave*.58)
			z+=1.12*sin(wave*.41)
		BED,AMBUSH:
			var rest=clock*f.pace
			var dart=rest-.91*sin(rest*1.98)*.5
			x=12.55*sin(f.route+dart)
			z=4.+3.3*cos(f.phase+dart*.83)
			y=2.68+.49*sin(wave*.44)+.72*pow(absf(sin(dart)),6.) if f.kind==BED else 8.+3.4*sin(dart+f.phase)
		DISC:
			y=10.9+off.y+2.2*sin(q)+.8*cos(wave*.5)
			x*=.81
		STREAM:
			y=16.2+off.y*.84+2.5*sin(q)
			z=3.2+3.7*sin(q*2.)+off.z*.69
		CRUISER:
			y=(19. if f.id==34 else 6.8)+off.y*.52+1.7*cos(q*2.)
	return Vector3(x,y,z)

var splash_time=-100.
var visitor_at=-100.
var pane=Vector3.ZERO
var tick=0
var bites=0

func welcome(point):
	finish_plan()
	if clock-visitor_at<3.: return
	visitor_at=clock
	pane=point.clamp(Vector3(-15.,0.,-9.6),Vector3(15.,26.,9.6))

# Food travels in narrow bands across the long axis. Look in nearby bands
# first. Reserving a morsel prevents repeated wholesale retargeting.
func notice(food):
	var lanes={}
	var first=clock-splash_time
	for bit:Grain in food:
		if not bit.landed or bit.claimed or bit.rest>0.: continue
		var lane=floori(bit.position.x/4.)
		if not lanes.has(lane): lanes[lane]=[]
		lanes[lane].append(bit)
	if lanes.is_empty(): return
	for f in members:
		if (f.tag_number+tick)%3!=0 or f.next_bite>clock or is_instance_valid(f.pursuit): continue
		var ready:=(1.-f.bold)*(4.86-.76*f.familiar)+.33
		if f.approach: ready*=.45-.12*f.familiar
		if f.kind==AMBUSH: ready+=1.16
		if first<ready-f.alertness*1.57: continue
		var score:=INF
		var target=null
		var lane:=floori(f.goal.x/4.)
		var radius=1 if first<4. else 2 if first<8. else 8
		for j in range(-radius,radius+1):
			if not lanes.has(lane+j): continue
			for bit:Grain in lanes[lane+j]:
				if bit.claimed or (f.kind==BED and bit.position.y>7.6) or (f.kind!=BED and bit.on_bed>0.): continue
				var d:=bit.position-f.goal
				var cost:=d.length_squared()+maxf(0.,-d.dot(f.speed))*.48
				if cost<score:
					score=cost
					target=bit
		if target==null: continue
		if first<ready+.065*sqrt(score)-f.alertness*1.57 and not f.approach: continue
		f.pursuit=target
		target.claimed=true
		f.lock_until=clock+1.9+sqrt(score)*.23

func hunt(f:Swimmer,p:Vector3,food,water:float)->Vector3:
	var bit=f.pursuit
	if is_instance_valid(bit):
		var gap=bit.position-f.goal
		var muzzle=Vector3(cos(f.heading)*cos(f.pitch),sin(f.pitch),-sin(f.heading)*cos(f.pitch))*.53*f.scale.x
		if bit.rest>0. or clock>f.lock_until:
			bit.claimed=false
			f.pursuit=null
			f.next_bite=clock+.27
		elif (gap-muzzle).length()<.23+.32*f.scale.x:
			if bit.position.y>water-.27: bit.ripple()
			food.erase(bit)
			bit.queue_free()
			f.pursuit=null
			bites+=1
			f.next_bite=clock+1.18+.97*f.bold
			var side=1. if f.goal.z<2. else -1.
			f.recoil=Vector3(cos(f.heading)*2.6,-3.1,side*2.9)
			if f.model: f.model.chewing=.49
		else:
			return bit.position-muzzle*.84
	if f.next_bite-clock>.81: return f.goal+f.recoil
	var since=clock-visitor_at
	if since>8.:
		f.approach=false
		return p
	var arrival=.23+(1.-f.bold)*3.+1.27*f.curiosity
	var leave=4.88+2.31*f.curiosity+.74*cos(f.watch)
	f.approach=since>arrival and since<leave and f.bold>.79-.093*f.familiar and f.kind in [SHOAL,SURFACE,STREAM]
	if f.approach:
		var a=f.watch+(since-arrival)*(.86+.49*f.bold)
		var look=pane+Vector3(4.71*sin(a)+2.8*cos(f.route),0,2.87*cos(a)+1.75*sin(f.route))
		look.x=2.6*sin(a*.71)+look.x*.78
		look.z*=.74
		var rise=smoothstep(.31,3.74,since-arrival)
		look.y=lerpf(11.+1.81*cos(f.watch),water-1.42-4.6*f.curiosity,rise)+.97*cos(a*.81)
		var interest=smoothstep(0.,.84,since-arrival)*smoothstep(0.,1.34,leave-since)
		return p.lerp(look,interest)

	return p

func prepare(food,initial:bool):
	tick+=1
	if food and not initial: notice(food)
	pursuing=false
	var bins:Dictionary[Vector3i,int]={}
	var links:=PackedInt32Array()
	links.resize(members.size())
	var index:=0
	hash_shift=fposmod(hash_shift+.618,1.)
	for f in members:
		if is_instance_valid(f.pursuit): pursuing=true
		f.separation=Vector3.ZERO
		f.alertness=maxf(0.,f.alertness-.078)
		f.align=Vector3.ZERO
		f.cluster=Vector3.ZERO
		f.nearby=0
		var point:=f.goal
		var key:=Vector3i((point/2.3+Vector3.ONE*hash_shift).floor())
		if not initial:
			# A single integer chain per spatial cell, no per-cell Array allocation.
			var previous:int=bins.get(key,-1)
			links[index]=previous
			bins[key]=index
			index+=1
			while previous>=0:
				var other:=members[previous]
				previous=links[previous]
				var v:=point-other.goal
				var d:=v.length_squared()
				if food:
					if is_instance_valid(other.pursuit): f.alertness=1.
					if is_instance_valid(f.pursuit): other.alertness=1.
				if f.id==other.id and (f.kind==SHOAL or f.kind==SURFACE or f.kind==STREAM):
					f.nearby+=1
					other.nearby+=1
					f.align+=other.speed
					other.align+=f.speed
					f.cluster-=v
					other.cluster+=v
				var span:=(.76 if food else .64)*(f.scale.x+other.scale.x)
				if d>.00001 and d<span*span:
					var push:=v*(span/sqrt(d)-1.)*(4.9 if food else 2.62)
					f.separation+=push
					other.separation-=push

func plan(food,water:float,initial:bool,first:int,last:int):
	for index in range(first,last):
		var f:=members[index]
		# Smooth the local samples across shifting spatial cells. A fish
		# that loses sight of its neighbours gently resumes its own course.
		f.density=lerpf(f.density,f.nearby,.092)
		f.confidence=lerpf(f.confidence,1. if f.nearby else 0.,.21)
		if f.nearby:
			f.current=f.current.lerp(f.align/f.nearby,.32)
			f.toward=f.toward.lerp(f.cluster/f.nearby,.22)
		f.spacing=f.spacing.lerp(f.separation,.52 if food else .36)
		f.separation=f.spacing
		var p:=route(f)
		if not initial and (pursuing or not food.is_empty() or clock-visitor_at<=8. or f.approach or f.next_bite-clock>.81):
			p=hunt(f,p,food,water)
		var feeding=is_instance_valid(f.pursuit)
		var margin:=1.18*f.scale.x
		# Steer on approach as well as checking the target across a root.
		var bottom:=minf(p.y,f.goal.y)-margin
		var layer:=clampi(floori(bottom),0,27)
		for block:Vector4 in layers[layer] if layers else obstacles:
			if bottom>block.z: continue
			var gap:=block.w+margin
			if absf(p.x-block.x)>=gap and absf(f.goal.x-block.x)>=gap: continue
			var d:=Vector2(p.x-block.x,p.z-block.y)
			if not initial and f.goal.y<block.z+margin:
				var away:=Vector2(f.goal.x-block.x,f.goal.z-block.y)
				if away.length_squared()<gap*gap:
					var steer:=away.normalized()
					var sidestep:=steer.orthogonal()
					if sidestep.dot(d)<0.: sidestep=-sidestep
					var push:=(steer*1.5+sidestep)*(gap-away.length())*5.
					f.separation+=Vector3(push.x,0.,push.y)
			if p.y>block.z+margin or d.length_squared()>=gap*gap: continue
			var up:=block.z+margin-p.y
			if up<gap-d.length() and block.z<water-margin*2.: p.y+=up
			else:
				d=d.normalized()*gap if d.length_squared()>.00001 else Vector2(0.,gap)
				p.x=block.x+d.x
				p.z=block.y+d.y
		# Look ahead along the actual stroke. Only test thick branches in
		# the swimmer's local cell and let it pass beneath an overhang.
		var here:=p if initial else f.goal
		var nearby_wood=wood_cells.get(Vector3i((here/4.).floor()))
		var close_to_wood=false
		if nearby_wood:
			var clearance_pad:=.77*f.scale.x+.41
			var probe:=here+f.speed*.23
			var lift:=Vector3.ZERO
			for stem:Vector4 in nearby_wood:
				var away:=probe-Vector3(stem.x,stem.y,stem.z)
				var width:=stem.w+clearance_pad
				var d:=away.length_squared()
				if d>=width*width: continue
				var dir:=away.normalized() if d>.00001 else Vector3.BACK
				var push:=dir*(width-sqrt(d))
				if push.length_squared()>lift.length_squared(): lift=push
			close_to_wood=lift.length_squared()>.00001
			p+=lift
			f.separation+=lift*5.35
		var bound:=Vector3(17.-margin,water-(.39*f.scale.x if feeding else .7*f.scale.y),11.-margin)
		var dip=feeding and f.kind==BED
		var low:=Vector3(-bound.x,1.91+(.38 if dip else .68)*f.scale.y,-bound.z)
		if bank_height.is_valid() and minf(p.y,f.goal.y)<5.+margin:
			low.y+=bank_height.call(p if initial else f.goal)
		p=p.clamp(low,bound)
		if initial:
			f.goal=p
			f.planned=p
			f.previous=p
			f.position=p
			f.heading=0. if cos(f.route)>0. else PI
			continue
		var burst:=smoothstep(.17,.88,sin(clock*(3.77+.33*f.bold)+f.phase)+.21*sin(clock*7.+f.route))
		var cap:=(6.2+1.72*f.bold if feeding else 2.85+f.pace*13.)*f.comfort
		var steer:=(p-f.goal)*2.78
		if f.confidence>.01 and not feeding and not f.approach and f.next_bite<=clock:
			var weight=f.confidence*(1.-.46*f.spread)
			var pull=lerpf(.59,.12,smoothstep(1.,4.4,f.density))
			steer=steer.lerp(f.current,weight*(.26+.14*f.response))+f.toward*weight*pull
		var desired:=(steer.limit_length(cap*(.81+.34*burst))+f.separation).limit_length(cap*1.22)
		var power:=clampf(desired.length()/cap+.3*burst,.13,1.)
		var turn:=clampf(angle_difference(f.heading,atan2(-desired.z,desired.x)),-1.,1.) if desired.length_squared()>.024 else 0.
		f.bank=lerpf(f.bank,turn,.29)
		f.effort=lerpf(f.effort,power,.42)
		f.beat_rate=3.8+f.effort*8.8+absf(turn)*2.4+f.bold
		var pickup:=desired.length_squared()>f.speed.length_squared()
		f.speed=f.speed.lerp(desired,.37 if pickup or feeding else .21)
		# On a tight turn inertia can still carry a returning fish through
		# a fork. Bleed off only the inward speed, leaving it free to slide.
		if close_to_wood:
			for stem:Vector4 in nearby_wood:
				var offset:=f.goal-Vector3(stem.x,stem.y,stem.z)
				var clearance:=stem.w+.32*f.scale.x
				var limit:=clearance+cap*.18
				var d:=offset.length_squared()
				if d>limit*limit or d<.00001: continue
				var radius:=sqrt(d)
				var normal:=offset/radius
				var minimum:=minf((clearance-radius)*8.,cap*.45)
				f.speed+=normal*maxf(0.,minimum-f.speed.dot(normal))
		f.planned=(f.goal+f.speed*STEP).clamp(low,bound)

# Each 50 ms interval begins with one neighbourhood snapshot. Spread steering
# over its render frames. Publish all new endpoints together to avoid seams
# through the school. Keep food arbitration on a single tick.
var cursor:=-1
var next_plan:=-1

# While walking, overlap the next quiet tick with drawing this frame.
# Workers own only simulation data. Always join before a change of state.
func preplan(water:float):
	if cursor!=-1 or pursuing or members.size()<200 or not initialized: return
	cursor=members.size()
	next_plan=WorkerThreadPool.add_task(quiet_tick.bind(water))

func quiet_tick(water:float):
	prepare([],false)
	plan([],water,false,0,members.size())

func finish_plan():
	if next_plan!=-1:
		WorkerThreadPool.wait_for_task_completion(next_plan)
		next_plan=-1


# prepare() finishes all pair interactions first. Each range then owns its
# swimmers and only reads the baked curve, obstacle bins and height map.
# Join before publishing endpoints. Bites and pursuit always run in order.
func steer_range(food,water:float,first:int,last:int):
	if last-first<148 or pursuing or not food.is_empty():
		plan(food,water,false,first,last)
		return
	var mid:=(first+last)>>1
	var task:=WorkerThreadPool.add_task(plan.bind(food,water,false,first,mid),true)
	plan(food,water,false,mid,last)
	WorkerThreadPool.wait_for_task_completion(task)

func advance(dt:float,food,water:float,focus,walking=false):
	finish_plan()
	if not initialized:
		prepare(food,true)
		plan(food,water,true,0,members.size())
		initialized=true
	accumulator+=minf(.1,dt)
	while accumulator>0.:
		var due:=accumulator>=STEP
		if cursor<0:
			if not due:
				if accumulator<.007 or members.size()<80: break
				if walking and members.size()>=200 and not pursuing and food.is_empty(): break
			prepare(food,false)
			cursor=0
		var stop:=members.size() if due else floori(members.size()*maxf(0.,(accumulator/STEP-.105)/.895))
		if stop>cursor:
			steer_range(food,water,cursor,stop)
			cursor=stop
		if not due: break
		for f in members:
			f.previous=f.goal
			f.goal=f.planned
		cursor=-1
		accumulator-=STEP
		clock+=STEP
	# Interpolate across fixed ticks. Smooth visual steering separately so
	# sub-frame strokes never jump and phases stay continuous across wraps.
	var alpha:=clampf(accumulator/STEP,0.,1.)
	var blend:=1.-exp(-dt*12.)
	var turn_blend:=1.-exp(-dt*19.)
	poses(dt,alpha,blend,turn_blend)
	for batch in batches:
		batch[0].visible=focus==null
		if focus: continue
		var m:MultiMesh=batch[0].multimesh
		# MultiMesh 3D buffer = 3 transform rows, stripe RGBA, fin RGBA.
		# RGB is immutable. Submit the whole form once per rendered frame.
		var data:PackedFloat32Array=batch[2]
		for pair in batch[1]:
			var f:Swimmer=pair[0]
			var banked:=Basis.from_euler(Vector3(0.,f.heading,f.pitch))*Basis(Vector3.RIGHT,f.lean*.32)
			var b:=banked.scaled_local(f.scale)
			var k:=f.slot*20
			data[k]=b.x.x
			data[k+1]=b.y.x
			data[k+2]=b.z.x
			data[k+3]=f.position.x
			data[k+4]=b.x.y
			data[k+5]=b.y.y
			data[k+6]=b.z.y
			data[k+7]=f.position.y
			data[k+8]=b.x.z
			data[k+9]=b.y.z
			data[k+10]=b.z.z
			data[k+11]=f.position.z
			data[k+15]=.28+.67*f.power
			data[k+19]=float(f.id)+f.stroke/TAU*.985
		m.buffer=data

func poses(dt:float,alpha:float,blend:float,turn_blend:float):
	for f in members:
		f.position=f.previous.lerp(f.goal,alpha)
		f.glide=f.glide.lerp(f.speed,blend)
		f.lean=lerpf(f.lean,f.bank,blend)
		f.power=lerpf(f.power,f.effort,blend)
		f.stroke=fposmod(f.stroke+minf(dt,.1)*f.beat_rate,TAU)
		var turn:=0.
		var flat_speed:=f.glide.x*f.glide.x+f.glide.z*f.glide.z
		if flat_speed>.027:
			turn=angle_difference(f.heading,atan2(-f.glide.z,f.glide.x))
		f.angular=lerpf(f.angular,clampf(turn*9.6,-5.3,5.3),turn_blend)
		f.heading=wrapf(f.heading+f.angular*minf(.08,dt),-PI,PI)
		var tilt:=clampf(atan2(f.glide.y,maxf(1.8,sqrt(flat_speed))),-.57,.57)
		if f.kind==BED and is_instance_valid(f.pursuit) and f.pursuit.on_bed>0.:
			tilt=lerpf(tilt,-.41,1.-smoothstep(.6,1.8,f.goal.distance_to(f.pursuit.position)))
		f.pitch=lerpf(f.pitch,tilt,blend*.65)
		if f.model:
			f.model.position=f.position
			f.model.heading=f.heading
			f.model.pitch=f.pitch
			f.model.steering=clampf(turn,-.84,.84)
			f.model.speed=clampf(.08+f.speed.length()*.131,.08,1.)
