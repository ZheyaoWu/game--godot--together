extends Node3D
const TYPES=["老树根","溪石","水榕","苦草","铁皇冠","红草","枝桠","青峰","苔丘","圆叶毯","牛毛毡","绿宫廷","榕林","横卧沉木","青龙石","玄武片岩","黄蜡石","雪脉山岩","叠岸台岩","黄龙石","火山岩"]
const COST=[135,18,42,32,40,48,63,83,49,38,33,30,198,115,72,53,45,78,58,69,49]
const CROWNS={0:true,6:false,7:7,8:8,12:12,13:13}
const RADIUS=[4.4,2.8,2.,1.52,1.6,1.74,3.6,3.56,3.2,2.31,2.,1.7,4.21,3.34,2.82,2.74,2.52,2.91,3.39,2.61,2.67]
const CAP=72
const SAND=1.74
const WATER=26.56
const SEED=14527
const OLD_RIVER=[
	[0,-9.,-2.6,1.,0.],[6,11.,-4.,.88,165.],
	[1,-13.,2.,1.21,62.],[1,-8.,2.,.91,-14.],[1,12.,1.,1.13,34.],
	[1,8.,-5.,.85,72.],[1,5.,-6.6,.58,17.],[1,-3.,-4.,.72,47.],
	[2,-11.,4.6,.96,0.],[2,-5.,2.,.78,18.],[2,10.,3.2,1.06,19.],
	[3,-12.,-6.,1.,2.],[3,13.,-6.,1.12,3.],[3,-4.,-7.,.63,21.],
	[4,6.,-4.,.83,18.],[4,13.,3.5,.85,65.],[4,-13.,-1.,1.26,63.],
	[5,-7.,-6.1,1.14,27.],[5,10.,-2.6,.73,47.],[2,-14.1,-6.,.8,155.],
	[3,1.,-8.,.91,-23.],[4,-7.,5.,.76,66.],[2,.8,-3.,.71,93.],
	[1,2.,-4.,.81,18.],[2,5.,-3.,.83,-19.],[4,12.2,6.,.66,21.]]
# The unmodified old preset could also be saved with bounds applied.
static func original_bed(items):
	if items.size()!=OLD_RIVER.size(): return false
	var fitted={2:-12.521562,12:12.343037,16:-11.457089,17:-4.717622,19:-13.382493,20:-6.765853}
	for j in items.size():
		if items[j].size()!=5: return false
		for k in 5:
			var v=float(items[j][k])
			if absf(v-OLD_RIVER[j][k])<.00001: continue
			if k!=(2 if j in [17,20] else 1) or not fitted.has(j) or absf(v-fitted[j])>.00001: return false
	return true

# Two asymmetric root islands. The pale diagonal from front-centre through
# the saddle is kept open both for benthic fish and for the low camera.
const RIVER=[
	[0,-7.7,-2.55,1.,0.],[6,10.9,-3.6,.91,178.],
	[1,-11.67,1.16,1.38,24.],[1,-7.8,2.24,1.04,77.],[1,-3.8,.12,.79,28.],
	[1,-5.5,4.7,.52,47.],[1,11.2,1.38,1.26,12.],[1,7.75,-1.,.84,79.],
	[1,6.32,1.6,.48,23.],[1,1.38,-5.26,.63,0.],[1,-11.,6.5,.62,68.],
	[3,-12.,-5.48,1.29,0.],[3,-8.45,-6.7,.96,0.],[3,-3.,-7.22,.76,8.],
	[3,2.28,-7.86,.56,13.],[3,8.1,-6.58,.9,0.],[3,12.4,-5.84,1.18,0.],
	[4,-12.7,-2.38,1.19,1.],[4,-5.3,-4.9,.94,39.],[4,-3.6,2.34,.67,101.],
	[4,4.6,-3.95,.83,28.],[4,13.,-.54,1.05,0.],[4,11.74,4.65,.71,67.],
	[5,-9.,-.12,1.08,34.],[5,9.3,.36,1.,119.],[5,6.55,-2.9,.64,38.],
	[2,-12.8,4.9,1.05,0.],[2,-8.4,5.,.88,42.],[2,-5.85,6.33,.54,95.],
	[2,-1.69,-1.53,.56,67.],[2,.6,-4.,.76,4.],[2,5.36,1.51,.57,92.],
	[2,8.64,3.28,.87,19.],[2,13.3,5.83,.68,69.]]
var mats=[]
var shingle:ShaderMaterial
var noise_map:ImageTexture
var volume
var canopy=Node3D.new()
var wash
var water_top
var garden=Node3D.new()
var forms={}
var rng=RandomNumberGenerator.new()
var vertices=0

func box(parent,pos,dims,hue,lit=false):
	var node=MeshInstance3D.new()
	var mesh=BoxMesh.new()
	mesh.size=dims
	node.mesh=mesh
	node.position=pos
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(hue)
	mat.roughness=.32
	if lit:
		mat.emission_enabled=true
		mat.emission=Color(hue)
		mat.emission_energy_multiplier=1.56
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

# Bake on a detached bank. Only meshes and collision data cross back to
# the scene thread, after the worker joins. Never read the live save here.
# Generate the first seamless field on the bed worker. NoiseTexture2D's
# deferred initial bake would otherwise land on the scene thread at arrival.
static func water_field():
	var noise=FastNoiseLite.new()
	noise.seed=SEED
	noise.frequency=.023
	noise.fractal_octaves=5
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	var pixels=noise.get_seamless_image(512,512)
	pixels.generate_mipmaps()
	return pixels

static func bake_bed(items,cache):
	cache.field=water_field()
	var bank=new()
	for item in items:
		var k=int(item[0])
		bank.prepare_form(k)
		if k>=14 and item.size()>5: bank.quarried(k,int(item[5]))
	cache.gravel=bank.make_gravel()
	cache.forms=bank.forms
	cache.foliage=bank.foliage
	cache.spines=bank.spines
	cache.stones=bank.stone_meshes
	bank.garden.free()
	bank.canopy.free()
	bank.free()

var gravel_cache=[]

func adopt_bed(cache):
	noise_map=ImageTexture.create_from_image(cache.field)
	gravel_cache=cache.gravel
	forms=cache.forms
	foliage=cache.foliage
	spines=cache.spines
	stone_meshes=cache.stones

func scaffold(center,ceiling):
	add_child(garden)
	add_child(canopy)
	if not noise_map: noise_map=ImageTexture.create_from_image(water_field())
	for i in 5:
		var m=ShaderMaterial.new()
		m.shader=preload("res://river_bed.gdshader")
		m.set_shader_parameter("field",noise_map)
		m.set_shader_parameter("center",center)
		m.set_shader_parameter("kind",i)
		mats.append(m)
	wash=MeshInstance3D.new()
	var pool=PlaneMesh.new()
	pool.size=Vector2(52.,40.)
	wash.mesh=pool
	wash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wash.position.y=.025
	wash.material_override=ShaderMaterial.new()
	wash.material_override.shader=preload("res://river_wash.gdshader")
	wash.material_override.set_shader_parameter("field",noise_map)
	add_child(wash)
	# Stepped stone toe, recessed light slot and black compression frame.
	for row in [[.18,35.,.36,23.,"252220"],[.42,34.46,.18,22.46,"ffcd84"],[.78,35.32,.61,23.32,"25231f"],[1.087,35.34,.044,23.34,"b99865"],[1.13,34.74,.17,22.74,"191e20"],[1.26,34.34,.14,22.34,"9bb9ac"]]:
		box(self,Vector3.UP*row[0],Vector3(row[1],row[2],row[3]),row[4],row[0]==.42 or row[0]==1.087)
	var sand=box(self,Vector3.UP*1.47,Vector3(33.98,.54,21.98),"dad2be")
	sand.mesh.subdivide_width=84
	sand.mesh.subdivide_depth=54
	sand.extra_cull_margin=2.
	sand.material_override=mats[0]
	shingle=mats[1].duplicate()
	shingle.set_shader_parameter("shingle",true)
	for side in [-1.,1.]:
		for z in [-1.,1.]:
			box(self,Vector3(side*17.,14.02,z*11.),Vector3(.095,25.62,.095),"234749")
			box(self,Vector3(side*17.048,14.02,z*11.049),Vector3(.031,25.62,.031),"95d8ce",true)
		box(self,Vector3(side*17.,26.997,0),Vector3(.149,.065,22.14),"ffe8b2",true)
		box(self,Vector3(0,26.997,side*11.),Vector3(34.,.065,.149),"ffe8b2",true)
		box(self,Vector3(side*17.,26.85,0),Vector3(.13,.21,22.14),"294343")
		box(self,Vector3(0,26.85,side*11.),Vector3(34.,.21,.13),"294343")
		box(canopy,Vector3(0.,ceiling-.46,side*7.),Vector3(35.,.86,1.05),"553a2a")
		for x in [-14.,14.]:
			box(canopy,Vector3(x,(30.3+ceiling)*.5,side*7.),Vector3(.087,ceiling-30.3,.087),"231a18")
	for z in [-7.,0.,7.]:
		box(canopy,Vector3(0,29.8,z),Vector3(31.,.67,1.3),"302722")
		box(canopy,Vector3(0,29.44,z),Vector3(30.4,.11,.97),"dcffff",true)
	for x in [-14.,14.]:
		box(canopy,Vector3(x,30.26,0),Vector3(.4,.32,16.),"302722")
	# Three suspended bars leave the surface visible from the landing.
	volume=box(self,Vector3.UP*13.91,Vector3(34.,25.3,22.),"ffffff")
	water_top=MeshInstance3D.new()
	var mesh=PlaneMesh.new()
	mesh.size=Vector2(34.,22.)
	mesh.subdivide_width=128
	mesh.subdivide_depth=84
	water_top.mesh=mesh
	water_top.position.y=WATER
	water_top.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_top)
	for part in [volume,water_top]:
		var m=ShaderMaterial.new()
		m.shader=preload("res://river_water.gdshader")
		m.set_shader_parameter("field",noise_map)
		m.set_shader_parameter("ripple",part==water_top)
		m.render_priority=3 if part==volume else 4
		part.material_override=m
	# A second, inverted face catches light when looking up through the tank.
	var underside=water_top.duplicate()
	underside.rotation.x=PI
	water_top.add_child(underside)
	underside.position=Vector3.ZERO
	gravel()

# Keep cold-start cost independent of the size of the palette.
const QUARRY=[4.8,4.3,4.4,4.7,4.,4.45,4.51]
var stone_meshes={}
func quarried(k,variant):
	var key=Vector2i(k,variant)
	if not stone_meshes.has(key):
		var slab=preload("res://rock_form.gd").new()
		stone_meshes[key]=slab.rock(k-13,variant,SEED+337*k+variant*43,QUARRY[k-14])
	return stone_meshes[key]

var foliage={}
func prepare_form(k):
	if forms.has(k): return
	rng.seed=SEED+37*k
	forms[k]=quarried(k,0) if k>=14 else make_form(k)
	if CROWNS.has(k):
		rng.seed=SEED+93+k
		foliage[k]=epiphytes(CROWNS[k])

func gravel():
	if not gravel_cache: gravel_cache=make_gravel()
	mats[0].set_shader_parameter("contact_map",ImageTexture.create_from_image(gravel_cache[0]))
	for mm in [gravel_cache[1],gravel_cache[2]]:
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=shingle
		node.extra_cull_margin=2.
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	gravel_cache.clear()

func make_gravel():
	var result=[]
	# Loose washes leave the channel open, with fine scree caught in
	# pockets around larger cobbles. Footprints move with the same bed.
	rng.seed=SEED
	var contact=Image.create(510,330,true,Image.FORMAT_L8)
	result.append(contact)
	var anchors=[]
	for large in [true,false]:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		var pebble=SphereMesh.new()
		pebble.radial_segments=12 if large else 6
		pebble.rings=6 if large else 2
		mm.mesh=pebble
		mm.instance_count=136 if large else 4180
		for j in mm.instance_count:
			var pt=Vector2(rng.randf_range(-16.25,16.25),rng.randf_range(-10.32,10.32))
			if not large and j%4!=0:
				var nest=anchors[j%anchors.size()]
				var spread=nest.z*.48+pow(rng.randf(),1.73)*1.88
				pt=Vector2(nest.x,nest.y)+Vector2.from_angle(rng.randf()*TAU)*spread
				pt.x=clampf(pt.x,-16.79,16.79)
				pt.y=clampf(pt.y,-10.79,10.79)
			var side=smoothstep(.83,9.,absf(pt.x+sin(pt.y*.34)*3.))
			var w=(.32+1.04*pow(rng.randf(),1.64))*(.23+side*.73) if large else (.044+.318*pow(rng.randf(),2.4))*(.58+.5*side)
			if large: anchors.append(Vector3(pt.x,pt.y,w))
			var orient=Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis(Vector3.RIGHT,rng.randf_range(-.38,.38))
			var scale_v=Vector3(w,w*rng.randf_range(.29,.7),w*rng.randf_range(.51,.94))
			mm.set_instance_transform(j,Transform3D(orient.scaled_local(scale_v),Vector3(pt.x,SAND-.024*w,pt.y)))
			mm.set_instance_color(j,Color(["88715b","b39874","ecdbbc","756652","45403c","aa9077","6b6356","cfbfa9"][rng.randi()%8]).srgb_to_linear())
			var pixel=(pt+Vector2(17,11))*15.
			var radius=maxf(.94,w*10.1)
			var a=Vector2i((pixel-Vector2.ONE*radius).floor()).max(Vector2i.ZERO)
			var b=Vector2i((pixel+Vector2.ONE*radius).ceil()).min(contact.get_size())
			for y in range(a.y,b.y):
				for x in range(a.x,b.x):
					var d=Vector2(x+.5,y+.5).distance_squared_to(pixel)/(radius*radius)
					var ao=(1.-smoothstep(.04,1.,d))*minf(1.,w*8.)
					if ao>contact.get_pixel(x,y).r: contact.set_pixel(x,y,Color(ao,0,0))
		result.append(mm)
	contact.generate_mipmaps()
	return result

func surface():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func quad(st,index,stride):
	for k in [0,1,stride,stride,1,stride+1]: st.add_index(index+k)

# Sweep a fluted cross section along a hand-placed spine. The frame is
# parallel transported, so grain follows bends without flipping at a fork.
var spines={13:[],true:[],false:[],12:[]}
var pockets={13:[],true:[],false:[],7:[],8:[],12:[]}
# A break runs across bundles of fibres. The rim and inner heart have
# independent vertices so a smooth side normal never rounds the fracture.
func fracture(st,rim,p,dir,r,phase):
	var start=vertices
	var sides=rim.size()-1
	var across=dir.cross(Vector3.UP if absf(dir.y)<.86 else Vector3.FORWARD).normalized()
	var down=dir.cross(across)
	for j in 9:
		var t=[1.,.965,.91,.82,.67,.51,.37,.19,.04][j]
		for k in sides+1:
			var a=TAU*k/sides
			var delta=(rim[k]-p)*t
			var u=Vector2(delta.dot(across),delta.dot(down))/r
			var split=u.y+.29*u.x+.045*sin(7.*u.x+phase)
			var step_v=sin(split*9.+phase)+.34*sin(split*18.+phase)
			var core=smoothstep(0.,.32,1.-t)
			var shear=.106*step_v+.083*signf(step_v)+.05*sin(a*13.+j)
			var hollow=.32*exp(-9.*absf(split-.16))+.22*exp(-8.*absf(split+.39))
			var depth=(.3+shear+hollow)*core
			var tip=p+delta-dir*r*depth
			var grain=Color("39241c").lerp(Color("805a40"),clampf(.48+.22*t+shear-hollow,0.,1.))
			st.set_color(grain.srgb_to_linear())
			st.set_uv(u)
			st.set_uv2(Vector2(1.,phase))
			st.add_vertex(tip)
			if k<sides and j<8: quad(st,vertices,sides+1)
			vertices+=1
	st.set_color(Color("211714").srgb_to_linear())
	st.set_uv(Vector2.ZERO)
	st.add_vertex(p-dir*r*(.32+.15*sin(phase)))
	for k in sides:
		for i in [vertices,start+8*(sides+1)+k,start+8*(sides+1)+k+1]: st.add_index(i)
	vertices+=1

func timber(st,path,old,patches=[],split=false):
	var rings=[]
	var girth=path[0][3]
	var count=16 if girth>1.5 else 8 if girth>.6 else 5
	var sides=80 if girth>1.5 else 48 if girth>.78 else 26 if girth>.27 else 10
	var phase=rng.randf()*TAU
	var tip=path[-1]
	var broken=split or (tip[1]>.22 and girth>.2)
	var shear=[]
	for k in sides+1:
		var a=TAU*k/sides
		var step1=.173*signf(cos(a*2.+phase))+.12*signf(sin(a*7.-phase))
		var split_line=pow(.5+.5*cos(a+phase),26.)+.7*pow(.5+.5*sin(2.*a-phase),15.)
		shear.append(.49*sin(a+phase)+step1-.74*split_line+.131*sin(a*13.+phase))
	for i in path.size()-1:
		var knots=[]
		for j in range(i-1,i+3):
			var d=path[clampi(j,0,path.size()-1)]
			knots.append(Vector4(d[0],d[1],d[2],d[3]))
		for j in count:
			var t=float(j)/count
			rings.append(knots[1].cubic_interpolate(knots[2],knots[0],knots[3],t))
	rings.append(Vector4(tip[0],tip[1],tip[2],tip[3]))
	var side=Vector3.FORWARD
	var along=0.
	var last=Vector3.ZERO
	var start=vertices
	var prev=Vector3(0,-100,0)
	var end=Vector3(tip[0],tip[1],tip[2])
	var rim=[]
	for j in rings.size():
		var v=rings[j]
		var p=Vector3(v.x,v.y,v.z)
		var vel=rings[mini(j+1,rings.size()-1)]-rings[maxi(0,j-1)]
		var dir=Vector3(vel.x,vel.y,vel.z).normalized()
		if absf(dir.dot(side))>.986: side=Vector3.RIGHT if absf(dir.x)<.85 else Vector3.UP
		side=side.slide(dir).normalized()
		var cross=dir.cross(side)
		if j: along+=p.distance_to(last)
		last=p
		if girth>.6 and v.w>=.4 and p.y>1.21 and p.distance_squared_to(prev)>pow(maxf(.65,v.w),2.):
			spines[old].append(v)
			prev=p
		var at=float(j)/count
		var best=-INF
		var seat=p
		var normal=Vector3.ZERO
		var lit=(Vector3.UP+Vector3.BACK*(.46+.29*sin(along))).normalized()
		var twist=phase+.039*along+.16*sin(.48*along+phase)
		var fade=exp(-p.distance_to(end)/maxf(.09,tip[3]*1.88)) if broken else 0.
		for k in sides+1:
			var u=float(k)/sides
			var a=TAU*u
			var angle=a+twist
			var arm=side*cos(angle)+cross*sin(angle)*(.79+.11*sin(.42*along+phase))
			var w=a+.07*sin(along*.63+phase)+.027*cos(along*1.9+a*4.)
			var ravine=pow(.5+.5*cos(w*3.+phase),8.)*(.48+.46*sin(.32*along+phase))
			var cleft=pow(.5+.5*cos(w*7.+2.1*sin(3.*w)+phase),12.)
			var lobes=.148*sin(2.*a+along*.21)+.105*cos(5.*w+.37*sin(along))+.04*sin(12.*w+along)
			var fibre=.032*sin(17.*w+phase)+.022*cos(27.*a+along*.9)
			var pocket=pow(.5+.5*cos(w+phase+.11*sin(along*.7)),51.)
			var scar=pocket*smoothstep(.17,.81,.5+.5*sin(along*.73+phase))
			var cut=pow(.5+.5*cos(2.*w-phase),34.)*(.4+.34*sin(along*.98+phase))
			var damage=clampf(.51*scar+.35*cut,0.,.52)
			var r=maxf(.008,v.w)*(1.+lobes-.38*ravine-.16*cleft+fibre+.032*sin(along*3.+phase))
			r*=1.-damage
			var point=p+arm*r+dir*shear[k]*fade*tip[3]*.88
			if j==rings.size()-1: rim.append(point)
			var score=arm.dot(lit)+.21*lobes
			if score>best:
				best=score
				seat=point
				normal=arm.normalized()
			var wear=clampf(.33+.19*sin(2.*a+.27*along)+.16*cos(a*4.-.4*along)+lobes,0.,1.)
			var color=Color("35201a").lerp(Color("926744"),wear).srgb_to_linear()
			var top=arm.dot(Vector3.UP)
			var cushion=smoothstep(.39,.87,top)*smoothstep(.03,.52,sin(along*1.45+phase)+.22*cos(3.*a))
			if girth<.52: cushion=0.
			color=color.darkened(clampf(.67*ravine+.48*cleft+1.22*damage,0.,.87))
			color.a=cushion
			st.set_color(color)
			st.set_uv(Vector2(u,along*.078))
			st.set_uv2(Vector2(0.,phase))
			st.add_vertex(point)
			vertices+=1
			if j<rings.size()-1 and k<sides: quad(st,start+j*(sides+1)+k,sides+1)
		for patch in patches:
			if j==roundi(count*patch):
				pockets[old].append([seat,normal,dir,clampf(v.w,.31,1.32)])
		if girth>.78 and j%2==1 and normal.y>.38 and sin(along*1.45+phase)>.04 and v.w>.61 and p.y>1.:
			pockets[old].append([seat,normal,dir,minf(1.,v.w*.92),true])
		if j==rings.size()-1 and broken: fracture(st,rim,end,dir,tip[3],phase)

func tree(st,old):
	pockets[old].clear()
	spines[old].clear()
	if old:
		timber(st,[[0,-.7,0,3.67],[-.56,2.7,.3,3.04],[.68,5.77,0,2.42],[3.04,9.23,.46,1.96],[3.7,12.28,.18,1.72],[3.42,15.25,-.52,1.58],[4.21,18.42,.04,1.27],[5.78,21.3,-.6,.94]],true,[1.5,2.,3.,3.375,4.625,5.875],true)
		timber(st,[[.2,4.,.05,1.92],[2.65,6.57,.81,1.66],[5.89,7.94,1.18,1.44],[9.85,8.56,.61,1.22],[12.55,10.07,.08,.96],[14.48,11.35,.22,.71]],true,[1.5,2.,2.375,2.875,3.25,4.])
		timber(st,[[6.48,7.91,1.11,.69],[8.02,8.97,1.07,.56],[9.58,10.5,.74,.41]],true,[1.125])
		timber(st,[[3.55,12.5,0,1.22],[5.57,14.62,.1,.91],[8.17,15.71,.57,.67],[9.04,16.29,.43,.53]],true,[1.125,1.625,2.],true)
		timber(st,[[3.52,15.14,-.4,.85],[2.19,16.75,.37,.65],[.18,17.45,1.17,.48]],true,[1.125])
		timber(st,[[-.4,1.7,.6,1.79],[-1.,5.36,1.51,1.23],[-.81,8.91,1.83,1.07],[-1.91,11.22,1.7,.89],[-2.42,13.32,.83,.61]],true,[1.625,2.25],true)
		timber(st,[[-.83,6.,1.66,.61],[.38,8.32,1.93,.41],[3.3,10.,.42,.35]],true,[1.])
	else:
		timber(st,[[0,-.4,0,2.28],[.36,2.35,-.3,1.85],[2.82,4.63,-.94,1.51],[5.38,5.44,-.69,1.21],[7.49,6.88,-.24,.98],[8.89,7.68,0,.74]],false,[1.75,2.25,2.75,3.125,3.75])
		timber(st,[[1.64,3.97,-.67,1.08],[2.92,6.59,-.14,.78],[4.45,8.06,.44,.54]],false,[1.5],true)
		timber(st,[[0,1.18,0,1.25],[-1.28,4.88,1.03,1.02],[-1.91,6.9,.67,.72]],false,[1.,1.625])
	# Buttress roots wrap over stone, then flatten and disappear into gravel.
	for i in 10:
		var axis=Vector3(cos(i*2.4),0,sin(i*2.4))
		var toe=axis*rng.randf_range(3.94,6.1)
		if toe.x< -4.87: toe.x=-4.87
		var b=toe*.52+axis.cross(Vector3.UP)*rng.randf_range(-1.21,1.21)
		var h=rng.randf_range(2.18,4.83) if old else 2.64
		timber(st,[[0,h,0,1.21],[b.x,1.26,b.z,.84],[toe.x,.38,toe.z,.35],[toe.x*1.11,-.26,toe.z*1.1,.04]],old,[1.] if i%3==0 else [])
# A rosette starts on petioles, fern edges corrugate, ribbon leaves bend
# along their full length. Reuse each mesh with a different current phase.
# Stem samples coincide with the attachment rings on the mesh.
func stalk(p,d,side,t):
	return p+d*t+Vector3.UP*d.length()*.081*sin(PI*t)+side*.125*t*sin(5.2*t)

func blade(st,p,d,side,w,color,type,small=false,root_flex=0.):
	var steps=24 if type==6 else 10 if type==5 else (24 if small else 36) if type==4 else 10 if small and w<.175 else 26
	var cols=3 if type==6 or (small and type==3) else 5 if small and w<.175 else 9
	var start=vertices
	var axis=d.normalized()
	var dir=side.cross(axis).normalized()
	var h=d.length()
	var twist=rng.randf_range(-1.,1.)*(2.43 if type==3 else 1.14)
	var phase=rng.randf()*TAU
	var droop=.055+.133*(.5+.5*cos(phase*3.))
	for j in steps+1:
		var t=float(j)/steps
		if type!=6: t=.5-.5*cos(PI*t)
		var u=clampf((t-.22)/.78,0.,1.) if type==2 else t
		var broad=pow(maxf(.001,sin(PI*u)),.61)*(1.23-.57*u)
		if type==2: broad=pow(maxf(.0001,sin(PI*u)),.43)*(.91+.18*u)
		if type==5: broad=pow(maxf(.0001,sin(PI*t)),.56)*(.68+.48*t)
		var width=w*maxf(.024,broad)
		if type==3: width=w*(.85+.17*sin(PI*t)-.82*pow(t,4.))
		if type==4: width*=.92+.096*sin(t*32.+phase)+.045*sin(t*52.)
		var bow=.061 if type==3 else .117+.051*sin(phase) if type in [2,5] else .122
		var mid=p+d*t+Vector3.UP*h*(bow*sin(PI*t)-droop*t*t*t)+side*w*.68*sin(t*5.1+phase)*t
		if type==3: mid+=dir*(.087*h*sin(t*4.9+phase)*t)
		if type==6:
			mid=stalk(p,d,side,t)
			width=w*(1.-.83*t)
		var tangent=(d+Vector3.UP*h*(bow*PI*cos(t*PI)-3.*droop*t*t)).normalized()
		if type==6: tangent=axis
		var lateral=side.rotated(tangent,twist*(t-.37)+.23*t*sin(7.*t+phase))
		var unit=lateral.cross(tangent).normalized()
		var flex=lerpf(root_flex,1.,t*t)
		for m in cols:
			var v=2.*float(m)/(cols-1)-1.
			var curl=.117*absf(v)+v*v*(.19+.14*sin(t*9.+phase+v)+.062*sin(t*21.+phase))
			var span=v*(1.+.086*v*sin(phase+t*3.))
			if type==4:
				span*=1.-.21*pow(.5+.5*cos(t*61.+v+phase),4.)
				curl+=.16*v*v*sin(t*37.+v*2.+phase)
			if type==2:
				curl+=.093*v*v*sin(t*16.+v+phase)
				curl-=.068*exp(-absf(v)*13.)
			st.set_uv(Vector2(v*.5+.5,t))
			st.set_uv2(Vector2(flex,type+.85*phase/TAU))
			st.set_color(color*(.54+.46*sqrt(t)))
			st.add_vertex(mid+width*(lateral*span+unit*curl))
			if j<steps and m<cols-1: quad(st,start+j*cols+m,cols)
			vertices+=1

func plant(st,k,anchor=Vector3.ZERO,factor=1.,tuft=false):
	var colors=[[],[],["436916","649825","88b428","396717","a7c93e"],["2c6729","66a228","3c8225","8ebd32"],["306823","547a17","7c9925","2f701c"],["bc2040","fc6536","821c36","a6252a"]]
	var total=12 if tuft else [0,0,33,47,41,14][k]
	for i in total:
		var theta=i*2.4
		var unit=Vector3(cos(theta),0,sin(theta))
		var side=unit.cross(Vector3.UP)
		var stage=sqrt(i/float(total))
		var p=anchor+factor*(unit*stage*(.18 if tuft else 1.05)-Vector3.UP*.11)
		var h=rng.randf_range(.74,1.17)*[0.,0.,3.65,12.76,5.19,5.36][k]*(1.12-.47*stage)
		var out=(.17+stage*stage)*rng.randf_range(1.24,1.95)
		var c=Color(colors[k][rng.randi()%colors[k].size()]).srgb_to_linear()
		if k==5:
			# Alternating paired leaves on upright, red stems.
			var d=Vector3.UP*h+unit*out*.73
			blade(st,p,d,side,.038,c,6)
			for n in 8:
				for sign_v in [-1.,1.]:
					var a=unit.rotated(Vector3.UP,n*1.79)*sign_v
					var t=(5.+n*2.)/24.
					var stem=stalk(p,d,side,t)
					var v=a*(.79-.043*n)+Vector3.UP*(.47+.065*n)
					blade(st,stem,v,a.cross(Vector3.UP),.212,c.lerp(Color(.94,.11,.045),.037*n),5,true,t*t)
			continue
		var w=[0.,0.,.637,.165,.264][k]*rng.randf_range(.61,1.23)
		var d=Vector3.UP*h+unit*out
		if k==2:
			d+=unit*.56
			d.y*=.66+.29*sin(i*3.7)
			w*=.65
		blade(st,p,d*factor,side,w*factor,c,k,tuft)

func moss(st,p,n,along,scale_v):
	var side=n.cross(along).normalized()
	# Flattened fronds, with paired, tapering pinnae on a curved rachis.
	# The low carpet follows the upper face and spills over the lip.
	for j in 44:
		var a=j*2.4
		var dist=sqrt(j/44.)
		var axis=side*sin(a)+along*cos(a)*1.23
		var base=p+(axis*dist-n*(.056+.28*dist*dist))*scale_v
		var h=rng.randf_range(.23,.53)*scale_v
		var c=Color(["557222","89a72b","265521","91bf30","386519"][j%5]).srgb_to_linear()
		var d=(axis*.57+n*.42+Vector3.UP*.56)*h
		var x=axis.cross(n).normalized()
		var start=vertices
		var span=n.cross(d).normalized()*.11*h
		for m in 7:
			var t=m/6.
			var q=base+d*t+n*h*.16*sin(t*PI)+x*h*.18*t*sin(3.*t+a)
			var w=span*(1.-.91*t)*(1.+.22*sin(m*2.+a))
			for sign_v in [-1.,1.]:
				st.set_uv(Vector2(.5+.5*sign_v,t))
				st.set_uv2(Vector2(.41*t*t,7.))
				st.set_color(c*(.44+.56*t))
				st.add_vertex(q+w*sign_v*.29)
				vertices+=1
				st.add_vertex(q+w*sign_v*1.29+d*(.19+.045*sin(a+m))+x*.011*sign_v)
				vertices+=1
			if m<6:
				var idx=start+4*m
				for r in [0,2,4,2,6,4,0,1,4,2,6,3]: st.add_index(idx+r)

func trail(st,p,normal):
	var side=normal.cross(Vector3.UP).normalized()
	if side.length_squared()<.01: side=Vector3.RIGHT
	var length_v=rng.randf_range(1.74,3.61)
	var reach=normal.slide(Vector3.UP).normalized()
	var joints=[]
	var start=vertices
	for j in 25:
		var t=j/24.
		var pt=p+reach*1.35*(1.-exp(-7.*t))+side*.22*sin(t*6.)-Vector3.UP*(t*t*length_v+.17*t)
		joints.append(pt)
		for s in [-1.,1.]:
			st.set_uv2(Vector2(.6*t*t,6.))
			st.set_uv(Vector2(.5+.5*s,t))
			st.set_color(Color("54692a").srgb_to_linear())
			st.add_vertex(pt+side*.014*s)
			vertices+=1
		if j<24: quad(st,start+j*2,2)
	for j in range(4,24,2):
		var t=j/24.
		var pt=joints[j]
		var dir=(side*(1. if j%4 else -1.)+.54*reach).normalized()
		blade(st,pt,dir*(.36-.12*t)+.047*Vector3.UP,dir.cross(Vector3.UP),.084,Color("92ad31").srgb_to_linear(),2,true,.6*t*t)

func stone(st):
	for j in 27:
		var angle=(j/26.-.5)*PI
		for i in 43:
			var r=i/42.*TAU
			var p=Vector3(2.78*cos(r)*cos(angle),2.15*sin(angle),2.24*sin(r)*cos(angle))
			var f=.92+.11*cos(2.1*p.x+p.y)+.057*sin(2.*p.z-p.y)+.033*sin(p.x*6.+p.z)
			st.set_color(Color("827867").srgb_to_linear().darkened(.31-.18*sin(p.y)))
			st.set_uv(Vector2(i/42.,j/26.))
			st.add_vertex(p*f+Vector3.UP*.53)
			if i<42 and j<26: quad(st,j*43+i,43)

# Anchor the crown and its fine aerial roots to the same branching curves.
func banyan(st):
	# A torn trunk, one fallen beam, and a shorter counterweight. Slabs
	# alongside the heartwood join it again above and below the cavities.
	timber(st,[[0,-.6,0,3.38],[-1.7,4.9,.41,2.72],[-1.14,8.7,-.37,2.38],[.91,13.,-.82,2.28],[1.79,16.1,-.34,2.16],[1.09,19.3,.37,1.75],[.17,21.61,.79,1.36]],12,[1.,1.75,2.,2.25,3.,3.5,4.,4.75,5.25],true)
	timber(st,[[-1.,3.7,.21,1.85],[-3.31,7.12,.44,1.44],[-3.17,10.15,1.2,1.16],[-1.3,12.84,.93,.99],[1.43,15.62,.02,.72]],12,[1.25,2.,2.375,3.125])
	timber(st,[[-1.,7.,-.5,1.64],[.4,10.,1.32,1.37],[2.76,13.3,.61,1.24],[2.71,16.34,.43,.94],[1.66,19.11,.64,.59]],12,[1.,2.375,3.])
	timber(st,[[1.53,14.1,-.6,2.14],[-1.7,15.92,-.42,1.96],[-5.33,16.92,.65,1.42],[-8.64,17.5,1.63,1.24],[-11.24,18.11,1.47,1.08]],12,[.8,1.,1.31,1.56,1.86,2.,2.25,2.5,2.87,3.12,3.32])
	timber(st,[[-2.7,16.04,.3,1.01],[-5.66,16.19,1.41,.82],[-7.46,16.77,2.16,.63],[-10.48,18.05,2.31,.43]],12,[1.2,2.5])
	timber(st,[[.82,12.93,-.53,1.94],[3.84,14.9,-1.13,1.63],[6.34,17.48,-2.11,1.51],[7.87,18.55,-2.87,1.3]],12,[1.,1.25,1.56,2.,2.25])
	timber(st,[[3.09,14.52,-1.,1.12],[5.23,15.94,.61,.92],[7.63,16.65,2.13,.72]],12,[.63,1.,1.375])
	timber(st,[[.21,13.4,-.05,1.44],[-.21,14.5,-3.62,.91],[-2.39,14.29,-6.91,.64]],12,[.8,1.,1.25,1.5])
	timber(st,[[-1.83,7.01,.02,1.46],[-2.21,9.15,2.46,1.34],[-2.43,10.37,4.15,1.11],[-3.63,11.71,4.73,.83]],12,[.75,1.,1.38,1.75,2.])
	for i in 9:
		var a=i*2.4
		var v=Vector3(cos(a),0,sin(a))
		var tip=v*(6.2+1.27*sin(3.*a))
		var arc=tip*.54+v.cross(Vector3.UP)*1.44
		var w=1.25+.46*cos(i*2.7)
		timber(st,[[-1.,4.4+i%3*1.6,.35,w],[arc.x*.55,2.47,arc.z*.55,w*.73],[arc.x,.95,arc.z,.61],[tip.x,-.28,tip.z,.15]],12,[1.25,1.875])
	# Only a few thin hanging roots, rooted inside the underside of the beam.
	for site in [Vector3(-8.64,17.5,1.63),Vector3(6.34,17.48,-2.11),Vector3(-.21,14.5,-3.62)]:
		for j in 3:
			var f=site+Vector3(.23*j-.53,0,.26*sin(j*4.5))
			var h=rng.randf_range(2.6,5.71)
			timber(st,[[f.x,f.y,f.z,.107],[f.x+.23,f.y-1.6,f.z,.075],[f.x-.22,f.y-.72*h,f.z+.23,.04],[f.x+.07,f.y-h,f.z+.38,.018]],12)

# A low trunk spans the substrate on two root heels. Its stripped rail
# separates from the upper grain, leaving a narrow channel through it.
func fallen(st):
	timber(st,[[-1.,-.32,0,2.06],[.8,1.25,-.23,2.17],[4.63,2.36,.53,1.68],[8.61,3.86,.33,1.41],[12.28,4.64,-.6,1.24],[15.71,5.91,-1.16,.92]],13,[.84,1.3,1.63,2.,2.2,2.58,3.34,3.74,4.2])
	timber(st,[[.03,.42,.61,1.63],[2.61,2.71,1.63,1.06],[6.87,3.54,2.22,.66],[10.41,4.61,.78,.61],[12.46,4.41,-.44,.47]],13,[1.31,1.75,2.62])
	timber(st,[[7.96,3.42,.19,1.21],[9.23,2.59,-.7,.96],[10.61,.85,-2.01,.72],[12.1,-.18,-2.6,.39]],13,[1.5])
	timber(st,[[.42,1.67,0,1.56],[-.45,2.7,-1.44,1.13],[-2.34,3.64,-2.65,.84]],13,[1.])
	timber(st,[[1.56,1.72,.5,1.21],[.61,.92,2.14,.93],[-2.1,-.31,3.94,.5]],13,[1.25])

# Several steep fissured ribs share a bedding direction. Each planting site
# is sampled on the actual shoulder rather than on an enclosing box.
func outcrop(st,k):
	var hill=k==8
	var col=Color("374740" if hill else "45494b").srgb_to_linear()
	for l in (5 if hill else 8):
		var phi=2.4*l
		var foot=Vector3(cos(phi),0,sin(phi))*minf(2.42,l*.73)
		var h=2.09*pow(.814,l) if hill else [14.21,11.36,7.1,9.15,5.9,3.28,4.31,2.48][l]
		var w=(2.48 if hill else 2.36)*pow(.864,l)
		var sides=36 if hill else 48
		var rows=25 if hill else 39
		var start=vertices
		var seed_v=rng.randf()*5.
		for j in rows+1:
			var t=j/float(rows)
			var profile=pow(maxf(.000001,1.-t*t),.32)*(.91-.33*t+.085*sin(t*21.+seed_v))
			var ledge=.091*sin(t*43.+seed_v)+.076*sin(t*18.)
			for m in sides+1:
				var a=m*TAU/sides
				var v=Vector3(cos(a),0,sin(a))
				var r=profile*(1.+.16*sin(a*3.+seed_v+t)+.11*cos(a*7.-t)+.053*sin(11.*a+t*16.))
				var cleavage=absf(.72*v.x+.66*v.z+.16*sin(t*8.+seed_v))
				var fold=.7*sin(a*4.+seed_v)+.18*sin(a*9.+t*5.1)
				r*=1.-.27*(1.-smoothstep(0.,.18,cleavage))+.08*fold
				var split=0.
				if not hill:
					var d=v.rotated(Vector3.UP,seed_v)
					var face=maxf(maxf(absf(d.x),absf(d.z)),absf(.76*d.x+.71*d.z))
					var sheet=t*h*.58-.39*v.x+.17*v.z+.044*fold
					split=1.-smoothstep(.01,.115,absf(fposmod(sheet,1.)-.5))
					var plate=1.-.4*maxf(t,.0)-.19*smoothstep(.72,.99,t)
					r=plate*(.94+.11*fold-.14*split-.24*(1.-smoothstep(.01,.124,cleavage)))/face
					r+=.031*sin(11.*a+17.*t+seed_v)
				var p=foot+Vector3(w*v.x*r,h*t-.39+ledge,.78*w*v.z*r)
				p.x+=h*(.22*t+.064*sin(4.*t))
				p.y+=w*r*(.22*v.x+.092*sin(3.*a+t))
				if not hill: p.y+=w*r*(.46*v.x+.34*v.z)*t
				if j==rows: p=foot+Vector3(.172*h,h-.31,0.)
				st.set_uv(Vector2(m/float(sides),t))
				st.set_color(col*(.74+.21*sin(a*5.+seed_v)+.21*t-.31*split))
				st.add_vertex(p)
				if j<rows and m<sides: quad(st,start+j*(sides+1)+m,sides+1)
				vertices+=1
				if j>6 and j<rows and m<sides and (j*17+m*7+l)% (73 if hill else 281)==0:
					pockets[k].append([p,(v+Vector3.UP*t).normalized(),v.cross(Vector3.UP),.52+.53*t])
		pockets[k].append([foot+Vector3(.172*h,h-.41,0.),Vector3.UP,Vector3.RIGHT,1.])

func meadow(st,k):
	for i in (19 if k==11 else 91):
		var a=i*2.4
		var dir=Vector3(cos(a),0,sin(a))
		var radius=sqrt((i+.3)/(19. if k==11 else 91.))
		var p=dir*radius*(1.23 if k==11 else 2.87+.32*cos(5.*a))
		p.y=.029
		var c=Color("126336").lerp(Color("a8dc39"),rng.randf()).srgb_to_linear()
		if k==11:
			var d=Vector3.UP*rng.randf_range(6.3,9.4)*(1.-radius*.32)+dir*radius*1.17
			var side=dir.cross(Vector3.UP)
			blade(st,p,d,side,.041,c,6)
			for j in range(4,25,2):
				var t=j/24.
				var joint=stalk(p,d,side,t)
				for sign_v in [-1.,1.]:
					var v=dir.rotated(Vector3.UP,j*.87)*sign_v
					blade(st,joint,v*(.81-.42*t)+Vector3.UP*(.23+.32*t),v.cross(Vector3.UP),.108,c.lerp(Color(.47,.71,.05),t*.39),5,true,t*t)
		else:
			var size=rng.randf_range(.66,1.2)*(1.17-.45*radius)
			for j in 7:
				var v=dir.rotated(Vector3.UP,j*2.4)
				var d=(v*.48+Vector3.UP*(.33+.18*sin(j+a))) if k==9 else (v*(.19+.48*radius)+Vector3.UP*rng.randf_range(.69,2.39))
				blade(st,p,d*size,v.cross(Vector3.UP),(.193 if k==9 else .021)*size,c,2 if k==9 else 3,true)

func epiphytes(old):
	vertices=0
	var st=surface()
	for i in pockets[old].size():
		var data=pockets[old][i]
		var p=data[0]
		if data.size()>4:
			moss(st,p,data[1],data[2],data[3])
			continue
		moss(st,p,data[1],data[2],data[3])
		if old in [7,8,12]:
			var count=(13 if i%4==0 else 4) if old==12 else 7
			for j in count:
				var a=j*2.4
				var axis=Vector3(cos(a),0,sin(a))
				var size=(maxf(.82,data[3]) if old==12 else data[3]) *rng.randf_range(.51,1.15)
				var dir=(axis*(1.35 if old==12 else .77)+Vector3.UP*rng.randf_range(.14,1.29)+.26*data[1])*size
				var leaf=Color("0c442b").lerp(Color("91c740"),rng.randf()*.83).srgb_to_linear()
				blade(st,p,dir,axis.cross(Vector3.UP),.23*size,leaf,2,true)
			if old==12 and i%3==0:
				plant(st,4,p,.37*data[3],true)
			if old==12 and i%5==1 and p.y>8.: trail(st,p,data[1])
			if i%5!=0: continue
		if i%3==0:
			plant(st,2,p,.33*data[3],true)
			plant(st,4,p,.49*data[3],true)
		elif i%4==1:
			plant(st,4,p,.24,true)
	st.generate_normals()
	return st.commit()

func make_form(k):
	vertices=0
	var st=surface()
	match k:
		0,6: tree(st,k==0)
		1: stone(st)
		7,8: outcrop(st,k)
		9,10,11: meadow(st,k)
		12: banyan(st)
		13: fallen(st)
		_: plant(st,k)
	st.generate_normals()
	return st.commit()
