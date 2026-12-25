extends RefCounted

const TYPES={
	2:[["溪涧卵石",18],["青龙峰",45],["玄武片岩",37],["黄蜡石",31],["雪脉山岩",51],["叠岸台岩",39],["黄龙石",46],["火山岩",32]],
	3:[["斜风木",36],["盘根古桩",61],["鹿角枝",48],["月拱木",55],["流木双翼",43],["杜鹃根",57],["莫帕尼木",68],["曼扎尼塔木",53]]
}

static func price(k,id,factor):
	return roundi(TYPES[k][id][1]*factor*factor)

var smooth_normals={}
var pebble=false
var st=SurfaceTool.new()
var capsules=[]
var swim_caps=[]
var rng=RandomNumberGenerator.new()
var bounds=[]
var timber=false
var fused=false
var lines=[]
var bole_tint=Color.WHITE
var thickest=0.
static var specimens={}

var form=0
var variation=Vector3.ZERO
var tint_shift=Color.WHITE

func build(obj,k,id,variant=0,specimen=0):
	form=variant
	timber=k==3
	rng.seed=981+id+form*527+specimen*37
	if timber or id==0:
		variation=Vector3(rng.randf(),rng.randf(),rng.randf())
		var warm=rng.randf_range(-.15,.15)
		var brightness=rng.randf_range(.78,1.21)
		tint_shift=Color(1.+warm,1.+warm*.13,1.-warm)*brightness
		tint_shift.a=1.
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	fused=timber and id in [0,1,3,4,6]
	var key=Vector3i(id,form,specimen)
	var node=MeshInstance3D.new()
	if fused and specimens.has(key):
		var data=specimens[key]
		node.mesh=data[0]
		bounds=data[1]
		capsules=data[2]
		swim_caps=data[3]
	elif timber: wood(id)
	else: stone(id)
	if not fused: node.mesh=st.commit()
	elif not node.mesh:
		var bole=preload("res://bole.gd").new()
		node.mesh=bole.build(lines,bole_tint,variation.x*TAU)
		bounds=Array(bole.verts)
		if specimens.size()>=28: specimens.erase(specimens.keys()[0])
		specimens[key]=[node.mesh,bounds,capsules,swim_caps]
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://grain.gdshader")
	mat.set_shader_parameter("timber",timber)
	mat.set_shader_parameter("species",id)
	mat.set_shader_parameter("variation",variation)
	mat.set_shader_parameter("tint_shift",tint_shift)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	node.material_override=mat
	obj.add_child(node)
	obj.set_meta("caps",capsules)
	obj.set_meta("swim_caps",swim_caps)
	obj.set_meta("points",bounds)

# Cover both rings including ridges and the bends between branch samples.
func segment(a,b,row,last):
	var reach=0.
	for ring in [row,last]:
		for v in ring:
			reach=maxf(reach,v.distance_squared_to(Geometry3D.get_closest_point_to_segment(v,a,b)))
	swim_caps.append([a,b,sqrt(reach)])

func face(a,b,c,center,col,uv_a,uv_b,uv_c):
	var normal=(c-a).cross(b-a)
	if normal.length_squared()<1e-13: return
	if normal.dot((a+b+c)/3.-center)<0:
		var tmp=b
		b=c
		c=tmp
		var tex=uv_b
		uv_b=uv_c
		uv_c=tex
		normal=-normal
	var flat=normal.normalized()
	st.set_color(col.srgb_to_linear())
	for i in 3:
		st.set_normal(smooth_normals.get([a,b,c][i],flat))
		st.set_uv([uv_a,uv_b,uv_c][i])
		st.add_vertex([a,b,c][i])

func strip(last,row,center,col,layer):
	for j in row.size():
		var a=last[j-1]
		var b=last[j]
		var c=row[j]
		var d=row[j-1]
		var f=rng.randf_range(-.07,.07)
		if timber: f=.025*sin(TAU*j*.25+layer*.18)
		if pebble: f=0.
		var tint=col.lightened(f) if f>0 else col.darkened(-f)
		var uv=Vector2(j,layer)/Vector2(20,16)
		var x=Vector2(.05,0)
		var y=Vector2(0,.0625)
		face(a,b,c,center,tint,uv-x-y,uv-y,uv)
		face(c,d,a,center,tint if timber or pebble else tint.darkened(.022),uv,uv-x,uv-x-y)

func stone(id):
	var profiles=[
		[[0,0,.46,.43,.33,.03],[.41,.09,.24,.26,.21,.04],[-.33,.21,.17,.18,.15,0]],
		[[-.17,0,.4,1.38,.32,.31],[.27,.07,.29,.84,.26,.16],[-.48,.04,.19,.63,.2,.13]],
		[[-.45,0,.29,1.15,.17,.99],[-.23,.22,.22,.72,.12,.68],[-.56,-.17,.17,.6,.1,.53],[.06,-.02,.32,.29,.21,.13]],
		[[-.22,0,.39,.88,.36,.21],[.31,0,.35,.58,.31,-.06],[.02,.31,.29,.37,.21,.07]],
		[[-.26,0,.47,1.07,.35,.31],[.29,-.03,.34,.79,.29,.04],[.24,.27,.24,.51,.18,-.1],[-.48,.24,.18,.35,.14,0]],
		[[0,0,.82,.29,.57,.02]],
		[[-.23,0,.32,1.21,.31,.37],[.24,.08,.23,.89,.28,.32],[-.52,.08,.17,.74,.17,.28],[.08,.29,.2,.46,.18,.23]],
		[[0,0,.53,.72,.43,.06],[-.45,.12,.28,.43,.28,.07],[.4,.18,.22,.34,.2,-.05]]]
	var col=Color(["788586","487676","3d434f","aa8052","59616a","625a52","bc884b","533934"][id])
	pebble=id==0
	var pieces=profiles[id]
	if pebble:
		pieces=[[[0,0,.375,.294,.251,.024],[0,0,.354,.48,.33,-.072],[0,0,.582,.248,.29,.09]][form]]
		var profile=pieces[0]
		profile[2]*=rng.randf_range(.84,1.12)
		profile[3]*=rng.randf_range(.76,1.12)
		profile[4]*=rng.randf_range(.82,1.14)
		profile[5]=rng.randf_range(-.082,.082)
		col=Color(["80786b","636f71","958374","685e55","8d9083","575b60"][rng.randi_range(0,5)])
	if not pebble and form==1: pieces.append([-.24,-.28,.26,.46,.22,-.14])
	if not pebble and form==2: pieces.append([.34,.18,.31,.33,.23,.17])
	for part in pieces:
		if form and not pebble:
			part[3]*=1.23 if form==1 else .71
			part[5]=part[5]*-.66 if form==1 else part[5]+.17
			part[0]*=.84 if form==1 else 1.14
		var base=Vector3(part[0],0,part[1])
		var up=Vector3(part[5],part[3],0)
		var last=[]
		var prev=base
		var steps=18 if id==0 else 8
		var sides=32 if id==0 else 13
		for i in steps+1:
			var t=i/float(steps)
			var center=base+up*(.5-.5*cos(PI*t) if pebble else t)
			if pebble: center.y=maxf(0.,center.y-.018)
			var r=cos(PI*(t-.5)) if pebble else pow(1.-t,.59 if id in [1,2] else .31)
			if id==5: r=1.-.15*t
			var row=[]
			for j in sides:
				var a=TAU*j/sides
				var noise=.03 if id==0 else (.08 if id==5 else .21)
				var radial=r*(1.+noise*(sin(j*17.3)+rng.randf_range(-.84,.84)))
				var p=center+Vector3(part[2]*cos(a),0,part[4]*sin(a))*radial
				if pebble:
					var phi=PI*(t-.5)
					var bulge=cos(phi)*(1.+.087*sin(a*3.+variation.x*TAU)+.068*cos(2.*a+phi+variation.y*TAU)+.031*sin(5.*a+variation.z*TAU))
					p=base+up*(.5+.5*sin(phi))+Vector3(part[2]*cos(a),0,part[4]*sin(a))*bulge
					p.y=maxf(0.,p.y+bulge*.016*sin(a+variation.z*TAU))
					smooth_normals[p]=Vector3(cos(a)*cos(phi)/part[2],2.*sin(phi)/part[3],sin(a)*cos(phi)/part[4]).normalized()
				elif i and i<steps: p.y+=noise*part[3]*(.25*sin(a+.4*i)+rng.randf_range(-.22,.22))
				row.append(p)
				bounds.append(p)
			if i==0 or i==steps:
				for j in sides:
					face(center,row[j-1],row[j],base+up*.5,col,Vector2.ZERO,Vector2.RIGHT,Vector2.UP)
					for n in range(1,9):
						bounds.append(center.lerp(row[j],n/9.))
			if i:
				segment(prev,center,row,last)
				var tint=col.darkened(.23*(1-t))
				if i in [3,6] and id==4: tint=col.lightened(.38)
				strip(last,row,base+up*.5 if pebble else (center+prev)*.5,tint,i)
			if i%2==0 and i:
				var radius=maxf(part[2],part[4])*maxf(.2,r+.18)
				capsules.append([center-up*2./steps,center,radius])
			prev=center
			last=row

# One continuous warp per specimen keeps the fork and parent together.
func weather(p):
	return Vector3(p.x*(.91+.16*variation.z)+(.5-variation.x)*.34*p.y,
		p.y*(.8+.28*variation.y),p.z+(.5-variation.z)*.23*sin(3.*p.x+p.y))

func limb(a,b,c,d,r,col,tip_radius=0.):
	a=weather(a)
	b=weather(b)
	c=weather(c)
	d=weather(d)
	var last=[]
	var sample=a
	var previous_radius=0.
	if r>thickest:
		thickest=r
		bole_tint=col
	var prev=a
	var start=a
	var steps=8 if r<.05 else 16
	var axis=Vector3.FORWARD
	var bend=(d-a).normalized().cross(Vector3.UP)
	var phase=(a.x+d.y)*13.+variation.x*TAU
	var offset=bend*minf(r*.32,.041)
	b+=offset*sin(phase)
	c-=offset*cos(phase)
	for i in steps+1:
		var t=i/float(steps)
		var center=a.bezier_interpolate(b,c,d,t)
		var tangent=a.bezier_derivative(b,c,d,t).normalized()
		if tangent.is_zero_approx(): tangent=(d-a).normalized()
		if absf(axis.dot(tangent))>.98: axis=Vector3.UP if absf(tangent.y)<.9 else Vector3.RIGHT
		var cross=axis.cross(tangent).normalized()
		axis=tangent.cross(cross).normalized()
		var row=[]
		var tip=maxf(tip_radius,r*(.28+.09*sin(phase)))
		var collar=exp(-pow(absf(t-.61)*10.,2.))
		var radius=lerpf(r,tip,t)* (1.+.28*exp(-t*10.)+.14*collar+.065*sin(11.*t+phase))
		if fused:
			center.y=maxf(.024,center.y)
			radius=maxf(.032,radius*.94)
			if i%2==0:
				if i: lines.append([sample,center,previous_radius,radius,i==steps and tip>.045])
				sample=center
				previous_radius=radius
			if i:
				swim_caps.append([prev,center,radius+.046])
				if i%4==0:
					capsules.append([start,center,r*pow(1.25-t,.7)])
					start=center
			prev=center
			continue
		for j in 20:
			var angle=TAU*j/20.+.47*t+.13*sin(t*6.)
			var ridge=1.+.13*sin(3.*angle+phase)+.073*cos(5.*angle+t*3.)+.046*sin(8.*angle+phase)
			var outward=axis*cos(angle)+cross*sin(angle)
			var p=center+outward*radius*ridge
			if i==steps: p+=tangent*tip*(.23*sin(angle*3.+phase)+.16*cos(angle))
			p.y=maxf(.001,p.y)
			smooth_normals[p]=(outward+tangent*.09).normalized()
			row.append(p)
			bounds.append(p)
		if i:
			segment(prev,center,row,last)
			strip(last,row,(prev+center)*.5,col,i)
		if i==steps or i==0:
			var cap=center+tangent*(tip*.17 if i else -r*.04)
			for j in 20:
				var u=Vector2(cos(j*TAU/20.),sin(j*TAU/20.))
				var v=u.rotated(-TAU/20.)
				face(cap,row[j-1],row[j],center-tangent*(.1 if i else -.1),col.darkened(.23),Vector2.ZERO,v*.12,u*.12)
		if i and i%4==0:
			capsules.append([start,center,r*pow(1.25-t,.7)])
			start=center
		prev=center
		last=row

# A worn bole resting on spreading roots. Short broken spurs cluster near
# the heel, leaving the long end clear instead of pairing upright forks.
func driftwood():
	var tone=Color(["693f2c","82543a","5f402e","876145","67493c"][rng.randi_range(0,4)])
	var heel=Vector3(-.48,.117,.0)
	var reach=rng.randf_range(.77,1.18)
	var lift=rng.randf_range(.42,1.08)
	var start=heel+Vector3(.09,.12,.0)
	var b=Vector3(-.28,rng.randf_range(.24,.68),rng.randf_range(-.29,.31))
	var c=Vector3(reach*.68,rng.randf_range(.12,.58),rng.randf_range(-.41,.41))
	var tip=Vector3(reach,lift,rng.randf_range(-.22,.22))
	var girth=rng.randf_range(.146,.204)
	var cut=rng.randf_range(.28,.54)
	if form==1:
		# A splintered stump with a single descending lateral root.
		b+=Vector3(.25,.12,0)
		c=Vector3(-.56,.78,rng.randf_range(-.24,.22))
		tip=Vector3(rng.randf_range(-.37,.15),rng.randf_range(.89,1.41),tip.z)
		girth*=1.24
		cut=.64
		var shoulder=start.bezier_interpolate(b,c,tip,.45)
		limb(shoulder,shoulder+Vector3(.35,.16,.02),Vector3(.29,.24,.15),Vector3(reach*.83,.09,-.09),.139,tone.darkened(.09),.046)
	elif form==2:
		# A washed-out arch: the exposed tip reaches down into the sand.
		b=Vector3(-.15,.89+lift*.44,b.z)
		c=Vector3(reach*.94,.51+lift*.54,c.z)
		tip.y=.028
		girth*=.84
		var fork=start.bezier_interpolate(b,c,tip,.71)
		limb(fork,fork+Vector3(.12,-.065,.17),tip+Vector3(-.19,.12,.25),tip+Vector3(-.36,.02,.35),.084,tone.darkened(.1))
	limb(start,b,c,tip,girth,tone,girth*cut)
	# Thick buttress and a low runner supporting the weight of the trunk.
	limb(heel,start,heel+Vector3(.14,.27,0),start+Vector3(.19,.065,0),girth*1.16,tone.darkened(.13),girth*.51)
	if form!=2:
		var runner=start.bezier_interpolate(b,c,tip,.39)
		limb(runner,runner+Vector3(.14,-.27,.06),Vector3(.32,.01,-.13),Vector3(.61,0,.07),.104,tone.darkened(.18))
	for j in rng.randi_range(4,6):
		var angle=1.28+j*.82+rng.randf_range(-.24,.24)
		var foot=heel+Vector3(cos(angle)*rng.randf_range(.33,.67),-.117,sin(angle)*rng.randf_range(.32,.59))
		var knee=heel.lerp(foot,.56)+Vector3(.04,.03,rng.randf_range(-.14,.14))
		limb(start,heel+Vector3(-.07,.06,.01),knee,foot,rng.randf_range(.055,.128),tone.darkened(.16))
	var side=1. if variation.x>.5 else -1.
	for j in rng.randi_range(1,3):
		var t=.14+.17*j+rng.randf_range(-.045,.04)
		var fork=start.bezier_interpolate(b,c,tip,t)
		var reach2=rng.randf_range(.21,.54) if j==0 else rng.randf_range(.07,.24)
		var end=fork+Vector3(-reach2,reach2*rng.randf_range(.08,.74),side*reach2*.62)
		limb(fork,fork+Vector3(-.14,.04,.08*side),end+Vector3(.09,-.08,0),end,.095/(1.+j*.42),tone,.026)
	if variation.z>.38:
		var knot=start.bezier_interpolate(b,c,tip,.64)
		limb(knot,knot+Vector3(.09,.07,0),knot+Vector3(.16,.03,-.09*side),knot+Vector3(.29,.025,-.12*side),.057,tone.darkened(.17),.021)

func wood(id):
	if id==0:
		driftwood()
		return
	if id==2:
		antler()
		return
	if id>=5:
		rootwood(id)
		return
	var col=Color(["785036","613d30","a17850","774932","8c533c"][id])
	var joint=Vector3(-.18,.43,.14)
	var base=Vector3(-.46,.01,0)
	if id==1: joint=Vector3(.12,.52,0)
	if id==2: joint=Vector3(0,.26,0)
	if id==3:
		limb(Vector3(-.97,0,0),Vector3(-.61,1.27,.24),Vector3(.51,1.26,-.11),Vector3(.93,0,0),.18,col)
		joint=Vector3(-.24,.85,.09)
		base=Vector3(-.85,.04,0)
	var end=[Vector3(1.13,1.17,-.23),Vector3(.61,1.63,-.16),Vector3(-.37,1.48,.13),Vector3(.42,1.36,.17),Vector3(1.23,.72,-.26)][id]
	if form==1: end=Vector3(-end.x*.65,end.y*.85,.34)
	if form==2: end=Vector3(end.x*.72+.31,end.y*1.18,-.06)
	var shoulder=joint*.7+end*.3
	limb(base,joint,shoulder,end,.245 if id==1 else .16,col)
	for j in (9 if id==1 else 5):
		var a=TAU*j/(9. if id==1 else 5.)
		var foot=base+Vector3(.51*cos(a),0,.41*sin(a))
		if id==1: foot=Vector3(.84*cos(a),0,.53*sin(a))
		var start=base.bezier_interpolate(joint,shoulder,end,.33 if id==1 else .26)
		limb(start,joint+Vector3(.21*cos(a),-.13,.18*sin(a)),foot*.77,foot,.139 if id==1 else .076,col.darkened(.12))
	for j in (7 if id==2 else 4)+form:
		var sign_x=1 if j%2 else -1
		var start=base.bezier_interpolate(joint,shoulder,end,.34+.11*(j%4))
		var tip=start+Vector3(sign_x*rng.randf_range(.35,.83),rng.randf_range(.3,.75),rng.randf_range(-.45,.45))
		if id==1: tip=start+Vector3(.11*sign_x,.81,.11*sign_x)
		if id==4: tip=Vector3(sign_x*(.98+.07*j),.54+.12*j,.14*j-.23)
		var control=start.lerp(tip,.39)+Vector3(.09*sign_x,-.09,.13*sin(j*4.))
		limb(start,control,tip-Vector3.UP*.28,tip,.082 if id!=1 else .12,col)
		if id==4:
			var p=start.bezier_interpolate(control,tip-Vector3.UP*.28,tip,.6)
			limb(p,p+Vector3.UP*.13,tip+Vector3(.11*sign_x,-.18,0),tip+Vector3(.24*sign_x,-.06,-.16),.033,col)
func rootwood(id):
	var tone=Color(["aa5730","512c20","b0875c"][id-5])
	var hub=Vector3(0,.24,0)
	var roots=[8,5,4][id-5]+form
	for j in roots:
		var angle=TAU*j/roots
		var radial=Vector3(cos(angle),0,sin(angle))
		var toe=radial*rng.randf_range(.53,.84)
		var bend=radial.cross(Vector3.UP)*.22
		limb(hub,hub+radial*.3+bend,toe*.54-bend,toe,[.09,.19,.11][id-5],tone)
		if id==5:
			limb(hub,hub+radial*.43-bend,toe+bend,toe*1.23,.045,tone.lightened(.1))
	if id==6:
		var end=Vector3(.96-form*.26,.47+form*.26,.04)
		for j in 4:
			var offset=Vector3(0,.08*j,.1*cos(j*2.2))
			limb(Vector3(-.69,.07,0),Vector3(-.25,.46,.1)+offset,Vector3(.49,.14,-.09)+offset,end+offset,.24-j*.027,tone if j%2==0 else Color("c88c50"))
		limb(hub,Vector3(-.14,.29,.14),Vector3(-.16,.64,.2),Vector3(-.55,.75,.1),.17,tone)
		return
	for j in (6 if id==5 else 3)+form:
		var side=1 if j%2 else -1
		var tip=Vector3(side*rng.randf_range(.36,1.09),rng.randf_range(.57,1.25)+.13*form,rng.randf_range(-.43,.43))
		var knee=Vector3(-side*.19,.47,tip.z*.7)
		var elbow=tip+Vector3(-.17*side,-.49,.19)
		if id==7: elbow=tip*.71+Vector3.UP*.18
		limb(hub,knee,elbow,tip,.084,tone)
		for m in (2 if id==5 else 5):
			var start=hub.bezier_interpolate(knee,elbow,tip,.35+m*.135)
			var twig=start+Vector3(side*rng.randf_range(-.21,.32),rng.randf_range(.18,.54),rng.randf_range(-.24,.24))
			limb(start,start.lerp(tip,.2),twig-Vector3.UP*.22,twig,.031,tone.lightened(.08))
			if id==7:
				var fork=start.bezier_interpolate(start.lerp(tip,.2),twig-Vector3.UP*.22,twig,.59)
				limb(fork,fork+Vector3.UP*.09,twig+Vector3(.07,0,.02),twig+Vector3(.23,.05,.1),.014,tone)
# A swept crown with staggered forks, fine lateral shoots and a buried heel.
func antler():
	var bark=Color("a87643")
	var heel=Vector3(-.81,.02,0)
	var joint=Vector3(-1.03,1.84+.13*form,-.06)
	for i in 6:
		var dir=Vector3(cos(i*TAU/6.),0,sin(i*TAU/6.))
		limb(heel+Vector3.UP*.28,heel+dir*.22,heel+dir*.39,heel+dir*.5,.082,bark.darkened(.31))
	limb(heel,Vector3(-1.08,.56,.08),Vector3(-.93,1.32,-.18),joint,.115,bark.darkened(.18),.063)
	for i in 6+form:
		var start=joint-Vector3.UP*(i*.044)
		var side=1. if i%2==0 else -1.
		var end=Vector3(1.19-.17*i+.18*cos(i*4.1),.14+.115*(i%4),side*rng.randf_range(.12,.56))
		if form==1: end.y+=.36+.2*sin(i)
		if form==2: end.x-=.19
		var b=start.lerp(end,.29)+Vector3(-.13,-.23,side*.21)
		var c=start.lerp(end,.65)+Vector3(.19,.17*sin(i*2.7),-.09)
		var tone=bark.lightened(.06*(i%4))
		limb(start,b,c,end,.045-.002*i,tone,.006)
		for j in 3:
			var t=.24+.22*j+rng.randf_range(-.05,.05)
			var a=start.bezier_interpolate(b,c,end,t)
			var v=Vector3(rng.randf_range(.27,.68),maxf(.065-a.y,-rng.randf_range(.13,.64)),side*rng.randf_range(-.19,.19))
			var bend=a+Vector3(v.x*.34,v.y*.8,-v.z*.4)
			var fork=a+v*.81+Vector3(0,.073,0)
			limb(a,bend,fork,a+v,.021-.003*j,tone,.003)
			if (i+j)%2==0:
				var p=a.bezier_interpolate(bend,fork,a+v,.59)
				limb(p,p+Vector3(.06,-.04,0),p+Vector3(.15,.04,.055),p+Vector3(.29,-.08,.1),.009,tone)
