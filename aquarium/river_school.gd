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
	var heading=0.
	var pitch=0.
	var phase:float
	var route:float
	var response:float
	var habits=[]
	var pace:float
	var comfort=1.
	var slot=-1

var members=[]
var obstacles=[]
var batches=[]
var accumulator=0.
var initialized=false
var clock=0.
var hash_shift=0.

func setup(owner_tank):
	var shop=owner_tank.shop
	var count={}
	var lod={}
	for e in shop.state.river.owned:
		var f=Swimmer.new()
		f.id=int(e.id)
		f.tag_number=int(e.uid)
		f.phase=fposmod(f.tag_number*2.399963,TAU)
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
		for row in lod[form]:
			var f=row[0]
			var e=row[1]
			var coat=e.get("colors",shop.STOCK[f.id].slice(4))
			var stripe=Color(coat[0]).srgb_to_linear()
			var fin=Color(coat[1]).srgb_to_linear()
			if e.female and f.id<16: stripe=stripe.lerp(Color(.42,.39,.31),.74)
			m.set_instance_color(f.slot,stripe)
			m.set_instance_custom_data(f.slot,Color(fin.r,fin.g,fin.b,float(f.id)+f.phase*.14))
			if form==0:
				var spec=Models.SHAPE.get(shop.STOCK[f.id][0])
				if spec: f.scale.y*=clampf(spec[1]/.20,.58,2.55)
		var node=MultiMeshInstance3D.new()
		node.multimesh=m
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		owner_tank.add_child(node)
		batches.append([node,lod[form]])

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
				st.set_uv(Vector2(p.x,0.))
				st.add_vertex(Vector3(p.x,p.y*cos(a),p.y*.58*sin(a)))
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

func bed(items):
	obstacles.clear()
	for item in items:
		var k=int(item[0])
		var h=[21.,2.8,3.,11.8,4.,5.,13.][k]*item[3]+2.2
		var reach=[3.83,2.27,1.35,1.38,1.4,1.41,2.75][k]*item[3]
		obstacles.append(Vector4(item[1],item[2],h,reach))

func route(f:Swimmer)->Vector3:
	var a=f.route+clock*f.pace
	var wave=clock*.78+f.phase
	var off=f.offset
	var bend=1.-f.response*.64
	# Use the same species-specific excursion and turning data as the small tanks.
	var q=a+off.x*.074+.13*sin(wave*.61)*bend
	if f.habits:
		var forage=pow(maxf(0.,cos(clock*TAU/f.habits[0]+f.phase)),6.)
		q-=f.habits[2]*f.pace*(off.x+5.5)
		off.y-=forage*f.habits[1]*3.1
		off.z+=forage*cos(f.phase)*1.6
	var x=11.72*sin(q)+1.3*sin(q*2.+f.route)
	var z=2.74+3.88*cos(q)+off.z+.5*cos(wave*.7)
	var y=13.+3.9*sin(q*1.91+f.route)+off.y+.61*sin(wave)*bend
	match f.kind:
		SHOAL:
			if members.size()>44:
				y=13.+4.71*sin(q*2.+.54)+off.y+.35*sin(wave)*bend
				z=2.56+4.13*cos(q)+off.z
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

func simulate(food,water,initial):
	var bins={}
	hash_shift=fposmod(hash_shift+.618,1.)
	for f in members:
		f.separation=Vector3.ZERO
		var point=f.goal
		var key=Vector3i((point/2.3+Vector3.ONE*hash_shift).floor())
		if not initial:
			if not bins.has(key): bins[key]=[]
			for other in bins[key]:
				var v=point-other.goal
				var d=v.length_squared()
				var span=.68*(f.scale.x+other.scale.x)
				if d>.00001 and d<span*span:
					var push=v*(span/sqrt(d)-1.)*1.56
					f.separation+=push
					other.separation-=push
			bins[key].append(f)
	for f in members:
		var p=route(f)
		var feeding=not food.is_empty() and (f.kind!=BED or food[0].position.y<8.)
		if feeding:
			var bit=food[f.tag_number%food.size()]
			p=bit.position-Vector3.UP*.2
			if f.goal.distance_to(p)<maxf(.72,f.scale.x*.75):
				food.erase(bit)
				bit.queue_free()
				if f.model: f.model.chewing=.23
		var margin=1.18*f.scale.x
		# Steer on approach as well as checking the target across a root.
		for block in obstacles:
			if minf(p.y,f.goal.y)>block.z+margin: continue
			var d=Vector2(p.x-block.x,p.z-block.y)
			var gap=block.w+margin
			if not initial and f.goal.y<block.z+margin:
				var away=Vector2(f.goal.x-block.x,f.goal.z-block.y)
				if away.length_squared()<gap*gap:
					var steer=away.normalized()
					var sidestep=steer.orthogonal()
					if sidestep.dot(d)<0.: sidestep=-sidestep
					var push=(steer*1.5+sidestep)*(gap-away.length())*5.
					f.separation+=Vector3(push.x,0.,push.y)
			if p.y>block.z+margin or d.length_squared()>=gap*gap: continue
			var up=block.z+margin-p.y
			if up<gap-d.length() and block.z<water-margin*2.: p.y+=up
			else:
				d=d.normalized()*gap if d.length_squared()>.00001 else Vector2(0.,gap)
				p.x=block.x+d.x
				p.z=block.y+d.y
		var bound=Vector3(17.-margin,water-.7*f.scale.y,11.-margin)
		var low=Vector3(-bound.x,1.91+.68*f.scale.y,-bound.z)
		p=p.clamp(low,bound)
		if initial:
			f.goal=p
			f.position=p
			f.heading=0. if cos(f.route)>0. else PI
			continue
		var cap=(7.4 if feeding else 2.85+f.pace*13.)*f.comfort
		var desired=((p-f.goal)*2.95+f.separation).limit_length(cap)
		f.speed=f.speed.lerp(desired,.32)
		f.goal=(f.goal+f.speed*STEP).clamp(low,bound)

func advance(dt,food,water,focus):
	if not initialized:
		simulate(food,water,true)
		initialized=true
	accumulator+=minf(.1,dt)
	while accumulator>=STEP:
		accumulator-=STEP
		clock+=STEP
		simulate(food,water,false)
	var blend=1.-exp(-dt*21.)
	for f in members:
		f.position=f.position.lerp(f.goal,blend)
		var turn=0.
		if f.speed.length_squared()>.022:
			turn=angle_difference(f.heading,atan2(-f.speed.z,f.speed.x))
			f.heading+=clampf(turn,-4.8*dt,4.8*dt)
		f.pitch=lerpf(f.pitch,clampf(f.speed.y*.136,-.58,.58),blend*.65)
		if f.model:
			f.model.position=f.position
			f.model.heading=f.heading
			f.model.pitch=f.pitch
			f.model.steering=clampf(turn,-.84,.84)
			f.model.speed=clampf(.08+f.speed.length()*.131,.08,1.)
	for batch in batches:
		# The follow lens uses a shallow focus group of detailed models only.
		# Keep simulating all swimmers, ready to resume the full view instantly.
		batch[0].visible=focus==null
		if focus: continue
		var m=batch[0].multimesh
		for pair in batch[1]:
			var f=pair[0]
			var basis=Basis.from_euler(Vector3(0.,f.heading,f.pitch)).scaled_local(f.scale)
			m.set_instance_transform(f.slot,Transform3D(basis,f.position))
