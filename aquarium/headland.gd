extends Node3D
# Separate timber from masonry, vegetation and lit windows.
var batches=[[],[],[],[],[],[],[],[],[]]
var style=0
var home=0
var outcrops=[]
var shingle=preload("res://shingle.gd").new()
var rng=RandomNumberGenerator.new()

func piece(p,d,c,turn=Vector3.ZERO,round_shape=false):
	batches[int(round_shape)].append([Transform3D(Basis.from_euler(turn).scaled_local(d),p),Color(c).srgb_to_linear()])

func finish():
	var orb=SphereMesh.new()
	orb.radial_segments=12
	orb.rings=6
	for k in batches.size():
		if batches[k].is_empty(): continue
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=orb if k==1 else BoxMesh.new()
		if k==4:
			var pipe=CylinderMesh.new()
			pipe.radial_segments=20
			pipe.height=1.
			pipe.rings=1
			m.mesh=pipe
		m.instance_count=batches[k].size()
		for i in m.instance_count:
			m.set_instance_transform(i,batches[k][i][0])
			m.set_instance_color(i,batches[k][i][1])
		var node=MultiMeshInstance3D.new()
		node.multimesh=m
		var paint=StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo=true
		paint.roughness=.92
		# Flower petals and stair bolts share one batch spanning the island.
		# They are smaller than the sun's penumbra at gameplay distance.
		if k in [1,2]: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if k==2: paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if k==8:
			paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			paint.albedo_color=Color(1.,1.,1.,.19)
			paint.roughness=.085
			paint.metallic=.24
			node.material_override=paint
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif k>=4:
			var mat=ShaderMaterial.new()
			mat.shader=preload("res://villa_finish.gdshader")
			mat.set_shader_parameter("kind",k-4)
			node.material_override=mat
		elif k==3:
			var oak=ShaderMaterial.new()
			oak.shader=preload("res://boardwalk.gdshader")
			node.material_override=oak
		else:
			node.material_override=paint
		add_child(node)
	batches.clear()

func base(left,right,start,end):
	piece(Vector3((right+left)*.5,-10.,(start+end)*.5),Vector3(right-left,9.4,end-start),"897463")
	piece(Vector3((right+left)*.5,-5.48,(start+end)*.5),Vector3(right-left+.48,.41,end-start+.48),"bfab87")

func fitting(type,p,size,tint,rotation_v=Vector3.ZERO):
	batches[type].append([Transform3D(Basis.from_euler(rotation_v).scaled_local(size),p),Color(tint).srgb_to_linear()])

func lantern(x,z):
	var p=Vector3(x-.91,5.46,z)
	fitting(6,p+Vector3(.39,0,0),Vector3(.24,2.67,.74),"4c4439")
	for s in [-1.,1.]:
		fitting(6,p+Vector3(.012,s*.97,0),Vector3(1.18,.18,1.05),"5b4633")
		fitting(4,p+Vector3(.0,s*.82,0),Vector3(.71,.13,.71),"c5a169")
		for t in [-1.,1.]:
			fitting(4,p+Vector3(.4*t,0,s*.36),Vector3(.055,1.86,.055),"645343")
	fitting(2,p,Vector3(.61,1.55,.62),"ffdfa4")
	var glow=OmniLight3D.new()
	add_child(glow)
	glow.position=p+Vector3.LEFT*.76
	glow.light_color=Color("ffca86")
	glow.omni_range=6.4
	glow.light_energy=1.22
	glow.light_specular=.48

func loggia(x,rise):
	var branches=preload("res://copse.gd").new()
	var random=RandomNumberGenerator.new()
	random.seed=30177
	# Recessed soffit between limestone fascia and the existing glass rail.
	fitting(7,Vector3(x-5.38,9.57+rise,8.),Vector3(.39,.57,20.9),"eadcc6")
	fitting(6,Vector3(x-5.36,9.22+rise,8.),Vector3(.42,.137,20.8),"503c32")
	for side in [-1.,1.]:
		var z=8.+side*10.17
		fitting(7,Vector3(x-2.79,9.57+rise,z),Vector3(4.98,.57,.56),"e1d3bd")
		fitting(6,Vector3(x-2.71,9.21+rise,z),Vector3(5.04,.14,.53),"564237")
		fitting(4,Vector3(x-4.64,9.21+rise,8.+side*9.77),Vector3(.116,.36,.116),"ae8651")
	for j in 29:
		var z=8.+(j-14)*.69
		fitting(6,Vector3(x-2.77,9.5+rise,z),Vector3(5.11,.41,.239),["916a46","bd965e","815931","5d3527","734933","433b39","48382f"][style])
		if j%7==0:
			fitting(4,Vector3(x-3.32,9.272+rise,z),Vector3(.26,.07,.26),"443e39")
			fitting(2,Vector3(x-3.32,9.225+rise,z),Vector3(.16,.03,.16),"ffe0ad")
	# Clusters of three papery bracts gather at the sunlit tips.
	for j in 34:
		var z=-2.14+.61*j
		var t=absf(z-8.)*.097
		var base=Vector3(x-5.29,9.94+rise,z)
		branches.limb(base+Vector3(.54,-.38,0.),base,.081)
		var count=int(2.+pow(t,3.)*random.randf_range(3.,12.))
		for i in count:
			var q=base+Vector3(-.31-.17*sin(i*1.33),.27-.32*i,.26*cos(i*1.12+j))
			if i>0: branches.limb(base+Vector3(-.31-.17*sin((i-1)*1.33),.59-.32*i,.26*cos((i-1)*1.12+j)),q,.054)
			else: branches.limb(base,q,.067)
			branches.cluster(q,Vector3(1.39,1.67,1.45),Color(["506432","475b34","7c8a42"][i%3]),4)
			if random.randf()>.32+.44*t: continue
			for k in 7:
				var bud=q+Vector3(-.33-.13*sin(k),.39*sin(2.4*k),.43*cos(2.4*k))
				var hue=["cf3553","eb5874","cc3159","e86266"][(k+j)%4] if style in [1,3,5] else ["ffe9c7","dac38d","f4e7dd","ead7a4"][(k+j)%4]
				for l in 3:
					var a=l*TAU/3.+k
					piece(bud+Vector3(-.065,sin(a)*.085,cos(a)*.085),Vector3(.087,.145,.27),hue,Vector3(-a,.51,.28),true)
				piece(bud+Vector3.LEFT*.094,Vector3.ONE*.064,"ffe5a5",Vector3.ZERO,true)
	var foliage=ShaderMaterial.new()
	foliage.shader=preload("res://sprigs.gdshader")
	branches.bake(self,foliage,true)

const SILL=-1.88
const HEAD=11.36
static func bay_limits(start,end,main):
	return Vector2(start+4.,end-3.8) if main else Vector2(start+2.6,start+21.4)

func facade(x,start,end,top,doors,door_rise=0.):
	var length=end-start
	var mid=(start+end)*.5
	# Recessed lime render with timber reveals and a continuous copper rain channel.
	var bronze="655344"
	var aperture=bay_limits(16. if doors else start,end,doors)
	var spans=[Vector4(aperture.x,aperture.y,-5.11,SILL),Vector4(aperture.x,aperture.y,HEAD,top),
		Vector4(16.2 if doors else start,aperture.x,-5.11,top),Vector4(aperture.y,end,-5.11,top)]
	if doors: spans.append_array([Vector4(start,-.2,-5.11,top),Vector4(-.2,16.2,8.83+door_rise,top)])
	for bounds in spans:
		var width=bounds.y-bounds.x
		var low=bounds.z
		var center=(bounds.x+bounds.y)*.5
		fitting(5,Vector3(x-.177,(bounds.w+low)*.5,center),Vector3(.103,bounds.w-low,width),"806e5c")
		# Independent dressed stone courses leave a real joint to the backing wall.
		var split_face=style in [0,2,4]
		var rows=ceili((bounds.w-low)/(1.76 if split_face else 3.65))
		var rise=(bounds.w-low)/rows
		for j in rows:
			var cols=maxi(1,roundi(width/5.2)+int(split_face and j%2==1))
			for i in cols:
				var dye=Color(["dfd2bd","f0dfc7","abb7a9","71665e","ad8b71","7c818a","496459"][style]).darkened(.044*sin(i*12.6+j*2.4+center))
				fitting(7,Vector3(x-.251-(.032*sin(3.45*i+j) if split_face else 0.),low+rise*(j+.5),bounds.x+(i+.5)*width/cols),Vector3(.062,rise-.027,width/cols-.032),dye)
		for y in [low+.21,bounds.w-.15]:
			fitting(6,Vector3(x-.26,y,center),Vector3(.21,.19,width),"937454")
	if doors:
		loggia(x,door_rise)
		if home>0:
			# Brise-soleil outside the garden bay, well above the walk.
			var run_length=aperture.y-aperture.x
			var depth=3.6+home*1.18
			var edge=Vector3(x-depth,12.94,(aperture.x+aperture.y)*.5)
			fitting(6,edge,Vector3(.48,.68,run_length),"754b30")
			fitting(2,edge-Vector3.UP*.39,Vector3(.19,.11,run_length),"ffda97")
			for j in ceili(run_length/1.24):
				var z=aperture.x+.62+1.24*j
				fitting(6,Vector3(x-depth*.5,13.52,z),Vector3(depth+.43,.55,.33),"886442")
		for z in [-1.32,17.32]:
			if z<end-.55: lantern(x,z)
		fitting(6,Vector3(x-.76,9.08+door_rise,8.),Vector3(1.52,.28,17.78),"5e4333")
		fitting(2,Vector3(x-1.12,8.934+door_rise,8.),Vector3(.19,.041,16.59),"ffe6b8")
		for z in [-.24,16.24]:
			fitting(6,Vector3(x-.41,1.93+door_rise*.5,z),Vector3(.53,14.+door_rise,.48),"79553e")
			fitting(4,Vector3(x-.69,1.93+door_rise*.5,z),Vector3(.078,14.+door_rise,.078),"d1a268")
	preload("res://sea_house.gd").new().build(self,x,start,end,top,aperture,doors)
	for j in 7:
		var cursor=start
		while cursor<end:
			var w=minf(end-cursor,rng.randf_range(1.5,4.1))
			var lo=cursor
			var hi=cursor+w
			if doors:
				if lo<0.: hi=minf(hi,-.25)
				else: lo=maxf(lo,16.25)
			if hi-lo>.05:
				piece(Vector3(x-.39,-8.9+j*.91,(lo+hi)*.5),Vector3(rng.randf_range(.62,.85),.87,hi-lo-.045),["ae8f73","c8ac87","957d6b","d1b696"][rng.randi_range(0,3)])
			cursor+=w

var nursery_end
var mid_x
var radius
var rear
var sea=false
var pools
const POOLS=[Vector2(-84.,156.),Vector2(-57.,162.),Vector2(-33.,153.)]
func lane(z):
	return -45.-26.*smoothstep(32.,75.,z)+21.*smoothstep(77.,109.,z)-11.*smoothstep(111.,144.,z)
# All stair users share one datum. Each tread owns half a run on either
# side of its centre. Only the camera and pelvis follow the eased grade.
const STEPS=44
const RUN=2.4
const DROP=47.56/STEPS
const START=34.
const END=START+RUN*STEPS
func step_at(z):
	return clampi(floori((z-START)/RUN+.5),0,STEPS)
func level(i):
	return -5.08-DROP*clampi(i,0,STEPS)
func grade(z):
	var t=clampf((z-START)/RUN,0.,STEPS)
	return lerpf(level(floori(t)),level(ceili(t)),t-floor(t))
func dip(x,z):
	var depth=0.
	for center in POOLS:
		var d=(Vector2(x,z)-center)*Vector2(.83,1.)
		depth=maxf(depth,2.35*(1.-smoothstep(4.6,7.4,d.length())))
	return depth
func allowed(p):
	if p.z<33.: return absf(p.x+45.)<4.85
	if p.z<END: return absf(p.x-lane(p.z))<4.35
	var widen=smoothstep(END,147.,p.z)
	return p.z<170. and absf(p.x+61.)<5.3+29.*widen
func floor_height(p):
	return grade(p.z)-.16*smoothstep(END+2.2,END+2.65,p.z)-dip(p.x,p.z)
func ground(p):
	if p.z<START: return "deck"
	if p.z<=END: return "stairs"
	if dip(p.x,p.z)>1.2: return "wade"
	return "grass"

# A ridged field cuts projecting ribs and sediment pockets into the cliff.
# Keep the walking strip, foundations and all tidal depressions on their
# original grade. Plant and rock placement samples this very same surface.
var erosion=FastNoiseLite.new()
func land(x,z):
	var west=1.-smoothstep(-39.,-11.,x)
	var lip=lerpf(rear+9.,39.,west)+4.*sin(x*.14)+2.*sin(x*.33)
	var t=smoothstep(lip,lip+70.+18.*sin(.076*x),z)
	var y=-6.35+(.6*sin(x*.29)+1.6*sin(x*.11+z*.13)+.45*cos(z*.46))*smoothstep(lip-9.,lip+9.,z)
	y+=8.*smoothstep(84.,125.,absf(x-mid_x))*(.67+.32*sin(x*.15+z*.08))
	# Leave room for the sunken koi pond beneath the timber deck.
	y-=6.65*smoothstep(-101.,-96.,x)*(1.-smoothstep(-18.,-11.,x))*(1.-smoothstep(30.,33.,z))
	y=lerpf(-5.14,y,smoothstep(-8.,-1.,z))
	y=lerpf(y,-67.,t)
	var d=absf(x-lane(z))
	var trail=grade(z)-1.57+smoothstep(6.,19.,d)*(2.3*sin(x*.21+z*.08)+2.4*cos(.094*z))
	var beach_y=-52.8-dip(x,z)-15.*smoothstep(170.,189.,z+sin(x*.25)*2.8)
	var stone=.52*sin(x*.91+z*.27)+.38*sin(1.85*z-.52*x)+.64*cos(x*.43+z*.17)
	trail+=stone*smoothstep(6.4,12.,d)
	var path_y=lerpf(trail,beach_y,smoothstep(END-.2,END+1.98,z))
	var width=lerpf(19.,42.,smoothstep(118.,143.,z))
	var strength=(1.-smoothstep(width,width+29.,d))*smoothstep(28.5,30.7,z)
	strength*=1.-smoothstep(-30.,-13.,x)
	y=lerpf(y,path_y,strength)
	var mask=smoothstep(7.,14.,d)*smoothstep(lip-2.,lip+8.,z)*(1.-smoothstep(128.,142.,z))
	if mask>0.:
		var seam=erosion.get_noise_2d(x+.28*z,z*.61)
		var spurs=erosion.get_noise_2d(x*2.1-z*.31,z*1.6)
		var ridge=1.-absf(seam+.23*spurs)
		var band=y*.98+.26*x-.32*z+spurs*.71
		var shelf=sin(band)+.24*sin(2.*band+.5)
		var gully=absf(erosion.get_noise_2d(x*1.67,z+.39*x))
		y+=mask*(8.1*(ridge-.74)+2.1*spurs+.6*shelf+3.5*(gully-.28))
	# Include a full coarse grid cell past the floor before resuming the slope.
	if x>=mid_x and z<30.:
		var edge=maxf(x-nursery_end,z-16.)
		y=minf(y,-6.35+12.*smoothstep(4.,14.,edge))
	return lerpf(y,-66.,smoothstep(radius-46.,radius,absf(x-mid_x)))

func beach():
	erosion.seed=89014
	erosion.frequency=.069
	erosion.fractal_octaves=4
	erosion.fractal_gain=.48
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs=[]
	for i in range(-int(radius/4.),int(radius/4.)):
		var x=mid_x+i*4.
		xs.append(x)
		if x>=-112. and x<=-10.: xs.append_array([x+.5,x+1.,x+1.5,x+2.,x+2.5,x+3.,x+3.5])
		elif x<115.: xs.append_array([x+1.,x+2.,x+3.])
	xs.append(mid_x+radius)
	for j in 361:
		var z=-8.+j*2. if j<22 else (36.+(j-22)*.5 if j<314 else 182.+(j-314))
		for i in xs.size():
			var x=xs[i]
			var y=land(x,z)
			var col=Color("496d39").lerp(Color("a1ae52"),.48+.27*sin(.42*x+z*.31)+.22*cos(z*.28))
			if z>32. and absf(x-lane(z))<25.:
				col=col.lerp(Color("b58352"),.91*(1.-smoothstep(3.,7.,absf(x-lane(z)))))
			var sand=smoothstep(43.,52.,-y)
			col=col.lerp(Color("c6a473").lerp(Color("997052"),smoothstep(53.,56.,-y)),sand)
			if z>142. and x< -12.:
				col=col.darkened(.052*(.5+.5*sin(x*12.+z*8.)))
			st.set_color(col.srgb_to_linear())
			st.add_vertex(Vector3(x,y,z))
			if j*i>0:
				var idx=j*xs.size()+i
				for k in [-xs.size()-1,-xs.size(),0,0,-1,-xs.size()-1]: st.add_index(idx+k)

	st.generate_normals()
	var node=MeshInstance3D.new()
	node.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://strand.gdshader")
	node.material_override=mat
	add_child(node)
	var bush=preload("res://copse.gd").new()
	var herbs=preload("res://garden_detail.gd").new(self)
	for i in 245:
		var x=rng.randf_range(-96.,-24.)
		var z=rng.randf_range(143.,173.)
		var y=land(x,z)
		if y< -53.4: continue
		var r=rng.randf_range(.1,.57)
		shingle.scatter(Vector3(x,y,z),Vector3(r,r*.37,r*.68),["8b7554","ded3bd","73685e","c1ae92"][i%4])
		if i%8==0:
			bush.cluster(Vector3(x,y+.23,z),Vector3(1.54,1.36,1.65),Color("698658"),1)
	for i in 260:
		var x=rng.randf_range(mid_x-radius,mid_x+radius)
		var z=rng.randf_range(1.,145.)
		if x>=mid_x and x<nursery_end+16. and z<32.: continue
		if x> -110. and x<mid_x+84. and z<(35. if x< -18. else rear+3.): continue
		var y=land(x,z)
		if y< -58. or absf(x-lane(z))<14.: continue
		var p=Vector3(x,y,z)
		var cliff=absf(land(x+1.,z)-land(x-1.,z))+absf(land(x,z+1.)-land(x,z-1.))
		if y< -36. or rng.randf()<.22 or cliff>2.6:
			outcrops.append([p,rng.randf_range(2.,6.)])
		else:
			var tree=i%5==0
			bush.plant(p,rng.randf_range(8.,18.) if tree else rng.randf_range(2.,6.),tree,true)
	for i in 110:
		var z=rng.randf_range(36.,140.)
		var side=-1. if i%2 else 1.
		var x=lane(z)+side*rng.randf_range(8.,17.)
		var p=Vector3(x,land(x,z),z)
		var tree=i%17==0 and absf(land(x+.7,z)-land(x-.7,z))<1.4
		var height=rng.randf_range(9.,16.) if tree else rng.randf_range(1.2,4.9)
		# Keep spreading branches out of bends in the walkable corridor.
		var clearance=minf(absf(x-lane(z)),minf(absf(x-lane(z-2.)),absf(x-lane(z+2.))))-5.65
		height=minf(height,maxf(1.15,clearance)*(.99 if not tree else 1.77))
		bush.plant(p-Vector3.UP*.23,height,tree,i%3==0)
		if i%3==0: flowers(herbs,p+Vector3(-side*1.9,0,0),i)
	coastal_scrub(bush)
	var foliage=ShaderMaterial.new()
	foliage.shader=preload("res://sprigs.gdshader")
	bush.bake(self,foliage,true)
	herbs.finish()
	wrack()
	shingle.bake(self)
	shingle=null
	path()

# Build clusters on the contours. A canopy is made of several tinted sprays
# and shares the same multimeshes as the near trees.
func coastal_scrub(bush):
	var dice=RandomNumberGenerator.new()
	dice.seed=8951
	for i in 500:
		var x=dice.randf_range(-110.,18.)
		var z=dice.randf_range(42.,137.)
		var dist=absf(x-lane(z))
		if dist<9. or (x> -15. and z<rear+7.): continue
		var y=land(x,z)
		if y< -54. or y> -6.3: continue
		var dx=land(x+.7,z)-land(x-.7,z)
		var dz=land(x,z+.7)-land(x,z-.7)
		var slope=Vector2(dx,dz).length()*.714
		var fertility=erosion.get_noise_2d(x*.78,z*1.4+412.)
		if slope>1.36 or fertility<-.37:
			if dist>14. and slope<5.:
				var reach=dice.randf_range(1.3,5.7)
				outcrops.append([Vector3(x,y-.19*reach,z),reach])
				# Scrub follows small ledges around the rock shoulders.
				if i%3!=1:
					for k in 5:
						var ledge=Vector2(x,z)+Vector2.from_angle(i*2.4+k*.74)*reach*.68
						var h=land(ledge.x,ledge.y)
						if absf(h-y)>reach*.53:continue
						var scale_b=reach*(.54+.25*cos(i*2.8+k))
						var c=Color("384728").lerp(Color("7f963c"),.46+.38*cos(i+k))
						bush.cluster(Vector3(ledge.x,h+.12*scale_b,ledge.y),Vector3(1.23,.97,1.)*scale_b,c,4+k%2)
			continue
		var base=Color("293f30").lerp(Color("839149"),dice.randf_range(.01,.7))
		var radius_b=dice.randf_range(1.3,3.6)
		if i%9==0 and dist>12. and slope<.5:
			bush.plant(Vector3(x,y-.39,z),dice.randf_range(5.,10.),true,true)
		for j in 6:
			var q=Vector2(x,z)+Vector2.from_angle(j*2.4)*sqrt(j)*radius_b*.64
			var floor_y=land(q.x,q.y)
			if floor_y< -55. or absf(floor_y-y)>3.: continue
			var r=radius_b*dice.randf_range(.71,1.31)
			var p=Vector3(q.x,floor_y,q.y)
			bush.cluster(p+Vector3.UP*r*.115,Vector3(1.3,.86,1.21)*r,base.darkened(.31),5)
			bush.cluster(p+Vector3.UP*r*.32,Vector3(1.13,1.,1.09)*r,base.lerp(Color("a69550"),dice.randf_range(.02,.29)),4)

func wrack():
	var scatter=RandomNumberGenerator.new()
	scatter.seed=8804
	var grass=preload("res://garden_detail.gd").new(self)
	for i in 156:
		var z=scatter.randf_range(39.,141.)
		var x=lane(z)+(1. if i%2 else -1.)*scatter.randf_range(6.4,12.1)
		for k in 5:
			var u=x+scatter.randf_range(-.92,.92)
			var v=z+scatter.randf_range(-.87,.87)
			var root=Vector3(u,land(u,v)-.15,v)
			for j in 9:
				var a=2.4*j+.48*k
				var shoot=Vector3(.34+.55*cos(a),scatter.randf_range(.46,1.39),.54*sin(a))
				grass.blade(root,shoot,.054,Color("455431").lerp(Color("b4ab65"),scatter.randf()),.64)
	for center in POOLS:
		for i in 67:
			var a=i*2.4+scatter.randf_range(-.19,.19)
			var r=scatter.randf_range(5.9,9.2)
			var p=center+Vector2(cos(a)*1.2,sin(a))*r
			for j in 8:
				var q=p+Vector2.from_angle(2.4*j)*scatter.randf_range(.02,.78)
				var pos=Vector3(q.x,land(q.x,q.y),q.y)
				var w=scatter.randf_range(.06,.36)
				shingle.scatter(pos,Vector3(w,.46*w,.77*w),["50443c","ddd2b3","b09775","767066","897368"][j%5])
			if i%4==0 and r>7.2:
				grass.rosette(Vector3(p.x,land(p.x,p.y)-.06,p.y),.74,true)
	grass.finish()

func flowers(herbs,root,index):
	for k in 6:
		var p=root+Vector3(rng.randf_range(-1.,1.),0,rng.randf_range(-1.,1.))
		p.y=land(p.x,p.z)
		var h=rng.randf_range(.74,1.61)
		if absf(p.x-lane(p.z))<5.65: continue
		var wind=Vector3(.18+.12*cos(k),0,.19*sin(index+k))
		var tip=p+Vector3.UP*h+wind
		var prev=p-Vector3.UP*.08
		var green=Color("647441")
		for j in range(1,6):
			var t=j/5.
			var q=p.lerp(tip,t)+wind*.52*sin(t*PI)
			var w=Vector3.RIGHT*(.017-.008*t)
			for axis in [w,w.rotated(Vector3.UP,PI*.5)]:
				herbs.facet(prev-axis,q-axis,q+axis,green,.26)
				herbs.facet(prev-axis,q+axis,prev+axis,green,.26)
			if j<4:
				var d=Vector3(cos(j*2.4+k),.31,sin(j*2.4+k))
				herbs.blade(q,d*h*.32,.079,green.lightened(.058*j),.26)
			prev=q
		herbs.bloom(tip,.151+.04*sin(k*7.3),["fff3d8","eca28b","e7b454"][int(index/3)%3])
		if k%3==0: fronds(herbs,p,index+k)

# Arching fronds with progressively shorter paired leaflets.
func fronds(herbs,base,seed_id):
	for i in 5:
		var angle=i*2.4+seed_id
		var d=Vector3(cos(angle),0,sin(angle))
		var across=d.cross(Vector3.UP)
		var r=1.14+.38*sin(seed_id*4.71+i)
		var p=base-Vector3.UP*.12
		var c=Color("3e622c").lerp(Color("a9bd65"),.46+.31*cos(angle))
		for j in range(1,12):
			var t=j/11.
			var mid=base+(d*(t*.84)+Vector3.UP*(1.97*t-1.57*t*t))*r
			var w=across*r*(.012-.009*t)
			herbs.facet(p-w,mid-w,mid+w,c,.49)
			herbs.facet(p-w,mid+w,p+w,c,.49)
			if j>1:
				for s in [-1.,1.]:
					var shoot=(across*s+d*(.33+t*.41)+Vector3.UP*(.21-.39*t))*(.032+.16*sin(t*PI))*r
					herbs.blade(mid,shoot,.029*r,c.lightened(.17*t),.49)
			p=mid

func board(a,b,y,thick,width,dye):
	# A horizontal parallelogram follows the bend without sloping the tread.
	var x0=lane(a)
	var x1=lane(b)
	var axes=Basis(Vector3.RIGHT*width,Vector3.UP*thick,Vector3(x1-x0,0,b-a))
	var centre=Vector3((x0+x1)*.5,y-thick*.5,(a+b)*.5)
	batches[3].append([Transform3D(axes,centre),Color(dye).srgb_to_linear()])

func path():
	for j in STEPS+1:
		var z=START+j*RUN
		var y=level(j)
		var a=z-.5*RUN if j else 30.4
		var b=z+.5*RUN if j<STEPS else END+2.2
		var width=11.66
		# Recessed kickboard, projecting bullnose, shadow gap and wear strip.
		board(a,b,y-.32,.92,width-.34,"5c412d")
		board(a,b+.099,y,.33,width,["936641","976946","876044","957054","a4764c"][j%5])
		board(b+.098,b+.148,y-.025,.205,width-.024,"b8895d")
		board(b-.29,b-.23,y+.036,.054,width-.17,"604332")
		for side in [-1.,1.]:
			for t in [.22,.81]:
				var at=lerpf(a,b,t)
				piece(Vector3(lane(at)+side*4.96,y+.026,at),Vector3(.128,.035,.128),"493c32",Vector3.ZERO,true)
			var q=Vector3(lane(z)+side*5.79,y,z)
			if j<STEPS:
				var toe=Vector3(lane(z+RUN)+side*5.79,level(j+1),z+RUN)
				var spine=Transform3D(Basis.looking_at(toe-q).scaled_local(Vector3(.47,1.28,q.distance_to(toe)+.23)),(toe+q)*.5-Vector3.UP*.87)
				batches[0].append([spine,Color("68462f").srgb_to_linear()])
			if j%2!=0: continue
			var end_z=z+RUN*2.
			var b2=Vector3(lane(end_z)+side*5.79,level(j+2),end_z)
			piece(q+Vector3.UP*1.32,Vector3(.49,6.,.49),"69412a")
			for level in [.25,.86,3.44,3.98]:
				piece(q+Vector3.UP*level,Vector3(.544,.11,.544),"3a3830")
			if j%6==0:
				batches[2].append([Transform3D(Basis.IDENTITY.scaled(Vector3(.81,1.05,.81)),q+Vector3.UP*4.6),Color("ffdc83").srgb_to_linear()])
				for level in [4.13,4.48,4.84]: piece(q+Vector3.UP*level,Vector3(.92,.065,.92),"674836")
				if (j/6)%2==int(side>0):
					var glow=OmniLight3D.new()
					add_child(glow)
					glow.position=q+Vector3(-side*.71,4.61,0.)
					glow.light_color=Color("ffaf56")
					glow.light_energy=2.3
					glow.omni_range=10.
					glow.distance_fade_enabled=true
					glow.distance_fade_begin=46.
					glow.distance_fade_length=10.
				piece(q+Vector3.UP*5.19,Vector3(1.22,.16,1.22),"674836")
			if j<STEPS:
				var t=Transform3D(Basis.looking_at(b2-q).scaled_local(Vector3(.31,.31,q.distance_to(b2)+.19)),(q+b2)*.5+Vector3.UP*3.75)
				batches[0].append([t,Color("956541").srgb_to_linear()])
				for level in [1.24,2.54]:
					var beam=Transform3D(Basis.looking_at(b2-q).scaled_local(Vector3(.096,.096,q.distance_to(b2))),(q+b2)*.5+Vector3.UP*level)
					batches[0].append([beam,Color("51433b").srgb_to_linear()])

func veranda(_annex):
	var leaves=preload("res://copse.gd").new()
	for side in [-1.,1.]:
		for i in 3:
			var p=Vector3(-45.+side*(10.4+i*9.),-5.04,29.87)
			if i==2: continue
			piece(p+Vector3.UP*.92,Vector3(6.38,2.,1.84),"89472b")
			piece(p+Vector3.UP*1.94,Vector3(6.69,.22,2.06),"dc9860")
			piece(p+Vector3.UP*2.05,Vector3(6.34,.14,1.76),"513827")
			for j in 14:
				piece(p+Vector3(j*.44-2.86,.94,-.95),Vector3(.33,1.62,.11),"bd7945")
				var root=p+Vector3(j*.44-2.86,2.05,-.27)
				var h=1.+.71*sin(j*5.1)
				leaves.cluster(root+Vector3.UP*h*.38,Vector3(1.55,h*1.36,1.66),Color("458648") if j%2 else Color("739e39"),j%4)
				if j%2: continue
				var c=root+Vector3.UP*(h+.62)
				piece((c+root)*.5,Vector3(.052,h+.62,.052),"587935")
				for k in 6:
					var b=k*TAU/6.
					piece(c+Vector3(cos(b),sin(b),0)*.27,Vector3(.53,.28,.17),["fff8db","ff7465","ffc753"][j%3],Vector3(0,0,b),true)
				piece(c-Vector3.BACK*.075,Vector3.ONE*.29,"ffb343",Vector3.ZERO,true)
	var leaves_mat=ShaderMaterial.new()
	leaves_mat.shader=preload("res://sprigs.gdshader")
	leaves.bake(self,leaves_mat)
	if not sea: return
	var sign_pos=Vector3(-52.6,1.4,31.)
	piece(sign_pos-Vector3.UP*3.1,Vector3(.27,6.86,.35),"71432b")
	piece(sign_pos,Vector3(5.1,1.93,.28),"573a2c")
	for side in [-1,1]:
		piece(sign_pos+Vector3.UP*.83*side,Vector3(4.94,.083,.32),"dfb378")
	var plaque=Label3D.new()
	add_child(plaque)
	plaque.position=sign_pos-Vector3.BACK*.18
	plaque.rotation.y=PI
	plaque.font_size=54
	plaque.pixel_size=.016
	plaque.text="潮 池  ↑"
	plaque.modulate=Color("ffedbe")
	plaque.no_depth_test=false

func prepare_sea(extent,back,wing_end):
	nursery_end=wing_end
	rng.seed=631
	sea=true
	rear=back+40.
	mid_x=extent*.5
	radius=ceili(maxf(195.,(extent+22.)*1.7)/4.)*4.
	beach()
	pools=preload("res://tidepool.gd").new()
	add_child(pools)
	pools.prepare(self)

func build(a):
	var dims={"home":int(a.shop.state.home),"city":int(a.shop.state.vista)==1,"style":int(a.shop.state.finish),"ward_center":a.ward_center,"ward_half":a.ward_half,"ward_top":a.ward_top,"back":a.back,
		"right_edge":a.right_edge,"length":a.brood.length,"top":11.+a.gallery.taller,
		"center":a.COURT_CENTER,"half":a.court.DECK*a.UNIT,"lift":a.GATE_RISE}
	await preload("res://scene_work.gd").run(a,architecture.bind(dims))
	if sea: pools.bind_room(a.gallery)

func architecture(a):
	style=a.style
	home=a.home
	rng.seed=631
	var left=a.ward_center-a.ward_half
	rear=a.back+40.
	base(-11.,a.right_edge,-8.,a.back)
	base(a.right_edge,a.right_edge+a.length,-8.,16.)
	base(left,left+2.*a.ward_half,a.back,rear)
	# Perimeter beams stay clear of the actual pond basin.
	for s in [-1,1]:
		var c=a.center
		var half=a.half
		base(c.x-half.x,-11.1,c.z-1.+s*(half.y-1.),c.z+1.+s*(half.y-1.))
		base(c.x-1.+s*(half.x-1.),c.x+1.+s*(half.x-1.),c.z-half.y+2.,c.z+half.y-2.)
	if a.city:
		# Continuous podium below both the terrace and projecting wings.
		var west=a.center.x-a.half.x
		var south=a.center.z-a.half.y
		var north=a.center.z+a.half.y
		for rect in [Rect2(west,south,-11.-west,north-south),Rect2(-11.,-8.,a.right_edge+11.,a.back+8.),Rect2(a.right_edge,-8.,a.length,24.),Rect2(left,a.back,a.ward_half*2.,40.)]:
			var c=rect.get_center()
			piece(Vector3(c.x,-79.,c.y),Vector3(rect.size.x-.05,147.5,rect.size.y-.05),"454d56")
			for j in 18:
				var y=-8.1-j*7.8
				piece(Vector3(c.x,y,c.y),Vector3(rect.size.x+.28,.63,rect.size.y+.28),"747671")
				for side in [-1.,1.]:
					piece(Vector3(c.x,y-3.8,c.y+side*rect.size.y*.5),Vector3(rect.size.x-.34,5.82,.125),"344651")
		for k in ceili((a.back+8.)/6.):
			var z=-5.+6.*k
			piece(Vector3(-11.15,-75.,z),Vector3(.76,138.,.55),"898980")
		piece(Vector3(-11.27,-5.34,(a.back-8.)*.5),Vector3(.84,.48,a.back+8.),"51493c")
	facade(-11.,-8.,a.back,a.top,true,a.lift)
	facade(left,a.back,rear,a.ward_top,false)
	veranda(a)
	finish()
