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

func facet(a,b,c,tint,flex):
	var normal=(b-a).cross(c-a).normalized()
	if normal.y<0: normal=-normal
	st.set_normal(normal)
	st.set_color(tint.srgb_to_linear())
	for p in [a,b,c]:
		st.set_uv(Vector2(flex,0))
		st.add_vertex(p)

func blade(p,axis,w,tint,flex=1.):
	var side=axis.cross(Vector3.UP).normalized()*w
	var mid=p+axis*.48+Vector3.UP*w*.65
	var tip=p+axis
	var rib=mid+Vector3.UP*w*.39
	for s in [-1.,1.]:
		var edge=mid+side*s
		facet(p,rib,edge,tint*.81,flex)
		facet(edge,rib,tip,tint*(1.+.08*s),flex)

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
		rosette(Vector3(-4.85+i*.49,-.54,4.27),1.15+.25*sin(i))
		if i%2==0: bloom(point+Vector3.UP*.82,.14,"ffe3a1")

func shoal(court):
	var large=court.large
	var stony=SurfaceTool.new()
	stony.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps=144
	for i in steps+1:
		var a=TAU*i/steps
		for j in 9:
			var r=.65+j*.045
			var point=court.bank(a)*r
			point.y=-court.depth+ledge(a,r,court.depth)
			stony.set_normal(Vector3.UP)
			stony.set_uv(Vector2(r,0))
			stony.add_vertex(point)
			if i*j>0:
				var k=i*9+j
				for idx in [k-10,k-9,k,k-10,k,k-1]: stony.add_index(idx)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://pond_gravel.gdshader")
	court.surface(stony,mat)
	var pebble=SphereMesh.new()
	pebble.radial_segments=9
	pebble.rings=5
	var scatter=MultiMesh.new()
	scatter.transform_format=MultiMesh.TRANSFORM_3D
	scatter.use_colors=true
	scatter.mesh=pebble
	scatter.instance_count=1320 if large else 650
	for i in scatter.instance_count:
		var a=rng.randf()*TAU
		var r=rng.randf_range(.24,.98) if i%8==0 else rng.randf_range(.67,.958)
		var pos=court.bank(a)*r
		pos.y=-court.depth+ledge(a,r,court.depth)+.009
		var size=rng.randf_range(.027,.115)*(1.3 if large else 1.)
		var axis=Basis(Vector3.UP,rng.randf()*TAU)*Basis.from_scale(Vector3(1.,.64,.78)*size)
		scatter.set_instance_transform(i,Transform3D(axis,pos))
		scatter.set_instance_color(i,Color(["5a7564","68817b","b3a47d","335550","96a492"][i%5]).srgb_to_linear())
		if i%7==0 and r>.79 and sin(7.*a)>.06:
			rosette(pos,rng.randf_range(.11,.24)*court.depth,true)
	var rocks=MultiMeshInstance3D.new()
	rocks.multimesh=scatter
	var gravel=StandardMaterial3D.new()
	gravel.vertex_color_use_as_albedo=true
	gravel.roughness=.87
	rocks.material_override=gravel
	host.add_child(rocks)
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
	return .006+depth*smoothstep(.67,1.,r)*(.37+.08*sin(a*7.)+.06*cos(a*13.))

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
	var flow=SurfaceTool.new()
	flow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side=inward.cross(Vector3.UP)
	var hit=lip+inward*.31
	hit.y=0.
	for j in 21:
		var t=j*.05
		var center=lip+inward*.31*t-Vector3.UP*lip.y*(.1*t+.9*t*t)
		for k in 11:
			var a=k*TAU/10.
			var n=side*cos(a)+(inward*t+Vector3.UP*(1.-t)).normalized()*sin(a)
			flow.set_normal(n)
			flow.set_uv(Vector2(k*.1,t))
			flow.add_vertex(center+n*(.042-.021*t))
			if j*k>0:
				var id=j*11+k
				for ix in [id-12,id-11,id,id-12,id,id-1]: flow.add_index(ix)
	var glass=ShaderMaterial.new()
	glass.shader=preload("res://rill.gdshader")
	court.surface(flow,glass).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	court.water_mat.set_shader_parameter("impact",Vector2(hit.x,hit.z))
