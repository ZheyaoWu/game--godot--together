extends RefCounted
# Sprays built from paired, folded leaves. Shapes, not textures, give a broken silhouette.
static var sprays={}
static func spray(kind):
	if sprays.has(kind): return sprays[kind]
	var rng=RandomNumberGenerator.new()
	rng.seed=845+kind*37
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count=[68,49,56,43,29,22][kind]
	for i in count:
		var a=i*2.4+rng.randf_range(-.32,.32)
		var out=Vector3(cos(a),0,sin(a))
		var side=out.cross(Vector3.UP)
		var fork=rng.randf_range(.05,.41)
		var base=out*fork+Vector3.UP*(rng.randf_range(-.19,.23)-fork*.19)
		var slope=rng.randf_range(-.29,.36)
		if kind==1: slope+=.35
		if kind==2: slope-=.22
		var span=rng.randf_range(.17,.37)*(1.3 if kind>=4 else 1.)
		var w=span*[.32,.18,.29,.52,.49,.63][kind]
		var tip=base+out*span+Vector3.UP*slope
		var spine=base.lerp(tip,.46)+Vector3.UP*span*.19
		var n=side.rotated(out,rng.randf_range(-1.,1.))*w
		var edge=spine-Vector3.UP*w*.37
		var tint=clampf(.79+spine.y*.87+rng.randf_range(-.25,.21),.38,1.3)
		for p in [base,edge+n,spine,spine,edge+n,tip,base,spine,edge-n,spine,tip,edge-n]:
			st.set_color(Color(tint,tint,tint))
			st.add_vertex(p)
	st.generate_normals()
	sprays[kind]=st.commit()
	return sprays[kind]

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
	var tint=Color(["447c42","3e7355","79a640","376749"][kind])
	var top=p+Vector3(r.randf_range(-.14,.14),.72,r.randf_range(-.12,.12))*h
	var root=p-Vector3.UP*h*.09
	var elbow=p.lerp(top,.51)+Vector3.RIGHT*h*.04
	if tree:
		limb(root,elbow,h*.078)
		limb(elbow,top,h*.044)
	var count=(7 if far else 13) if tree else (5 if far else 8)
	for j in count:
		var a=j*2.4+p.z
		var t=float(j)/count
		var out=Vector3(cos(a),0,sin(a))
		var start=elbow.lerp(top,t) if tree else root
		var tip=start+(out*r.randf_range(.18,.43)*(1.-.57*t)+Vector3.UP*r.randf_range(.04,.23))*h
		if not tree: tip=p+(out*(.64-.49*t)+Vector3.UP*(.19+.46*t))*h
		limb(start,tip,h*(.023 if tree else .044))
		var c=tint.lerp(Color("b3cd51"),r.randf_range(.02,.29)+t*.32)
		var size=Vector3(.49,.41,.55)*h*r.randf_range(.82,1.27)
		if not tree: size*=1.62
		cluster(tip,size,c,4+j%2 if far else kind)
		if tree and not far:
			var twig=tip+out.cross(Vector3.UP)*.12*h+Vector3.UP*.09*h
			limb(start.lerp(tip,.58),twig,h*.013)
			cluster(twig,size*.69,c.lightened(.055),j%4)
func bake(parent,mat):
	var trunk=CylinderMesh.new()
	trunk.height=1.
	trunk.bottom_radius=.61
	trunk.top_radius=.32
	trunk.radial_segments=7
	trunk.rings=1
	for i in 7:
		var entries=branches if i==6 else groups[i]
		if entries.is_empty(): continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=trunk if i==6 else spray(i)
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
