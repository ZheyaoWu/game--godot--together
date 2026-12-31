extends RefCounted

# Turn a closed section about Y. UV.x selects the finish, UV.y the diffuser density.
var surface=SurfaceTool.new()

func _init():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func turn(center,section,finish,steps=64,flutes=0):
	for i in steps:
		var a=TAU*i/steps
		var b=TAU*(i+1)/steps
		var u=Vector3(cos(a),0,sin(a))
		var v=Vector3(cos(b),0,sin(b))
		for j in range(1,section.size()):
			var x=section[j-1]
			var y=section[j]
			var slope=Vector2(y[1]-x[1],x[0]-y[0]).normalized()
			for k in [0,1,3,0,3,2]:
				var r=x if k<2 else y
				var dir=u if k%2==0 else v
				var ang=a if k%2==0 else b
				var ripple=sin(flutes*ang)
				var n=dir*slope.x+Vector3.UP*slope.y
				n+=dir.cross(Vector3.UP)*cos(flutes*ang)*(.16 if flutes else 0.)
				surface.set_normal(n.normalized())
				surface.set_uv(Vector2(finish,r[2] if r.size()>2 else 0.))
				surface.add_vertex(center+dir*(r[0]+ripple*.006)+Vector3.UP*r[1])

func tube(p,r,h,finish=0):
	var bevel=minf(r*.13,h*.15)
	var y=h*.5
	turn(p,[[0.,-y],[r-bevel,-y],[r,-y+bevel],[r,y-bevel],[r-bevel,y],[0.,y]],finish,32)

func suspend(p,h):
	tube(p-Vector3.UP*.085,.205,.17)
	tube(p-Vector3.UP*h*.5,.025,h,1)
	tube(p-Vector3.UP*(h-.12),.09,.32)
	tube(p-Vector3.UP*(h-.17),.096,.047,1)

func cluster(zone,p,count):
	for i in count:
		var a=i*2.4+.87
		var anchor=p+Vector3(cos(a),0,sin(a))*1.29
		var h=1.48+1.06*i
		suspend(anchor,h)
		var q=anchor-Vector3.UP*h
		tube(q,.215,.31)
		turn(q,[[.14,-1.28,.32],[.34,-1.21,.64],[.5,-1.04,.88],[.563,-.8,1.],[.559,-.51,.86],[.47,-.31,.62],[.31,-.18,.36],[.18,-.14,.22]],2,96,24)
		tube(q-Vector3.UP*1.28,.162,.06)
	finish_mesh(zone)

func chandelier(zone,p,r,count):
	tube(p-Vector3.UP*.17,.53,.31)
	tube(p-Vector3.UP*.32,.38,.066,1)
	var h=r*.63
	var q=p-Vector3.UP*h
	for i in 3:
		var a=TAU*i/3.
		var anchor=p+Vector3(cos(a),0,sin(a))*r
		suspend(anchor,h)
	turn(q,[[r-.13,-.11],[r+.13,-.11],[r+.16,-.08],[r+.16,.08],[r+.13,.11],[r-.13,.11],[r-.16,.08],[r-.16,-.08],[r-.13,-.11]],0,128)
	turn(q,[[r+.159,-.018],[r+.164,-.018],[r+.164,.018],[r+.159,.018]],1,128)
	for i in count:
		var a=TAU*(i+.5)/count
		var base=q+Vector3(cos(a),0,sin(a))*r
		tube(base-Vector3.UP*.19,.116,.24,1)
		tube(base-Vector3.UP*.33,.238,.12)
		turn(base,[[.01,-1.32,.26],[.21,-1.29,.47],[.375,-1.17,.78],[.452,-1.02,.95],[.47,-.81,1.],[.42,-.62,.88],[.32,-.49,.57],[.21,-.39,.34],[.18,-.37,.22]],2,96,24)
		tube(base-Vector3.UP*1.317,.107,.045)
	finish_mesh(zone)

func finish_mesh(zone):
	var obj=MeshInstance3D.new()
	obj.name="Pendant"
	zone.add_child(obj)
	surface.index()
	obj.mesh=surface.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://luminaire.gdshader")
	obj.material_override=mat
