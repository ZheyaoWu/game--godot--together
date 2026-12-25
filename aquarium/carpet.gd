extends "res://leaves.gd"

# Build an edge graph once per support. Stone faces use unindexed vertices,
# so weld only coincident positions, never nearby points across a gap.
static var shoots={}
static var patches={}
var rng=RandomNumberGenerator.new()
var points:PackedVector3Array
var faces:PackedInt32Array
var links=[]
var distance=PackedFloat32Array()

func surface(mesh):
	if mesh.has_meta("moss_graph"):
		var data=mesh.get_meta("moss_graph")
		points=data[0]
		faces=data[1]
		links=data[2]
		return
	var arrays=mesh.surface_get_arrays(0)
	points=arrays[Mesh.ARRAY_VERTEX]
	if arrays[Mesh.ARRAY_INDEX]!=null:
		faces=arrays[Mesh.ARRAY_INDEX]
	else:
		var unique={}
		var flat=points
		points=PackedVector3Array()
		for p in flat:
			if not unique.has(p):
				unique[p]=points.size()
				points.append(p)
			faces.append(unique[p])
	for i in points.size(): links.append([])
	for i in range(0,faces.size(),3):
		var a=faces[i]
		var b=faces[i+1]
		var c=faces[i+2]
		links[a].append(b)
		links[a].append(c)
		links[b].append(c)
		links[b].append(a)
		links[c].append(a)
		links[c].append(b)
	# Avoid retaining large adjacency lists for every cached wood specimen.
	if points.size()<8000: mesh.set_meta("moss_graph",[points,faces,links])

func flood(start:Vector3,radius:float):
	var first=0
	var best=INF
	for i in points.size():
		var d=start.distance_squared_to(points[i])
		if d<best:
			best=d
			first=i
	distance.resize(points.size())
	distance.fill(INF)
	distance[first]=0.
	var queue=PackedInt32Array([first])
	var queued=PackedByteArray()
	queued.resize(points.size())
	var cursor=0
	while cursor<queue.size():
		var i=queue[cursor]
		cursor+=1
		queued[i]=0
		for j in links[i]:
			var d=distance[i]+points[i].distance_to(points[j])
			if d>=radius or d>=distance[j]-.00001: continue
			distance[j]=d
			if not queued[j]:
				queue.append(j)
				queued[j]=1

# Local Y follows the surface normal. Each instance is a spray of folded
# pinnae with different profiles for upright, creeping and pendent mosses.
func spray(k):
	if shoots.has(k): return shoots[k]
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fresh=Color({4:"65ae38",19:"57b541",20:"93dc58",21:"65bc3d",22:"4daa55"}[k])
	for j in 5:
		var v=Vector3(cos(j*2.4),0,sin(j*2.4))
		var side=v.cross(Vector3.UP)
		var last=Vector3.ZERO
		var reach=.055+.018*j
		var height={4:.119,19:.091,20:.134,21:.41,22:.175}[k]*(1.-j*.105)
		for n in 7:
			var t=(n+1)/7.
			var p=v*reach*t+Vector3.UP*height*t
			if k==21: p+=side*sin(8.*t+j)*.031*t
			elif k==20: p.y=height*sin(t*2.2)
			else: p.y+=.027*sin(t*PI)
			var c=Color("082f1b").lerp(fresh,t*t*.85+.12)
			var f=(p-last).normalized()
			quad(last-side*.003,p-side*.002,p+side*.002,last+side*.003,c.darkened(.2),c)
			for sign_x in [-1,1]:
				var span=(.02 if k==21 else .049)*(1.-.8*t if k in [19,22] else .74)
				var end=p+side*span*sign_x+f*.025
				var mid=p.lerp(end,.46)+v*.005
				var w=(side*.64-f*sign_x)*.0047
				quad(p,mid-w,end,mid+w,c,c.lerp(fresh,.26))
			last=p
	st.index()
	shoots[k]=st.commit()
	return shoots[k]

func attach(obj,base,k,unit,variation):
	var mesh=base.get_child(0).mesh
	var key=[mesh.get_instance_id(),base.transform,obj.position,k,unit,variation]
	if patches.has(key):
		mount(obj,patches[key])
		return
	surface(mesh)
	var radius={4:2.12,19:1.94,20:1.63,21:1.03,22:1.85}[k]*unit
	var start=base.transform.affine_inverse()*obj.position
	flood(start,radius*1.3/base.scale.x)
	rng.seed=hash([k,variation,start.snapped(Vector3.ONE*.001)])
	var samples=[]
	var total=0.
	var areas=[]
	var basis=base.transform.basis.orthonormalized()
	for i in range(0,faces.size(),3):
		var a=faces[i]
		var b=faces[i+1]
		var c=faces[i+2]
		if minf(distance[a],minf(distance[b],distance[c]))==INF: continue
		var cross=(points[c]-points[a]).cross(points[b]-points[a])
		var area=cross.length()*.5*base.scale.x*base.scale.x
		if area<.00000001: continue
		var normal=basis*cross.normalized()
		var weight=area*clampf(.68+normal.y*.74,.036,1.)
		total+=weight
		areas.append([a,b,c,normal,weight])
	var density=minf(260./(unit*unit),1300./maxf(total,.000001))
	for face in areas:
		var a=face[0]
		var b=face[1]
		var c=face[2]
		var normal=face[3]
		for j in floori(face[4]*density+rng.randf()):
			var u=rng.randf()
			var v=rng.randf()
			if u+v>1.:
				u=1.-u
				v=1.-v
			var p=points[a]*(1.-u-v)+points[b]*u+points[c]*v
			var d=INF
			for index in [a,b,c]: d=minf(d,distance[index]+p.distance_to(points[index]))
			var at=base.transform*p
			if at.y<.145: continue
			var shade=sin(11.*p.x+4.*p.y)*cos(7.*p.z-5.*p.y)
			var age=d*base.scale.x/radius+.127*shade+.27*maxf(0.,-normal.y)+rng.randf_range(-.08,.07)
			if age>1.09: continue
			var growth=normal
			if k==20: growth=(normal+Vector3.DOWN*.78).normalized()
			elif k==21: growth=(normal+Vector3.UP*1.55).normalized()
			var rot=Basis(Quaternion(Vector3.UP,growth)).rotated(growth,rng.randf()*TAU)
			var scale_factor=clampf(.82+normal.y*.42,.34,1.)*unit*rng.randf_range(.59,1.25)*(1.+.31*shade)
			var xform=Transform3D(rot.scaled(Vector3.ONE*scale_factor),at-obj.position)
			samples.append([xform,Color(age,rng.randf_range(.64,1.19),0.)])
	if samples.is_empty(): return
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=spray(k)
	mm.instance_count=samples.size()
	for i in samples.size():
		mm.set_instance_transform(i,samples[i][0])
		mm.set_instance_custom_data(i,samples[i][1])
	if patches.size()>=48: patches.erase(patches.keys()[0])
	patches[key]=mm
	mount(obj,mm)

func mount(obj,mm):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://carpet.gdshader")
	var bed=MultiMeshInstance3D.new()
	bed.multimesh=mm
	bed.name="Carpet"
	bed.material_override=mat
	bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	obj.add_child(bed)
	obj.set_meta("mat",mat)
