extends "res://leaves.gd"

# 40 cm reference tank, 8.28 scene units. Adult clumps are trimmed specimens.
const MOSS=[4,19,20,21,22]
const GUIDE={
	27:["小宝塔","Limnophila sessiliflora","15–40","低","低","后景分茎插植，弱光会拔高，剪顶再插"],
	28:["超级红丁香","Ludwigia palustris ‘Super Red’","10–30","中","中","中后景分插，足光补碳发红，打头促分枝"],
	29:["小星星","Pogostemon helferi","5–10","中","中","前景肥底，露出心芽，侧芽生根后分株"],
	30:["轮叶黑藻","Hydrilla verticillata","15–40","低","低","浅滩丛生，剪茎分插，定期疏剪"],
	31:["菹草","Potamogeton crispus","15–40","中","低","偏凉缓流，浅埋带根茎段，分株繁殖"],
	4:["爪哇莫斯","Taxiphyllum barbieri","3–10","低","低","乱枝横爬，薄剪促分枝"],
	5:["铁皇冠","Microsorum pteropus","15–30","低","低","根茎横走，勿埋入砂中"],
	10:["绿宫廷","Rotala rotundifolia Green","15–30","中","中","缸内修剪高度，长茎可达 40–50 cm"],
	19:["圣诞莫斯","Vesicularia montagnei","1–3","中","低","杉形侧枝层叠，薄铺木面"],
	20:["垂泪莫斯","Vesicularia ferriei","1–3","中","低","亮绿枝梢下垂，宜绑在高处"],
	21:["火焰莫斯","Taxiphyllum sp. Flame","5–15","低","低","扭转向上，横向扩展缓慢"],
	22:["尖叶莫斯","Taxiphyllum sp. Spiky","2–10","中","低","深绿大枝，定期疏剪内层"],
	23:["蒙特卡洛","Micranthemum tweediei","3–5","中","中","圆叶沿匍匐茎蔓延，薄剪防浮起"],
	24:["迷你牛毛毡","Eleocharis pusilla Mini","3–5","中","中","分小丛栽植，走茎抽出新丛"],
	25:["迷你血心兰","Alternanthera reineckii Mini","5–10","强","中","紧凑对生，强光补碳有助发色"],
	26:["叉柱花","Staurogyne repens","5–10","中","低","剪长茎，低位萌发侧枝"],
}
static func bonus(k,light,carbon):
	if not GUIDE.has(k): return .5*light+.25*carbon
	var data=GUIDE[k]
	var need={"低":.45,"中":.85,"强":1.1}[data[3]]
	var lit=clampf(light/need,0.,1.)
	var gain=lit*.54+carbon*lit*(.18 if data[4]=="低" else .43)
	return gain-(1.-lit)*(.22 if need<.5 else .67)

static var cache={}
var rng=RandomNumberGenerator.new()

func clump(parent,k,variation):
	var key=k*10+variation
	rng.seed=key*997
	if not cache.has(key):
		var parts=[]
		for phase in 3:
			st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			if k>=27: wetland(k,phase)
			elif k in MOSS: moss(k,phase)
			else: herb(k,phase)
			st.index()
			parts.append(st.commit())
		cache[key]=parts
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.93
	mat.metallic_specular=.085
	var crown=.01
	for mesh in cache[key]:
		crown=maxf(crown,mesh.get_aabb().end.y)
		var n=MeshInstance3D.new()
		n.mesh=mesh
		n.material_override=mat
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		parent.add_child(n)
	parent.set_meta("crown",crown)

static func stage(obj,k,t,unit):
	var lateral=k in [4,19,20,22,23,24,26,29]
	var width=lerpf(.49 if lateral else .8,1.,sqrt(t))
	var height=lerpf(.7 if lateral else .38,1.,t)
	obj.scale=Vector3(width,height,width)*unit
	for i in [1,2]:
		var part=obj.get_child(i)
		var f=smoothstep(.07+.31*(i-1),.69+.3*(i-1),t)
		part.visible=f>.01
		part.scale=Vector3.ONE*maxf(.01,f)

func moss(k,phase):
	var flame=k==21
	var hanging=k==20
	var big=k==22
	for j in (8 if flame else 6):
		var a=j*2.4+phase*1.72+rng.randf_range(-.24,.24)
		var v=Vector3(cos(a),0,sin(a))
		var side=v.cross(Vector3.UP)
		var start=v*(.025+.044*phase)
		var h=rng.randf_range(.68,1.)*{4:.89,19:.47,20:.45,21:1.52,22:.93}[k]
		var reach=rng.randf_range(.42,.72) if not flame else rng.randf_range(.07,.21)
		var base=Color("14472a").lerp(Color("345b16"),rng.randf())
		var fresh=Color({4:"81b839",19:"79c946",20:"9adf46",21:"62ac36",22:"429e49"}[k])
		var last=start
		var steps=14 if flame or big else 10
		for i in range(1,steps+1):
			var t=i/float(steps)
			var y=h*t
			if hanging: y=h*(.83*sin(PI*t)-.58*t)
			elif k==19: y=h*(.86*t+.22*sin(t*PI))
			elif k==4: y*=.65+.32*sin(a+t*3.)
			var p=start+v*reach*(sin(1.65*t) if hanging else t)+Vector3.UP*y
			p+=side*sin(t*(10. if flame else 4.)+a)*.049*t
			if flame: p+=v*.049*sin(10.*t+a+1.57)
			var c=base.lerp(fresh,t*.89)
			quad(last-side*.009,p-side*.006,p+side*.006,last+side*.009,c.darkened(.19),c)
			var forward=(p-last).normalized()
			for sign_x in [-1,1]:
				var span=.055 if flame else (.28 if big else .177)*(1.09-t)
				if k==4: span=rng.randf_range(.032,.134)
				var axis=side*sign_x
				if flame: axis=axis.rotated(Vector3.UP,t*8.)
				var tip=p+(forward*.71+axis)*span+Vector3.UP*(.012 if not hanging else -.015)
				var w=forward*.009
				quad(p-w,tip,tip+w*.3,p+w,c,c.lightened(.08))
				for n in (2 if flame else 4):
					var q=p.lerp(tip,n*.24)
					var end=q+axis*.027+forward*(.05 if n%2 else -.021)
					var mid=q.lerp(end,.52)
					var edge=(end-q).cross(v+Vector3.UP*.3).normalized()*.012
					quad(q,mid-edge,end,mid+edge,c,c.lerp(fresh,.58))
			last=p

# Paired oval leaves, finely dissected whorls, and ruffled rosettes.
func wetland(k,phase):
	for j in (1 if k==29 else 2):
		var angle=phase*2.4+j*PI+rng.randf_range(-.21,.21)
		var out=Vector3(cos(angle),0,sin(angle))
		var base=out*(.08+.19*phase)
		if k==29:
			for n in 15:
				var u=n/15.
				var dir=out.rotated(Vector3.UP,n*2.4)
				leaf(base,dir,.56-.41*u,.075,.17+.45*u,.11,Color("428925").lerp(Color("b9ec45"),u),false,true)
			continue
		var h=rng.randf_range(2.4,4.3)*(1.-.105*phase)
		var last=base
		var count=12 if k==28 else 16
		for n in count:
			var t=(n+1.)/count
			var tip=base+Vector3.UP*h*(1.26*t-.26*t*t)+out*(.33*t*t+.075*sin(6.*t))
			stem(last,tip)
			last=tip
			var whorl={27:7,28:2,30:5,31:1}[k]
			for i in whorl:
				var d=out.rotated(Vector3.UP,i*TAU/whorl+n*(PI-.11 if k==31 else 1.54))
				var c=Color("205f36").lerp(Color("b3ef41"),t)
				if k==28:
					leaf(tip,d,.29,.098,.14+.069*t,.061,Color("702035").lerp(Color("ff3847"),t))
				elif k==30: leaf(tip,d,.195,.022,.103,.029,c.darkened(.22))
				elif k==31: leaf(tip,d,.52,.061,.27,.08,c.darkened(.18),false,true)
				else:
					var arm=d*(.37-.15*pow(t,6))+Vector3.UP*(.06+.117*t)
					var side=d.cross(Vector3.UP)
					quad(tip-side*.006,tip+side*.006,tip+arm+side*.004,tip+arm-side*.004,c,c)
					for m in 4:
						var f=.14+.19*m
						var a=tip+arm*f
						for sign_x in [-1,1]:
							var b=a+arm*.28+side*sign_x*(.093-.06*f)+Vector3.UP*.026
							quad(a-d*.009,a+d*.009,b+d*.004,b-d*.004,c,c.lightened(.17))

func herb(k,phase):
	for j in (5 if k in [23,24,5] else 2):
		var a=j*2.4+phase*1.63
		var v=Vector3(cos(a),0,sin(a))
		var foot=v*(.07+phase*.124)
		var h=rng.randf_range(.68,1.)
		if k==24:
			for i in 13:
				leaf(foot,v.rotated(Vector3.UP,i*2.4),rng.randf_range(.05,.32),.009,rng.randf_range(.52,1.),.082,Color("579925").lerp(Color("a7cb49"),rng.randf()))
		elif k==5:
			leaf(foot,v,.49,.13,3.46*h,.29,Color("19602b").lerp(Color("62a132"),rng.randf()),true)
		else:
			var red=k==25
			var carpet=k==23
			var top={10:4.38,23:.16,25:1.35,26:1.21}[k]*h
			var last=foot
			var count=16 if k==10 else (4 if carpet else 6)
			for n in count:
				var t=(n+1.)/count
				var p=foot+v*(.54 if carpet else .24)*t+Vector3.UP*top*t
				if k==10:
					p+=v*(.55*t*t*t)+Vector3.UP*(.32*sin(PI*t))
					if n in [6,10]:
						var side=v.rotated(Vector3.UP,n*.69)
						var bud=p
						for b in 4:
							var next=bud+side*.079+Vector3.UP*.15
							stem(bud,next)
							for sign_x in [-1,1]:
								leaf(next,side.rotated(Vector3.UP,1.57*b)*sign_x,.17,.036,.103,.042,Color("69b938"))
							bud=next
				if carpet: p.y=.035+.016*sin(n+a)
				stem(last,p)
				for sign_x in [-1,1]:
					var dir=v.rotated(Vector3.UP,n*1.57)*sign_x
					var c=Color("79213e").lerp(Color("e45154"),t) if red else Color("265b27").lerp(Color("99d749"),t)
					var w={10:.044,23:.055,25:.106,26:.099}[k]
					if carpet:
						var stalk=p+dir*.073+Vector3.UP*(.04+.14*h+.065*sin(a+n)+.077*phase)
						stem(p,stalk)
						leaf(stalk,dir,.15,.083,.051,.033,c)
					else:
						var length_x=(.25 if k==10 else .34)*rng.randf_range(.77,1.13)
						leaf(p,dir,length_x,w,rng.randf_range(.1,.24),.074,c)
				last=p
