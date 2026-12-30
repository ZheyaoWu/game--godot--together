extends RefCounted

# Stones share one draw call. All positions (including the waterline) are local to the scene.
var mesh=SurfaceTool.new()
var rng=RandomNumberGenerator.new()
var cursor=0
const PROFILE=[
	Vector2(-.54,.51),Vector2(-.29,.94),Vector2(.04,1.),
	Vector2(.28,.94),Vector2(.445,.72),Vector2(.5,.38)
]

func _init():
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	rng.seed=16209

func add(center,size,yaw,tint,lean=1.):
	var n=11 if size.x>.28 else 7
	var angle=rng.randf_range(0.,TAU)
	var tilt=Vector3(rng.randf_range(-.13,.13)*lean,yaw,rng.randf_range(-.16,.16)*lean)
	var xform=Basis.from_euler(tilt)*Basis.from_scale(size)
	var skew=rng.randf_range(-.25,.25)
	var color=Color(tint).srgb_to_linear()
	var power=rng.randf_range(.59,.9)
	var start=cursor
	for i in n:
		var t=TAU*(i+rng.randf_range(-.17,.17))/n
		var dir=Vector3(signf(cos(t))*pow(absf(cos(t)),power),0,signf(sin(t))*pow(absf(sin(t)),power))
		dir*=.48+.052*sin(3.*t+angle)+rng.randf_range(-.032,.032)
		var bevel=.076*cos(t*2.+angle)
		for k in PROFILE.size():
			var row=PROFILE[k]
			var p=dir*(row.y+rng.randf_range(-.039,.039))
			p.x+=skew*row.x
			p.y=row.x+bevel*row.y+rng.randf_range(-.023,.023)
			mesh.set_color(color*(.55+.45*smoothstep(-.3,.38,p.y)))
			mesh.add_vertex(center+xform*p)
			cursor+=1
			var b=start+((i+1)%n)*PROFILE.size()+k
			var a=cursor-1
			if k>0:
				for index in [a-1,b-1,b,a-1,b,a]: mesh.add_index(index)
			if i>0 and i<n-1:
				if k==0:
					for index in [start,b,a]: mesh.add_index(index)
				elif k==PROFILE.size()-1:
					for index in [start+k,a,b]: mesh.add_index(index)

func build():
	mesh.generate_normals()
	return mesh.commit()
