extends RefCounted

const GROVE=[[-23,25],[24,31],[32,35],[-55,48],[60,56],[44,75],[-43,88],[16,55],[-12,79]]

# Use the same elevation for the cloth of the hills and every plant root.
static func height(x,d):
	var field=sin(x*.063+d*.073)*2.6+sin(x*.097-d*.082)*1.5
	var ridge=sin(x*.051+d*.023)*8.+cos(x*.084-d*.023)*4.+sin(x*.157+d*.063)*2.8
	return -5.4+smoothstep(9.,77.,d)*(field+6.)+smoothstep(90.,315.,d)*(ridge+32.+11.*cos(d*.046+x*.018))

static func trail(d):
	return -26.+.25*(75.-d)+4.6*sin((75.-d)*.143)

static func hill_vertex(st,x,d):
	var h=height(x,d)
	var slope=Vector3(h-height(x+1.,d),1.,height(x,d+1.)-h)
	var tint=Color("70ac55").lerp(Color("d4d96a"),.48+.27*sin(x*.076-d*.058)+.24*sin(d*.133))
	tint=tint.lerp(Color("388577"),smoothstep(64.,138.,d)).lerp(Color("4577a4"),smoothstep(144.,249.,d))
	if d<76.:
		var lane=1.-smoothstep(.65,2.52,absf(x-trail(d)))
		tint=tint.lerp(Color("e4c889"),lane*smoothstep(15.,27.,d))
	if d<89.:
		var dark=0.
		for pair in GROVE:
			var dist=Vector2(x-pair[0]+1.1,(d-pair[1])*1.27).length()
			dark=maxf(dark,1.-smoothstep(2.4,6.5,dist))
		dark=maxf(dark,1.-smoothstep(2.6,6.,Vector2(x+27.,d-75.).length()))
		tint=tint.lerp(Color("266743"),.51*dark)
	st.set_color(tint.srgb_to_linear())
	st.set_normal(slope.normalized())
	st.add_vertex(Vector3(x,h,-d))

static func build(s):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 91:
		var d=8.+j*1.3+j*j*.031
		for i in 161:
			var x=(i-80)*1.35
			hill_vertex(st,x*(1.+absf(x)*.028),d)
			if i*j>0:
				var k=j*161+i
				for q in [k-162,k-161,k,k,k-1,k-162]: st.add_index(q)
	var ground=s.material(preload("res://landscape.gdshader"))
	ground.set_shader_parameter("terrain",true)
	s.shape(s,st.commit(),Vector3.ZERO,Vector3.ONE,ground)
	var mat=s.material(preload("res://landscape.gdshader"))
	var trees=[]
	var twigs=[]
	var sticks=[]
	var rng=s.rng
	for i in 154:
		var x=rng.randf_range(-165.,165.)
		var d=rng.randf_range(62.,152.)
		if absf(x+26.)<15.: continue
		var h=rng.randf_range(3.,10.)
		var base=Vector3(x,height(x,d),-d)
		var c=Color("186153").lerp(Color("8db94b"),rng.randf()).srgb_to_linear()
		s.piece(trees,base+Vector3.UP*h*.26,Vector3(h*.73,h,h*.65),c)
	for pair in GROVE:
		var x=pair[0]
		var d=pair[1]
		var h=rng.randf_range(7.,13.)
		var p=Vector3(x,height(x,d),-d)
		s.piece(sticks,p+Vector3.UP*.29*h,Vector3(.49,h*.69,.53),Color("705034").srgb_to_linear())
		for j in 14:
			var a=j*2.4
			var off=Vector3(cos(a)*2.,h*.67+sin(j*7.)*1.65,sin(a)*2.)
			var tint=Color("217456").lerp(Color("a8c942"),rng.randf()).srgb_to_linear()
			s.piece(trees,p+off,Vector3(4.83,4.24,4.),tint)
			for k in 15:
				var b=k*2.4+a
				var edge=Vector3(cos(b)*2.1,sin(k*1.48)*1.38,sin(b)*1.83)
				var leaf=tint.lerp(Color("a5c640").srgb_to_linear(),.15+.14*cos(b))
				s.piece(twigs,p+off+edge,Vector3(1.73,1.17,1.61),leaf,Basis(Vector3.BACK,b))
	s.batch(spray(12),mat,twigs)
	# Split rail fence, stepping down with the slope towards the mill.
	for i in range(-24,24):
		if i in [-8,-7,-6,-5]: continue
		var x=i*4.
		var d=52.+sin(x*.09)*6.
		var foot=Vector3(x,height(x,d)-.12,-d)
		var wood=Color("966339").srgb_to_linear()
		s.piece(sticks,foot+Vector3.UP*.86,Vector3(.25,1.8,.25),wood)
		if i==-9: continue
		var next_d=52.+sin((x+4.)*.09)*6.
		var end=Vector3(x+4.,height(x+4.,next_d)-.12,-next_d)
		for h in [.65,1.39]:
			s.beam(sticks,foot+Vector3.UP*h,end+Vector3.UP*h,.154,wood)
	s.batch(s.orb,mat,trees)
	s.batch(BoxMesh.new(),mat,sticks)
	flowers(s,mat,false)
	mill(s,Vector3(-26.,height(-26.,75.),-75.))

# Clusters of pointed leaves. Each folded blade catches a separate strip of light.
static func spray(count,bloom=false):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var a=i*TAU/count if bloom else i*2.4
		var dir=Vector3(cos(a),0,sin(a))
		var side=Vector3(-dir.z,0,dir.x)*(.25 if bloom else .135)
		var h=.18 if bloom else .51+.35*cos(i*3.74)
		var tip=dir*(.53 if bloom else .83-h*.63)+Vector3.UP*h
		var mid=tip*.55+Vector3.UP*(.04 if bloom else .11)
		var end=tip*.89
		for p in [Vector3.ZERO,mid+side,tip,tip,mid-side,Vector3.ZERO]:
			st.set_normal((Vector3.UP*.75+dir*.52+p-mid).normalized())
			st.add_vertex(p)
		if bloom:
			for p in [mid+side,end+side*.65,tip,tip,end-side*.65,mid-side]:
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
	return st.commit()

static func flowers(s,mat,forest):
	var rng=s.rng
	var buds=[]
	var grass=[]
	var stones=[]
	var hues=["ffe47c","fff9da","ff9878","b096f8"] if not forest else ["f8faf2","a7a5fd","fac678"]
	for i in (235 if forest else 287):
		var x=rng.randf_range(-41.,41.)
		var d=rng.randf_range(12.,41. if forest else 49.)
		var hue=Color(hues[i%hues.size()]).srgb_to_linear()
		for k in 7:
			var p=Vector3(x+rng.randf_range(-2.4,2.4),0,-d+rng.randf_range(-1.7,1.7))
			if not forest and absf(p.x-trail(-p.z))<1.44: continue
			if forest and absf(p.x-3.*sin(p.z*.18))<2.: continue
			p.y=-5.82 if forest else height(p.x,-p.z)-.08
			var size=rng.randf_range(.54,1.35)
			var c=Color("21725a" if forest else "61a63a").lerp(Color("b3d655"),rng.randf()).srgb_to_linear()
			var rot=Basis(Vector3.UP,rng.randf()*TAU)
			s.piece(grass,p,Vector3.ONE*size,c,rot)
			if k<4 and (not forest or i%3==0) and (not s.quiet or s.terrace or absf(p.x)>p.z*-.43):
				s.piece(buds,p+Vector3.UP*size*.66,Vector3.ONE*size*.34,hue,rot*Basis(Vector3.RIGHT,.32+k*.13))
			if forest and k==0:
				var rock=Color("536452").lerp(Color("aabb73"),rng.randf()).srgb_to_linear()
				s.piece(stones,p,Vector3(1.7,1.2,1.9)*size,rock,rot)
	if forest:
		for i in 27:
			var z=-11.-i*1.18
			var p=Vector3(3.*sin(z*.18)+.43*cos(i*3.),-5.8,z)
			s.piece(stones,p,Vector3(1.68+rng.randf(),.21,1.09),Color("baa98b").srgb_to_linear(),Basis(Vector3.UP,sin(i*.42)*.47))
		s.batch(s.orb,mat,stones)
	s.batch(spray(10),mat,grass)
	s.batch(spray(5,true),mat,buds)

static func mill(s,p):
	var tower=CylinderMesh.new()
	tower.top_radius=2.06
	tower.bottom_radius=3.41
	tower.height=11.
	s.shape(s,tower,p+Vector3.UP*4.5,Vector3.ONE,s.paint("ffefd4"))
	var roof=CylinderMesh.new()
	roof.top_radius=.16
	roof.bottom_radius=2.63
	roof.height=3.4
	s.shape(s,roof,p+Vector3.UP*11.2,Vector3.ONE,s.paint("bc5430"))
	s.bar(s,p+Vector3(0,1.,3.12),Vector3(1.52,2.7,.47),"78412f")
	s.bar(s,p+Vector3(0,5.,2.61),Vector3(.92,1.31,.4),"4b727e")
	var rotor=Node3D.new()
	s.add_child(rotor)
	rotor.position=p+Vector3(0,9.3,3.4)
	s.rotors.append(rotor)
	for i in 4:
		var arm=Node3D.new()
		rotor.add_child(arm)
		arm.rotation.z=i*PI*.5
		s.bar(arm,Vector3(0,4.,0),Vector3(.22,8.,.18),"723b27")
		s.bar(arm,Vector3(.69,5.31,0),Vector3(1.25,5.18,.09),"fff3d3")
		for k in 5:
			s.bar(arm,Vector3(.66,2.77+k*1.27,.09),Vector3(1.41,.09,.12),"9f6334")
	s.shape(rotor,s.orb,Vector3.ZERO,Vector3.ONE*1.18,s.paint("733827"))
