extends RefCounted
# Model units follow the 20 cm tank. Meshes are shared by all views, including
# the small plants at the ends of the room. Only the parent transform changes.
const PLANTS=["金边虎尾兰","羽纹竹芋","花叶绿萝","收起"]
const GLAZES=["赤陶","月白","青瓷","黛蓝"]
const CLAY=["c5714b","ecdec1","68aba0","345875"]
const TONES=["清透","柔光","暖阳"]
static var parts={}

static func options(data):
	var result={"tone":clampi(int(data.get("tone",1)),0,2),"sides":[]}
	for i in 2:
		var v=data.sides[i] if data.has("sides") and i<data.sides.size() else {}
		result.sides.append({"plant":clampi(int(v.get("plant",0)),0,3),"glaze":clampi(int(v.get("glaze",0)),0,3),
			"angle":int(v.get("angle",0))%360,"size":clampi(int(v.get("size",100)),70,115)})
	return result

static func apply(pot,data,i):
	var cfg=options(data).sides[i]
	var key=Vector3i(cfg.plant,cfg.glaze,i)
	if pot.get_meta("sill_key",Vector3i(-1,-1,-1))!=key:
		pot.set_meta("sill_key",key)
		for child in pot.get_children():
			pot.remove_child(child)
			child.queue_free()
		if cfg.plant<3:
			var builder=load("res://sill.gd").new()
			builder.install(pot,"Planter",Vector3i(-1,cfg.glaze,0))
			builder.install(pot,"Leaves",Vector3i(cfg.plant,-1,i))
	if cfg.plant==3: return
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
	if key.x>=0: node.position.y=1.03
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
				spread=(.31+.69*pow(maxf(0.,wave),.57))*(1.-smoothstep(.78,1.01,t))
			elif k==1:
				center=base+Vector3.UP*(length*(1.12-.81*rank)*t+.41*wave-.16*t*t)+out*reach*t
				spread=pow(maxf(0.,wave),.66)
			else:
				center=base+Vector3.UP*(length*(.87-1.33*rank)*t+.25*wave)+out*reach*t*(1.-.48*t*rank)
				spread=pow(maxf(0.,wave),.65)*(1.28-.78*t)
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
