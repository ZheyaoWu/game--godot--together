extends RefCounted
const REACH=[2.1,2.8,2.,2.3,1.82,1.55]
const WIDTH=[.31,.29,.46,.32,.368,.147]
const HEIGHT=[.295,.282,.345,.296,.265,.147]
var charging=false
var charge=0.
var locked=null
const RIM=["eac17a","60bdd1","ff9257","7cb587","e6a159","4abdbc"]
const Kit=preload("res://field_kit.gd")
var kind=0
var focus=0.
var quiet=false
var streak=0
var led=false
var ring=Control.new()

func attach(r):
	ring.mouse_filter=Control.MOUSE_FILTER_IGNORE
	r.ui.add_child(ring)
	ring.hide()
	ring.draw.connect(draw_ring)

func draw_ring():
	var color=Color("ffdf70" if focus>=1. else "b9fff4")
	ring.draw_arc(Vector2.ZERO,18.,0.,TAU,48,Color("113b3caa"),4.,true)
	ring.draw_arc(Vector2.ZERO,18.,-PI*.5,TAU*maxf(focus,.002)-PI*.5,48,color,2.5,true)

static func rim_point(k,a,t):
	var w=WIDTH[k]
	var h=HEIGHT[k]
	var radius=1.-.16*t-.77*pow(t,3.)
	if k==5: radius=1.-.1*t
	return Vector3(w*cos(a)*radius,h*sin(a)*radius-.105*t*t if k!=5 else h*sin(a)*radius,.49*t)

static func build(net,k):
	for child in net.get_children(): child.free()
	var art=preload("res://field_models.gd")
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n=40
	var fiber="77b6a2" if k in [3,4] else "b6e1d4"
	for j in n:
		var a=TAU*j/n
		var b=TAU*(j+1)/n
		var p=rim_point(k,a,0.)
		var q=rim_point(k,b,0.)
		strand(st,p,q,.011,RIM[k])
		strand(st,p+Vector3.BACK*.017,q+Vector3.BACK*.017,.0045,"213f44")
		if j%5==0: strand(st,p,p.lerp(q,.55),.0126,"fff0ba")
		if k==5:
			strand(st,rim_point(k,a,1.),rim_point(k,b,1.),.009,"294660")
			if j%10==0: strand(st,p,rim_point(k,a,1.),.004,"72caba")
			continue
		# Offset loops by half a cell to weave crossing diamond knots.
		for row in 13:
			var u=row/13.
			var v=(row+1)/13.
			var x=rim_point(k,a+(b-a)*.5*(row%2),u)
			for sign_x in [-1.,1.]:
				var y=rim_point(k,a+(b-a)*.5*(row%2+sign_x),v)
				strand(st,x,y,.00126 if row<9 else .00091,fiber)
		strand(st,rim_point(k,a,1.),Vector3(0,-.105,.49),.0015,fiber)
	var mesh=art.shape(net,st.commit(),Vector3.ZERO,Vector3.ONE,"ffffff")
	mesh.material_override.vertex_color_use_as_albedo=true
	mesh.material_override.vertex_color_is_srgb=true
	mesh.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if k==5:
		var tube=art.bar(net,Vector3.ZERO,Vector3.BACK*.49,.147,"92ecff",.133)
		tube.mesh.radial_segments=48
		tube.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		tube.material_override.albedo_color=Color("9ce9ff25")
		tube.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in 11:
			var z=.061+i*.032
			art.bar(net,Vector3(.145-.014*z,0,z),Vector3(.145-.014*z,.034 if i%5==0 else .018,z),.002,"ffe291")
		var gate=art.bar(net,Vector3.ZERO,Vector3.BACK*.006,.133,"75d7bc")
		gate.name="Valve"
		gate.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		gate.material_override.albedo_color=Color("89eace57")
	if k==4:
		for side in [-1,1]:
			var jaw=Node3D.new()
			net.add_child(jaw)
			jaw.name="Wing"+str(side)
			jaw.position.x=WIDTH[k]*side
			var cloth=SurfaceTool.new()
			cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 20:
				var a=PI*i/20.
				var b=PI*(i+1)/20.
				var p=Vector3(side*WIDTH[k]*(sin(a)-1.),HEIGHT[k]*cos(a),0.)
				var q=Vector3(side*WIDTH[k]*(sin(b)-1.),HEIGHT[k]*cos(b),0.)
				strand(cloth,p,q,.008,"ffbf58")
				strand(cloth,p,Vector3(-side*WIDTH[k],p.y,0.),.0016,"a6efdf")
			strand(cloth,Vector3(-side*WIDTH[k],HEIGHT[k],0.),Vector3(-side*WIDTH[k],-HEIGHT[k],0.),.006,"23575a")
			var m=art.shape(jaw,cloth.commit(),Vector3.ZERO,Vector3.ONE,"ffffff")
			m.material_override.vertex_color_use_as_albedo=true
			m.material_override.vertex_color_is_srgb=true
			jaw.rotation.y=-side*1.14
	var socket=Vector3(WIDTH[k]*.6,-HEIGHT[k]*.8,.008)
	art.oval(net,socket,Vector3.ONE*.064,"ce9145",.47)
	art.bar(net,socket+Vector3.FORWARD*.036,socket+Vector3.BACK*.036,.013,"b9c5c6")
	var pole=Node3D.new()
	pole.name="Shaft"
	net.add_child(pole)
	for i in 3:
		var z=i/3.
		art.bar(pole,Vector3.BACK*z,Vector3.BACK*(z+.334),.011+i*.002,("ac753b" if i%2==0 else "965e2d") if k==0 else ("274754" if i%2 else "608582"))
		art.bar(pole,Vector3.BACK*z,Vector3.BACK*(z+.038),.017+i*.002,RIM[k])
	var handle=Node3D.new()
	net.add_child(handle)
	handle.name="Handle"
	art.bar(handle,Vector3.FORWARD*.124,Vector3.BACK*.136,.024,"203943")
	for i in 12:
		art.hoop(handle,Vector3.BACK*(i*.021-.116),.024,.002,RIM[k] if i in [0,11] else "476162").rotation.x=PI*.5
	art.bar(handle,Vector3.BACK*.125,Vector3.BACK*.144,.028,RIM[k])
	for i in 3:
		art.hoop(pole,Vector3.BACK*(i/3.+.039),.017+.002*i,.0022,"bfac74").rotation.x=PI*.5
	art.hoop(handle,Vector3(.0,-.021,.163),.029,.004,"768a87").rotation.z=PI*.5
	handle.position=socket+Vector3(.08,-.44,1.1)
	handle.basis=Basis.looking_at((socket-handle.position).normalized())
	pole.position=socket
	pole.basis=handle.basis.scaled_local(Vector3(1,1,handle.position.distance_to(socket)))

func label():
	return Kit.NAMES[9][kind] if kind<4 else ("双扇夹网" if kind==4 else "透明采样筒")

func equip(r,k):
	if r.swing>0. or r.taking: return
	charging=false
	focus=0.
	if kind==k: return
	kind=k
	r.walker.draw_tool()
	build(r.net,k)

func handle(r,push,lift,shut):
	var net=r.net
	var at=r.cam.to_global(Vector3(.255-.08*push,-.202+.073*lift+.011*sin(r.time*2.2),-.462-.109*push)+r.walker.tool_shift())
	fit_grip(r.walker,net,at,r.cam.global_basis.y)
	if kind==4:
		for side in [-1,1]: net.get_node("Wing"+str(side)).rotation.y=-side*1.14*(1.-shut)
	if kind==5: net.get_node("Valve").position.y=.31*(1.-shut)

static func fit_grip(player,net,at,up):
	var shaft=net.get_node("Shaft")
	var grip=net.get_node("Handle")
	var joint=shaft.global_position
	var delta=joint-at
	var facing=Basis.looking_at(delta.normalized(),up) if delta.length()>.001 else player.global_basis
	var held=player.hold(1,Transform3D(facing,at))
	var axis=joint-held.origin
	if axis.length()>.001:
		facing=Basis.looking_at(axis.normalized(),up)
		held=player.hold(1,Transform3D(facing,held.origin))
	grip.global_transform=held
	shaft.global_basis=Basis.looking_at((joint-held.origin).normalized(),up).scaled_local(Vector3(1,1,maxf(.001,joint.distance_to(held.origin))))

static func strand(st,a,b,r,tint):
	if a.distance_squared_to(b)<1e-10: return
	var axis=(b-a).normalized()
	var u=axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
	st.set_color(Color(tint))
	for i in 6:
		for pair in [[0,0],[1,0],[1,1],[1,1],[0,1],[0,0]]:
			var normal=u.rotated(axis,(i+pair[0])*TAU/6.)
			st.set_normal(normal)
			st.add_vertex((a if pair[1]==0 else b)+normal*r)

func cycle(r):
	if r.swing>0. or r.fishing.mode or r.camera_mode or r.taking: return
	if kind>=4:
		equip(r,r.shop.state.outfit.wear[9])
		r.say(label())
		return
	for i in range(1,5):
		var k=(kind+i)%4
		if Kit.has_item(r.shop.state,9,k):
			if k==kind:
				r.say("装备室可解锁更多抄网")
				return
			kind=k
			r.walker.draw_tool()
			r.shop.state.outfit.wear[9]=k
			build(r.net,k)
			focus=0.
			r.say(Kit.NAMES[9][k]+" · %.1f m"%REACH[k],1.5)
			return

func track(r):
	quiet=r.world.submerged and (charging or not r.fishing.mode and not r.camera_mode and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))

func progress(r,dt):
	ring.position=r.reticle.position+Vector2(18,18)
	ring.visible=quiet and r.swing<=0. and r.target!=null and not r.taking
	if charging:
		ring.visible=true
		if locked!=r.target:
			locked=r.target
			charge=0.
		if kind==4 or locked: charge=minf(1.,charge+dt/(.38 if kind==4 else .69))
		focus=charge
		ring.queue_redraw()
	elif not ring.visible: focus=0.
	else:
		focus=minf(1.,focus+dt/.72)
		ring.queue_redraw()
