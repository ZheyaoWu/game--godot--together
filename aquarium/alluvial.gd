extends RefCounted

var meshes={}
var st
var shader=preload("res://riparian.gdshader")

func strip(a,b,u,v,t,s):
	for i in [0,1,2,2,1,3]:
		st.set_uv(Vector2(-1. if i%2==0 else 1.,t if i<2 else s))
		st.add_vertex([a-u,a+u,b-v,b+v][i])

func blade(p,axis,length,width,bow,t):
	var across=axis.cross(Vector3.UP).normalized()*width
	var m=p+axis*length*.43+bow*.22
	strip(p,m,across*.16,across,t,t+.035)
	strip(m,p+axis*length+bow,across,across*.015,t+.035,t+.08)

# Build a single reusable spray per growth habit, then batch instances by reach.
func mesh_for(kind):
	if meshes.has(kind): return meshes[kind]
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hanging=kind=="willow"
	var grass=kind in ["ribbon","sedge"]
	var fine=kind=="whorl"
	var count=9 if grass else 3 if hanging else 3
	for j in count:
		var radial=Vector3(cos(j*2.4),0,sin(j*2.4))
		var base=radial*(.17 if hanging else .045)
		var h=(.72+.28*cos(j*4.7))*(-1. if hanging else 1.)
		var n=9 if grass else 12 if hanging else 8
		var last=base
		var edge=radial.cross(Vector3.UP)*(.014 if grass else .005)
		for i in range(1,n+1):
			var t=float(i)/n
			var point=base+Vector3.UP*h*t+radial*t*(.22 if hanging else .31)
			if hanging: point+=Vector3(.054*sin(t*6.+j),0,.09*sin(t*4.))
			elif kind!="sedge": point+=Vector3(.06*sin(7.*t+j),-.16*t*t,.42*t*t)
			var across=edge
			if grass: across=radial.cross(Vector3.UP).rotated(Vector3.UP,t*1.3)*(.024 if kind=="ribbon" else .015)*(1.01-pow(t,5.))
			strip(last,point,edge,across,t-1./n,t)
			edge=across
			last=point
			if grass: continue
			for k in (5 if fine else 2):
				var a=i*2.37+j+k*(TAU/5. if fine else PI)
				var axis=Vector3(cos(a),-.85 if hanging else .51,sin(a)).normalized()
				blade(point,axis,.135 if fine else .186,.012 if fine else .031 if hanging else .05,Vector3.DOWN*(.13 if hanging else .035),t)
	st.generate_normals()
	var mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mesh.surface_set_material(0,mat)
	meshes[kind]=mesh
	return mesh

func willow(w,p,side):
	var h=w.rand(3.6,5.5)
	var lean=Vector3(-side*w.rand(.2,1.28),0,w.rand(-.74,.74))
	var fork=p+Vector3.UP*h*.52+lean*.39
	w.trunks.append([p,.28])
	w.limb(p-Vector3.UP*.31,fork,.33,"55422d")
	for n in 6:
		var root=p+Vector3(cos(n),0,sin(n))*w.rand(.52,1.09)
		root.y=w.ground(root.x,root.z)-.08
		w.limb(p+Vector3.UP*.5,root,.14,"59412a")
	for n in 10:
		var angle=n*2.4+p.z
		var dir=Vector3(cos(angle),0,sin(angle))
		var top=p+lean+Vector3.UP*(h+w.rand(-.4,.64))+dir*w.rand(.43,1.84)
		var elbow=fork.lerp(top,.56)+Vector3.UP*.46
		w.limb(fork-Vector3.UP*.12,elbow,.159,"67482d")
		w.limb(elbow,top,.109,"725135")
		for k in 5:
			var off=dir.rotated(Vector3.UP,(k-2)*.81)
			var end=top+off*w.rand(.68,1.55)+Vector3.UP*w.rand(-.28,.41)
			w.limb(top,end,.029,"705331")
			for f in [.48,1.]:
				var a=top.lerp(end,f)+Vector3.UP*.082
				var size=w.rand(1.06,2.83)*(.78 if f<1. else 1.)
				w.piece("willow",a,Vector3(1.26,size,1.26),["608533","859836","739942","9cac49","537a3a"][w.rng.randi()%5],Vector3(.08,angle+k,.08*sin(n)))

func bank(w,side):
	for i in 109:
		var z=w.rand(-71,71)
		var land=i%3==0
		var x=w.bend(z)+side*w.width(z)*(w.rand(1.01,1.19) if land else w.rand(.59,.94))
		var kind="sedge" if land else ["whorl","pondweed","ribbon"][i%3 if i%5 else 0]
		for j in 13:
			var a=x+w.rand(-.88,.88)
			var b=z+w.rand(-1.82,1.82)
			var y=w.ground(a,b)
			if not land and (y>-.21 or y< -2.65): continue
			var h=w.rand(.28,.91) if land else minf(-y*.93,w.rand(.45,1.48))
			var p=Vector3(a,y-.045,b)
			var tone=["6b9135","9aae43","588435","537b3f"][j%4] if land else ["77963a","508149","749745","92a64d"][j%4]
			w.piece(kind,p,Vector3(.76,h,.76),tone,Vector3(0,w.rand(-.73,.73),0))
			if not land and j==4: w.bucket(w.shelters,p,[p+Vector3.UP*h*.4,false])
		if i%24==0: w.flush()
	for i in 6:
		var z=-63.+i*23.+(10. if side>0 else 0.)
		var x=w.bend(z)+side*w.width(z)*w.rand(.42,.56)
		var snag=Node3D.new()
		w.add_child(snag)
		var wood=preload("res://hardscape.gd").new()
		wood.build(snag,3,[0,1,3,6][i%4],0,108+i%4)
		snag.position=Vector3(x,w.ground(x,z)-.13,z)
		snag.rotation.y=(PI if side>0 else 0.)+w.rand(-1.18,1.18)
		var size=w.rand(2.2,3.25)
		snag.scale=Vector3(size,size*.81,size)
		for cap in wood.capsules:
			if cap[2]<.11: continue
			var center=snag.transform*((cap[0]+cap[1])*.5)
			if center.y<w.ground(center.x,center.z)-.2: continue
			var radius=cap[2]*size*.89
			w.rocks.append([center,radius])
			w.bucket(w.wakes,center,[center,radius])
		for j in 14:
			var a=x+w.rand(-1.46,1.46)
			var b=z+w.rand(-1.2,1.8)
			w.stone(a,b,w.rand(.12,.68))
		for j in 58:
			var x1=x+side*(w.rand(.54,2.35) if j<34 else w.rand(-1.67,-.74))
			var z1=z+sin(j*4.1)*1.36+w.rand(-.3,.3)
			if j>=34: z1=z+(.98 if j%2 else -1.28)+w.rand(-.66,.66)
			var patch=Vector3(x1,w.ground(x1,z1)-.05,z1)
			if patch.y>-.25: continue
			var height=minf(-patch.y*.88,w.rand(.32,1.19))
			if j>=34: height*=.67
			w.piece(["pondweed","ribbon","whorl"][j%3],patch,Vector3(.77,height,.77),["678d38","769435","46833d"][j%3],Vector3(0,w.rand(-1.,1.),0))
		var cover=snag.position+Vector3(0,.76,1.27)
		cover.y=w.ground(cover.x,cover.z)+.53
		w.bucket(w.shelters,cover,[cover,false])

# A reusable crown of folded sprays. Each spray turns independently in the light.
func crown():
	if meshes.has("crown"): return meshes.crown
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Short fans face different directions so their edges do not line up in profile.
	var r=RandomNumberGenerator.new()
	r.seed=75323
	for j in 52:
		var y=2.*(j+.5)/52.-1.
		var side=Vector3(cos(j*2.4),0.,sin(j*2.4))
		var forward=side*sqrt(1.-y*y)+Vector3.UP*y
		var right=side.cross(Vector3.UP).rotated(forward,r.randf_range(-PI,PI))
		var up=right.cross(forward)
		var m=forward*r.randf_range(.37,.74)
		for k in 3:
			var dir=(forward*.71+up.rotated(forward,k*2.094)).normalized()
			var across=dir.cross(forward).normalized().rotated(dir,r.randf_range(-.9,.9))
			var tip=m+dir*r.randf_range(.46,.74)
			var middle=m.lerp(tip,.52)
			var width=r.randf_range(.15,.29)
			var normal=(forward+dir*.31+Vector3.UP*.19).normalized()
			for s in [-1.,1.]:
				var edge=middle+across*width*s
				st.set_normal((normal+across*.38*s).normalized())
				for i in [0,1,2,1,3,2]:
					st.set_uv([Vector2(0,0),Vector2(s,.19),Vector2(0,1),Vector2(s,.81)][i])
					st.add_vertex([m,edge-dir*.16,tip,edge+dir*.16][i])
	var mesh=st.commit()
	meshes.crown=mesh
	return mesh

func rosette_blade():
	if meshes.has("blade"): return meshes.blade
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 9:
		var t=j*.125
		var width=.036+.94*pow(maxf(0.,sin(t*PI)),.74)*(.71+.47*t)
		var center=Vector3(.23*sin(t*4.),t-.30*t*t*t,-.46*t*t)
		for side in [-1.,0.,1.]:
			var offset=Vector3(width*side,0.,.046*absf(side)*width).rotated(Vector3.UP,t*.78)
			st.set_uv(Vector2(.25+side*.225,1.-t))
			st.add_vertex(center+offset)
		if j:
			for col in 2:
				for index in [0,1,4,0,4,3]: st.add_index((j-1)*3+col+index)
	st.generate_normals()
	var mesh=st.commit()
	meshes.blade=mesh
	return mesh
