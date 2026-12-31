extends RefCounted
# Each mesh is a rounded, sheared stone with worn planes. Instance transforms
# carry its final size and axis. UV remains local even for movable specimens.
static var shapes=[]
var piles=[]
var rng=RandomNumberGenerator.new()
func _init():
	rng.seed=90293
	for i in 12: piles.append([])

static func shape(id):
	while shapes.size()<=id:
		var style=shapes.size()
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring=[]
		var sides=40 if style==12 else 20
		var rows=sides/2
		var power=.64+.26*absf(sin(style*4.1))
		for j in rows+1:
			var t=PI*(float(j)/rows-.5)
			var points=[]
			for i in sides:
				var a=TAU*i/sides
				var p=Vector3(sin(a)*cos(t),sin(t),cos(a)*cos(t))
				for k in 3: p[k]=signf(p[k])*pow(absf(p[k]),power)
				if j==0 or j==rows:p=Vector3.UP*signf(t)
				var r=1.+.094*sin(p.x*3.+style)*cos(p.z*3.1)+.064*sin(p.y*3.5-p.z*4.+style*6.)+.022*sin(p.x*9.+p.y*5.-p.z*8.)
				p*=r
				p.x+=.11*p.z+.075*p.y*sin(style)
				p.y+=.103*p.x*sin(style+2.)-.095*p.z
				points.append(p*.5)
			if j:
				for i in sides:
					var k=(i+1)%sides
					var face=[ring[i],points[i],points[k],ring[k]]
					for idx in ([0,1,2] if j==1 else ([0,2,3] if j==rows else [0,1,2,0,2,3])):
						st.add_vertex(face[idx])
			ring=points
		st.index()
		st.generate_normals()
		shapes.append(st.commit())
	return shapes[id]

static func finish():
	var m=ShaderMaterial.new()
	m.shader=preload("res://shingle.gdshader")
	return m

func scatter(pos,size,color):
	var id=rng.randi_range(0,11)
	var axis=Basis.from_euler(Vector3(rng.randf_range(-.31,.31),rng.randf()*TAU,rng.randf_range(-.24,.24)))
	var s=size*Vector3(rng.randf_range(.89,1.28),rng.randf_range(.93,1.64),rng.randf_range(.74,1.32))
	piles[id].append([Transform3D(axis.scaled_local(s),pos-Vector3.UP*s.y*.073),Color(color).srgb_to_linear()])

func bake(parent):
	var shader=finish()
	for i in piles.size():
		var points=piles[i]
		if points.is_empty():continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=shape(i)
		mm.instance_count=points.size()
		for j in points.size():
			mm.set_instance_transform(j,points[j][0])
			mm.set_instance_color(j,points[j][1])
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=shader
		parent.add_child(node)
