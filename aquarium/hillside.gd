extends RefCounted

const GROVE=[[-53,49],[36,58],[68,49],[-82,75],[53,104],[99,126],[-69,117],[19,107],[-114,67]]

# Use the same elevation for the cloth of the hills and every plant root.
static func height(x,d):
	var field=sin(x*.063+d*.073)*2.6+sin(x*.097-d*.082)*1.5
	var ridge=sin(x*.051+d*.023)*8.+cos(x*.084-d*.023)*4.+sin(x*.157+d*.063)*2.8
	var shoulder=1.9*sin(.29*x+.151*d)+.86*cos(.73*x-.121*d)+.43*sin(1.375*x+.44*d)
	var slopes=smoothstep(9.,77.,d)*(field+5.)+smoothstep(48.,185.,d)*shoulder
	return -5.94+slopes+smoothstep(130.,402.,d)*(.34*ridge+8.+4.*cos(d*.046+x*.018))

static func trail(d):
	return -32.+.25*(123.-d)+6.8*sin((123.-d)*.078)

static func hill_vertex(st,x,d):
	var h=level(x,-d,false)
	var slope=Vector3(h-level(x+1.,-d,false),1.,level(x,-d-1.,false)-h)
	var tint=Color("485e29").lerp(Color("a19d58"),.48+.27*sin(x*.076-d*.058)+.24*sin(d*.133))
	tint=tint.lerp(Color("2c4934"),smoothstep(64.,138.,d)).lerp(Color("334756"),smoothstep(144.,249.,d))
	if d<124.:
		var lane=1.-smoothstep(1.36,4.25,absf(x-trail(d)))
		tint=tint.lerp(Color("e4c889"),lane*smoothstep(15.,27.,d))
	if d<143.:
		var dark=0.
		for pair in GROVE:
			var dist=Vector2(x-pair[0]+1.7,(d-pair[1]+2.2)*.81).length()
			dark=maxf(dark,1.-smoothstep(2.8,7.64,dist))
		dark=maxf(dark,1.-smoothstep(2.6,6.,Vector2(x+32.,d-123.).length()))
		tint=tint.lerp(Color("142b1a"),.93*dark)
	st.set_color(tint.srgb_to_linear())
	st.set_normal(slope.normalized())
	st.add_vertex(Vector3(x,h,-d))

# Extend the same surface around the side and rear windows. The raised rim
# starts beyond the largest gallery, quarantine wing and expanded nursery.
static func level(x,z,wooded):
	var rim=maxf(absf(x)-225.,z-124.)
	if wooded:
		return -5.81+smoothstep(48.,118.,-z)*(.97*sin(x*.093+z*.074)+1.22*cos(z*.081)-1.4)
	var rise=smoothstep(0.,245.,rim)
	var shoulder=sin(x*.041+z*.033)*13.+cos(z*.029-x*.012)*15.+sin(x*.13)*4.7
	var distant=rise*(48.+shoulder+19.*sin(x*.016-z*.029)+17.*sin(z*.015+x*.01))
	var apron=smoothstep(0.,28.,z+8.)*smoothstep(0.,39.,-x-75.)*.72
	var valley=apron*(sin(x*.074+z*.085)*4.+sin(z*.23+x*.033)*1.48-2.87)
	return height(x,-z)+.37*distant+valley

static func build(s):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(-107,118):
		var d=8.+j*1.3+j*absi(j)*.039
		for i in 161:
			var x=(i-80)*1.35
			hill_vertex(st,x*(1.+absf(x)*.028),d)
			if i>0 and j> -107:
				var k=(j+107)*161+i
				for q in [k-162,k-161,k,k,k-1,k-162]: st.add_index(q)
	var ground=s.material(preload("res://landscape.gdshader"))
	ground.set_shader_parameter("terrain",true)
	s.recess(ground)
	s.shape(s,st.commit(),Vector3.ZERO,Vector3.ONE,ground)
	var mat=s.material(preload("res://landscape.gdshader"))
	var trees=preload("res://copse.gd").new()
	var sticks=[]
	var rng=s.rng
	for i in 154:
		var x=rng.randf_range(-227.,227.)
		var d=rng.randf_range(109.,225.)
		if absf(x+32.)<36. or absf(x/d+.21)<.26: continue
		var h=rng.randf_range(8.,21.)
		var base=Vector3(x,height(x,d),-d)
		trees.plant(base,h,i%4!=0,true)
	for pair in GROVE:
		var x=pair[0]
		var d=pair[1]
		trees.plant(Vector3(x,height(x,d),-d),rng.randf_range(17.,36.),true)
		for i in 3:
			var bx=x+rng.randf_range(-3.,3.)
			trees.plant(Vector3(bx,height(bx,d),-d),rng.randf_range(1.,2.4),false,i>0)
	# Orchard rows leave a long view through the central pasture.
	for i in 13:
		var x=26.+i*5.7
		var d=131.+sin(i*.38)*6.-i*1.1
		trees.plant(Vector3(x,height(x,d),-d),9.+3.8*sin(1.91*i),true,true)
	# Trace broken treelines over two successive ridges.
	for i in 360:
		var x=rng.randf_range(-240.,240.)
		var d=rng.randf_range(132.,246.)+12.*cos(.11*x)
		var p=Vector3(x,height(x,d),-d)
		var h=rng.randf_range(5.,16.)
		for j in 4:
			var q=p+Vector3(2.5*cos(j*2.4),.21*h+j*h*.16,2.1*sin(j*2.4))
			trees.cluster(q,Vector3(.86,.91,.78)*h,Color("253b31").lerp(Color("6b8139"),j*.19),5)
	var leaf=s.material(preload("res://landscape.gdshader"))
	leaf.set_shader_parameter("grove",true)
	trees.bake(s,leaf,true)
	# Split rail fence, stepping down with the slope towards the mill.
	for i in range(-24,24):
		var x=i*9.
		var d=86.+sin(x*.048)*7.
		var foot=Vector3(x,height(x,d)-.12,-d)
		var wood=Color("966339").srgb_to_linear()
		s.piece(sticks,foot+Vector3.UP*3.16,Vector3(.59,6.54,.59),wood)
		if absf(x+4.5-trail(d))<8.: continue
		var next_d=86.+sin((x+9.)*.048)*7.
		var end=Vector3(x+9.,height(x+9.,next_d)-.12,-next_d)
		for h in [2.28,5.22]:
			s.beam(sticks,foot+Vector3.UP*h,end+Vector3.UP*h,.35,wood)
	s.batch(BoxMesh.new(),mat,sticks)
	var herb=s.material(preload("res://landscape.gdshader"))
	herb.set_shader_parameter("meadow",true)
	flowers(s,herb,false)
	sward(s,herb)
	var first=s.get_child_count()
	mill(s,Vector3.ZERO)
	var mill_root=Node3D.new()
	s.add_child(mill_root)
	while s.get_child(first)!=mill_root: s.get_child(first).reparent(mill_root,false)
	mill_root.position=Vector3(-32.,height(-32.,123.)-.63,-123.)
	mill_root.scale=Vector3.ONE*3.21

# Fine meadow clumps have their own local rotations and heights.
static func sward(s,mat):
	var seedling=RandomNumberGenerator.new()
	seedling.seed=540371
	var grass=[]
	for i in (6300 if s.quiet else 15500):
		var d=seedling.randf_range(10.,52.)
		var x=seedling.randf_range(-1.,1.)*(12.+.83*d)
		if absf(x-trail(d))<3.14: continue
		var root=Vector3(x,height(x,d)-.065,-d)
		var patch=sin(x*.81+d*.77)*.15+.63
		var size=seedling.randf_range(.38,1.08)*patch
		var shade=Color("36482b").lerp(Color("a29f52"),seedling.randf()*.84)
		s.piece(grass,root,Vector3(1.1,size,1.1),shade.srgb_to_linear(),Basis(Vector3.UP,seedling.randf()*TAU))
	s.batch(spray(12),mat,grass)

static func spray(count,bloom=false):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var a=i*TAU/count if bloom else i*2.4
		var dir=Vector3(cos(a),0,sin(a))
		var side=Vector3(-dir.z,0,dir.x)*(.125 if bloom else .023)
		var h=.18 if bloom else .51+.35*cos(i*3.74)
		var tip=dir*(.27 if bloom else .49-h*.44)+Vector3.UP*h
		var mid=tip*.55+Vector3.UP*(.04 if bloom else .11)
		var end=tip*.89
		for p in [Vector3.ZERO-side*.62,mid-side,mid+side,Vector3.ZERO-side*.62,mid+side,Vector3.ZERO+side*.62,mid-side,tip,mid+side]:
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
	var hues=["ffe47c","fff9da","ff9878","b096f8"] if not forest else ["f8faf2","a7a5fd","fac678"]
	for i in (235 if forest else 287):
		var x=rng.randf_range(-41.,41.)
		var d=rng.randf_range(12.,41. if forest else 49.)
		var hue=Color(hues[i%hues.size()]).srgb_to_linear()
		for k in 7:
			var p=Vector3(x+rng.randf_range(-2.4,2.4),0,-d+rng.randf_range(-1.7,1.7))
			if not forest and absf(p.x-trail(-p.z))<3.14: continue
			p.y=-5.82 if forest else height(p.x,-p.z)-.08
			var size=rng.randf_range(.47,1.16)
			var c=Color("21725a" if forest else "43582c").lerp(Color("9b9f54"),rng.randf()).srgb_to_linear()
			var rot=Basis(Vector3.UP,rng.randf()*TAU)
			s.piece(grass,p,Vector3.ONE*size,c,rot)
			if k<4 and (not forest or i%3==0) and (not s.quiet or s.terrace or absf(p.x)>p.z*-.43):
				s.piece(buds,p+Vector3.UP*size*.66,Vector3.ONE*size*.39,hue,rot*Basis(Vector3.RIGHT,.32+k*.13))
	s.batch(spray(10),mat,grass)
	s.batch(spray(5,true),mat,buds)

static func mill(s,p):
	var tower=CylinderMesh.new()
	tower.top_radius=2.06
	tower.bottom_radius=3.41
	tower.height=11.
	var masonry=s.material(preload("res://mill.gdshader"))
	s.shape(s,tower,p+Vector3.UP*4.5,Vector3.ONE,masonry)
	var roof=CylinderMesh.new()
	roof.top_radius=.16
	roof.bottom_radius=2.63
	roof.height=3.4
	var tile=s.material(preload("res://mill.gdshader"))
	tile.set_shader_parameter("roof",true)
	s.shape(s,roof,p+Vector3.UP*11.2,Vector3.ONE,tile)
	s.bar(s,p+Vector3(0,1.,3.12),Vector3(1.52,2.7,.47),"78412f")
	s.bar(s,p+Vector3(0,5.,2.61),Vector3(.92,1.31,.4),"283232")
	var hoops=[]
	for y in [1.1,4.27,8.68,9.86]:
		var r=3.41-(y+1.)*.123
		for j in 36:
			var a=TAU*j/36.
			var q=p+Vector3(cos(a)*r,y,sin(a)*r)
			s.piece(hoops,q,Vector3(.148,.13,r*.18),Color("463628").srgb_to_linear(),Basis(Vector3.UP,-a))
	for i in 8:
		var a=i*PI*.25+.33
		var q=p+Vector3(cos(a)*2.58,5.48,sin(a)*2.58)
		var rot=Basis(Vector3.UP,-a)
		s.piece(hoops,q,Vector3(.33,1.36,.71),Color("283238").srgb_to_linear(),rot)
		for dy in [-.67,0.,.67]: s.piece(hoops,q+rot.x*.19+Vector3.UP*dy,Vector3(.13,.11,.95),Color("836952").srgb_to_linear(),rot)
	s.batch(BoxMesh.new(),s.material(preload("res://landscape.gdshader")),hoops)
	var gallery=[]
	for j in 40:
		var a=TAU*j/40.
		var q=p+Vector3(cos(a)*3.11,4.21,sin(a)*3.11)
		var rot=Basis(Vector3.UP,-a)
		var ink=Color("503831").srgb_to_linear()
		s.piece(gallery,q,Vector3(1.12,.12,.54),ink,rot)
		s.piece(gallery,q+rot.x*.42+Vector3.UP*.58,Vector3(.089,1.17,.071),ink,rot)
		for y in [.64,1.17]: s.piece(gallery,q+rot.x*.42+Vector3.UP*y,Vector3(.089,.073,.59),ink,rot)
		if j%4==0: s.beam(gallery,q+rot.x*.34,q-rot.x*.41-Vector3.UP*.86,.15,ink)
	s.batch(BoxMesh.new(),s.material(preload("res://landscape.gdshader")),gallery)
	var rotor=Node3D.new()
	s.add_child(rotor)
	rotor.position=p+Vector3(0,9.3,3.96)
	rotor.rotation.z=.61
	s.rotors.append(rotor)
	for i in 4:
		var arm=Node3D.new()
		rotor.add_child(arm)
		arm.rotation.z=i*PI*.5
		s.bar(arm,Vector3(0,4.,0),Vector3(.22,8.,.18),"723b27")
		s.bar(arm,Vector3(.69,5.31,0),Vector3(1.25,5.18,.09),"c5b69b")
		for k in 9:
			s.bar(arm,Vector3(.66,2.77+k*.635,.09),Vector3(1.41,.068,.12),"714e32")
		for x in [.57,1.31]:
			s.bar(arm,Vector3(x,5.31,.103),Vector3(.061,5.18,.087),"694931")
	s.shape(rotor,s.orb,Vector3.ZERO,Vector3.ONE*1.18,s.paint("733827"))
