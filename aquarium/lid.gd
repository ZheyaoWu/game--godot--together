extends Node3D
const Art=preload("res://field_models.gd")
var shop
var rim=Node3D.new()
var stick=Node3D.new()
var slide=0.

func _ready():
	add_child(rim)
	add_child(stick)
	stick.hide()
	rim.visible=shop.state.get("lid",false) and not shop.state.get("hide_gear",false) and 9 not in shop.state.get("concealed",[])
	rim.position.y=3.95
	Art.oval(stick,Vector3.ZERO,Vector3.ONE*.125,"ff4623")
	Art.bar(stick,Vector3.ZERO,Vector3(.67,-.72,.55),.017,"daae6c")
	Art.bar(stick,Vector3(.65,-.7,.54),Vector3(1.,-1.1,.86),.046,"462722")
	for j in 5:
		var d=Vector3(.35,-.40,.32).normalized()
		var p=Vector3(.65,-.7,.54)+d*(.111*j+.053)
		Art.bar(stick,p,p+d*.016,.049,"cda770")
	for side in [-1,1]:
		Art.shape(rim,BoxMesh.new(),Vector3(0,0,1.49*side),Vector3(8.44,.059,.083),"21252c",.51)
		Art.shape(rim,BoxMesh.new(),Vector3(4.18*side,0,0),Vector3(.084,.061,3.05),"21252c",.51)
		for z in [-1,1]:
			Art.bar(rim,Vector3(4.11*side,.056,z*1.415),Vector3(4.11*side,.068,z*1.415),.046,"adbdba")
			Art.oval(rim,Vector3(4.11*side,.018,z*1.415),Vector3(.23,.091,.23),"121921")
	Art.oval(rim,Vector3(0,.026,1.48),Vector3(.36,.102,.17),"27333d")
	var grid=Art.shape(rim,PlaneMesh.new(),Vector3.ZERO,Vector3(4.16,1.,1.47),"ffffff")
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
	render_mode cull_disabled;
	void fragment(){
	vec2 p=UV*vec2(126.,45.);
	vec2 d=abs(fract(p)-.5);
	vec2 w=max(fwidth(p),vec2(.001));
	vec2 line=1.-smoothstep(vec2(.042)-w*.55,vec2(.042)+w*.55,d);
	ALBEDO=vec3(.12,.15,.18);
	METALLIC=.35;
	ALPHA=mix(max(line.x,line.y)*.72,.14,smoothstep(.35,1.,max(w.x,w.y)));
	}"""
	grid.material_override=mat

func _process(dt):
	rim.visible=not shop.state.get("hide_gear",false) and 9 not in shop.state.get("concealed",[]) and not shop.viewing and not shop.garden.editing and shop.state.get("lid",false)
	var feeding=shop.feeding.selected>=0
	slide=move_toward(slide,1. if feeding else 0.,dt*1.85)
	var t=smoothstep(0.,1.,slide)
	rim.position=Vector3(0,3.95+.28*sin(t*PI),-3.39*t)
	rim.rotation.x=-.12*sin(t*PI)
	stick.visible=false
	if shop.preview or feeding or shop.walking or not shop.visible or not shop.feeding.open.visible or not shop.state.get("wand",false) or not Input.is_key_pressed(KEY_T): return
	var cam=get_viewport().get_camera_3d()
	var mouse=get_viewport().get_mouse_position()
	var p=Plane(Vector3.BACK,1.55).intersects_ray(cam.project_ray_origin(mouse),cam.project_ray_normal(mouse))
	if p==null: return
	stick.visible=true
	stick.position=Vector3(clampf(p.x,-3.4,3.4),clampf(p.y,.88,3.16),1.55)
	for f in shop.residents():
		if f.has_method("gulp") and not f.spawning:
			f.lure=stick.position-Vector3.BACK*.18
			f.display_time=.16

static func splash(root,p,strength=1.):
	var spray=Node3D.new()
	root.add_child(spray)
	spray.position=p
	spray.scale=Vector3.ONE*strength
	var ring=Art.hoop(spray,Vector3.ZERO,.12,.009,"b8e7ef")
	var tw=spray.create_tween().set_parallel()
	tw.tween_property(ring,"scale",Vector3(4.,.13,4.),.41)
	for i in 12:
		var a=TAU*i/12.
		var step=Vector3(cos(a),0,sin(a))*randf_range(.16,.38)
		var drop=Art.oval(spray,Vector3.ZERO,Vector3(.033,.064,.033),"c2eef9")
		var top=step*.45+Vector3.UP*randf_range(.085,.33)
		tw.tween_property(drop,"position",top,.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(drop,"position",step,.22).set_delay(.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(drop,"scale",Vector3.ZERO,.17).set_delay(.21)
	tw.chain().tween_callback(spray.queue_free)

static func jar(panel):
	var box=SubViewportContainer.new()
	panel.add_child(box)
	box.position=Vector2(2,5)
	box.size=Vector2(81,93)
	box.stretch=true
	var view=SubViewport.new()
	view.own_world_3d=true
	view.transparent_bg=true
	box.add_child(view)
	var cam=Camera3D.new()
	view.add_child(cam)
	cam.position=Vector3(0,.67,3.)
	cam.look_at(Vector3.ZERO)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=1.95
	var key=DirectionalLight3D.new()
	view.add_child(key)
	key.rotation_degrees=Vector3(-28,-30,0)
	key.light_energy=2.
	for band in [[-.76,.48,.63,"1c1826"],[.48,.74,.65,"10121a"],[.15,.43,.636,"edac42"],[-.66,-.49,.636,"8656bb"]]:
		Art.bar(view,Vector3.UP*band[0],Vector3.UP*band[1],band[2],band[3])
	for i in 10:
		Art.bar(view,Vector3.UP*(.5+i*.023),Vector3.UP*(.51+i*.023),.654,"393742")
	for i in 6:
		Art.oval(view,Vector3((i-2.5)*.119,-.21+.08*sin(i),.63),Vector3(.119,.06,.075),"e7a940").rotation.z=.7
	var label=Label3D.new()
	view.add_child(label)
	label.text="FINVOLT"
	label.font_size=48
	label.pixel_size=.0048
	label.position=Vector3(0,.3,.667)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
