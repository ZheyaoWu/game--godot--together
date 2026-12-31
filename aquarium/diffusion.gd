extends RefCounted

const MODES=["玻璃陶瓷杯","微孔雾化盘","螺旋溶解器"]
const DETAIL=["连续细泡 · 均匀扩散","雾状细泡 · 扩散更快","气泡绕管上行 · 溶解更快"]
const INK="16232b"
const SILVER="c4d1d9"
var heads=[]
var streams=[]
var counter
var lamp
var glass=ShaderMaterial.new()
var elapsed=0.
var mount

func cast_glass(m):
	m.material_override=glass
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

# Parallel transport along the tube keeps the circular section continuous on bends.
func pipe(host,path,r):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis=Vector3.RIGHT
	var previous=[]
	for j in path.size():
		var tangent=path[maxi(0,j-1)].direction_to(path[mini(path.size()-1,j+1)])
		axis=(axis-tangent*axis.dot(tangent)).normalized()
		if axis.length_squared()<.1: axis=tangent.cross(Vector3.UP).normalized()
		var ring=[]
		for k in 12: ring.append(axis.rotated(tangent,TAU*k/12.))
		if j:
			for k in 12:
				for l in [0,1,2,2,1,3]:
					var normal=(previous if l<2 else ring)[k-l%2]
					st.set_normal(normal)
					st.add_vertex(path[j-1+int(l>=2)]+normal*r)
		previous=ring
	var part=MeshInstance3D.new()
	part.mesh=st.commit()
	host.add_child(part)
	cast_glass(part)

func stream(parent,p,mode,n):
	var mesh=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=QuadMesh.new()
	mesh.instance_count=n
	var rng=RandomNumberGenerator.new()
	rng.seed=801+mode
	for j in n:
		mesh.set_instance_transform(j,Transform3D.IDENTITY)
		mesh.set_instance_custom_data(j,Color(rng.randf(),rng.randf(),rng.randf(),float(j)/n if mode>=2 else rng.randf()))
	var obj=MultiMeshInstance3D.new()
	obj.multimesh=mesh
	obj.custom_aabb=AABB(Vector3(-1.,-.1,-1.),Vector3(2.,3.2,2.))
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://pearls.gdshader")
	mat.render_priority=5
	mat.set_shader_parameter("mode",mode)
	obj.material_override=mat
	obj.position=p
	parent.add_child(obj)
	obj.hide()
	return obj

func build(g,d):
	mount=d
	glass.shader=preload("res://borosilicate.gdshader")
	glass.render_priority=4
	# Knurled caps, glass sight tube, metering pin and solenoid.
	var stem=Vector3(.19,0,-.365)
	g.face(d,Vector3(.19,2.29,-.457),.042,.22,"c7853f")
	g.rod(d,stem+Vector3.UP*2.49,.072,.41,INK,.44)
	g.tank.box(d,Vector3(-.019,2.51,-.356),Vector3(.26,.29,.154),INK)
	lamp=g.ball(d,Vector3(-.08,2.57,-.271),.024,"6adebc")
	for y in [2.707,3.39]:
		g.rod(d,stem+Vector3.UP*y,.131,.128,INK,.53)
		for j in 16:
			var a=TAU*j/16.
			g.rod(d,stem+Vector3(.13*sin(a),y,.13*cos(a)),.009,.11,"445158",.45)
		g.rod(d,stem+Vector3.UP*(y+.058),.134,.014,SILVER,.45)
	cast_glass(g.rod(d,stem+Vector3.UP*3.05,.121,.57,INK))
	g.rod(d,stem+Vector3.UP*2.814,.048,.103,SILVER,.54,.026)
	counter=stream(d,stem+Vector3.UP*2.89,3,3)
	var path=[stem+Vector3.UP*3.44]
	for j in 33:
		var a=PI*j/32.
		path.append(Vector3(.19,3.88+sin(a)*.262,-.061-.304*cos(a)))
	path.append(Vector3(.19,1.34,.243))
	for j in 9:
		var a=j*PI/16.
		path.append(Vector3(.11+.08*cos(a),1.19-.08*sin(a),.243))
	path.append(Vector3(.0,1.11,.31))
	pipe(d,path,.026)
	for y in [1.67,3.04]:
		cast_glass(g.face(d,Vector3(.19,y,.034),.128,.061,INK))
		cast_glass(g.face(d,Vector3(.19,y,.157),.042,.206,INK))
		g.rod(d,Vector3(.19,y,.243),.048,.048,"e9f5eca4")
	var origin=Vector3(0,1.11,.31)
	for i in 3:
		var head=Node3D.new()
		d.add_child(head)
		head.position=origin
		heads.append(head)
		head.visible=i==0
		match i:
			0:
				cast_glass(g.ball(head,Vector3.UP*.076,.184,INK)).scale.y=.64
				cast_glass(g.rod(head,Vector3.UP*.172,.193,.17,INK))
				g.rod(head,Vector3.UP*.184,.179,.051,"fff6e6")
			1:
				g.rod(head,Vector3.UP*.062,.159,.124,INK,.46)
				g.rod(head,Vector3.UP*.142,.199,.049,SILVER,.65)
				g.rod(head,Vector3.UP*.18,.187,.041,"deddd0")
				for k in 3:
					var a=TAU*k/3.
					var rib=g.tank.box(head,Vector3(sin(a)*.092,.207,cos(a)*.092),Vector3(.019,.017,.19),"faf7ed")
					rib.rotation.y=a
			2:
				cast_glass(g.rod(head,Vector3.UP*.88,.164,1.76,INK))
				cast_glass(g.rod(head,Vector3.UP*.875,.035,1.73,INK))
				for y in [.0,1.76]:
					cast_glass(g.ball(head,Vector3.UP*y,.164,INK)).scale.y=.59
				path=[Vector3.ZERO]
				for k in 193:
					var t=k/192.
					path.append(Vector3(.109*cos(t*TAU*6.),.045+t*1.62,.109*sin(t*TAU*6.)))
				pipe(head,path,.037)
		streams.append(stream(head,Vector3.UP*(.045 if i==2 else .217),i,[420,1340,11][i]))

static func rate(s):
	if not s.wet or 5 not in s.extras: return 0.
	if s.get("gas_auto",false) and (not s.devices[2] or preload("res://climate.gd").intensity(s)<.01): return 0.
	return [0.,.5,1.][int(s.get("gas_rate",2))]

func update(s,dt,surface,gear):
	var mode=int(s.get("diffuser",0))
	var speed=rate(s)
	var on=speed>0. and surface>1.38 and (mode!=2 or surface>3.0)
	var jet=gear.devices[0]
	var local=mount.basis.inverse()*jet.basis.z
	var amount=[1.,1.35,1.72][int(s.filter_type)]*gear.FLOW[int(s.filter_size)]/gear.FLOW[int(s.tier)] if s.devices[0] else 0.
	var current=Vector2(local.x,local.z)*minf(.37,.18*amount)
	current.y=maxf(-.036,current.y)
	elapsed+=dt*speed
	lamp.material_override.albedo_color=Color("51f5b5" if on else "8f614a")
	counter.visible=on
	counter.material_override.set_shader_parameter("lift",.402)
	counter.material_override.set_shader_parameter("clock_s",elapsed)
	for i in 3:
		heads[i].visible=i==mode
		streams[i].visible=on and mode==i
		if not streams[i].visible: continue
		var mat=streams[i].material_override
		mat.set_shader_parameter("clock_s",elapsed)
		mat.set_shader_parameter("lift",1.62 if mode==2 else surface-1.345)
		mat.set_shader_parameter("drift",current)
