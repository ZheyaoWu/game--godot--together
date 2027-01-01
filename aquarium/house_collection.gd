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

func build(n,item,style):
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
	var m=MeshInstance3D.new()
	m.mesh=models[key]
	n.add_child(m)
	n.contact(0,0,m.mesh.get_aabb().size.x,m.mesh.get_aabb().size.z)
	if item in [51,54,57]:
		var rug=MeshInstance3D.new()
		rug.mesh=PlaneMesh.new()
		rug.mesh.size=Vector2(20.2,16.) if item==51 else Vector2(22.,15.6) if item==54 else Vector2(13.2,8.36)
		rug.position=Vector3(0,.006,2.82 if item==51 else 0.)
		rug.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var weave=ShaderMaterial.new()
		weave.shader=preload("res://kilim.gdshader")
		weave.set_shader_parameter("wool",Color(CLOTH[style]).lerp(Color("bb9c76"),.47))
		weave.set_shader_parameter("border",Color(ACCENT[style]))
		weave.set_shader_parameter("oval",item==51)
		rug.material_override=weave
		n.add_child(rug)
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
			for y in [-b,r-b,b-r,b]:
				for x in [-a,r-a,a-r,a]:
					var q=Vector3.ZERO
					q[k]=half[k]*side
					q[u]=x
					q[v]=y
					var c=q.clamp(-inner,inner)
					var norm=(q-c).normalized()
					point(p+rot*(c+norm*r),rot*norm)
			for j in 3:
				for i in 3:
					var t=start+j*4+i
					quad(t,t+1,t+5,t+4)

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
			point(Vector3(0,0,7.6)+dir*q.x+UP*q.y,(dir*tan.y-UP*tan.x).normalized())
			var m=start+i*stride
			if i: quad(m+j,m+k,m+k-stride,m+j-stride)
	for end in [start,start+steps*stride]:
		for j in range(1,stride-1):
			for index in [end,end+j,end+j+1]: st.add_index(index)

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

func tea():
	disc(Vector3.ZERO,2.81,1.84,dark,2,.57)
	disc(UP*1.84,2.93,.09,GOLD,3,.59)
	disc(UP*1.93,3.46,.39,"243939",6,.619,64)
	for j in 2: disc(Vector3(-1.+j*.84,2.32,.14),.31,.41,IVORY,2)
	disc(Vector3(1.55,2.32,-.27),.53,.54,walnut)

func chaise():
	block(Vector3(0,.46,0),Vector3(10.3,.88,5.6),.25,dark)
	block(Vector3(0,1.,0),Vector3(11.85,.42,6.91),.19,walnut)
	block(Vector3(0,1.95,0),Vector3(11.56,1.59,6.68),.73,cloth,1)
	block(Vector3(0,3.18,-2.47),Vector3(11.64,3.5,1.61),.72,cloth,1)
	for j in [-1,1]: pillow(Vector3(j*3.36,3.71,-1.14),accent,-.22*j,-.14*j)
	block(Vector3(-1.34,2.78,.68),Vector3(2.6,.12,5.48),.054,accent,1)
	for j in 14: rod(Vector3(-2.56+j*.182,2.75,3.37),Vector3(-2.54+j*.182,1.95+.12*sin(j),3.42),.05,accent,1)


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
	for side in [-1.,1.]:
		for x in [-6.,0.,6.]:
			var p=Vector3(x,0,side*4.95)
			for a in [-1,1]:
				for b in [-1,1]:
					rod(p+Vector3(a*1.46,0,b*1.39),p+Vector3(a*1.16,2.87,b*1.18),.128,dark)
			block(p+UP*2.73,Vector3(3.91,1.05,3.74),.51,cloth,1)
			block(p+Vector3(0,4.52,side*1.46),Vector3(3.95,3.81,.83),.4,cloth,1)
			block(p+Vector3(0,4.34,side*1.9),Vector3(2.7,.113,.055),.024,GOLD,3)
			p=Vector3(x,5.16,side*2.19)
			disc(p,1.36,.045,dark,1)
			disc(p+UP*.05,1.08,.14,IVORY,2)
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
	disc(UP*.63,5.65,.092,"bfb39c",2,.552,52)
	for j in 24:
		var a=j*2.4
		var p=Vector3(cos(a)*4.32,.64,sin(a)*2.09)
		var size=.32+.73*rng.randf()
		disc(p,size,size*.67,["80815f","5b6b39","6d7748"][j%3],5,.78,13)
	for j in 4:
		var p=Vector3(-3.6+j*2.4,.69,-.14+.8*sin(j*2.4))
		block(p+UP*.73,Vector3(2.31,1.75,2.1),.77,["595343","92806a"][j%2],2,Basis.from_euler(Vector3(.24,j,.09)))
	for j in 9:
		var a=2.4*j
		var p=Vector3(2.8*cos(a),.69,1.1*sin(a))
		var h=rng.randf_range(7.4,13.)
		var top=p+Vector3(.65*cos(a),h,.58*sin(a))
		rod(p,top,.112,"636633",5)
		for k in 10:
			var c=p.lerp(top,k*.1)
			disc(c,.133,.075,"a7a465",5,1.,8)
			if k<5: continue
			var dir=Vector3(cos(a+k),.47,sin(a+k))
			var tip=c+dir*1.55+UP*.72
			rod(c,tip,.034,"52602f",5)
			for l in 7:
				var u=tip.lerp(c,.054*l)
				var v=dir.rotated(UP,l*2.4)*rng.randf_range(.57,1.33)
				v.y=rng.randf_range(-.93,.36)
				var w=v.cross(UP).normalized()*.112
				ink(["8ca041","435f2a","658540"][l%3],5)
				var start=count
				point(u,UP)
				point(u+.4*v+w+UP*.16,(UP+w*4.).normalized())
				point(u+v,UP)
				point(u+.4*v-w+UP*.16,(UP-w*4.).normalized())
				quad(start,start+1,start+2,start+3)
