extends Node3D
const TYPES=["老树根","溪石","水榕","苦草","铁皇冠","红草","枝桠"]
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
var noise_map=NoiseTexture2D.new()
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

func scaffold():
	add_child(garden)
	add_child(canopy)
	var noise=FastNoiseLite.new()
	noise.seed=SEED
	noise.frequency=.023
	noise.fractal_octaves=5
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_map.noise=noise
	noise_map.seamless=true
	for i in 4:
		var m=ShaderMaterial.new()
		m.shader=preload("res://river_bed.gdshader")
		m.set_shader_parameter("field",noise_map)
		m.set_shader_parameter("center",global_position)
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
	sand.material_override=mats[0]
	for side in [-1.,1.]:
		for z in [-1.,1.]:
			box(self,Vector3(side*17.,14.02,z*11.),Vector3(.095,25.62,.095),"234749")
			box(self,Vector3(side*17.048,14.02,z*11.049),Vector3(.031,25.62,.031),"95d8ce",true)
		box(self,Vector3(side*17.,26.997,0),Vector3(.149,.065,22.14),"ffe8b2",true)
		box(self,Vector3(0,26.997,side*11.),Vector3(34.,.065,.149),"ffe8b2",true)
		box(self,Vector3(side*17.,26.85,0),Vector3(.13,.21,22.14),"294343")
		box(self,Vector3(0,26.85,side*11.),Vector3(34.,.21,.13),"294343")
		var ceiling=11.+get_parent().taller-position.y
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
	for k in TYPES.size():
		rng.seed=SEED+37*k
		forms[k]=make_form(k)
	rng.seed=SEED+93
	forms[7]=epiphytes(true)
	forms[8]=epiphytes(false)

func gravel():
	# Batch the river bed into two draws. Leave the winding central channel bare.
	rng.seed=SEED
	for big in [false,true]:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		var pebble=SphereMesh.new()
		pebble.radial_segments=12 if big else 7
		pebble.rings=6 if big else 3
		mm.mesh=pebble
		mm.instance_count=210 if big else 2300
		for j in mm.instance_count:
			var x=rng.randf_range(-15.55,15.55)
			var z=rng.randf_range(-9.84,9.84)
			var side=smoothstep(1.,10.,absf(x+sin(z*.34)*3.))
			var w=rng.randf_range(.45,1.82)*(.18+side*.8) if big else rng.randf_range(.041,.44)*(.46+.63*side)
			var orient=Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis(Vector3.RIGHT,rng.randf_range(-.28,.28))
			var scale_v=Vector3(w,w*rng.randf_range(.39,.84),w*rng.randf_range(.64,.97))
			mm.set_instance_transform(j,Transform3D(orient.scaled_local(scale_v),Vector3(x,SAND+w*.065,z)))
			mm.set_instance_color(j,Color(["746e5d","a39883","e2d2b6","7c7664","383e36","a89b84","44463e","cabda2"][rng.randi()%8]).srgb_to_linear())
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=mats[1]
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

func surface():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func quad(st,index,stride):
	for k in [0,1,stride,stride,1,stride+1]: st.add_index(index+k)

# Sweep a fluted cross section along a hand-placed spine. The frame is
# parallel transported, so grain follows bends without flipping at a fork.
var spines={true:[],false:[]}
var pockets={true:[],false:[]}
func timber(st,path,old,patches=[],split=false):
	var rings=[]
	var count=8 if path[0][3]>.62 else 5
	var sides=34 if path[0][3]>1.1 else 18 if path[0][3]>.43 else 10
	var phase=rng.randf()*TAU
	for i in path.size()-1:
		var knots=[]
		for j in range(i-1,i+3):
			var d=path[clampi(j,0,path.size()-1)]
			knots.append(Vector4(d[0],d[1],d[2],d[3]))
		for j in count:
			var t=float(j)/count
			rings.append(knots[1].cubic_interpolate(knots[2],knots[0],knots[3],t))
	if path[0][3]>.6:
		var prev=Vector3(0,-100,0)
		for v in rings:
			var point=Vector3(v.x,v.y,v.z)
			if v.w<.4 or point.y<1.21 or point.distance_squared_to(prev)<pow(maxf(.65,v.w),2.): continue
			spines[old].append(v)
			prev=point
	var tip=path[-1]
	rings.append(Vector4(tip[0],tip[1],tip[2],tip[3]))
	var side=Vector3.FORWARD
	var along=0.
	var last=Vector3.ZERO
	var start=vertices
	for j in rings.size():
		var v=rings[j]
		var p=Vector3(v.x,v.y,v.z)
		var vel=rings[mini(j+1,rings.size()-1)]-rings[maxi(0,j-1)]
		var dir=Vector3(vel.x,vel.y,vel.z).normalized()
		if absf(dir.dot(side))>.986: side=Vector3.RIGHT
		side=side.slide(dir).normalized()
		var cross=dir.cross(side)
		if j: along+=p.distance_to(last)
		last=p
		var at=float(j)/count
		var best=-INF
		var seat=p
		var normal=Vector3.ZERO
		var lit=(Vector3.UP+Vector3.BACK*(.46+.29*sin(along))).normalized()
		var twist=along*.116+phase+.22*sin(.78*along)
		for k in sides+1:
			var u=float(k)/sides
			var a=TAU*u
			var angle=a+twist
			var arm=side*cos(angle)+cross*sin(angle)
			var groove=pow(.5+.5*cos(a*7.+.43*sin(along)),6.)
			var lobes=.148*sin(3.*a+along*.31)+.097*cos(5.*a+.37*sin(along))+.036*sin(12.*a+along)
			var r=maxf(.008,v.w)*(1.+lobes-.17*groove+.045*sin(along*3.+phase))
			var point=p+arm*r
			if split: point+=dir*(.53*sin(a*3.)+.34*cos(a*5.))*smoothstep(path.size()-1.52,path.size()-1.,at)
			var score=arm.dot(lit)+.12*lobes
			if score>best:
				best=score
				seat=point
				normal=arm
			var warmth=.24+.18*sin(2.*a+.27*along)+.19*cos(a*4.-.4*along)
			var color=Color("5a311b").lerp(Color("c38a45"),clampf(warmth,0.,1.)).srgb_to_linear()
			st.set_color(color.darkened(.48*groove))
			st.set_uv(Vector2(u,along*.078))
			st.add_vertex(point)
			vertices+=1
			if j<rings.size()-1 and k<sides: quad(st,start+j*(sides+1)+k,sides+1)
		for patch in patches:
			if absf(at-patch)<.045:
				pockets[old].append([seat,normal,dir,clampf(v.w,.37,1.28)])
	# Weathered, splintered end grain.
	if split:
		st.set_color(Color("a87236").srgb_to_linear())
		st.set_uv(Vector2(.5,along*.078))
		st.add_vertex(last)
		for k in sides:
			for idx in [vertices,vertices-sides-1+k,vertices-sides+k]: st.add_index(idx)
		vertices+=1

func tree(st,old):
	pockets[old].clear()
	spines[old].clear()
	if old:
		timber(st,[[0,-.7,0,3.67],[-.36,2.7,.3,2.73],[.68,5.77,0,2.12],[3.04,9.23,.46,1.73],[3.7,12.28,.18,1.36],[3.42,15.25,-.52,1.07],[4.31,18.42,.04,.85],[6.38,20.9,-.6,.54],[6.86,22.39,-.94,.25]],true,[1.5,2.,3.,3.375,4.625,5.875],true)
		timber(st,[[.2,4.,.05,1.72],[2.65,6.57,.81,1.36],[5.89,7.94,1.18,1.04],[9.85,8.56,.61,.82],[12.55,10.07,.08,.54],[14.14,12.53,.22,.29],[15.47,13.37,0,.04]],true,[1.5,2.,2.375,2.875,3.25,4.])
		timber(st,[[6.48,7.91,1.11,.68],[8.26,9.12,1.07,.49],[8.78,10.91,.96,.26],[10.16,12.35,.63,.045]],true,[1.125])
		timber(st,[[11.8,9.67,.1,.36],[14.27,9.84,-.51,.23],[16.33,11.16,-1.51,.028]],true)
		timber(st,[[3.55,12.5,0,1.04],[5.57,14.62,.1,.77],[8.17,15.71,.57,.46],[10.44,17.64,.12,.18]],true,[1.125,1.625,2.],true)
		timber(st,[[7.87,15.63,.45,.31],[9.66,15.64,.77,.18],[11.14,16.37,.83,.026]],true)
		timber(st,[[3.52,15.14,-.4,.58],[2.19,16.75,.37,.46],[.18,17.45,1.17,.28],[-1.04,18.87,1.41,.068]],true,[1.125])
		timber(st,[[4.28,18.43,0,.51],[4.53,20.16,.68,.36],[4.24,21.86,1.05,.047]],true)
		timber(st,[[-.4,1.7,.6,1.79],[-1.,5.36,1.51,1.18],[-.81,8.91,1.83,.79],[-1.91,11.22,1.7,.43],[-2.42,14.26,.4,.15]],true,[1.625,2.25],true)
		timber(st,[[-1.61,10.77,1.68,.45],[-3.51,11.43,1.28,.27],[-5.1,13.53,1.8,.03]],true)
		timber(st,[[-.83,6.,1.66,.52],[.38,8.32,2.9,.27],[.09,10.24,3.39,.028]],true)
	else:
		timber(st,[[0,-.4,0,2.28],[.36,2.35,-.3,1.85],[2.82,4.63,-.94,1.23],[5.38,5.44,-.69,.84],[7.49,7.58,-.24,.44],[9.35,8.87,0,.082]],false,[1.75,2.25,2.75,3.125,3.75])
		timber(st,[[1.64,3.97,-.67,.95],[2.65,6.59,-.14,.61],[4.45,8.06,.44,.37],[5.63,10.28,.57,.12]],false,[1.5],true)
		timber(st,[[0,1.18,0,1.25],[-1.28,4.88,1.03,.83],[-.76,7.53,.7,.42],[-1.49,9.36,1.18,.048]],false,[1.,1.625])
		timber(st,[[4.77,5.27,-.68,.49],[7.67,5.42,-1.88,.26],[9.52,6.57,-2.41,.024]],false)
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
	var steps=24 if type==6 else 8 if type==5 else 6 if small else 23 if type in [3,4] else 16
	var cols=5 if type==5 else 3 if small or type==6 else 7
	var start=vertices
	var axis=d.normalized()
	var dir=side.cross(axis).normalized()
	var h=d.length()
	var twist=rng.randf_range(-1.,1.)*(2.43 if type==3 else 1.14)
	var phase=rng.randf()*TAU
	var droop=.055+.133*(.5+.5*cos(phase*3.))
	for j in steps+1:
		var t=float(j)/steps
		var u=clampf((t-.22)/.78,0.,1.) if type==2 else t
		var broad=pow(maxf(.001,sin(PI*u)),.61)*(1.23-.57*u)
		var width=w*maxf(.033,broad)
		if type==3: width=w*(.85+.17*sin(PI*t)-.82*pow(t,4.))
		if type==4: width*=.92+.096*sin(t*32.+phase)+.045*sin(t*52.)
		var bow=.061 if type==3 else .21 if type in [2,5] else .122
		var mid=p+d*t+Vector3.UP*h*(bow*sin(PI*t)-droop*t*t*t)+side*w*.68*sin(t*5.1+phase)*t
		if type==3: mid+=dir*(.087*h*sin(t*4.9+phase)*t)
		if type==6:
			mid=stalk(p,d,side,t)
			width=w*(1.-.83*t)
		var lateral=side.rotated(axis,twist*(t-.37)+.23*t*sin(7.*t+phase))
		var unit=lateral.cross(axis)
		var flex=lerpf(root_flex,1.,t*t)
		for m in cols:
			var v=2.*float(m)/(cols-1)-1.
			var curl=.117*absf(v)+v*v*(.19+.14*sin(t*9.+phase+v)+.062*sin(t*21.+phase))
			var span=v*(1.+.11*v*sin(phase+t*3.))
			st.set_uv(Vector2(v*.5+.5,t))
			st.set_uv2(Vector2(flex,type+.85*phase/TAU))
			st.set_color(color)
			st.add_vertex(mid+width*(lateral*span+unit*curl))
			if j<steps and m<cols-1: quad(st,start+j*cols+m,cols)
			vertices+=1

func plant(st,k,anchor=Vector3.ZERO,factor=1.,tuft=false):
	var colors=[[],[],["436916","649825","88b428","396717","a7c93e"],["2c6729","66a228","3c8225","8ebd32"],["306823","547a17","7c9925","2f701c"],["c24e21","df873a","8d3720","b93718"]]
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
					blade(st,stem,v,a.cross(Vector3.UP),.212,c.lerp(Color(.88,.33,.031),.041*n),5,true,t*t)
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
	for j in 72:
		var a=j*2.4
		var dist=sqrt(j/72.)
		var axis=side*sin(a)+along*cos(a)
		var base=p+(axis*dist-n*(.16+.37*dist*dist))*scale_v
		var h=rng.randf_range(.29,.66)*scale_v
		var c=Color(["689116","82bd18","3b7110","a8ca28","598a13"][j%5]).srgb_to_linear()
		var d=(axis*.36+n*.54+Vector3.UP*.58)*h
		blade(st,base,d,axis.cross(d).normalized(),scale_v*.143,c,4,true)
func stone(st):
	for j in 15:
		var angle=(j/14.-.5)*PI
		for i in 25:
			var r=i/24.*TAU
			var p=Vector3(2.78*cos(r)*cos(angle),2.15*sin(angle),2.24*sin(r)*cos(angle))
			var f=.92+.11*cos(2.1*p.x+p.y)+.057*sin(2.*p.z-p.y)+.033*sin(p.x*6.+p.z)
			st.set_color(Color("827867").srgb_to_linear().darkened(.31-.18*sin(p.y)))
			st.set_uv(Vector2(i/24.,j/14.))
			st.add_vertex(p*f+Vector3.UP*.53)
			if i<24 and j<14: quad(st,j*25+i,25)

func epiphytes(old):
	vertices=0
	var st=surface()
	for i in pockets[old].size():
		var data=pockets[old][i]
		var p=data[0]
		moss(st,p,data[1],data[2],data[3])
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
		_: plant(st,k)
	st.generate_normals()
	return st.commit()
