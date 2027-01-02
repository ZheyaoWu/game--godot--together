extends RefCounted

# A single indexed mesh per furnishing. Cache only geometry, so moving or
# packing one instance never changes any other room or the shop preview.
static var models={}
const CLOTH=["d7c5a4","f4e4ce","788c63","ae6946","c6a376","638598","427359"]
const ACCENT=["50716a","c7967a","ded4a4","605750","386369","c6a771","cca36d"]
const WOOD=["a87b50","c39770","8f6843","684638","71482f","55413a","543930"]
const INK=["635c50","927052","645849","312c28","342d2a","252e39","192e29"]
var cloth
var accent
var walnut
var dark
var st
var count=0
var rng=RandomNumberGenerator.new()
const UP=Vector3.UP
const GOLD="ca9b5a"
const IVORY="efe5cb"

# Bake only the mesh, on a detached builder per item. Materials and
# geometry are shared, but placement and lights belong to each instance.
static func prepare(items,style):
	for item in items:
		new().bake(item,style)

func bake(item,style):
	var key=item*10+style
	if not models.has(key):
		cloth=CLOTH[style]
		accent=ACCENT[style]
		walnut=WOOD[style]
		dark=INK[style]
		rng.seed=851+item
		st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match item:
			47:
				# Follow the seat crowns and tuck the throw against the back cushions.
				for x in [-4.52,0.,4.52]:
					welt(Vector3(x,2.24,.48),Vector2(2.24,2.535),.43,"6b8194")
				accent="ae8459"
				throw_rug(Vector3(-3.85,2.825,3.03),3.49,.43,false)
			48: inkstone()
			51: divan()
			52: tea()
			53: court()
			54: table()
			55: credenza()
			56: hearth()
			57: chaise()
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://house_surface.gdshader")
		st.set_material(mat)
		models[key]=st.commit()

func build(n,item,style):
	bake(item,style)
	var key=item*10+style
	var m=MeshInstance3D.new()
	m.mesh=models[key]
	n.add_child(m)
	if item==47: n.contact(0,0,15.,5.6)
	else: n.contact(0,0,m.mesh.get_aabb().size.x,m.mesh.get_aabb().size.z)
	if item in [47,51,54,57]:
		var rug=MeshInstance3D.new()
		rug.mesh=PlaneMesh.new()
		rug.mesh.size=Vector2(20.2,16.) if item==51 else Vector2(22.,15.6) if item==54 else Vector2(13.2,8.36)
		rug.position=Vector3(0,.006,2.82 if item==51 else 0.)
		if item==47:
			rug.mesh.size=Vector2(20.2,14.9)
			rug.position.z=3.68
		rug.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var weave=ShaderMaterial.new()
		weave.shader=preload("res://kilim.gdshader")
		weave.set_shader_parameter("wool",Color(CLOTH[style]).lerp(Color("bb9c76"),.47))
		weave.set_shader_parameter("border",Color(ACCENT[style]))
		weave.set_shader_parameter("oval",item==51)
		weave.set_shader_parameter("dining",item==54)
		if item==47:
			weave.set_shader_parameter("wool",Color("bba894"))
			weave.set_shader_parameter("border",Color("38514b"))
		rug.material_override=weave
		n.add_child(rug)
	if item in [47,48]: return
	var light=OmniLight3D.new()
	n.add_child(light)
	light.position=[Vector3(0,10.9,2.),Vector3(0,5.,0),Vector3(1.,12.,1.),Vector3(0,11.,0),Vector3(0,8.1,3.),Vector3(0,3.4,2.65),Vector3(0,9.3,1.6)][item-51]
	light.light_color=Color(["ffdfa8","ffdda6","ffe7af","ffdb98","ffce89","ff9948","ffda9a"][item-51])
	light.omni_range=[21.,9.,19.,23.,15.,16.,16.][item-51]
	light.omni_attenuation=.83
	light.light_energy=[6.8,1.13,5.6,7.6,3.6,3.5,4.3][item-51]
	light.light_specular=.09

func ink(hue,material):
	st.set_color(Color(hue).srgb_to_linear())
	st.set_uv(Vector2(material,0))

func point(v,normal):
	st.set_normal(normal)
	st.add_vertex(v)
	count+=1

func quad(a,b,c,d):
	for idx in [a,b,c,a,c,d]: st.add_index(idx)

# Project rounded box faces onto a smaller rectangular core. Normals remain
# continuous through the bevels, including the three-way corner patches.
func block(p,dims,r,hue,kind=0,rot=Basis.IDENTITY):
	ink(hue,kind)
	var half=dims*.5
	r=minf(r,minf(half.x,minf(half.y,half.z))*.99)
	var inner=half-Vector3.ONE*r
	for k in 3:
		var u=(k+1)%3
		var v=(k+2)%3
		for side in [-1,1]:
			var start=count
			var a=half[u]
			var b=half[v]
			var grid=8 if r>.1 else 4
			for y in ([-b,.42*r-b,.73*r-b,r-b,b-r,b-.73*r,b-.42*r,b] if grid==8 else [-b,r-b,b-r,b]):
				for x in ([-a,.42*r-a,.73*r-a,r-a,a-r,a-.73*r,a-.42*r,a] if grid==8 else [-a,r-a,a-r,a]):
					var q=Vector3.ZERO
					q[k]=half[k]*side
					q[u]=x
					q[v]=y
					var c=q.clamp(-inner,inner)
					var norm=(q-c).normalized()
					point(p+rot*(c+norm*r),rot*norm)
			for j in grid-1:
				for i in grid-1:
					var t=start+j*grid+i
					quad(t,t+1,t+grid+1,t+grid)

# Turn a profile of (radius, height) around the local vertical.
func turn(p,profile,hue,kind=0,scale=Vector3.ONE,steps=32):
	ink(hue,kind)
	var start=count
	for j in profile.size():
		var d=profile[mini(j+1,profile.size()-1)]-profile[maxi(j-1,0)]
		for i in steps:
			var a=TAU*i/steps
			var axis=Vector3(cos(a),0,sin(a))
			point(p+scale*(axis*profile[j].x+UP*profile[j].y),((axis*d.y-UP*d.x)/scale).normalized())
			if j:
				var b=start+j*steps
				var k=b+(i+1)%steps
				quad(b+i,k,k-steps,b+i-steps)

func disc(p,r,h,hue,kind=0,stretch=1.,steps=28):
	var e=minf(h*.21,r*.16)
	turn(p,[Vector2(0,0),Vector2(r-e,0),Vector2(r,e),Vector2(r,h-e),Vector2(r-e,h),Vector2(0,h)],hue,kind,Vector3(1,1,stretch),steps)

func vessel(p,s,hue):
	var profile=[Vector2(.31,0),Vector2(.38,.07),Vector2(.54,.33),Vector2(.55,.55),Vector2(.46,.75),Vector2(.24,.94),Vector2(.23,1.12),Vector2(.27,1.17),Vector2(.2,1.17),Vector2(.19,1.02),Vector2(0,.95)]
	turn(p,profile,hue,2,Vector3.ONE*s)

func rod(a,b,w,hue,kind=0):
	ink(hue,kind)
	var axis=a.direction_to(b)
	var v=axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else UP).normalized()
	var start=count
	for i in 8:
		var normal=v.rotated(axis,i*TAU/8.)
		point(a+normal*w,normal)
		point(b+normal*w*.88,normal)
		var j=start+i*2
		var k=start+((i+1)%8)*2
		quad(j,k,k+1,j+1)

func pillow(p,hue,yaw,roll):
	# Rounded cotton case, pinched along the welt with a fuller centre.
	var rot=Basis.from_euler(Vector3(-.21,yaw,roll))
	ink(hue,1)
	var start=count
	var steps=20
	var stride=37
	for j in steps+1:
		var v=j*PI/steps-PI*.5
		var z=signf(sin(v))*pow(absf(sin(v)),.66)
		var r=pow(maxf(0.,cos(v)),.61)
		for k in stride:
			var a=k*TAU/(stride-1)
			var x=signf(cos(a))*pow(absf(cos(a)),.47)*r
			var y=signf(sin(a))*pow(absf(sin(a)),.47)*r
			var pinch=sin(19.*a+yaw)*.028*pow(r,5.)
			var q=Vector3(x*(1.28+.15*y*y+pinch),y*(1.17+.13*x*x+pinch),z*(.69+.12*pinch))
			q.z+=z*(.03*sin(8.*x+yaw)+.055*cos(y*8.+3.*x)-.13*exp(-7.*(x*x+y*y)))
			var norm=Vector3(x*x*x,y*y*y,z*2.17).normalized()
			point(p+rot*q,rot*norm)
			if k and j:
				var b=start+j*stride+k
				quad(b-1,b,b-stride,b-stride-1)
	for k in range(1,stride):
		var a=k*TAU/(stride-1)
		rod(p+rot*stitch(a-TAU/(stride-1)),p+rot*stitch(a),.026,hue,1)

func stitch(a):
	var x=signf(cos(a))*pow(absf(cos(a)),.47)
	var y=signf(sin(a))*pow(absf(sin(a)),.47)
	return Vector3(x*(1.28+.15*y*y),y*(1.17+.13*x*x),0.)

# Upholstery follows a circular rail. Rounded profile rings give the seat
# and back separate rolled edges, with a brass line in the recessed base.
func crescent(profile,hue,kind,a,b):
	ink(hue,kind)
	var start=count
	var steps=ceili((b-a)*39.)
	var stride=profile.size()
	for i in steps+1:
		var angle=lerpf(a,b,float(i)/steps)
		var dir=Vector3(sin(angle),0,-cos(angle))
		for j in stride:
			var k=(j+1)%stride
			var tan=profile[k]-profile[(j+stride-1)%stride]
			var q=profile[j]
			var t=float(i)/steps
			if kind==1:
				var edge=smoothstep(.66,1.,absf(2.*t-1.))
				q.y+=(.093*sin(PI*t)-.17*edge)*smoothstep(1.96,2.52,q.y)
				q.x+=.116*edge*(1.-smoothstep(6.25,7.,q.x))
			elif kind==0 and q.y>3.:
				q.y+=.19*sin(6.1*angle+.31)+.054*cos(17.*angle)-.67*pow(absf(angle)/.84,5.)
				q.x+=.076*sin(11.*angle)
			point(Vector3(0,0,7.6)+dir*q.x+UP*q.y,(dir*tan.y-UP*tan.x).normalized())
			var m=start+i*stride
			if i: quad(m+j,m+k,m+k-stride,m+j-stride)
	for angle in [a,b]:
		var edge=count
		var direction=Vector3(sin(angle),0,-cos(angle))
		var norm=Vector3(cos(angle),0,sin(angle))*(-1. if angle==a else 1.)
		for q in profile: point(Vector3(0,0,7.6)+direction*q.x+UP*q.y,norm)
		for j in range(1,stride-1):
			for index in [edge,edge+j,edge+j+1]: st.add_index(index)

func divan():
	crescent([Vector2(6.7,.1),Vector2(11.6,.1),Vector2(11.6,.84),Vector2(6.7,.84)],dark,0,-.81,.81)
	crescent([Vector2(6.66,.32),Vector2(11.64,.32),Vector2(11.64,.43),Vector2(6.66,.43)],"ffd597",4,-.81,.81)
	crescent([Vector2(10.,.7),Vector2(11.6,.63),Vector2(12.12,1.),Vector2(12.18,4.68),Vector2(11.92,5.18),Vector2(11.3,5.34),Vector2(10.86,5.12),Vector2(10.31,4.47)],walnut,0,-.84,.84)
	for i in 4:
		var a=-.84+i*.42
		crescent([Vector2(6.42,.77),Vector2(10.91,.77),Vector2(11.,2.2),Vector2(10.58,2.66),Vector2(8.4,2.76),Vector2(6.36,2.64),Vector2(6.03,2.21),Vector2(6.01,1.13)],cloth,1,a+.002,a+.418)
	for i in 5:
		var angle=(i-2)*.307
		pillow(Vector3(9.94*sin(angle),3.95,7.6-9.94*cos(angle)),accent if i%2==0 else cloth,-angle,.1*cos(i*4.))

	for y in [1.16,2.32]:
		for j in 74:
			var a=-.837+1.674*j/74.
			var b=a+1.674/74.
			var r=5.99 if y<2. else 6.08
			rod(Vector3(r*sin(a),y,7.6-r*cos(a)),Vector3(r*sin(b),y,7.6-r*cos(b)),.033,cloth,1)
	throw_rug(Vector3(-3.26,2.76,2.48),3.71,.55,true)

func throw_rug(p,length_v,r,curved):
	var start=count
	var last=[]
	for j in 49:
		var t=j/48.
		var a=smoothstep(.51,.78,t)*PI*.5
		for k in 55:
			var u=k/54.
			var wave=TAU*(4.15*u+.083*sin(u*9.+t*4.)+.068*sin(14.*u-t*3.1))
			var fold=.087*sin(wave)+.029*sin(wave*2.+.23)+.039*sin(11.*u)
			var x=(u-.5)*(2.9-.23*t)+.33*t+.065*sin(t*9.+u)
			var rise=r+.121+fold if curved else r+.167+fold*.76
			var z=sin(a)*rise-r-length_v*maxf(0.,1.-t/.51)
			if curved: z+=sqrt(maxf(0.,36.-p.x*p.x))-sqrt(maxf(0.,36.-pow(p.x+x,2.)))
			var fall=cos(a)*rise-r-5.5*maxf(0.,t-.78)
			var spot=p+Vector3(x,fall,z)
			var norm=Vector3(-.64*cos(wave)-.27*cos(wave*2.+.23),cos(a),sin(a)).normalized()
			ink(IVORY if k in [2,4,50,52] or j in [41,43,44] else accent,1)
			point(spot,norm)
			if k and j:
				var b=start+j*55+k
				quad(b-56,b-55,b,b-1)
			if j==48: last.append(spot)
	for j in 55:
		var a=last[j]
		var b=a+Vector3(.035*sin(j),-.17-.045*sin(j*3.),.07)
		rod(a,b,.023,accent if j%4 else IVORY,1)

func leaf(p,d,w,hue):
	var start=count
	var across=d.cross(UP).normalized()
	var bow=d.length()*.18
	var twist=rng.randf_range(-.92,.92)
	for k in 9:
		var t=k/8.
		var arch=sin(PI*t)
		var mid=p+d*t+UP*bow*arch+across*w*.32*sin(t*3.8)
		var tangent=(d+UP*(bow*PI*cos(PI*t))).normalized()
		var side=across.rotated(tangent,twist*(t+.27))
		var up=side.cross(tangent).normalized()
		for j in 5:
			var v=(j-2)*.5
			var width=w*pow(maxf(.001,arch),.78)*(1.23-.51*t)
			var n=(up+side*(v*.64+.09*sin(t*12.))).normalized()
			var c=Color(hue).lerp(Color("cace60"),(.24 if j==2 else .025)+t*.08).darkened(.23*(1.-t))
			ink(c,5)
			st.set_uv(Vector2(5.+v*.18,t))
			point(mid+width*(side*v+up*(.11-.26*v*v)),n)
			if k and j:
				var b=start+k*5+j
				quad(b-6,b-5,b,b-1)

func spray(p,height):
	for j in 5:
		var theta=j*2.4
		var dir=Vector3(cos(theta),0,sin(theta))
		var tip=p+(UP*(.69+.31*rng.randf())+dir*.52)*height
		var last=p
		for k in 8:
			var t=(k+1)/8.
			var q=p.lerp(tip,t)-dir*(.19*height*sin(t*PI))
			rod(last,q,.023,"765432")
			if k>=2:
				var d=dir.rotated(UP,k*2.4)*.65+UP*(.36*sin(theta+k)+.19)
				leaf(q,d,.134,["54693b","748848","497045"][k%3])
			last=q

func inkstone():
	# Recessed walnut frame, fluted apron and a floating honed stone slab.
	var frame="482c20"
	block(UP*.31,Vector3(6.56,.62,3.23),.08,"241b1a")
	block(UP*1.19,Vector3(7.63,1.38,3.65),.098,frame)
	for face in [-1.,1.]:
		for i in 30:
			block(Vector3((i-14.5)*.245,1.17,face*1.83),Vector3(.156,1.23,.16),.03,"69422b",9)
	for y in [.55,1.81]:
		block(UP*y,Vector3(7.95,.11,3.96),.04,GOLD,3)
	block(UP*1.926,Vector3(8.63,.14,4.37),.048,"30231d")
	block(UP*2.221,Vector3(9.,.458,4.8),.162,"404441",2)
	block(UP*2.511,Vector3(5.15,.122,2.12),.05,"3d261e")
	for sign_z in [-1.,1.]:
		block(Vector3(0,2.592,sign_z*.984),Vector3(5.14,.074,.087),.027,GOLD,3)
	accent="86442a"
	walnut="5a2a19"
	tea_service(2.572,"a7c9bb")
	var p=Vector3(-3.39,2.45,-.66)
	vessel(p,1.18,"95ab9c")
	for i in 3:
		var start=p+UP*1.28
		var tip=p+Vector3(.38*i-.33,2.31+.54*sin(i*3.81),.28*i-.22)
		rod(start,tip,.022,"5e512d")
		for k in 4:
			leaf(start.lerp(tip,.39+k*.18),Vector3(.48*cos(k*3.+i),.24,.4*sin(k*3.+i)),.108,"576737")

func tea():
	disc(Vector3.ZERO,2.81,1.84,dark,2,.57)
	disc(UP*1.84,2.93,.09,GOLD,3,.59)
	disc(UP*1.93,3.46,.39,"243939",6,.619,64)
	tea_service(2.32,IVORY)

func tea_service(level,glaze):
	for j in 2:
		var p=Vector3(-1.+j*.91,level,.14)
		disc(p,.388,.038,walnut)
		turn(p+UP*.04,[Vector2(.17,0.),Vector2(.19,.07),Vector2(.31,.22),Vector2(.318,.39),Vector2(.28,.39),Vector2(.27,.25),Vector2(.16,.09),Vector2(0,.09)],glaze,2)
		disc(p+UP*.35,.277,.016,"955221",2)
	var pot=Vector3(1.39,level,-.23)
	turn(pot,[Vector2(0,0),Vector2(.37,0),Vector2(.56,.18),Vector2(.62,.41),Vector2(.58,.63),Vector2(.42,.76),Vector2(.34,.81),Vector2(.29,.81),Vector2(.27,.73)],accent,2)
	disc(pot+UP*.794,.365,.073,GOLD,3)
	disc(pot+UP*.864,.149,.113,dark)
	var rings=count
	ink(accent,2)
	for j in 13:
		var t=j/12.
		var center=pot+Vector3(-.45-.68*t,.395+.4*t*t,0)
		var direction=Vector3(-.68,.8*t,0).normalized()
		for i in 16:
			var n=Vector3.BACK.rotated(direction,i*TAU/16.)
			point(center+n*(.207-.125*t),n)
			var k=rings+j*16
			var b=k+(i+1)%16
			if j: quad(k+i,b,b-16,k+i-16)
		if j:
			var a=(t-.5)*3.69
			var b=a-3.69/12.
			rod(pot+Vector3(.55+.36*cos(b),.47+.333*sin(b),0),pot+Vector3(.55+.36*cos(a),.47+.333*sin(a),0),.059,walnut)

func seat_back(p,side):
	var base=p+Vector3(0,2.87,side*1.41)
	var last=[]
	var prior=0
	var steps=26
	# A slightly reclined curved shell wraps around the sitter's shoulders.
	for j in steps+1:
		var u=2.*j/steps-1.
		var t=u*1.18
		var pos=base+Vector3(2.19*sin(t),0,side*(cos(t)-1.)*1.42)
		var high=3.49-.73*pow(absf(u),3.7)
		var n=Vector3(sin(t),-.12,side*cos(t)).normalized()
		var at=count
		var row=[]
		for v in [Vector2(-.24,0),Vector2(-.38,.19),Vector2(-.43,.66),Vector2(-.32,.94),Vector2(-.21,.99),Vector2(.01,1.),Vector2(.25,.968),Vector2(.28,.8),Vector2(.26,.09),Vector2(.21,0.)]:
			var q=pos+n*v.x+Vector3(0,v.y*high,side*v.y*.34)
			var norm=n*signf(v.x)+UP*(smoothstep(.88,1.,v.y)*1.28-1.+smoothstep(.0,.15,v.y))
			row.append(q)
			ink(cloth if v.x<.03 else walnut,1 if v.x<.03 else 0)
			point(q,norm.normalized())
		for i in row.size():
			var k=(i+1)%row.size()
			if j: quad(at+i,at+k,prior+k,prior+i)
			if (j==0 or j==steps) and i>0 and k>0:
				for v in [at,at+i,at+k]: st.add_index(v)
		if j:
			rod(last[5],row[5],.043,accent,1)
			rod(last[7],row[7],.031,GOLD,3)
		prior=at
		last=row

# Sew one continuous cord around each rounded cushion in the same draw call.
func welt(p,half,r,hue):
	var first
	var prev
	for j in 4:
		var corner=Vector3(1. if j in [0,3] else -1.,0.,1. if j<2 else -1.)
		var center=p+corner*Vector3(half.x-r,0,half.y-r)
		for i in 9:
			var a=(j+i/8.)*PI*.5
			var b=center+Vector3(cos(a),0,sin(a))*r
			if i or j: rod(prev,b,.032,hue,1)
			else: first=b
			prev=b
	rod(prev,first,.032,hue,1)

func chaise():
	welt(Vector3(0,2.02,0),Vector2(5.78,3.34),.73,cloth)
	block(Vector3(0,.46,0),Vector3(10.3,.88,5.6),.25,dark)
	block(Vector3(0,1.,0),Vector3(11.85,.42,6.91),.19,walnut)
	block(Vector3(0,1.95,0),Vector3(11.56,1.59,6.68),.73,cloth,1)
	block(Vector3(0,3.18,-2.47),Vector3(11.64,3.5,1.61),.72,cloth,1)
	for j in [-1,1]: pillow(Vector3(j*3.36,3.71,-1.14),accent,-.22*j,-.14*j)
	throw_rug(Vector3(-1.34,2.74,3.34),4.28,.73,false)

func table():
	for x in [-5.,5.]:
		var p=Vector3(x,0,0)
		disc(p,1.74,.19,dark,0,1.27)
		disc(p+UP*.19,1.48,4.42,walnut,0,1.18)
		for j in 22:
			var a=j*TAU/22.
			rod(p+Vector3(1.47*cos(a),.19,1.73*sin(a)),p+Vector3(1.47*cos(a),4.52,1.73*sin(a)),.084,dark)
	block(UP*4.56,Vector3(18.56,.11,6.36),.045,GOLD,3)
	var timber=cloth in ["d7c5a4","788c63","ae6946"]
	block(UP*4.87,Vector3(19.8,.56,7.31),.24,walnut if timber else IVORY,0 if timber else 2)
	vessel(UP*5.15,1.06,accent)
	spray(UP*6.24,2.68)
	for side in [-1.,1.]:
		for x in [-6.,0.,6.]:
			var p=Vector3(x,0,side*4.95)
			for a in [-1,1]:
				for b in [-1,1]:
					rod(p+Vector3(a*1.46,0,b*1.39),p+Vector3(a*1.16,2.87,b*1.18),.128,dark)
			block(p+UP*2.73,Vector3(3.91,1.05,3.74),.51,cloth,1)
			seat_back(p,side)
			p=Vector3(x,5.16,side*2.19)
			disc(p,1.36,.045,dark,1)
			turn(p+UP*.046,[Vector2(0,0),Vector2(.68,0),Vector2(.99,.102),Vector2(1.08,.19),Vector2(1.01,.19),Vector2(.76,.11),Vector2(0,.11)],IVORY,2)
			disc(p+UP*.204,.79,.027,GOLD,3)
			for k in 3:
				block(p+Vector3(-1.69,.061+k*.054,.29),Vector3(.51,.058,1.21),.029,accent,1)
			block(p+Vector3(-1.69,.176,.29),Vector3(.55,.105,.113),.042,GOLD,3)
			turn(p+UP*.19,[Vector2(0,0),Vector2(.47,0),Vector2(.76,.20),Vector2(.78,.26),Vector2(.703,.26),Vector2(.47,.08),Vector2(0,.08)],accent,2)
			turn(p+Vector3(-1.39,0,-.79*side),[Vector2(.19,0),Vector2(.26,.06),Vector2(.35,.53),Vector2(.29,.53),Vector2(.22,.12),Vector2(0,.1)],IVORY,2,Vector3.ONE,18)
			for j in 2:
				rod(p+Vector3(1.46+.18*j,.09,-.82),p+Vector3(1.46+.18*j,.09,.82),.042,GOLD,3)

func credenza():
	block(UP*.34,Vector3(12.89,.68,3.2),.19,dark)
	block(UP*2.03,Vector3(13.8,2.85,3.78),.14,walnut)
	for i in 4:
		var x=(i-1.5)*3.4
		block(Vector3(x,2.02,1.91),Vector3(3.36,2.58,.13),.05,dark)
		for j in 12: rod(Vector3(x+(j-5.5)*.277,.8,1.97),Vector3(x+(j-5.5)*.277,3.19,1.97),.052,walnut)
		block(Vector3(x,2.81,2.02),Vector3(.93,.093,.13),.033,GOLD,3)
	block(UP*3.58,Vector3(14.,.29,4.),.12,IVORY,2)
	for x in [-6.78,-2.28,2.28,6.78]:
		block(Vector3(x,5.93,-.64),Vector3(.13,4.46,2.43),.036,GOLD,3)
	block(Vector3(0,8.08,-.64),Vector3(13.86,.22,2.5),.07,walnut)
	block(Vector3(0,7.93,.33),Vector3(13.47,.069,.14),.03,"ffe2a8",4)
	vessel(Vector3(-4.79,3.73,-.42),2.54,accent)
	vessel(Vector3(-3.46,3.73,.65),1.37,dark)
	vessel(Vector3(.44,3.73,-.44),2.16,IVORY)
	spray(Vector3(.44,5.94,-.44),1.42)
	for j in 9:
		var h=1.84+.72*cos(1.4*j)
		block(Vector3(3.+j*.38,3.73+h*.5,-.12),Vector3(.35,h,1.6),.046,[dark,cloth,accent,walnut][j%4],1)

func hearth():
	block(Vector3(0,4.92,-.63),Vector3(17.63,9.79,2.5),.17,dark,2)
	block(Vector3(0,1.07,0),Vector3(18.,2.14,3.89),.23,dark,2)
	block(Vector3(0,3.61,.68),Vector3(14.72,3.,.18),.05,"171413",3)
	for x in [-7.92,7.92]: block(Vector3(x,3.68,.78),Vector3(1.64,3.22,1.48),.11,walnut)
	block(Vector3(0,5.1,.87),Vector3(17.48,.41,1.8),.096,walnut)
	block(Vector3(0,4.87,1.61),Vector3(14.71,.07,.08),.03,"ffc275",4)
	for j in 36:
		var p=Vector3((j-17.5)*.39,2.16,1.17)
		disc(p,.22,.36+.48*absf(sin(j*3.4)),"ed692f",7,1.,8)
	for x in [-3.,0.,3.]: vessel(Vector3(x,5.31,1.18),.92,accent)

func court():
	disc(Vector3.ZERO,5.94,.63,dark,2,.575,52)
	disc(UP*.537,5.957,.061,GOLD,3,.575,64)
	disc(UP*.63,5.65,.092,"bfb39c",2,.552,52)
	for j in 24:
		var a=j*2.4
		var p=Vector3(cos(a)*4.32,.64,sin(a)*2.09)
		var size=.32+.73*rng.randf()
		disc(p,size,size*.67,["80815f","5b6b39","6d7748"][j%3],5,.78,13)
	for j in 4:
		var p=Vector3(-3.6+j*2.4,.69,-.14+.8*sin(j*2.4))
		block(p+UP*.73,Vector3(2.31,1.75,2.1),.77,["595343","92806a"][j%2],2,Basis.from_euler(Vector3(.24,j,.09)))
	for j in 59:
		var a=j*2.4
		var size=rng.randf_range(.21,.67)
		var p=Vector3(4.42*cos(a),.692,1.99*sin(a))
		turn(p,[Vector2(.99,0),Vector2(.84,.25),Vector2(.57,.44),Vector2(.16,.53),Vector2(0,.55)],["445830","758243","5f6d37"][j%3],5,Vector3.ONE*size,10)
	for j in 17:
		var a=j*2.4
		var q=Vector3(4.3*cos(a),1.,1.81*sin(a))
		for k in 8:
			var u=a+2.4*k
			leaf(q,Vector3(.84*cos(u),rng.randf_range(.21,1.22),.82*sin(u)),rng.randf_range(.12,.27),["607a30","86a550","38623d"][k%3])
	for j in 9:
		var a=2.4*j
		var p=Vector3(2.8*cos(a),.69,1.1*sin(a))
		var h=rng.randf_range(7.4,13.)
		var top=p+Vector3(.65*cos(a),h,.58*sin(a))
		rod(p,top,.112,"636633",5)
		for k in 10:
			var c=p.lerp(top,k*.1)
			disc(c,.126,.043,"959757",5,1.,12)
			disc(c+UP*.044,.117,.027,"3f5527",5,1.,12)
			if k<5: continue
			var dir=Vector3(cos(a+k),.47,sin(a+k))
			var tip=c+dir*1.55+UP*.72
			rod(c,tip,.034,"52602f",5)
			for l in 7:
				var u=tip.lerp(c,.054*l)
				var v=dir.rotated(UP,l*2.4)*rng.randf_range(.57,1.33)
				v.y=rng.randf_range(-.93,.36)
				leaf(u,v*1.33,rng.randf_range(.095,.17),["8ca041","435f2a","658540"][l%3])
			if k%2==0:
				var fork=c.lerp(tip,.57)
				var sprig=dir.rotated(UP,-.93)*1.52
				rod(fork,fork+sprig,.022,"67873f",5)
				for j2 in 7:
					var d=sprig.rotated(UP,(j2%2*2-1)*.81)*.86
					d.y=-.43+.41*sin(j2)
					leaf(fork+sprig*(.22+j2*.13),d,.13,["749443","557535"][j2%2])
