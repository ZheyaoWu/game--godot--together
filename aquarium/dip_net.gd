extends RefCounted
const REACH=[2.1,2.8,2.,2.3]
const WIDTH=[.31,.29,.46,.32]
const RIM=["eac17a","60bdd1","ff9257","7cb587"]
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

static func build(net,k):
	for child in net.get_children(): child.free()
	var art=preload("res://field_models.gd")
	var grip=Vector3(.16,-1.,1.37 if k==1 else .93)
	art.bar(net,Vector3(0,-.29,0),grip,.023,"895232" if k==0 else "273c43")
	art.bar(net,Vector3(0,-.29,0),Vector3(0,-.29,0).lerp(grip,.23),.028,RIM[k])
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments=32
	for j in segments:
		var a=Vector3.RIGHT.rotated(Vector3.BACK,j*TAU/segments)
		var b=Vector3.RIGHT.rotated(Vector3.BACK,(j+1)*TAU/segments)
		a.x*=WIDTH[k]/.31
		b.x*=WIDTH[k]/.31
		strand(st,a*.295,b*.295,.013,RIM[k])
		var bottom=Vector3(0,-.12,.46)
		strand(st,a*.29,bottom,.002,"c2eddc")
		for i in range(1,6):
			strand(st,(a*.29).lerp(bottom,i/6.),(b*.29).lerp(bottom,i/6.),.002,"669885" if k==3 else "94cfbf")
	var mesh=art.shape(net,st.commit(),Vector3.ZERO,Vector3.ONE,"ffffff")
	mesh.material_override.vertex_color_use_as_albedo=true
	mesh.material_override.vertex_color_is_srgb=true
	mesh.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED

static func strand(st,a,b,r,tint):
	var axis=(b-a).normalized()
	var u=axis.cross(Vector3.UP if absf(axis.y)<.95 else Vector3.RIGHT).normalized()
	st.set_color(Color(tint))
	for i in 6:
		for pair in [[0,0],[1,0],[1,1],[1,1],[0,1],[0,0]]:
			var normal=u.rotated(axis,(i+pair[0])*TAU/6.)
			st.set_normal(normal)
			st.add_vertex((a if pair[1]==0 else b)+normal*r)

func cycle(r):
	if r.swing>0. or r.fishing.mode or r.camera_mode: return
	for i in range(1,5):
		var k=(kind+i)%4
		if Kit.has_item(r.shop.state,9,k):
			if k==kind:
				r.say("装备室可解锁更多抄网")
				return
			kind=k
			r.shop.state.outfit.wear[9]=k
			build(r.net,k)
			focus=0.
			r.say(Kit.NAMES[9][k]+" · %.1f m"%REACH[k],1.5)
			return

func track(r):
	quiet=r.world.submerged and not r.fishing.mode and not r.camera_mode and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)

func progress(r,dt):
	ring.position=r.reticle.position+Vector2(18,18)
	ring.visible=quiet and r.swing<=0. and r.target!=null and not r.taking
	if not ring.visible: focus=0.
	else:
		focus=minf(1.,focus+dt/.72)
		ring.queue_redraw()
