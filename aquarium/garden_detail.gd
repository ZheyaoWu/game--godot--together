extends RefCounted

# All blades, shoreline flowers and tree crowns share a single draw per garden.
const Art=preload("res://field_models.gd")
var host
var rng=RandomNumberGenerator.new()
var st=SurfaceTool.new()

func _init(parent):
	host=parent
	rng.seed=81031
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish():
	var foliage=MeshInstance3D.new()
	foliage.mesh=st.commit()
	var material=ShaderMaterial.new()
	material.shader=preload("res://garden_leaves.gdshader")
	foliage.material_override=material
	host.add_child(foliage)

func facet(a,b,c,tint,flex,across=Vector3.ZERO):
	var normal=(b-a).cross(c-a).normalized()
	if normal.y<0: normal=-normal
	st.set_normal(normal)
	st.set_color(tint.srgb_to_linear())
	var points=[a,b,c]
	for i in 3:
		var p=points[i]
		st.set_uv(Vector2(flex,across[i]))
		st.add_vertex(p)

func blade(p,axis,w,tint,flex=1.):
	var side=axis.cross(Vector3.UP).normalized()*w
	var left=p
	var right=p
	var ridge=p
	var steps=8 if flex<.4 else 3
	var curl=sin(35.*p.x+p.z*7.+axis.x*31.)
	for i in range(1,steps+1):
		var t=float(i)/steps
		var profile=pow(maxf(0.,sin(PI*t)),.57)
		var center=p+axis*t+Vector3.UP*(4.*t*(1.-t)*w*1.42)
		var wing=side.rotated(axis.normalized(),curl*(t-.21)*1.17)
		center+=side*curl*sin(t*PI)*.29
		var l=center-wing*profile
		var r=center+wing*profile*(1.+.13*t)
		var rib=center+Vector3.UP*w*.31*profile
		var c=tint*(.49+.48*t)
		if i>1:
			facet(left,ridge,l,c,flex,Vector3(-1,0,-1))
			facet(ridge,right,r,c*.89,flex,Vector3(0,1,1))
		if i<steps:
			facet(l,ridge,rib,c,flex,Vector3(-1,0,0))
			facet(ridge,r,rib,c*.89,flex,Vector3(0,1,0))
		left=l
		right=r
		ridge=rib

func rosette(p,size,wet=false):
	for i in 13:
		var a=i*2.4
		var d=Vector3(cos(a),0,sin(a))
		var axis=d*(.19+i*.042)+Vector3.UP*(1.03-i*.059)
		var tone=Color("0e6458" if wet else "296035").lerp(Color("7bb15e" if wet else "bad45d"),rng.randf())
		blade(p,axis*rng.randf_range(.68,1.07)*size,.089*size,tone,.24)

func bloom(p,r,hue):
	var c=Color(hue)
	for i in 7:
		var a=i*TAU/7.
		var d=Vector3(cos(a),.32+.16*sin(i*4.),sin(a))
		blade(p,d*r,r*.32,c.lerp(Color.WHITE,.22*rng.randf()),.28)
	for i in 6:
		var t=TAU*i/6.
		facet(p+Vector3.UP*r*.4,p+Vector3(cos(t),1,sin(t))*r*.24,p+Vector3(cos(t+1.05),1,sin(t+1.05))*r*.24,Color("ffbd36"),.28)

func bed(p,width,theme):
	var palette=[["ffe5bd","e882a5","aa87e3"],["edeaff","cf92fc","697cff"],["fff9dc","ff7876","c27be5"],["fffedd","ffd15a","b490ee"]][theme]
	for i in 21:
		var root=p+Vector3(rng.randf_range(-.45,.45)*width.x,0,rng.randf_range(-.46,.46)*width.y)
		var size=rng.randf_range(.22,.47)
		rosette(root,size)
		var tip=root+Vector3.UP*size*.78
		bloom(tip,.079,palette[i%3])
		if i%3==0:
			for j in 7:
				var q=p+Vector3(.51*width.x,.06-.039*j,root.z-p.z+.041*sin(j))
				blade(q,Vector3(.089,-.09,.077*cos(j*3.)),.05,Color("689844"),.46)

func maple(p,scale_factor,red,distant=false):
	var fork=p+Vector3(.14,.84,-.06)*scale_factor
	Art.bar(host,p,fork,.125*scale_factor,"614438",.083*scale_factor)
	for j in 7:
		var a=j*2.4
		var end=fork+Vector3(.77*cos(a),.52+.17*j,.69*sin(a))*scale_factor
		var mid=fork.lerp(end,.5)+Vector3.UP*.24*scale_factor
		Art.bar(host,fork,mid,.062*scale_factor,"684539",.044*scale_factor)
		Art.bar(host,mid,end,.046*scale_factor,"795440",.022*scale_factor)
		for k in (3 if distant else 5):
			var top=end+Vector3(.4*cos(k*2.4),.17*sin(k*3.92),.4*sin(k*2.4))*scale_factor
			Art.bar(host,end,top,.022*scale_factor,"80553d",.006*scale_factor)
			for i in (18 if distant else 48):
				var angle=i*2.4
				var radius=sqrt(rng.randf())
				var q=top+Vector3(.51*cos(angle)*radius,.25*rng.randf()-.17*radius,.48*sin(angle)*radius)*scale_factor
				var tint=Color("903130" if red else "1e5635").lerp(Color("ff9137" if red else "aed545"),rng.randf())
				for l in range(-2,3):
					var t=angle+l*.64
					var tip=Vector3(cos(t),rng.randf_range(-.56,.49),sin(t))*(.164-.023*absf(l))*scale_factor*(1.75 if distant else 1.)
					blade(q,tip,.038*scale_factor*(1.6 if distant else 1.),tint,1.)

func orchard(court,theme):
	# Cover the return view alongside the house without reaching into the front vista.
	court.block(Vector3(-16.,-.77,8.),Vector3(42.,.5,25.),"607e48")
	for i in 9:
		var x=-8.4-1.39*cos(i*2.4)
		var z=-3.55+i*1.68
		var origin=Vector3(x,-.53,z)
		maple(origin,1.32+.41*cos(i*1.54),theme==0 and i%4==3,true)
		for j in 8:
			rosette(origin+Vector3(.83*sin(j),0,.92*cos(j)),1.36)
	for i in 21:
		var point=Vector3(-5.62,-.54,-3.31+i*.48)
		rosette(point,1.07+.26*cos(i*2.4))
		rosette(Vector3(-4.85+i*.434,-.54,4.27),1.15+.25*sin(i))
		if i%2==0: bloom(point+Vector3.UP*.82,.14,"ffe3a1")

func shoal(court,rocks):
	var large=court.large
	var stony=SurfaceTool.new()
	stony.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One continuous bed. UV.x measures distance to the shore along each radius.
	var steps=192
	stony.set_uv(Vector2.ZERO)
	stony.add_vertex(Vector3.DOWN*court.depth)
	for i in steps:
		var a=TAU*i/steps
		for j in 10:
			var r=.64+.04*j
			var point=court.bank(a)*r
			point.y=-court.depth+ledge(a,r,court.depth)
			stony.set_uv(Vector2(r,0))
			stony.add_vertex(point)
			var k=i*10+j+1
			var following=((i+1)%steps)*10+j+1
			if j==0:
				for idx in [0,k,following]: stony.add_index(idx)
			else:
				for idx in [k-1,k,following,k-1,following,following-1]: stony.add_index(idx)
	stony.generate_normals()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://pond_gravel.gdshader")
	court.surface(stony,mat)
	# Place flat shale in a few fans, leaving a quiet area behind the fish.
	var groups=[-2.89,-2.24,-.55,.29,2.57]
	if large: groups.append_array([-1.75,.91,1.94])
	for t in groups:
		var scale_factor=1.32 if large else 1.
		var bearing=rng.randf_range(-.58,.58)
		for j in (24 if large else 15):
			var a=t+rng.randfn(0.,.113)
			var r=clampf(rng.randfn(.84,.063),.70,.96)
			var p=court.bank(a)*r
			p.y=-court.depth+ledge(a,r,court.depth)
			var w=(rng.randf_range(.14,.28) if j<3 else rng.randf_range(.037,.109))*scale_factor
			var size=Vector3(w,w*rng.randf_range(.27,.46),w*rng.randf_range(.52,.82))
			var tint=["334943","364e4a","45584e","3d5151","4d5c50"][rng.randi_range(0,4)]
			rocks.add(p,size,-a+bearing+rng.randf_range(-.27,.27),tint)
			if j%5==0 and r>.79:
				rosette(p,rng.randf_range(.13,.24)*court.depth,true)
	for i in (56 if large else 32):
		var a=i*2.4
		if sin(a)>.59: continue
		var p=court.bank(a)
		p+=p.normalized()*.23
		for j in 3:
			var q=p+Vector3(.12*cos(j*2.),.036,.13*sin(j*2.))
			var h=rng.randf_range(.12,.37)
			rosette(q,h)
			if i%3==0: bloom(q+Vector3.UP*.88*h,.059,["fff8cb","c4aeff","f5b1c6"][j])

func ledge(a,r,depth):
	return depth*smoothstep(.67,1.,r)*(.37+.08*sin(a*7.)+.06*cos(a*13.))

func spout(court):
	var p=court.bank(-2.18)
	var inward=-p.normalized()
	var base=p-inward*.34
	var top=base+Vector3.UP*.81
	var lip=top+inward*.86-Vector3.UP*.135
	Art.bar(host,base,top+Vector3.UP*.1,.091,"9b893d")
	for h in [.14,.42,.735,.772,.812]:
		Art.bar(host,base+Vector3.UP*h,base+Vector3.UP*(h+.023),.099,"664731")
	var axis=(lip-top).normalized()
	Art.bar(host,top-inward*.16,lip,.079,"d1b764")
	for f in [.21,.72,.93]:
		var joint=top.lerp(lip,f)
		Art.bar(host,joint,joint+axis*.023,.086,"967138")
	Art.bar(host,lip,lip+axis*.006,.061,"423722")
	for i in 7:
		var knot=top+axis*(.046+.012*i)
		Art.bar(host,knot,knot+axis*.0105,.084,"4a3621" if i%2 else "684c2c")
	var flow=SurfaceTool.new()
	flow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side=inward.cross(Vector3.UP)
	var hit=lip+inward*.31
	hit.y=0.
	for j in 49:
		var t=j/48.
		var center=lip+inward*.31*t-Vector3.UP*lip.y*(.1*t+.9*t*t)
		for k in 17:
			var a=k*TAU/16.
			var n=side*cos(a)+(inward*t+Vector3.UP*(1.-t)).normalized()*sin(a)
			flow.set_normal(n)
			flow.set_uv(Vector2(k/16.,t))
			flow.add_vertex(center+n*(.042-.021*t))
			if j*k>0:
				var id=j*17+k
				for ix in [id-18,id-17,id,id-18,id,id-1]: flow.add_index(ix)
	var glass=ShaderMaterial.new()
	glass.shader=preload("res://rill.gdshader")
	court.surface(flow,glass).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	court.water_mat.set_shader_parameter("impact",Vector2(hit.x,hit.z))
