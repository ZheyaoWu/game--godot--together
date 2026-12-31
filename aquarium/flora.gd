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
			start_mesh()
			if k>=27: wetland(k,phase)
			elif k in MOSS: moss(k,phase)
			else: herb(k,phase)
			parts.append(finish_mesh())
		cache[key]=parts
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://macrophyte.gdshader")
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
					var mid=q.lerp(end,.41)+v*.004
					var edge=(end-q).cross(v+Vector3.UP*.3).normalized()*(.007+.002*sin(a+n))
					var base_edge=edge*.21
					var tint=c.lerp(fresh,.34)
					quad(q-base_edge,mid-edge,mid+edge,q+base_edge,c,tint)
					var bend=mid.lerp(end,.57)+v*.002
					quad(mid-edge,bend-edge*.68,bend+edge*.68,mid+edge,tint,tint)
					quad(bend-edge*.68,end-edge*.04,end+edge*.04,bend+edge*.68,tint,c.lerp(fresh,.61))
			last=p

# A curved rachis carries alternate, tapered pinnae. Keep the tip translucent.
func feather(p,d,size,lift,c):
	var side=d.cross(Vector3.UP)
	var last=p
	var roll=rng.randf_range(-.66,.66)
	for i in 6:
		var t=(i+1.)/6.
		var q=p+d*size*t+Vector3.UP*(lift*t+size*.18*sin(t*PI))
		var w=side*(.008-.004*t)
		quad(last-w,q-w,q+w,last+w,c.darkened(.14),c)
		if i<5:
			var across=side.rotated(d,roll+.26*sin(4.*t))
			for signum in [-1.,1.]:
				var root=q.lerp(last,.28 if signum>0 else .53)
				var wing=across*signum*size*(.41-.255*t)
				var shoulder=root+wing*.66+d*size*.083+Vector3.UP*(.019+.038*t)
				var tip=root+wing+d*size*.237+Vector3.UP*(.025+lift*.25)
				var r=d*(.0054+.0017*cos(t*12.+roll))
				quad(root-r*.56,shoulder-r,shoulder+r,root+r*.56,c,c)
				var bend=shoulder.lerp(tip,.57)+across*.005+Vector3.UP*.004
				var edge=r.rotated(across,.54*sin(t*12.+roll))*.65
				quad(shoulder-r,bend-edge,bend+edge,shoulder+r,c,c)
				quad(bend-edge,tip-r*.07,tip+r*.07,bend+edge,c,c.lightened(.041))
		last=q

func shoot(k,p,axis,h,nodes,young=false):
	var age=rng.randf()
	var root=p
	var last=p
	var drift=axis.cross(Vector3.UP)*rng.randf_range(-.29,.29)
	var spread=rng.randf_range(.24,.51) if not young else .26
	var azimuth=rng.randf_range(0.,TAU)
	var colors={
		27:["134a30","9ec454"],28:["422533","a72e24"],30:["164637","74ae52"],
		31:["153f2a","69934a"],10:["154331","8db643"],25:["482039","a94d40"],26:["16432a","86bb49"]}
	var old=Color(colors[k][0])
	var red=k in [25,28]
	var stalk_tint=Color("803832" if red else "446630")
	var tip_tint=Color("bd7042" if red else "9bb84f")
	var fresh=Color(colors[k][1]).lerp(Color("c98253" if k in [25,28] else "d5da71"),age*.29)
	for n in nodes:
		var t=(n+1.)/nodes
		var f=t+.17*sin(PI*t)/PI+.14*sin(13.*n+age*31.)*(1.-t)/nodes
		var tip=root+Vector3.UP*h*f+axis*spread*(t+.32*sin(4.*t))
		tip+=drift*(sin(t*5.)*.49+t*t)+axis*(.038*sin(t*11.+age*4.)*t)
		var stalk=stalk_tint.lerp(tip_tint,t*t*.71)
		stem(last,tip,stalk,(.0093-.0048*t)*(.72 if young else 1.),.964)
		last=tip
		# Fine adventitious roots bend down from submerged basal nodes.
		if k in [10,28,26] and n in [1,3,5] and not young and age<.68:
			for j in 2:
				var strand=tip
				for m in 5:
					var u=(m+1.)/5.
					var rootlet=tip+axis*.069*sin(PI*u+j*.54)+drift*.14*u-Vector3.UP*(.11+age*.15+.072*j)*u
					stem(strand,rootlet,Color("af9460"),.0029*(1.15-u),.68)
					strand=rootlet
		if not young and n==int(nodes*lerpf(.22,.48,age)):
			shoot(k,tip,axis.rotated(Vector3.UP,1.52+age),h*rng.randf_range(.25,.43),maxi(4,nodes/2),true)
		# Short axillary shoots break the alternating pairs on mature stems.
		if not young and k in [10,25,26,28] and n%4==2 and t>.27 and t<.89:
			var d=axis.rotated(Vector3.UP,azimuth+age*.67)
			var node=tip
			for m in 3:
				var tip_dir=d.rotated(Vector3.UP,1.61*m)
				var bud=node+d*(.047-.011*m)+Vector3.UP*(.036+.018*age)
				var tint=old.lerp(fresh,.39+.49*t+.05*m)
				stem(node,bud,stalk,.0039,.83)
				for side in [-1.,1.]:
					leaf(bud,tip_dir*side,.124-.031*m,.023-.004*m,.045+.019*m,.018,tint)
				node=bud
		var whorl={27:6,28:2,30:5,31:1,10:2,25:2,26:2}[k]
		azimuth+=(2.86 if k==31 else 1.51)+rng.randf_range(-.31,.31)
		var flush=smoothstep(.74,1.,t)
		var size=(.8 if young else 1.)*(1.-.46*flush)*(.79+.21*sin(PI*t))
		for i in whorl:
			var d=axis.rotated(Vector3.UP,azimuth+TAU*i/whorl+rng.randf_range(-.14,.14))
			var s=size*rng.randf_range(.75,1.22)
			var lift=rng.randf_range(-.072,.108)+.085*t+.126*flush
			var c=old.lerp(fresh,clampf(.11+.81*t+rng.randf_range(-.15,.105),0.,1.))
			if k==27:
				feather(tip,d,.408*s,lift,c)
			else:
				var length_x={28:.335,30:.241,31:.49,10:.297,25:.32,26:.312}[k]
				var width={28:.076,30:.021,31:.062,10:.041,25:.095,26:.077}[k]
				var petiole=tip+d*(.032+.015*sin(n*4.+age))*s+Vector3.UP*.019
				stem(tip,petiole,stalk,.0041,.71)
				leaf(petiole,d,length_x*s,width*s*(.97+.095*cos(n*3.+age)),lift*.92,.019+.04*s+.017*sin(azimuth+n),c,false,k==31)

	# Young paired leaves cup the growing point, with a tiny lateral bud.
	if k in [10,25,26,28]:
		for j in 4:
			var tip_dir=axis.rotated(Vector3.UP,azimuth+j*1.57)
			var tint=fresh.lerp(Color("c68e5b" if k in [25,28] else "b6c956"),.24)
			leaf(last,tip_dir,.112-.018*j,.022-.002*j,.097+.025*sin(j*3.7+age),.008,tint)

func wetland(k,phase):
	for j in (1 if k==29 else 2):
		var angle=phase*2.4+j*PI+rng.randf_range(-.45,.45)
		var out=Vector3(cos(angle),0,sin(angle))
		var base=out*(.08+.137*phase)
		if k==29:
			for n in 18:
				var u=n/18.
				var dir=out.rotated(Vector3.UP,n*2.4)
				leaf(base,dir,(.56-.41*u)*rng.randf_range(.69,1.13),.069,.07+.47*u,.103,Color("285c2e").lerp(Color("afcb4b"),u),false,true)
			continue
		var h=rng.randf_range(2.7,4.36)*(1.-.11*phase)
		shoot(k,base,out,h,rng.randi_range(12,16))

func meadow(p,v):
	# Narrow grass culms need an arch and a round bend, not a broad midrib.
	for i in 23:
		var d=v.rotated(Vector3.UP,i*2.4)
		var side=d.cross(Vector3.UP)
		var width=rng.randf_range(.004,.009)
		var h=rng.randf_range(.32,.98)
		var s=rng.randf_range(.062,.416)
		var c=Color("194e33").lerp(Color("99ba43"),rng.randf())
		var q=p+d*rng.randf_range(.01,.068)
		var last=q
		var w=side*width
		for n in 9:
			var t=(n+1.)/9.
			var tip=q+d*s*t*t+side*h*.057*sin(PI*t)+Vector3.UP*h*(t+.13*sin(PI*t)-.47*s*t*t*t)
			var r=side.rotated(Vector3.UP,.68*sin(t*3.1+i*2.4))*width*(1.-.94*pow(t,2.6))
			quad(last-w,tip-r,tip+r,last+w,c.darkened(.48*(1.-t)),c.darkened(.39*(1.-t)))
			w=r
			last=tip

func herb(k,phase):
	for j in (6 if k in [23,24,5] else 2):
		var a=j*2.4+phase*1.63+rng.randf_range(-.29,.29)
		var v=Vector3(cos(a),0,sin(a))
		var foot=v*(.05+phase*.126)
		var h=rng.randf_range(.6,1.04)
		if k==24:
			meadow(foot,v)
		elif k==5:
			var axis=v.rotated(Vector3.UP,rng.randf_range(-.36,.36))
			var petiole=foot+axis*.096+Vector3.UP*rng.randf_range(.2,.54)
			stem(foot,petiole)
			var c=Color("0f4325").lerp(Color("55993e"),rng.randf())
			leaf(petiole,axis,.31+.64*(1.-h),rng.randf_range(.059,.119),h*rng.randf_range(2.18,3.46),.23,c,true)
		elif k==23:
			var last=foot
			for n in 6:
				var dir=v.rotated(Vector3.UP,rng.randf_range(-.51,.51))
				var p=last+dir*.084
				p.y=.024+.017*sin(n+a)
				stem(last,p)
				for signum in [-1.,1.]:
					var d=dir.rotated(Vector3.UP,signum*1.25)
					var stalk=p+d*.051+Vector3.UP*rng.randf_range(.04,.17)*h+Vector3.UP*.043*phase
					stem(p,stalk)
					var c=Color("286331").lerp(Color("a3cd53"),rng.randf_range(.13,.97))
					var size=rng.randf_range(.68,1.13)
					leaf(stalk,d,.117*size,.065*size,rng.randf_range(.024,.087),.026,c)
				last=p
		else:
			shoot(k,foot,v,{10:4.38,25:1.35,26:1.21}[k]*h,17 if k==10 else 7)
