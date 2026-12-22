extends RefCounted

# Each cell has a central sample and four shared vertices. Collision uses
# the very same four triangles as the visible surface.
var corners=PackedFloat32Array()
var centers=PackedFloat32Array()
var width=0
var rows=0
var dx=0.
var dz=0.
var material=ShaderMaterial.new()
const DIR=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]

func _init():
	material.shader=preload("res://sediment.gdshader")

func sync(g):
	width=g.cols
	rows=g.rows_z
	dx=g.dx
	dz=g.dz
	centers.resize(width*rows)
	centers.fill(.15)
	corners.resize((width+1)*(rows+1))
	corners.fill(0.)
	var count=PackedInt32Array()
	count.resize(corners.size())
	for key in g.beds:
		var ij=key.split(",")
		var x=int(ij[0])
		var z=int(ij[1])
		if x>=width or z>=rows: continue
		var h=.275+.09*g.shop.state.strata.get(key,[]).size()
		centers[x+width*z]=h
		var k=x+(width+1)*z
		for j in [k,k+1,k+width+1,k+width+2]:
			corners[j]+=h
			count[j]+=1
	for i in count.size():
		if not count[i]: continue
		var x=(i%(width+1))*dx
		var z=floorf(float(i)/(width+1))*dz
		corners[i]=corners[i]/count[i]+.013*sin(4.*x+z)*cos(5.*z)+.009*sin(7.*z+x)
	for i in centers.size():
		if centers[i]<.2: continue
		var k=i+floori(float(i)/width)
		var avg=(corners[k]+corners[k+1]+corners[k+width+1]+corners[k+width+2])*.25
		centers[i]=lerpf(centers[i],avg,.64)

func height(p):
	if not width: return .15
	var x=clampf(p.x/dx+width*.5,0.,width-.00001)
	var z=clampf(p.z/dz+rows*.5,0.,rows-.00001)
	var mid=centers[int(x)+width*int(z)]
	if mid<.2: return .15
	var k=int(x)+(width+1)*int(z)
	var u=x-int(x)-.5
	var v=z-int(z)-.5
	if absf(u)>absf(v):
		if u>0: k+=1
		return mid*(1.-2.*absf(u))+corners[k]*(absf(u)-v)+corners[k+width+1]*(absf(u)+v)
	if v>0: k+=width+1
	return mid*(1.-2.*absf(v))+corners[k]*(absf(v)-u)+corners[k+1]*(absf(v)+u)

func draw(g):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var soil=[]
	for key in g.beds:
		var ij=key.split(",")
		var x=int(ij[0])
		var z=int(ij[1])
		if x>=width or z>=rows: continue
		var kind=int(g.shop.state.sand[key])
		var colors=g.SANDS[kind]
		var col=Color(colors[2]).srgb_to_linear()
		var k=x+z*(width+1)
		var a=Vector3((x-width*.5)*dx,0.,(z-rows*.5)*dz)
		var mid=a+Vector3(dx*.5,centers[x+width*z],dz*.5)
		var v=[a+Vector3(0,corners[k],0),a+Vector3(dx,corners[k+1],0),a+Vector3(dx,corners[k+width+2],dz),a+Vector3(0,corners[k+width+1],dz)]
		for j in 4:
			var p=v[j]
			var q=v[(j+1)%4]
			st.set_color(col)
			for point in [mid,p,q]: st.add_vertex(point)
			if g.beds.has("%d,%d"%[x+DIR[j].x,z+DIR[j].y]): continue
			st.set_color(col*.63)
			var b=Vector3(p.x,.145,p.z)
			var c=Vector3(q.x,.145,q.z)
			for point in [p,b,c,p,c,q]: st.add_vertex(point)
		if kind==5: soil.append(mid)
	st.index()
	st.generate_normals()
	var node=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=material
	g.ground.add_child(node)
	if soil.is_empty(): return
	var sphere=SphereMesh.new()
	sphere.radial_segments=6
	sphere.rings=3
	var grains=g.ground_batch(sphere,soil.size()*12)
	var rng=RandomNumberGenerator.new()
	var i=0
	for p in soil:
		rng.seed=hash(Vector2(p.x,p.z))
		for j in 12:
			var pos=p+Vector3(dx*rng.randf_range(-.46,.46),0,dz*rng.randf_range(-.46,.46))
			pos.y=height(pos)-.005
			var size=Vector3(dx,.27,dz)*rng.randf_range(.12,.21)
			grains.set_instance_transform(i,Transform3D(Basis.from_scale(size),pos))
			grains.set_instance_color(i,Color(g.SANDS[5][3+j%3]))
			i+=1
