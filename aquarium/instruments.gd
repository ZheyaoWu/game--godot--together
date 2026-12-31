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
var diffusion=preload("res://diffusion.gd").new()

func part(d,mesh,p,color,metal=0.):
	var m=MeshInstance3D.new()
	m.mesh=mesh
	m.position=p
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.metallic=metal
	mat.roughness=lerpf(.49,.21,metal)
	mat.metallic_specular=.34
	if metal>.26:
		mat.clearcoat_enabled=true
		mat.clearcoat=.16
		mat.clearcoat_roughness=.23
	if mat.albedo_color.a<1:
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.render_priority=3
		mat.roughness=.108
		mat.metallic_specular=.62
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override=mat
	d.add_child(m)
	return m

func rod(d,p,r,h,c,metal=0.,top=-1.):
	var mesh=CylinderMesh.new()
	mesh.top_radius=r if top<0 else top
	mesh.bottom_radius=r
	mesh.height=h
	mesh.radial_segments=48 if r>.112 else 24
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
	rod(d,Vector3(0,.984,z),.329,1.72,"9faeb2",.56)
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
	diffusion.build(self,d)

func refresh(s):
	for label in display: label.text="%.1f°C"%s.temp if s.wet else "— °C"
	for label in quality: label.text="%.1f"%clampf(100-s.waste-s.chlorine,0,100) if s.wet else "—"
	dye.material_override.albedo_color=Color("206dcf").lerp(Color("8ccf42"),clampf((s.co2-3.)/17.,0.,1.))

# Same outer dimensions as the original case. Share the rounded shell only,
# so indicators, switch colours and preview materials remain independent.
static var shells={}
static func shell(size):
	if shells.has(size): return shells[size]
	var r=minf(.046,minf(size.x,minf(size.y,size.z))*.19)
	var cube=BoxMesh.new()
	cube.size=size
	cube.subdivide_width=5
	cube.subdivide_height=5
	cube.subdivide_depth=5
	var a=cube.get_mesh_arrays()
	var vertices=a[Mesh.ARRAY_VERTEX]
	var normals=a[Mesh.ARRAY_NORMAL]
	var inner=size*.5-Vector3.ONE*r
	for j in vertices.size():
		var q=vertices[j]
		for axis in 3:
			var step=roundi(absf(q[axis])*6./size[axis])
			if step==1: q[axis]=signf(q[axis])*inner[axis]
			elif step==2: q[axis]=signf(q[axis])*(inner[axis]+r*.41)
		var core=q.clamp(-inner,inner)
		normals[j]=(q-core).normalized()
		vertices[j]=core+normals[j]*r
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	shells[size]=result
	return result

func polish(root):
	for m in root.find_children("*","MeshInstance3D",true,false):
		if not m.mesh is BoxMesh or not m.material_override is StandardMaterial3D: continue
		var size=m.mesh.size
		if size.length()<.166 or minf(size.x,minf(size.y,size.z))<.023: continue
		m.mesh=shell(size)
		var mat=m.material_override
		mat.roughness=.406
		mat.metallic_specular=.39
		mat.metallic=.14
		mat.clearcoat_enabled=true
		mat.clearcoat=.14
		mat.clearcoat_roughness=.29

func hardware(devices,pump):
	for sign_x in [-1.,1.]:
		for side in [-1.,1.]:
			face(devices[3],Vector3(sign_x*.322,2.206,side*.081),.013,.011,CHROME)
			face(devices[4],Vector3(sign_x*.292,2.329,.1+side*.11),.012,.01,INK)
		rod(devices[4],Vector3(sign_x*.13,2.077,.12),.052,.024,BRASS,.58)
		for y in [2.79,3.52]:
			face(devices[8],Vector3(sign_x*.571,y,-.044),.026,.03,CHROME)
		tank.box(devices[2],Vector3(0,4.364,.054+sign_x*.105),Vector3(6.79,.031,.036),"758287")
		var x=3.371*sign_x
		face(devices[2],Vector3(x,4.066,.129),.037,.028,CHROME)
		tank.box(devices[2],Vector3(x,3.847,.044),Vector3(.16,.078,.219),"253238")
		face(pump,Vector3(.157*sign_x,-.144,-.033),.024,.023,CHROME)
	for j in 9:
		var a=TAU*j/9.
		rod(devices[1],Vector3(.087*cos(a),3.158,.14+.087*sin(a)),.008,.073,INK)
	for y in [2.782,3.098]: rod(devices[1],Vector3(0,y,.14),.126,.024,CHROME,.67)
	for y in [1.884,2.019,2.235]:
		rod(devices[5],Vector3(0,y,.314),.126 if y<1.9 else .071,.012,CHROME,.54)
	for j in 7:
		rod(devices[6],Vector3(0,2.112+j*.039,-.57),.113 if j<4 else .076,.013,CHROME,.53)
	for y in [-.43,-.33,-.23]:
		tank.box(pump,Vector3(0,y,-.034),Vector3(.26,.026,.023),"1c3139")
	rod(pump,Vector3(0,-.38,.21),.087,.058,CHROME,.41)
	for item in devices+[pump]: polish(item)
