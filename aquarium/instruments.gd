extends RefCounted

const INK="142f38"
const CHROME="c3d5da"
const BRASS="eeb453"
const GLASS="a0edf466"
var tank
var display=[]
var quality=[]
var dye
var gauges
var bubbles=[]

func part(d,mesh,p,color,metal=0.):
	var m=MeshInstance3D.new()
	m.mesh=mesh
	m.position=p
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.metallic=metal
	mat.roughness=.24
	if mat.albedo_color.a<1:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.render_priority=3
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override=mat
	d.add_child(m)
	return m

func rod(d,p,r,h,c,metal=0.,top=-1.):
	var mesh=CylinderMesh.new()
	mesh.top_radius=r if top<0 else top
	mesh.bottom_radius=r
	mesh.height=h
	mesh.radial_segments=32
	mesh.rings=1
	return part(d,mesh,p,c,metal)

func ball(d,p,r,c):
	var mesh=SphereMesh.new()
	mesh.radius=r
	mesh.height=2*r
	mesh.radial_segments=24
	mesh.rings=12
	return part(d,mesh,p,c)

func face(d,p,r,h,c):
	var m=rod(d,p,r,h,c)
	m.rotation.x=PI/2
	return m

func text(d,p,words,size,c,side=1):
	var l=Label3D.new()
	l.position=p
	l.rotation.y=0 if side==1 else PI
	l.font_size=72
	l.pixel_size=size/72.
	l.outline_size=3
	l.modulate=Color(c)
	l.text=words
	l.double_sided=false
	d.add_child(l)
	return l

var heat_led
func setup(t,devices):
	tank=t
	var h=devices[1]
	rod(h,Vector3(0,1.88,.14),.091,2.08,GLASS)
	rod(h,Vector3(0,1.87,.14),.067,2.01,"35434b",.45)
	for j in 23:
		rod(h,Vector3(0,.96+j*.059,.14),.073,.026,"dc7439",.34)
	for y in [1.37,2.53]:
		face(h,Vector3(0,y,.041),.132,.07,INK)
		rod(h,Vector3(0,y,.14),.11,.094,INK)
	rod(h,Vector3(0,2.94,.14),.123,.36,INK)
	rod(h,Vector3(0,3.16,.14),.086,.085,"d75537")
	heat_led=ball(h,Vector3(0,2.96,.256),.04,"f99839")
	var therm=devices[3]
	tank.box(therm,Vector3(0,2.35,0),Vector3(.77,.45,.119),"bccdc8")
	for side in [-1,1]:
		tank.box(therm,Vector3(0,2.35,side*.066),Vector3(.71,.39,.026),"091f27")
		display.append(text(therm,Vector3(0,2.32,side*.087),"",.174,"c5ffe7",side))
		text(therm,Vector3(0,2.49,side*.086),"TEMP",.061,"72cfeb",side)
		face(therm,Vector3(.283*side,2.49,.084*side),.018,.014,"81ffbf")
	var q=devices[4]
	tank.box(q,Vector3(0,2.58,.1),Vector3(.66,.59,.21),"e4eeec")
	for side in [-1,1]:
		var z=.1+side*.117
		tank.box(q,Vector3(0,2.63,z),Vector3(.58,.388,.03),INK)
		text(q,Vector3(0,2.74,z+.022*side),"WATER",.079,"8bdbee",side)
		quality.append(text(q,Vector3(0,2.56,z+.023*side),"",.158,"deffac",side))
		for j in 3: face(q,Vector3((j-1)*.133,2.365,z),.042,.023,[INK,"38a9ac",INK][j])
	for x in [-.13,.13]:
		rod(q,Vector3(x,2.2,.12),.063,.17,INK)
		rod(q,Vector3(x,1.94,.12),.042,.43,CHROME,.62)
		rod(q,Vector3(x,1.72,.12),.056,.11,INK)
		ball(q,Vector3(x,1.65,.12),.034,"6dd4d9")
	var drop=devices[5]
	face(drop,Vector3(0,2.47,.052),.189,.078,"81c3ccaf")
	face(drop,Vector3(0,2.47,.162),.055,.18,CHROME)
	ball(drop,Vector3(0,2.46,.314),.213,GLASS)
	dye=ball(drop,Vector3(0,2.405,.314),.163,"469eff")
	dye.scale.y=.74
	rod(drop,Vector3(0,2.14,.314),.068,.29,GLASS)
	rod(drop,Vector3(0,1.94,.314),.122,.137,GLASS,0.,.068)
	rod(drop,Vector3(0,1.87,.314),.13,.02,CHROME)
	text(drop,Vector3(0,2.413,.491),"CO₂",.091,"ffffff")
	supply(devices[6])

func supply(d):
	var z=-.57
	rod(d,Vector3(0,.984,z),.329,1.72,"237f87",.37)
	rod(d,Vector3(0,.126,z),.352,.145,INK)
	rod(d,Vector3(0,1.91,z),.33,.16,CHROME,.51,.28)
	rod(d,Vector3(0,2.049,z),.28,.123,CHROME,.51,.108)
	rod(d,Vector3(0,2.17,z),.112,.16,BRASS,.62)
	rod(d,Vector3(0,2.313,z),.073,.187,BRASS,.5)
	rod(d,Vector3(0,2.434,z),.152,.09,INK)
	for y in [.41,1.53,1.63]: rod(d,Vector3(0,y,z),.332,.035,"d5ebdf")
	gauges=Node3D.new()
	d.add_child(gauges)
	gauges.position.z=z
	text(gauges,Vector3(0,1.19,.341),"CO₂",.19,"effffc")
	text(gauges,Vector3(0,.92,.341),"AQUA",.078,"fff4af")
	face(gauges,Vector3(0,2.26,.161),.09,.32,BRASS)
	face(gauges,Vector3(0,2.26,.34),.132,.123,INK)
	face(gauges,Vector3(0,2.26,.405),.091,.014,"395761")
	for i in 14:
		var a=TAU*i/14.
		face(gauges,Vector3(.124*sin(a),2.26+.124*cos(a),.355),.013,.095,"3c5962")
	text(gauges,Vector3(0,2.26,.421),"− +",.065,"ffffff")
	for side in [-1,1]:
		var p=Vector3(.176*side,2.52,.213)
		rod(gauges,p+Vector3(0,-.17,0),.04,.201,BRASS,.48)
		face(gauges,p,.164,.124,INK)
		face(gauges,p+Vector3.BACK*.066,.145,.023,CHROME)
		face(gauges,p+Vector3.BACK*.081,.125,.012,"fff4db")
		text(gauges,p+Vector3(0,-.065,.098),"BAR",.038,INK)
		for j in 11:
			var a=(j-5)*.442
			var tick=tank.box(gauges,p+Vector3(-sin(a)*.098,cos(a)*.098,.091),Vector3(.009,.029,.008),INK if j>2 else "c64931")
			tick.rotation.z=a
		var needle=tank.box(gauges,p+Vector3(side*.028,.026,.098),Vector3(.012,.102,.008),"d33522")
		needle.rotation.z=-side*.81
		face(gauges,p+Vector3.BACK*.105,.019,.013,INK)
	# A fixed rim loop bridges the dry regulator and the submerged ceramic disc.
	face(d,Vector3(.178,2.297,-.486),.041,.218,BRASS)
	rod(d,Vector3(.178,2.54,-.38),.05,.53,GLASS)
	rod(d,Vector3(.178,2.802,-.38),.063,.065,BRASS)
	rod(d,Vector3(.178,3.39,-.38),.025,1.2,"d7eee8be")
	face(d,Vector3(.178,3.98,-.06),.026,.68,"d7eee8be")
	for edge in [-.38,.26]: ball(d,Vector3(.178,3.98,edge),.033,CHROME)
	face(d,Vector3(0,1.3,.11),.119,.226,"509794ac")
	rod(d,Vector3(0,1.216,.274),.19,.146,GLASS)
	rod(d,Vector3(0,1.294,.274),.175,.046,"f6dfc6")
	rod(d,Vector3(.178,2.61,.26),.025,2.74,"b4e6e7ca")
	var mist=Node3D.new()
	d.add_child(mist)
	for j in 19: bubbles.append(ball(mist,Vector3.ZERO,.009+.004*(j%3),"ddffffbd"))

func refresh(s):
	for label in display: label.text="%.1f°C"%s.temp if s.wet else "— °C"
	for label in quality: label.text="%.1f"%clampf(100-s.waste-s.chlorine,0,100) if s.wet else "—"
	dye.material_override.albedo_color=Color("206dcf").lerp(Color("8ccf42"),clampf((s.co2-3.)/17.,0.,1.))

func bubble_motion(s):
	for j in bubbles.size():
		var t=fposmod(s.playtime*.51+j*.618,1.)
		var b=bubbles[j]
		b.visible=s.wet
		b.position=Vector3(.099*sin(j*13.+t*6.),1.33+1.98*t,.31+.062*cos(t*5.+j))
