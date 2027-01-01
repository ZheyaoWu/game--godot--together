extends RefCounted
# Shared multimeshes use different twig densities for the window, midground and horizon.
static var sprays={}
static func spray(kind,distant=false):
	var cache_key=kind+10 if distant else kind
	if sprays.has(cache_key): return sprays[cache_key]
	var rng=RandomNumberGenerator.new()
	rng.seed=845+kind*37
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var detailed=kind<4
	var shaped=detailed or kind==6
	var forks=[18,19,17,18,12,10,7][kind]
	var pairs=7 if detailed else (5 if kind==4 else 4)
	for j in forks:
		var a=j*2.4+rng.randf_range(-.49,.49)
		var out=Vector3(cos(a),0,sin(a))
		var side=out.cross(Vector3.UP)
		var v=rng.randf_range(-.28,.42)
		if kind==6: v*=.68
		var reach=out*rng.randf_range(.28,.61)+Vector3.UP*v
		var lift=.056 if kind!=2 else .138
		var last=Vector3.ZERO
		for i in range(1,pairs+1):
			var t=float(i)/pairs
			var p=reach*t+Vector3.UP*lift*sin(t*PI)
			var w=side*(.0041-.0034*t)
			st.set_uv(Vector2.ZERO)
			st.set_color(Color(.244,.138,.084))
			st.set_normal(Vector3.UP)
			if not distant:
				for pt in [last-w,p-w,p+w,last-w,p+w,last+w]: st.add_vertex(pt)
			last=p
			for signum in [-1.,1.]:
				var d=out.rotated(Vector3.UP,signum*rng.randf_range(.36,1.31))
				var length_x=rng.randf_range(.064,.129)*(1. if shaped else 1.35)
				var dir=(d+Vector3.UP*rng.randf_range(-.83,.51)).normalized()
				var across=dir.cross(Vector3.UP).normalized().rotated(dir,rng.randf_range(-1.3,1.3))
				var m=length_x*[.32,.231,.37,.285,.29,.32,.292][kind]
				var end=p+dir*length_x
				var rib=p.lerp(end,.54)+Vector3.UP*m*.32
				var n=across.cross(dir).normalized()
				var normal=(n*.45+p+Vector3.UP*.26).normalized()
				var value=clampf(.73+p.y*.95+rng.randf_range(-.24,.21),.22,1.37)
				var tint=Color(value,value,value)
				st.set_color(tint)
				st.set_normal(normal)
				if distant:
					# Same random sequence and leaf centres, one triangle per distant leaf.
					st.set_uv(Vector2(-1.,.21))
					st.add_vertex(p+dir*length_x*.13-across*m*1.48)
					st.set_uv(Vector2(1.,.21))
					st.add_vertex(p+dir*length_x*.13+across*m*1.48)
					st.set_uv(Vector2(0.,1.))
					st.add_vertex(end)
				elif shaped:
					var camber=sin(a*13.+p.y*154.+signum)
					var spine=rib+n*m*.19*camber
					var base_n=(normal+dir*.26).normalized()
					var tip_n=(normal-dir*.37).normalized()
					for edge in [-1.,1.]:
						var lip=across*edge-n*.24
						var shoulder=p.lerp(end,.31)+lip*m*(.89+.1*camber)
						var far=p.lerp(end,.675)+lip*m*(.83-.12*camber)
						var wing=(normal+across*edge*.36).normalized()
						var verts=[p,shoulder,spine,far,end]
						var ns=[base_n,wing,normal,wing,tip_n]
						var coords=[Vector2(0,.02),Vector2(edge,.31),Vector2(0,.54),Vector2(edge,.675),Vector2(0.,1.)]
						for k in [0,1,2,1,3,2,2,3,4]:
							st.set_normal(ns[k])
							st.set_uv(coords[k])
							st.add_vertex(verts[k])
				else:
					# Rounded shoulders on the smaller crown clusters.
					var wing=across*m
					var shape=[p,p.lerp(end,.27)+wing*.89,p.lerp(end,.68)+wing*.76,
						p.lerp(end,.27)-wing*.84,p.lerp(end,.68)-wing*.8,end]
					var uv=[Vector2(0,.01),Vector2(.89,.27),Vector2(.76,.68),
						Vector2(-.84,.27),Vector2(-.8,.68),Vector2(0,1.)]
					for k in [0,1,3,1,2,3,3,2,4,2,5,4]:
						st.set_uv(uv[k])
						st.set_normal((normal+across*uv[k].x*.41).normalized())
						st.add_vertex(shape[k]+Vector3.UP*.21*m*sin(PI*uv[k].y))
	st.index()
	sprays[cache_key]=st.commit()
	return sprays[cache_key]

var groups=[[],[],[],[],[],[]]
var branches=[]
var r=RandomNumberGenerator.new()
func _init():
	r.seed=321404
func limb(a,b,width):
	var axis=Quaternion(Vector3.UP,(b-a).normalized())
	branches.append([Transform3D(Basis(axis).scaled_local(Vector3(width,a.distance_to(b),width)),(a+b)*.5),Color("694631").srgb_to_linear()])

func cluster(p,scale,shade,kind):
	var spin=Basis.from_euler(Vector3(r.randf_range(-.29,.29),r.randf()*TAU,r.randf_range(-.28,.28)))
	groups[kind].append([Transform3D(spin.scaled_local(scale),p),shade.srgb_to_linear()])

func plant(p,h,tree,far=false):
	var kind=r.randi_range(0,3)
	var tint=Color(["365333","344e3a","687138","2f5044"][kind])
	var top=p+Vector3(r.randf_range(-.14,.14),.86,r.randf_range(-.12,.12))*h
	var root=p-Vector3.UP*h*.09
	var elbow=p.lerp(top,r.randf_range(.29,.49))+Vector3.RIGHT*h*.036
	if tree:
		limb(root,elbow,h*.055)
		limb(elbow,top,h*.032)
	var count=(9 if far else 15) if tree else (6 if far else 10)
	var breadth=r.randf_range(.26,.46)*(1.+.19*sin(p.x*1.71))
	for j in count:
		var a=j*2.4+p.z+r.randf_range(-.33,.33)
		var t=float(j)/count
		var out=Vector3(cos(a),0,sin(a))
		var start=elbow.lerp(top,t) if tree else root
		var tip=start+(out*breadth*r.randf_range(.64,1.09)*sqrt(1.-t)+Vector3.UP*r.randf_range(.04,.19))*h
		if not tree: tip=p+(out*(.55-.44*t)+Vector3.UP*(.12+.57*t))*h
		var knuckle=start.lerp(tip,.53)+Vector3.DOWN*h*.039
		limb(start,knuckle,h*(.021 if tree else .032))
		limb(knuckle,tip,h*.012)
		var c=tint.lerp(Color("b6bb63"),r.randf_range(.01,.16)+t*.31)
		var size=Vector3(.36,.27,.41)*h*r.randf_range(.87,1.28)
		if not tree: size*=1.51
		if far:
			cluster(tip,size*1.28,c,j%2+4)
			cluster(knuckle.lerp(tip,.36),size,c.darkened(.21),5)
		else:
			for k in 5:
				var axis=out.rotated(Vector3.UP,(k-2)*1.23)
				var twig=tip+(axis*.123+Vector3.UP*r.randf_range(-.079,.13))*h
				var fork=knuckle.lerp(tip,.61)
				var mid=fork.lerp(twig,.58)+Vector3.UP*.03*h
				limb(fork,mid,h*.008)
				limb(mid,twig,h*.004)
				cluster(twig,size*(.69+.13*cos(j+k*2.)),c.lightened(r.randf_range(-.09,.09)),(kind+j%2)%4)
			cluster(knuckle.lerp(tip,.4),size*.93,c.darkened(.19),kind)

func bake(parent,mat,coastal=false):
	var trunk=CylinderMesh.new()
	trunk.height=1.
	trunk.bottom_radius=.61
	trunk.top_radius=.32
	trunk.radial_segments=11
	trunk.rings=1
	for i in 7:
		var entries=branches if i==6 else groups[i]
		if entries.is_empty(): continue
		# One island-wide bounding box kept the whole hillside in every frustum.
		# Keep the same transforms but cull groups on the scale of a room.
		var cells={}
		for entry in entries:
			var pos=entry[0].origin
			var key=Vector2i(floori(pos.x/40.),floori(pos.z/40.)) if coastal else Vector2i.ZERO
			if not cells.has(key): cells[key]=[]
			cells[key].append(entry)
		for cell in cells.values():
			var full=batch(parent,mat,cell,i,trunk if i==6 else spray(i))
			if coastal and i>=4:
				full.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			if coastal and i<6:
				var far_leaves=batch(parent,mat,cell,i,spray(i,true))
				far_leaves.visibility_range_begin=103.
				far_leaves.visibility_range_begin_margin=6.
				full.visibility_parent=full.get_path_to(far_leaves)

func batch(parent,mat,entries,i,mesh):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=entries.size()
	for j in entries.size():
		mm.set_instance_transform(j,entries[j][0])
		var c=entries[j][1]
		c.a=0. if i==6 else 1.
		mm.set_instance_custom_data(j,c)
	var node=MultiMeshInstance3D.new()
	parent.add_child(node)
	node.multimesh=mm
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
