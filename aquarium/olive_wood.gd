extends RefCounted

# Sweep the entire stem in one pass. Adjacent spans share a ring, including
# normals. Transporting the frame avoids twisting around near-vertical tangents.
var surface=SurfaceTool.new()
var offset=0

func _init():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func sweep(points,foot,tip,sides):
	var path=Curve3D.new()
	for i in points.size():
		var p=points[i]
		var a=p-points[maxi(0,i-1)]
		var b=points[mini(i+1,points.size()-1)]-p
		var tangent=(a.normalized()+b.normalized()).normalized()
		path.add_point(p,-tangent*a.length()*.33,tangent*b.length()*.33)
	var steps=(points.size()-1)*(14 if sides>12 else 6)
	var centers=[]
	var arc=[0.]
	for j in steps+1:
		var q=path.samplef(float(j)*(points.size()-1)/steps)
		if j: arc.append(arc[-1]+q.distance_to(centers[-1]))
		centers.append(q)
	var rows=[]
	var side=Vector3.ZERO
	var phase=points[0].x*.23
	for j in steps+1:
		var direction=(centers[mini(j+1,steps)]-centers[maxi(j-1,0)]).normalized()
		if not j:
			side=Vector3.BACK if absf(direction.z)<.9 else Vector3.RIGHT
		side=side.slide(direction).normalized()
		var around=direction.cross(side)
		var t=arc[j]/arc[-1]
		var radius=lerpf(foot,tip,t)*(1.-.14*sin(PI*t)+.12*pow(1.-t,9.))
		var row=[]
		for k in sides:
			var a=TAU*k/sides
			var flute=.046*sin(5.*a+phase+3.*t)+.029*cos(9.*a-5.*t)
			var radial=side*cos(a)+around*sin(a)
			row.append(centers[j]+radial*radius*(1.+flute))
		rows.append(row)
	for j in steps+1:
		for k in sides:
			var along=rows[mini(j+1,steps)][k]-rows[maxi(j-1,0)][k]
			var across=rows[j][(k+1)%sides]-rows[j][(k+sides-1)%sides]
			var a=TAU*k/sides+phase
			surface.set_normal(across.cross(along).normalized())
			# A circular pair instead of an unwrapped angle keeps noise seamless.
			surface.set_uv(Vector2(cos(a),sin(a))*foot)
			surface.set_uv2(Vector2(arc[j],phase))
			surface.add_vertex(rows[j][k])
			if j:
				var l=offset+j*sides+k
				var r=offset+j*sides+(k+1)%sides
				for index in [l-sides,l,r,r,r-sides,l-sides]:
					surface.add_index(index)
	offset+=(steps+1)*sides
	return path

func bake(parent):
	var node=MeshInstance3D.new()
	node.name="OliveWood"
	node.mesh=surface.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://olive_wood.gdshader")
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parent.add_child(node)
