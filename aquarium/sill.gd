extends RefCounted
# Model units follow the 20 cm tank. Meshes are shared by all views, including
# the small plants at the ends of the room. Only the parent transform changes.
const PLANTS=["金边虎尾兰","羽纹竹芋","花叶绿萝","收起","龟背竹","琴叶榕","鸟巢蕨"]
const GLAZES=["赤陶","月白","青瓷","黛蓝"]
const CLAY=["c5714b","ecdec1","68aba0","345875"]
const TONES=["清透","柔光","暖阳"]
const HIDDEN=3 # Preserve the stored ID of folded pots.
static var parts={}

static func options(data):
	var result={"tone":clampi(int(data.get("tone",1)),0,2),"sides":[]}
	for i in 2:
		var v=data.sides[i] if data.has("sides") and i<data.sides.size() else {}
		result.sides.append({"plant":clampi(int(v.get("plant",0)),0,PLANTS.size()-1),"glaze":clampi(int(v.get("glaze",0)),0,3),
			"angle":int(v.get("angle",0))%360,"size":clampi(int(v.get("size",100)),70,115)})
		if v.has("x") and v.has("z"):
			result.sides[i].x=float(v.x)
			result.sides[i].z=float(v.z)
	return result

static func location(cfg,i,ratio):
	return Vector2(cfg.get("x",(2*i-1)*(5.16+.61*ratio)),cfg.get("z",.35-1.54*ratio))

# Cache child bounds in planter space. Allow a full gust at the tips.
static func clear_walls(pot,extent,back,base_scale=1.):
	if not pot.has_meta("canopy"):
		var bounds=AABB()
		for m in pot.find_children("*","MeshInstance3D",true,false):
			var xf=m.transform
			var parent=m.get_parent()
			while parent!=pot:
				xf=parent.transform*xf
				parent=parent.get_parent()
			var local=m.get_aabb()
			if m.name=="Leaves": local=local.grow(.28)
			bounds=bounds.merge(xf*local)
		pot.set_meta("canopy",bounds)
	var shape=pot.get_meta("canopy")
	var b=Transform3D(Basis(Vector3.UP,pot.rotation.y),Vector3.ZERO)*shape
	var p=pot.position
	var fit=base_scale
	for d in [Vector2(p.x+10.48,-b.position.x),Vector2(extent+10.48-p.x,b.end.x),Vector2(p.z+7.17,-b.position.z),Vector2(back-.54-p.z,b.end.z)]:
		if d.y>.001: fit=minf(fit,d.x/d.y)
	pot.scale=Vector3(maxf(fit,.01),base_scale,maxf(fit,.01))

static func breeze(pot,amount):
	if pot.get_child_count()<2: return
	var leaves=pot.get_child(1)
	if leaves.get_meta("wind",-1.)!=amount:
		leaves.set_meta("wind",amount)
		leaves.set_instance_shader_parameter("wind",amount)

static func apply(pot,data,i):
	var cfg=options(data).sides[i]
	var key=Vector3i(cfg.plant,cfg.glaze,i)
	if pot.get_meta("sill_key",Vector3i(-1,-1,-1))!=key:
		pot.set_meta("sill_key",key)
		for child in pot.get_children():
			pot.remove_child(child)
			child.queue_free()
		if cfg.plant!=HIDDEN:
			var builder=load("res://sill.gd").new()
			builder.install(pot,"Planter",Vector3i(-1,cfg.glaze,0))
			builder.install(pot,"Leaves",Vector3i(cfg.plant,-1,i))
	if cfg.plant==HIDDEN: return
	var leaves=pot.get_child(1)
	leaves.rotation.y=deg_to_rad(cfg.angle)
	leaves.scale=Vector3.ONE*(cfg.size*.01)

func install(parent,label,key):
	if not parts.has(key):
		st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		count=0
		rng.seed=3718+key.z*139+key.x*310
		if key.x==-1: pottery(key.y)
		else: foliage(key.x)
		st.generate_normals()
		var mesh=st.commit()
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://sill.gdshader")
		mat.set_shader_parameter("variety",key.x)
		mesh.surface_set_material(0,mat)
		parts[key]=mesh
	var node=MeshInstance3D.new()
	node.name=label
	node.mesh=parts[key]
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if key.x>=0:
		node.position.y=1.03
		node.extra_cull_margin=.3
		node.set_instance_shader_parameter("offset",float(key.z)*2.21+key.x*.83)
	parent.add_child(node)

var st
var count=0
var rng=RandomNumberGenerator.new()
func point(p,c,uv,col,row,stride):
	st.set_color(c)
	st.set_uv(uv)
	st.add_vertex(p)
	if col>0 and row>0:
		for idx in [count-stride-1,count-1,count,count,count-stride,count-stride-1]:
			st.add_index(idx)
	count+=1

func pottery(glaze):
	var clay=Color(CLAY[glaze]).srgb_to_linear()
	var band=Color("edc685").srgb_to_linear()
	var dark=clay*.54
	var edge=clay*1.13
	var soil=Color("473629").srgb_to_linear()
	# Recessed foot, saucer, fluted tapered body, inlaid rim, inner wall & soil.
	var rings=[
		[.49,.001,dark],[.611,.022,clay],[.647,.074,edge],[.647,.108,clay],
		[.617,.128,edge],[.609,.11,clay],[.576,.077,dark],[.501,.077,dark],
		[.519,.128,dark],[.535,.167,clay],[.543,.19,clay],
		[.545,.224,edge,1],[.639,.879,clay,1],[.642,.912,clay],
		[.647,.93,band],[.65,.949,band],[.651,.963,dark],
		[.687,.987,clay],[.695,1.058,edge],[.693,1.109,clay],
		[.677,1.131,edge],[.626,1.131,edge],[.608,1.114,clay],
		[.596,1.027,dark],[.59,1.032,soil],[.003,1.043,soil]]
	for j in rings.size():
		var ring=rings[j]
		for i in 97:
			var a=i*TAU/96.
			var ripple=.011*cos(a*24.) if ring.size()>3 else 0.
			var r=ring[0]+ripple
			point(Vector3(r*sin(a),ring[1],r*cos(a)),ring[2]*(1.+ripple*3.),Vector2(a,ring[1]),i,j,97)
	for j in 56:
		var a=j*2.4
		var r=.56*sqrt((j+.5)/56.)
		var tint=Color(["685040","917259","c3aa81","594134","ae8e67"][j%5]).srgb_to_linear()
		var size=rng.randf_range(.036,.082)
		var p=Vector3(r*cos(a),1.043,r*sin(a))
		for row in 4:
			var phi=row*.515
			for col in 8:
				var b=col*TAU/7.
				point(p+Vector3(cos(phi)*sin(b),.59*sin(phi),.86*cos(phi)*cos(b))*size,tint,Vector2(a,phi),col,row,8)

func stalk(base,tip,r,c):
	var dir=(tip-base).normalized()
	var x=dir.cross(Vector3.FORWARD).normalized()
	var z=x.cross(dir)
	for j in 6:
		var t=j*.2
		var p=base.lerp(tip,t)+Vector3.UP*.086*sin(t*PI)
		for i in 7:
			var a=i*TAU/6.
			point(p+(x*sin(a)+z*cos(a))*r*(1.-t*.22),c,Vector2(2.,t),i,j,7)

func foliage(k):
	if k>=4:
		broadleaf(k)
		return
	var palette=[["306d49","418352","568d46","255d49"],["215841","316944","397849","235444"],["4d8d37","319359","70a83d","468448"]][k]
	var leaves=[17,14,21][k]
	for i in leaves:
		var rank=(i+.6)/leaves
		var a=i*2.4+rng.randf_range(-.26,.26)
		var out=Vector3(sin(a),0,cos(a))
		var side=Vector3(cos(a),0,-sin(a))
		var base=out*(.082+rank*.32)
		var color=Color(palette[i%4]).srgb_to_linear()
		var h=rng.randf_range(.91,1.08)
		var length=[(3.08-1.83*rank)*h,1.43*h,.88*h][k]
		var reach=[.14+.57*rank,.54+.61*rank,.37+.58*rank][k]
		var width=[.193,.35,.281][k]*rng.randf_range(.8,1.18)
		var twist=rng.randf_range(-.48,.48)
		if k!=0:
			var root=base
			base=out*(.08+.43*rank)+Vector3.UP*((1.27-rank*.84)*h if k==1 else (1.39-rank*1.21)*h)
			if k==2 and rank>.69: base=out*.738+Vector3.UP*.27
			stalk(root,base,.021,color)
		for j in 25:
			var t=j/24.
			var wave=sin(t*PI)
			var center
			var spread
			if k==0:
				center=base+Vector3.UP*length*t+out*(reach*pow(t,1.74)-.089*wave)
				spread=(.31+.69*pow(maxf(0.,wave),.57))*sqrt(1.-smoothstep(.86,1.01,t))
			elif k==1:
				center=base+Vector3.UP*(length*(1.12-.81*rank)*t+.41*wave-.16*t*t)+out*reach*t
				spread=pow(maxf(0.,wave),.49)
			else:
				center=base+Vector3.UP*(length*(.87-1.33*rank)*t+.25*wave)+out*reach*t*(1.-.48*t*rank)
				spread=pow(maxf(0.,wave),.51)*(1.28-.78*t)
			center+=side*twist*.25*wave
			var across=side.rotated(Vector3.UP,twist*(2.*t-.46))
			for col in 11:
				var u=(col-5)*.2
				var p=center+across*width*spread*u
				var fold=out if k==0 else Vector3.UP
				p+=fold*width*spread*(.18*absf(u)-.47*u*u+.074*sin(13.*t+a)*u)
				if k==2: p.y+=.126*u*u*(1.-smoothstep(0.,.33,t))
				var shade=(.58+.49*smoothstep(0.,.81,t))*(.73+.27*rank)
				point(p,color*shade,Vector2(u,t),col,j,11)

# Monstera blades face out on long petioles, figs branch from a trunk,
# and fern fronds unfurl from a single low rosette.
func broadleaf(k):
	var shades=[["196344","2a8052","51984e","23815b"],["28592d","357437","518a39","417438"],["68a73a","8cb846","479343","549831"]][k-4]
	var total=[9,12,22][k-4]
	var bark=Color("98663d").srgb_to_linear()
	var root=Vector3.ZERO
	for i in total:
		var t=(i+.5)/total
		var a=i*2.4+.24+rng.randf_range(-.19,.19)
		var out=Vector3(sin(a),0,cos(a))
		var side=Vector3(cos(a),0,-sin(a))
		var color=Color(shades[i%4]).srgb_to_linear()
		var base=out*.1
		var rise=0.
		var reach=0.
		var bow=0.
		var width=0.
		if k==4:
			base=out*(.13+.64*t)+Vector3.UP*(1.9-1.03*t)
			stalk(out*.125,base,.032,color)
			rise=1.12-1.77*t
			reach=.47+.32*t
			bow=.36
			width=.55
		elif k==5:
			var fork=Vector3(.09*sin(t*6.),.66+2.07*t,.055*cos(t*5.))
			stalk(root,fork,.047-.026*t,bark)
			root=fork
			base=fork+out*(.38-.24*t)+Vector3.UP*.15
			stalk(fork,base,.023,color)
			rise=.27+.4*t
			reach=.92-.28*t
			bow=.24
			width=.365
		else:
			rise=2.13-2.12*t
			reach=.27+1.2*t
			bow=.65
			width=.192
		width*=rng.randf_range(.86,1.09)
		var twist=rng.randf_range(-.54,.54)
		for row in 37:
			var v=row/36.
			var arch=sin(PI*v)
			var p=base+out*reach*v+Vector3.UP*(rise*v+bow*arch)+side*twist*.24*arch
			var span=pow(maxf(0.,arch),.61)
			if k==4: span*=1.53-v
			if k==5: span*=1.1-.39*exp(-pow((v-.36)*6.,2.))+.19*sin(v*9.+.7)
			if k==6: span*=.49+v
			var tangent=(out*reach+Vector3.UP*(rise+bow*PI*cos(v*PI))).normalized()
			var across=side.rotated(tangent,twist*(v+.3))
			var up=across.cross(tangent)
			for col in 17:
				var u=(col-8)/8.
				var curl=.24*absf(u)-.42*u*u+(.12 if k!=4 else .045)*sin(29.*v+a+u)*u*u
				var q=p+width*span*(across*u-up*curl)
				if k==4: q+=Vector3.UP*(.235*absf(u)*exp(-v*v*43.))
				point(q,color*(.67+.38*v+.09*absf(u)),Vector2(u,v),col,row,17)
