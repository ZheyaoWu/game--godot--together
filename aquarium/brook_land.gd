extends Node3D

var rng=RandomNumberGenerator.new()
var batches={}
var rocks=[]
var trunks=[]
var sun=DirectionalLight3D.new()
var env=Environment.new()
var stream=ShaderMaterial.new()
var stream_plane=MeshInstance3D.new()
var bed=ShaderMaterial.new()
var submerged=false

var route=""
var reach_id=-1
const Tributary=preload("res://tributary_land.gd")
var local=false
var river=false

const LIMIT=160.
const BANK_LIMIT=27.
var climate=0
var relief=1.
var understory=preload("res://understory.gd").new()
var erosion=FastNoiseLite.new()
var brush="586b32"

func path_x(side,z):
	return side*(23.7+1.24*sin(z*.095+side*2.+climate)+.59*cos(z*.223+side))

func clear_path(x,z):
	var line=path_x(signf(x),z)
	return line+signf(x)*2.25 if absf(x-line)<1.8 else x

const Reach=preload("res://estuary.gd")
func bend(z):
	if reach_id>=0:
		return 3.1*sin(z*Tributary.MEANDER[reach_id]+reach_id)+.88*cos(.238*z+reach_id*.72)
	if absf(z)>106.:
		var bank=signf(z)
		var line=(3.21 if river else 4.85)*sin(z*.093+bank*1.75)+1.2*sin(z*.22)
		return lerpf(bend(bank*106.),line,smoothstep(106.,123.,absf(z)))
	var t=smoothstep(64.,93.,absf(z))
	if t>0.:
		var old=1.68*sin(.074*z) if river else (2.8*sin(z*.216)-.95*cos(z*.32) if local else 2.45*sin(z*.18)+.78*sin(z*.33))
		return lerpf(old,(2.91 if river else 5.4)*sin(z*.151+.44*int(local)),t)
	if river: return 1.68*sin(.074*z)
	if local: return 2.8*sin(z*.216)-.95*cos(z*.32)
	return 2.45*sin(z*.18)+.78*sin(z*.33)

func width(z):
	if reach_id>=0:
		return Tributary.SPAN[reach_id]+1.01*sin(.105*z+reach_id)+.47*sin(z*.28)+1.39*smoothstep(85.,150.,z)
	if absf(z)>106.:
		var w=(13.4 if z>0 else 10.4) if river else ((4.65 if z>0 else 7.95) if local else (8.45 if z>0 else 5.6))
		return lerpf(width(signf(z)*106.),w+1.45*sin(.14*z)+.45*cos(.29*z),smoothstep(106.,124.,absf(z)))
	if absf(z)>70.:
		var waist=smoothstep(70.,86.,absf(z))
		var span=(14.3 if z<0. else 9.1) if river else ((3.25 if local else 8.6) if z<0. else (8.2 if local else 4.))
		return lerpf(width(signf(z)*70.),span+.77*cos(z*.33),waist)
	if river: return 11.6+sin(.12*z)
	var pool=smoothstep(20.,40.,absf(z))*(2.35+1.15*cos(z*.22))
	if local: return pool+4.95+.52*cos(z*.5)+.5*sin(z*.23)
	return pool+5.55+.86*cos(z*.47)+.51*sin(z*.17)

# Coordinates follow the channel towards positive Z. Stones create lee pockets.
var shelters={}
var wakes={}
func bucket(table,p,row):
	var k=floori(p.z/4.)
	if not table.has(k): table[k]=[]
	table[k].append(row)

func direction_at(z):
	return Vector3((bend(z+.25)-bend(z-.25))*2.,0,1).normalized()

func current(p):
	return flow_at(p,width(p.z),bend(p.z),direction_at(p.z))

func flow_at(p,w,cx,tangent):
	var bank=absf(p.x-cx)/w
	if bank>1.04: return Vector3.ZERO
	var pulse=.5+.5*sin(p.z*.31+.6*cos(p.z*.68))
	var speed=(1.02 if local else .73)*(.24+.89*pulse)*(1.-.84*smoothstep(.29,1.,bank))*clampf(5.6/w,.58,1.14)
	if absf(p.z)>70.:
		speed*=lerpf(1.,1.7 if (local and p.z<0.) or (not local and p.z>0.) else .49,smoothstep(70.,87.,absf(p.z)))
	if absf(p.z)>106.:
		speed*=lerpf(1.,clampf((9.4 if river else 6.7)/w,.47,1.64),smoothstep(106.,126.,absf(p.z)))
	var k=floori(p.z/4.)
	for i in [k-1,k]:
		for rock in wakes.get(i,[]):
			var delta=p-rock[0]
			var along=delta.dot(tangent)
			if along<0. or along>rock[1]*3.1: continue
			var side=delta-tangent*along
			if side.length_squared()<rock[1]*rock[1]*1.36:
				speed*=.17+.65*smoothstep(rock[1],3.1*rock[1],along)
	return tangent*speed*(Tributary.FLOW[reach_id] if reach_id>=0 else 1.)

func refuge(p,threat,stone_only):
	var best=INF
	var goal=null
	var k=floori(p.z/4.)
	for i in range(k-2,k+3):
		for pair in shelters.get(i,[]):
			if stone_only and not pair[1]: continue
			var q=pair[0]
			var d=q.distance_to(p)
			if d>6. or q.distance_to(threat)<1.: continue
			var cost=d-.58*q.distance_to(threat)
			if cost<best:
				best=cost
				goal=q
	return goal

func pockets():
	for j in 47:
		var z=-69.+j*3.
		var x=bend(z)+(1. if j%2 else -1.)*width(z)*rand(.21,.36)
		var p=Vector3(x,ground(x,z),z)
		var r=rand(.35,.63)
		stone(x,z,r)
		var q=p+current(p).normalized()*r*1.28
		q.y=ground(q.x,q.z)+.22
		stone(x+r*1.13,z-.24,r*.52)
		plants(q.x+.36,q.z+.17,true)
		bucket(shelters,q,[q,true])

func ground(x,z):
	return bottom_at(x,z,(x-bend(z))/width(z))

func bottom_at(x:float,z:float,offset:float) -> float:
	var core=channel_floor(x,z,offset)
	if absf(offset)<=1.: return core
	var side=signf(x)
	var ax=absf(x)
	# A low ridge between the flood bank and a continuous side trail.
	var u=ax-absf(path_x(side,z))
	var ridge=sin(z*.089+side+climate)+.43*cos(.27*z-.32*ax)
	var arm=sin(.31*ax+.15*z+climate)*sin(.127*z-.49*ax)
	var trail=.48+relief*(1.27+.45*ridge+.31*cos(.18*z+side))
	var outcrop=smoothstep(1.,6.,absf(u))
	var shelf=trail+outcrop*(.21*arm+relief*(.67*arm+.39*ridge))
	var ascent=clampf(core-.64,0.,4.)
	var inner=minf(core,.64+ascent/(1.+.23*ascent))
	var bank=lerpf(inner,maxf(.24,shelf),smoothstep(1.04,1.62,absf(offset))*smoothstep(8.,19.,ax))
	bank=lerpf(bank,trail,smoothstep(-4.,-1.,u)*(1.-smoothstep(1.,6.,u)))
	var folded=sin(.071*z+.096*ax+side)+.43*sin(.29*ax-.22*z)+.18*cos(.73*z+.55*ax)
	var soil=erosion.get_noise_2d(x*5.,z*5.)
	bank+=smoothstep(1.,1.38,absf(offset))*(.046+.41*smoothstep(.67,3.,absf(u)))*soil
	if ax<27.: return bank
	var fold=erosion.get_noise_2d(x*.63,z*.53)
	var cliff=1.-absf(erosion.get_noise_2d(x,z*.83))
	var ridge_height=7.+relief*(9.+5.*folded+13.*fold+5.*cliff*cliff)+3.*ridge
	return bank+smoothstep(27.,78.+11.*fold,ax)*maxf(3.,ridge_height)+smoothstep(28.,48.,ax)*soil*1.8

func channel_floor(x,z,offset):
	var r=absf(offset)
	if reach_id>=0:
		var pool=.5+.5*cos(z*.165+reach_id)
		var channel=-.61-.24*pool-1.83*pow(pool,3.)*(1.-smoothstep(.0,.56,absf(offset-.15*sin(z*.27))))
		var h=maxf(0.,r-1.)*Tributary.SPAN[reach_id]
		var rise=h*Tributary.GRADE[reach_id]*(.74+.26*sin(.23*z+offset))
		if reach_id==4: rise=floor(rise)*.88+.12*rise+smoothstep(.65,.97,rise-floor(rise))*.88
		return lerpf(channel,.12,smoothstep(.44,1.03,r))+rise+.045*sin(x*2.8+z)+.04*cos(z*2.1-x)
	# A thalweg that crosses the channel, leaving a shelf on the inside bend.
	var cut=1.-smoothstep(.05,.62,absf(offset-.25*sin(z*.075)))
	var pool_depth=smoothstep(.13,.98,.5+.5*cos(z*.131+.85))
	var scour=cut*(.39+pool_depth*(3.48 if river else 1.85)+1.29*smoothstep(111.,134.,absf(z)))
	if river:
		var shoal=.63*sin(.097*z+.24*x)+.26*cos(.28*z-.56*x)
		var channel=-3.53-scour+2.33*exp(-pow((z+90.)/10.,2.))+shoal+.11*sin(.46*z+.9*x)
		var shelf=smoothstep(.32,.8,offset)*smoothstep(109.,128.,z)*(1.-smoothstep(142.,159.,z))
		channel=lerpf(channel,-.38+.32*shoal,shelf)
		return lerpf(channel,.36,smoothstep(.48+.075*sin(z*.17+x*.09),1.06,r))+.08*sin(x+z*.41)+maxf(0.,r-1.27)*1.9
	var floor_y=-2.65-scour-.57*sin(z*.32)+.11*sin(x*2.+z*.71)+.13*cos(z*1.7-x)
	if local:
		var pool=pow(.5+.5*cos(z*.41),2.)
		floor_y=-1.44-scour-1.16*pool+.64*smoothstep(73.,87.,-z)-.93*smoothstep(74.,90.,z)+.09*sin(x*3.+z)
		return lerpf(floor_y,.69,smoothstep(.46,1.18,r))+maxf(0.,r-1.14)*(2.6+.77*cos(z*.43))+.056*sin(x*4.-z*2.)
	return lerpf(floor_y,.83,smoothstep(.39,1.29,r))+maxf(0.,r-1.2)*1.8+.07*sin(x*3.+z*2.)

func rand(a,b): return rng.randf_range(a,b)

func piece(kind,p,scale_v,tint,rot=Vector3.ZERO):
	if kind=="boulder" and scale_v.y>1.08 and absf(p.x)<BANK_LIMIT+4. and absf(p.z)<LIMIT+4.:
		if absf(p.x-path_x(signf(p.x),p.z))<scale_v.x+1.5:
			p.x=signf(p.x)*(BANK_LIMIT+scale_v.x+.8)
			p.y=ground(p.x,p.z)-.12
		trunks.append([p,maxf(scale_v.x,scale_v.z)*.93])
	if kind=="boulder" and scale_v.x>.31:
		kind="crag"
		if scale_v.y>1.5:
			# Split slab faces and a skirt of talus at the foot of each exposure.
			if not batches.has(kind): batches[kind]=[]
			for j in 7:
				var a=j*2.4+p.z
				var size=.18+.26*(.5+.5*cos(3.*a))
				var v=scale_v*Vector3(size, size*(.49+.42*sin(a)+.37),size*1.32)
				if absf(p.x)<BANK_LIMIT: v.y=minf(.72,v.y)
				var q=p+Vector3(.83*cos(a)*scale_v.x,0.,.87*sin(a)*scale_v.z)
				q.y=ground(q.x,q.z)-.19*v.y
				if absf(q.x-path_x(signf(q.x),q.z))>v.x+1.:
					batches[kind].append([Transform3D(Basis.from_euler(Vector3(.23,a,.19)).scaled_local(v),q),Color(tint).darkened(.14*sin(a))])
	if kind=="leaf" and scale_v.x>.24 and scale_v.y>.14:
		kind="crown"
	if not batches.has(kind): batches[kind]=[]
	batches[kind].append([Transform3D(Basis.from_euler(rot).scaled_local(scale_v),p),Color(tint)])
	# Break the skyline up without drawing from the world-generation RNG.
	if kind=="crown" and scale_v.x>1. and absf(p.x)<28.:
		for j in 4:
			var a=j*2.4+p.x
			var q=p+Vector3(.81*cos(a),.52*sin(a*2.),.82*sin(a))*scale_v
			if absf(q.x-path_x(signf(q.x),q.z))<scale_v.x+.93 and q.y-scale_v.y<ground(q.x,q.z)+2.05: continue
			var shade=Color(tint).lightened(.09*maxf(0.,sin(a*2.)))
			var tilt=Basis.from_euler(Vector3(.59*cos(a),a,.51*sin(a)))
			batches[kind].append([Transform3D(tilt.scaled_local(scale_v*(.33+.14*cos(a*3.))),q),shade])
			if j%2==1:
				if not batches.has("shoot"): batches.shoot=[]
				batches.shoot.append([Transform3D(tilt.scaled_local(scale_v*.65),q),shade.srgb_to_linear()])

func limb(a,b,r,tint):
	var y=(b-a).normalized()
	var x=y.cross(Vector3.FORWARD if absf(y.z)<.96 else Vector3.RIGHT).normalized()
	piece("stem",(a+b)*.5,Vector3(r,a.distance_to(b),r),tint,Basis(x,y,x.cross(y)).get_euler())

func flush():
	for key in batches:
		var mesh
		if key in ["scree","tuft","herbage","duff","rice"]: mesh=understory.mesh_for(key)
		elif key=="shoot": mesh=preload("res://copse.gd").spray(4)
		elif key=="crown": mesh=flora.crown()
		elif key=="blade": mesh=flora.rosette_blade()
		elif key in ["timber","scar"]: mesh=BoxMesh.new()
		elif key in ["willow","ribbon","whorl","pondweed","sedge"]:
			mesh=flora.mesh_for(key)
		elif key=="stem" or key=="fir":
			mesh=CylinderMesh.new()
			mesh.top_radius=.72 if key=="stem" else 0.
			mesh.bottom_radius=1.
			mesh.height=1.
			mesh.radial_segments=8
			mesh.rings=1
		else:
			mesh=SphereMesh.new()
			mesh.radius=1.
			mesh.height=2.
			mesh.radial_segments=29 if key=="crag" else 9 if key=="boulder" else 6
			mesh.rings=18 if key=="crag" else 4 if key=="boulder" else 3
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.roughness=.94
		if mesh is PrimitiveMesh: mesh.material=mat
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.use_custom_data=key in ["petal","blade","shoot"]
		mm.mesh=mesh
		mm.instance_count=batches[key].size()
		for j in mm.instance_count:
			var pair=batches[key][j]
			mm.set_instance_transform(j,pair[0])
			if key=="shoot": mm.set_instance_custom_data(j,pair[1])
			else: mm.set_instance_color(j,pair[1])
			if key in ["petal","blade"] and pair[0].origin.y<0.:
				var v=current(pair[0].origin)
				mm.set_instance_custom_data(j,Color(v.x,v.z,1.,0.))
		var patch=MultiMeshInstance3D.new()
		patch.multimesh=mm
		if key in ["scree","tuft","herbage","duff","rice"]:
			patch.visibility_range_end=32. if key in ["scree","duff"] else 47.
			patch.visibility_range_end_margin=4.
			patch.material_override=ShaderMaterial.new()
			patch.material_override.shader=preload("res://understory.gdshader")
			patch.material_override.set_shader_parameter("mineral",key=="scree")
			patch.material_override.set_shader_parameter("fallen",key=="duff")
			if key=="duff": patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key=="shoot":
			patch.visibility_range_end=43.
			patch.visibility_range_end_margin=4.
			patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			patch.material_override=ShaderMaterial.new()
			patch.material_override.shader=preload("res://sprigs.gdshader")
		if key=="crown":
			patch.material_override=ShaderMaterial.new()
			patch.material_override.shader=preload("res://river_crown.gdshader")
		if key in ["scar","crag","boulder","stem","leaf","fir","litter","bamboo"]:
			patch.material_override=ShaderMaterial.new()
			patch.material_override.shader=preload("res://bank_surface.gdshader")
			patch.material_override.set_shader_parameter("surface",0 if key in ["boulder","crag"] else 1 if key=="stem" else 3 if key=="scar" else 2)
		if key in ["willow","ribbon","whorl","pondweed","sedge"]:
			patch.visibility_range_end=69. if key=="willow" else 42.
			patch.visibility_range_end_margin=4.
			patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key!="willow" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if key in ["petal","blade"]:
			patch.visibility_range_end=47.
			patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			patch.material_override=ShaderMaterial.new()
			patch.material_override.shader=preload("res://stream_leaves.gdshader")
		add_child(patch)
	batches.clear()

func tree_at(x,z):
	x=clear_path(x,z)
	var base=Vector3(x,ground(x,z)-.32,z)
	var h=rand(5.,15.)
	var r=h*rand(.018,.04)
	if absf(x-path_x(signf(x),z))<6.8:
		h=maxf(h,ground(path_x(signf(x),z),z)-base.y+9.1)
	var wood=["795037","513d39","674332","956844"][rng.randi()%4]
	var top=base+Vector3(rand(-.85,.85),h,rand(-.75,.75))
	var kink=Vector3(sin(x+z),0.,cos(z*1.41))*.78
	var fork=base.lerp(top,.41)+kink*.46
	var elbow=base.lerp(top,.76)-kink*.34
	limb(base,fork+Vector3.UP*.045,r,wood)
	limb(fork-Vector3.UP*.055,elbow+Vector3.UP*.045,r*.73,wood)
	limb(elbow-Vector3.UP*.05,top,r*.53,wood)
	if absf(x)<BANK_LIMIT+1.: trunks.append([base,r])
	if not local and absf(x)<19. and cos(z*3.71)>.22: Reach.fringe(self,base,top,r)
	for j in 4:
		var root=base+Vector3.FORWARD.rotated(Vector3.UP,j*1.57+rand(0.,.6))*r*3.
		root.y=ground(root.x,root.z)-.16
		limb(base+Vector3.UP*r*2.32,root,r*.39,wood)
	if rng.randf()<.34 and local:
		for j in 4:
			var size=h*(.197-.032*j)
			piece("crown",base.lerp(top,.48+j*.145),Vector3(size,h*.184,size),["235949","2f7354","46855a","79a957"][j])
	else:
		for j in 6:
			var axis=Vector3.FORWARD.rotated(Vector3.UP,j*2.4+x)
			var tip=base.lerp(top,rand(.66,.99))+axis*rand(.55,2.6)
			var junction=fork.lerp(elbow,.097*j)
			var crook=junction.lerp(tip,.56)+axis*.34
			limb(junction,crook,r*.43,wood)
			limb(crook,tip,r*.29,wood)
			var offshoot=crook+axis.rotated(Vector3.UP,1.13)*1.31+Vector3.UP*.93
			limb(crook,offshoot,r*.16,wood)
			if j%2==0:
				piece("crown",offshoot,Vector3(.95,.76,.89),Color(brush).darkened(.25),Vector3(.2,x,.16))
			var s=minf(h*.32,rand(1.9,3.6))
			piece("leaf",tip,Vector3(s,s*.63,s*.93),["52733e","365937","96a14a","60783f","809342"][rng.randi()%5],Vector3(.1,j,.14))

func stone(x,z,size):
	var p=Vector3(x,ground(x,z),z)
	var c=["756e62","b5a788","768788","665d54","a19580"][rng.randi()%5]
	piece("boulder",p,Vector3(size,size*.71,size*.91),c,Vector3(.18,x,.2))
	if size>.32:
		rocks.append([p,size])
		bucket(wakes,p,[p,size])

func plants(x,z,deep):
	var p=Vector3(x,ground(x,z)-.035,z)
	if deep and p.y<-.46: bucket(shelters,p,[p+Vector3.UP*.29,false])
	var h=rand(.19,.66) if not deep else rand(.35,1.1)
	for j in 7:
		var angle=j*2.4
		var col=["578931","a4bf49","629c40","8fb14b"][rng.randi()%4] if not deep else ["2d916c","6cbd58","49a964","9ec94f"][rng.randi()%4]
		var length_v=h*rand(.65,1.22)
		var lean=rand(.04,.61)
		piece("blade",p,Vector3(h*.065,length_v,length_v),col,Vector3(-lean,angle+.18*sin(x+j),.11*cos(z+j)))
	if not deep and rng.randf()<.22:
		var bud=p+Vector3.UP*h
		limb(p,bud,.013,"708e3c")
		var tint=["fff9cb","ffad54","ffa5aa"][rng.randi()%3]
		for j in 5: piece("petal",bud+Vector3.FORWARD.rotated(Vector3.UP,j*1.257)*.067,Vector3(.049,.032,.066),tint,Vector3(0,j*1.257,0))
		piece("petal",bud+Vector3.UP*.035,Vector3.ONE*.044,"ffb635")

func terrain():
	erosion.seed=4714+climate*119
	erosion.frequency=.078
	erosion.fractal_octaves=5
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const W=197
	var span=LIMIT+30.
	understory.stride=W
	understory.half_rows=int(span*2.)
	for iz in int(span*4.)+1:
		var z=iz*.5-span
		var cx=bend(z)
		var width_here=width(z)
		for ix in W:
			# Maintain the half-metre grid in the water and use a coarser outer bank.
			var dx=ix-98.
			var x=dx*.5+signf(dx)*maxf(0.,absf(dx)-58.)*.32+signf(dx)*pow(maxf(0.,absf(dx)-70.),2.)*.095
			var y=bottom_at(x,z,(x-cx)/width_here)
			understory.heights.append(y)
			st.set_uv(Vector2(x-path_x(signf(x),z),absf((x-cx)/width_here)))
			st.add_vertex(Vector3(x,y,z))
			if ix and iz:
				var i=iz*W+ix
				for index in [i-W-1,i-W,i,i-W-1,i,i-1]: st.add_index(index)
	st.generate_normals()
	var land=MeshInstance3D.new()
	land.mesh=st.commit()
	bed.shader=preload("res://gravel.gdshader")
	bed.set_shader_parameter("silt",river)
	bed.set_shader_parameter("herb",Color(brush))
	land.material_override=bed
	add_child(land)
	var plane=stream_plane
	plane.mesh=PlaneMesh.new()
	plane.mesh.size=Vector2(42,span*2.)
	plane.mesh.subdivide_width=63
	plane.mesh.subdivide_depth=int(span*3.)
	stream.shader=preload("res://brook.gdshader")
	stream.set_shader_parameter("mountain",local)
	stream.set_shader_parameter("yellow",river)
	stream.render_priority=25
	plane.material_override=stream
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)

func build(cam):
	reach_id=preload("res://watersheds.gd").SITES.keys().find(route)
	climate=reach_id if reach_id>=0 else (7 if river else 8 if local else 9)
	relief=[1.28,2.35,.52,.76,1.19,1.75,.23,.57,2.45,1.05][climate]
	brush=["627d39","436940","99864b","649247","aea344","326044","61733d","a18b49","536937","657e36"][climate]
	if reach_id>=0:
		rng.seed=8103+reach_id*107
		terrain()
		Tributary.dress(self,reach_id)
		finish_scene(cam)
		var tint=Color(preload("res://watersheds.gd").SITES[route][7]).srgb_to_linear()
		stream.set_shader_parameter("watershed_tint",Vector3(tint.r,tint.g,tint.b))
		sun.rotation_degrees=Vector3([-38,-58,-46,-57,-28,-54,-23][reach_id],-29,0)
		env.sky.sky_material.sky_horizon_color=Color(["ffeac3","b2d9cf","ccebf9","aceaea","ffce92","b9dfcf","ffc386"][reach_id])
		if reach_id in [4,6]: sun.light_color=Color("ffd193")
		return
	rng.seed=90013 if local else 74138
	terrain()
	if river:
		floodplain()
	else: creek_banks()
	for direction in [-1.,1.]:
		outlying(direction)
		flush()
		Reach.extend(self,direction)
		flush()
	finish_scene(cam)

# Separate, short batches keep the far bend outside the camera frustum.
func outlying(direction):
	rng.seed=5237+int(direction)*119+57*int(local)+17*int(river)
	for j in 108:
		var z=direction*rand(71.,119.)
		var side=-1 if j%2 else 1
		var w=width(z)
		var x=clear_path(bend(z)+side*(w+rand(2.,16.)),z)
		var foot=Vector3(x,ground(x,z)-.15,z)
		if river:
			if j%13==0: flora.willow(self,foot,side)
			if j%3==0: Reach.poplar(self,foot)
		elif local and direction<0.:
			var h=rand(4.,14.)
			piece("boulder",foot,Vector3(rand(1.,2.6),h,rand(2.,4.)),["758478","55665c","928877"][j%3],Vector3(.03,z,.07*side))
			piece("leaf",foot+Vector3.UP*h*.95,Vector3(1.85,1.43,2.),"586f35")
		else: tree_at(x,z)
		var sx=bend(z)+side*w*rand(.72,1.07)
		if local and j%3==0: stone(sx,z,rand(.12,1.05) if direction<0 else rand(.13,.43))
		if not local and not river and direction<0 and j%4==0:
			var root=Vector3(sx,ground(sx,z),z)
			var top=root+Vector3(.6*side,2.9,0)
			limb(root,top,.17,"523324")
			for i in 5:
				limb(top,root+Vector3(rand(-1.,1.),0,rand(-1.,1.)),.084,"705040")
			piece("leaf",top+Vector3.UP*2.,Vector3(2.4,2.85,2.4),"376133")
		for n in 5:
			var p=sx+rand(-.74,.74)
			plants(p,z+n*.19,ground(p,z)<-.39)
		if j%36==35: flush()
	if river and direction>0.:
		# Old timber fishing wharf on the lee bank.
		for i in 12:
			var z=91.+i*.46
			var x=bend(91.)-width(91.)
			for side in [-1.,1.]:
				var p=Vector3(x+side*1.34,.81,z)
				if i%3==0: limb(p-Vector3.UP*3.,p+Vector3.UP*.43,.12,"614831")
			for k in 3:
				var a=Vector3(x-1.6,.78,z+.148*k)
				limb(a,a+Vector3.RIGHT*3.2,.103,"936b43")
	if local and direction>0.:
		for i in 28:
			var z=rand(82.,98.)
			var x=bend(z)+width(z)*1.09
			var p=Vector3(x,ground(x,z),z)
			limb(p,p+Vector3(.32,rand(4.,7.),.27),.07,"719040")
			piece("leaf",p+Vector3(.32,4.85,.27),Vector3(.73,.46,.78),"689239")

func creek_banks():
	if local: gorge()
	for j in (188 if local else 460):
		var z=rand(-44.,44.)
		var x=bend(z)+(-1 if j%2 else 1)*rand(width(z)*(1.9 if local else 1.3),34.)
		tree_at(x,z)
	for j in (4750 if local else 3600):
		var z=rand(-33.,33.)
		var x=bend(z)+rand(-6.5,6.5)
		var r=rand(.035,.23)
		if j%9==0:
			x=bend(z)+(-1 if j%2 else 1)*width(z)*rand(.73,1.22)
			r=rand(.25,1.12)
		stone(x,z,r)
	# Broken silhouettes of saplings and fern fronds along the fringe.
	for j in 520:
		var z=rand(-32.,32.)
		var x=bend(z)+(-1 if j%2 else 1)*width(z)*rand(1.13,2.26)
		var p=Vector3(x,ground(x,z)-.06,z)
		var h=rand(.38,1.56)
		for k in 3:
			var tip=p+Vector3(rand(-.55,.55),h*rand(.46,1.),rand(-.46,.46))
			var col=["448340","6ca339","b9c547","236346"][rng.randi()%4]
			limb(p,tip,.028,"524832")
			for n in 3:
				piece("leaf",tip+Vector3(rand(-.25,.25),rand(-.19,.2),rand(-.26,.26)),Vector3(.35,.21,.42),col,Vector3(.4,x+n,.34))
	for j in 86:
		var z=rand(-29.,29.)
		var x=bend(z)+(-1 if j%2 else 1)*width(z)*rand(.91,1.27)
		var p=Vector3(x,ground(x,z),z)
		for k in 6:
			var angle=k*1.047+j
			var axis=Vector3.FORWARD.rotated(Vector3.UP,angle)
			var h=rand(.41,.94)
			for n in 6:
				var t=(n+1)*.16
				var center=p+axis*t*h+Vector3.UP*h*sin(t*2.4)*.72
				piece("petal",center,Vector3(.19*(1.-t*.68),.035,.11)*h,"92b932" if n>3 else "569332",Vector3(.6-t,angle,0))
	for j in (490 if local else 1960):
		var z=rand(-33.,33.)
		var x=bend(z)+(-1 if j%2 else 1)*width(z)*rand(.52,1.94)
		var h=ground(x,z)
		if h<-.5 or h>.1: plants(x,z,h<0)
	for z in ([-20.,2.] if local else [-20.,-9.,2.,14.,23.]):
		var side=1 if z<0 or z==14 else -1
		var a=Vector3(bend(z)+side*width(z),.24,z)
		var b=Vector3(bend(z+2.)+side*2.2,-1.7,z+2.)
		limb(a,b,.27,"63402d")
		for j in 7:
			var root=a.lerp(b,j*.13)
			var end=root+Vector3(-side*rand(.28,1.),rand(-.54,.46),rand(-1.3,1.3))
			limb(root,end,.084,"805137")
			limb(end,end+Vector3(-side*.44,.17,-.27),.034,"99623b")
	for j in (45 if local else 840):
		var z=rand(-30.,30.)
		var x=bend(z)+rand(-.84,.84)*width(z)
		var slope=Vector3(ground(x-.05,z)-ground(x+.05,z),.1,ground(x,z-.05)-ground(x,z+.05)).normalized()
		var turn=Basis(Quaternion(Vector3.UP,slope))*Basis(Vector3.UP,rand(0.,TAU))
		piece("litter",Vector3(x,ground(x,z)+.018,z),Vector3(.061,.012,rand(.104,.185)),["7c4121","a8682a","613e27","b88441"][j%4],turn.get_euler())
	pockets()
	flush()
	# Keep the first reach and its seeds stable. Batch additional bends separately.
	for bank in [-1.,1.]:
		headland(bank)
		flush()
		for section in 3:
			reach(bank,section)
			flush()

func terraces():
	# Independent seed keeps catches, river obstacles and shoals stable.
	rng.seed=28017+climate*91
	for sector in range(-7,7):
		for side in [-1.,1.]:
			for j in 44:
				var z=sector*24.+rand(0.,24.)
				var x=path_x(side,z)+side*rand(-5.,6.)
				if j%6==0:
					tree_at(side*rand(29.,45.),z)
				if absf(x-path_x(side,z))<.87: continue
				var height=rand(.19,.71)
				var col=Color(brush).lightened(rand(0.,.16))
				for i in 6:
					var a=x+rand(-.48,.48)
					var b=z+rand(-.42,.42)
					var size=height*rand(.47,1.32)
					piece("sedge",Vector3(a,ground(a,b)-.035,b),Vector3.ONE*size,col,Vector3(.06,a,.07))
				if j%4==1:
					var size=rand(.15,.42)
					piece("boulder",Vector3(x,ground(x,z)-.09,z),Vector3(size,.68*size,.79*size),"918671",Vector3(.12,z,.16))
			# Lower, wind-pruned trees behind the first row break up the far ridge.
			for j in 57:
				var z=sector*24.+rand(0.,24.)
				var x=side*rand(35.,98.)
				var s=rand(1.35,4.1)
				piece("leaf",Vector3(x,ground(x,z),z),Vector3(s,s*rand(.94,1.83),s),Color(brush).darkened(rand(.18,.49)),Vector3(.12,x,.12))
		flush()

func finish_scene(cam):
	terraces()
	understory.dress(self)
	# Sample the same flow as swimmers, after all upstream stones are in place.
	var plane=stream_plane
	var a=plane.mesh.get_mesh_arrays()
	var motion=PackedVector2Array()
	var shore=PackedFloat32Array()
	var row_z=INF
	var cx
	var w
	var tangent
	for point in a[Mesh.ARRAY_VERTEX]:
		if row_z!=point.z:
			row_z=point.z
			cx=bend(row_z)
			w=width(row_z)
			tangent=direction_at(row_z)
		var v=flow_at(point,w,cx,tangent)
		motion.append(Vector2(v.x,v.z))
		shore.append(bottom_at(point.x,point.z,(point.x-cx)/w))
	a[Mesh.ARRAY_TEX_UV2]=motion
	a[Mesh.ARRAY_CUSTOM0]=shore
	var water_mesh=ArrayMesh.new()
	water_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_R_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	plane.mesh=water_mesh
	add_child(sun)
	sun.rotation_degrees=Vector3(-49,-38,0)
	sun.light_color=Color("fff0c1")
	sun.light_energy=1.10
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=53.
	sun.light_angular_distance=.62
	sun.shadow_normal_bias=.74
	sun.directional_shadow_blend_splits=true
	env.ssao_enabled=true
	env.ssao_radius=.87
	env.ssao_intensity=1.47
	env.ssao_detail=.52
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("6383ae" if river else "4aabd5")
	sky.sky_horizon_color=Color("ffca8c" if river else "ffebc2")
	env.sky.sky_material=sky
	if river:
		var sunset=ShaderMaterial.new()
		sunset.shader=preload("res://golden_hour.gdshader")
		env.sky.sky_material=sunset
		sun.rotation_degrees=Vector3(-24,-29,0)
		sun.light_color=Color("ffddb0")
		sun.directional_shadow_max_distance=58.
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=.76 if river else .83
	env.adjustment_enabled=true
	env.adjustment_contrast=1.035
	env.adjustment_saturation=.93
	env.fog_light_energy=.62
	env.fog_enabled=true
	env.fog_sun_scatter=.21
	env.fog_sky_affect=.08
	cam.environment=env
	light(false)

func light(wet):
	submerged=wet
	water_light(1. if wet else 0.,1.,.013)

func water_light(mix_water,power,density):
	var hue=Color("ab8855" if river else "438f91" if local else "509791")
	if reach_id>=0: hue=Color(preload("res://watersheds.gd").SITES[route][7])
	env.ambient_light_color=Color("d5eafa").lerp(Color("ffe5bc" if river else "cefff4"),mix_water)
	env.ambient_light_energy=lerpf(.43,.68*power,mix_water)
	env.fog_light_color=Color("ffd9a9" if river else "c1d7dc").lerp(hue,mix_water)
	env.fog_density=lerpf(.79*(Tributary.HAZE[reach_id] if reach_id>=0 else (.009 if river else .013)),density,mix_water)
	if reach_id in [4,6]: env.fog_light_color=Color("f6c291").lerp(hue,mix_water)
	env.fog_sky_affect=lerpf(.08,.74,mix_water)
	sun.light_energy=1.1*lerpf(1.,power,mix_water)

func gorge():
	# A high ridge beyond the bends, split granite and bamboo above the waterline.
	for side in [-1,1]:
		for j in 19:
			var z=rand(-46.,46.)
			piece("boulder",Vector3(side*rand(43.,55.),5,z),Vector3(9,rand(11.,24.),8),"507e72",Vector3(.07,z,.18))
		for j in 56:
			var z=rand(-34.,34.)
			var x=bend(z)+side*width(z)*rand(1.26,1.93)
			if side<0 and absf(z-16.)<4.: continue
			var base=Vector3(x,ground(x,z)-.48,z)
			var w=rand(.54,2.45)
			piece("boulder",base,Vector3(w,rand(.9,3.45),w*.8),["667478","807f72","738281"][j%3],Vector3(.15,j,.18*side))
			if j%2: continue
			for k in 4:
				var foot=base+Vector3(rand(-.75,.75),0,rand(-.72,.72))
				var top=foot+Vector3(rand(-1.,1.),rand(5.,10.),rand(-1.,1.))
				limb(foot,top,.067,"5b8544")
				for level in range(2,10):
					var p=foot.lerp(top,level*.1)
					limb(p,p+Vector3.UP*.055,.083,"a2af56")
					if level<5: continue
					var q=p+Vector3.FORWARD.rotated(Vector3.UP,level*2.4+k)*.91+Vector3.UP*.39
					limb(p,q,.023,"688242")
					for l in 7:
						piece("bamboo",q.lerp(p,l*.084),Vector3(.069,.034,.51),["97bd43","539044","366f48"][l%3],Vector3(.38,l*2.4+level,.03))
	for j in 76:
		var z=rand(-31.,31.)
		var x=bend(z)+width(z)*(1 if j%2 else -1)*rand(.84,1.08)
		if absf(z-16.)>2.: stone(x,z,rand(.44,1.26))

func reach(bank,section):
	var start=31.+section*20.
	for j in (56 if local else 93):
		var z=bank*rand(start,start+21.)
		var side=1. if j%2 else -1.
		var x=bend(z)+side*rand(width(z)*1.18,30.)
		tree_at(x,z)
	for j in 560:
		var z=bank*rand(start-1.,start+20.)
		var side=1. if j%2 else -1.
		var x=bend(z)+width(z)*side*rand(.06,1.23)
		stone(x,z,rand(.04,.23))
		if j%6==0:
			stone(bend(z)+side*width(z)*rand(.74,1.11),z,rand(.34,1.18))
		if j%3==0:
			var edge=bend(z)+side*width(z)*rand(.52,1.38)
			plants(edge,z,ground(edge,z)<-.3)
	for j in 13:
		var z=bank*rand(start,start+20.)
		var side=1. if j%2 else -1.
		var x=bend(z)+side*width(z)*rand(1.03,1.31)
		var foot=Vector3(x,ground(x,z)-.1,z)
		if local:
			# Granite outcrops and staggered bamboo sprays.
			piece("boulder",foot,Vector3(1.4,rand(.8,3.),1.28),"69787a",Vector3(.2,z,.3))
			for stem in 3:
				var a=foot+Vector3(rand(-.45,.45),0.,rand(-.45,.45))
				var b=a+Vector3(rand(-1.,1.),rand(4.,9.),rand(-.82,.82))
				limb(a,b,.055,"55703b")
				for k in range(4,10):
					var p=a.lerp(b,k*.1)
					limb(p,p+Vector3.UP*.043,.072,"a3bc64")
					var q=p+Vector3.FORWARD.rotated(Vector3.UP,k*2.4+stem)*.82+Vector3.UP*.24
					limb(p,q,.021,"779345")
					for n in 6:
						piece("bamboo",q.lerp(p,.11*n),Vector3(.071,.032,.43),["a0bf5b","60974b","428055"][n%3],Vector3(.23,n*2.41+k,.08))
		else:
			# Roots overhang the tea-coloured shallows.
			var crown=foot+Vector3.UP*rand(.58,1.65)
			var top=crown+Vector3(-side*rand(.38,1.6),rand(4.,8.),rand(-1.,1.))
			limb(foot,crown,.34,"60412b")
			limb(crown,top,.27,"74523a")
			for n in 4:
				var end=top+Vector3(rand(-2.,2.),rand(-.47,1.4),rand(-1.8,1.8))
				limb(top-Vector3.UP*1.4,end,.081,"603a26")
				piece("leaf",end,Vector3(2.4,1.56,2.6),["397648","558742","608b3a","397957"][n])
			for k in 7:
				var elbow=crown+Vector3(-side*rand(.45,2.),-.32,rand(-2.,2.))
				var tip=elbow+Vector3(-side*rand(.42,1.6),0.,rand(-.43,.43))
				tip.y=ground(tip.x,tip.z)-.07
				limb(crown,elbow,.116,"684532")
				limb(elbow,tip,.074,"80553a")
				limb(elbow,tip+Vector3(.38,0,.53),.041,"936846")
	# Patches of small rock gardens and arching fronds at the waterline.
	for j in 26:
		var z=bank*rand(start,start+20.)
		var x=bend(z)+width(z)*(1 if j%2 else -1)*rand(.91,1.13)
		var p=Vector3(x,ground(x,z),z)
		var h=rand(.38,.98)
		for k in 6:
			var angle=k*1.047+j
			var axis=Vector3.FORWARD.rotated(Vector3.UP,angle)
			var prev=p
			for n in 5:
				var t=(n+1)*.19
				var center=p+axis*t*h+Vector3.UP*pow(sin(2.39*t),.8)*h*.65
				limb(prev,center,.009,"78933c")
				prev=center
				for sign_side in [-1,1]:
					piece("petal",center+axis.rotated(Vector3.UP,sign_side*1.29)*.079*h,Vector3(.155*(1.-t*.54),.02,.06)*h,"99b953" if n>2 else "438248",Vector3(.58-t,angle+.42*sign_side,.24*sign_side))

# Back the last bend with wooded slopes, without a visible cut in the river.
func headland(bank):
	for j in 28:
		var x=rand(-34.,34.)
		var z=bank*rand(179.,186.)
		var high=rand(4.,11.) if local else rand(1.8,5.)
		piece("boulder",Vector3(x,0.,z),Vector3(rand(5.,12.),high,rand(5.,10.)),"587767" if local else "446a46",Vector3(.19,rand(-.5,.5),.14))
		tree_at(x,z)
	# A weathered tree spans one pool. Exposed branches carry moss and ferns.
	var z=bank*57.
	var a=Vector3(bend(z)-width(z)*1.22,1.3,z)
	var b=Vector3(bend(z+3.)+width(z+3.)*1.18,1.14,z+3.)
	var last=a
	for j in 16:
		var t=(j+1)/16.
		var end=a.lerp(b,t)+Vector3(0.,.84*sin(PI*t),1.15*sin(t*TAU))
		limb(last,end,.39-.18*t,"674735")
		last=end
	for j in 23:
		var t=j/22.
		var p=a.lerp(b,t)+Vector3(0.,.84*sin(PI*t),1.15*sin(t*TAU))
		piece("leaf",p+Vector3.UP*.28,Vector3(rand(.31,.77),.1,.21),"69833a",Vector3(.07,.14,.06))
		if j%4!=0: continue
		var tip=p+Vector3(rand(-1.,1.),rand(.35,1.2),rand(-1.4,1.4))
		limb(p,tip,.093,"674932")
		for side in [-1.,1.]:
			var q=tip+Vector3(.38*side,.32,rand(-.54,.54))
			limb(tip,q,.042,"816040")
			for k in 5:
				piece("petal",q+Vector3.RIGHT.rotated(Vector3.UP,k*1.26)*.15,Vector3(.18,.043,.084),"81aa43",Vector3(.21,k*1.26,.3))
	# Floating rosettes leave the fast central channel clear.
	if not local:
		for j in 44:
			var rz=bank*rand(40.,47.)
			var rx=bend(rz)+width(rz)*rand(.55,.8)
			var center=Vector3(rx,.022,rz)
			if ground(rx,rz)>-.14: continue
			for k in 7:
				var yaw=k*.898+j
				var d=Vector3.RIGHT.rotated(Vector3.UP,yaw)
				piece("petal",center+d*.103,Vector3(.123,.016,.068),["668448","699754","89a947"][k%3],Vector3(0,yaw,.05))
			if j%8==0:
				for k in 8:
					var yaw=k*.785
					piece("petal",center+Vector3.UP*.067+Vector3.RIGHT.rotated(Vector3.UP,yaw)*.058,Vector3(.078,.022,.034),"fff2dc",Vector3(0,yaw,.54))
				piece("petal",center+Vector3.UP*.088,Vector3.ONE*.04,"efbc4e")

var flora=preload("res://alluvial.gd").new()

func floodplain():
	# Leave a continuous towpath between the water and the willow line.
	for side in [-1.,1.]:
		for i in 14:
			var z=i*11.45-74.+rand(-3.,3.)
			var x=clear_path(bend(z)+side*rand(15.8,19.6),z)
			if side<0 and absf(z-16.)<4.: continue
			var p=Vector3(x,ground(x,z),z)
			if i%3==0: Reach.poplar(self,p)
			else: flora.willow(self,p,side)
			if i%5==4: flush()
		for i in 126:
			var z=rand(-76,76)
			var x=bend(z)+side*width(z)*rand(.91,1.01)
			if side<0 and sin(z*.38)<.54: continue
			for j in 11:
				var a=x+rand(-.43,.43)
				var b=z+rand(-.58,.58)
				var p=Vector3(a,ground(a,b),b)
				var tip=p+Vector3(.14,rand(.65,1.52),.05)
				limb(p,tip,.014,"727131")
				piece("leaf",tip,Vector3(.061,.24,.069),["f5d894","e8b16a"][j%2],Vector3(.2,0,-.46))
		for i in 740:
			var z=rand(-74,74)
			var x=bend(z)+side*rand(4.,13.)
			stone(x,z,rand(.04,.24))
			if i%8==0 and ground(x,z)>-.35: plants(x,z,false)
		flora.bank(self,side)
		flush()
	Reach.valley(self)
	for i in 4:
		var p=Vector3(32.+2.*sin(i),0.,-25.-11.*i)
		p.y=ground(p.x,p.z)-.2
		var hub=p+Vector3(0,9.,0)
		limb(p,hub,.24,"fff6df")
		for k in 3:
			var a=TAU*k/3.+i
			limb(hub,hub+Vector3(0,cos(a),sin(a))*3.65,.114,"fff5d3")
	# A truss bridge frames the upstream bend, clear of the towpath.
	for z in [-58.,-55.]:
		for x in [-20.,-15.,15.,20.]:
			trunks.append([Vector3(x,0,z),.45])
			limb(Vector3(x,-2,z),Vector3(x,6,z),.43,"846553")
		for i in 16:
			var p=Vector3(i*2.5-20,6,z)
			var b=p+Vector3.RIGHT*2.5
			limb(p,b,.17,"623f37")
			var a=p+Vector3.UP*(1.+3.*sin(PI*i/16.))
			var c=b+Vector3.UP*(1.+3.*sin(PI*(i+1)/16.))
			limb(a,c,.113,"b34d29")
			limb(p,a,.063,"d58952")
			limb(p,c,.076,"aa522f")
			limb(p,p+Vector3(0,0,1.5 if z< -57. else -1.5),.16,"785345")
	var site=Vector3(32,ground(32.,27.)+.4,27)
	for i in 5:
		var p=site+Vector3.UP*1.64*i
		var w=2.2-.22*i
		piece("stem",p,Vector3(w,1.6,w),"ad5330")
		piece("stem",p+Vector3.UP*.47,Vector3(w+.22,.22,w+.22),"ffbf65")
		piece("fir",p+Vector3.UP*1.24,Vector3(w+1.,1.33,w+1.),"364245")
	limb(site+Vector3.UP*8.,site+Vector3.UP*10.,.11,"bd8133")
	flush()
