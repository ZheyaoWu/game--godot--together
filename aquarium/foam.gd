extends Control
var time=0.
var fade=0.
var bubbles=[]
var window=SubViewportContainer.new()
var scene=SubViewport.new()
var cover=ColorRect.new()
var reveal=0.

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	add_child(cover)
	cover.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cover.color=Color.TRANSPARENT
	cover.mouse_filter=MOUSE_FILTER_IGNORE
	cover.material=ShaderMaterial.new()
	cover.material.shader=preload("res://dive.gdshader")
	add_child(window)
	window.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	window.mouse_filter=MOUSE_FILTER_IGNORE
	window.stretch=true
	scene.own_world_3d=true
	scene.transparent_bg=true
	scene.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	window.add_child(scene)
	var eye=Camera3D.new()
	scene.add_child(eye)
	eye.fov=72.
	eye.near=.018
	var ball=SphereMesh.new()
	ball.radius=1.
	ball.height=2.
	ball.radial_segments=20
	ball.rings=12
	ball.material=ShaderMaterial.new()
	ball.material.shader=preload("res://bubble.gdshader")
	var rng=RandomNumberGenerator.new()
	rng.seed=174
	for i in 146:
		var bubble=MeshInstance3D.new()
		bubble.mesh=ball
		bubble.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.add_child(bubble)
		var r=.018+.145*pow(rng.randf(),3.)
		bubble.scale=Vector3(r,r*.91,r)
		bubbles.append([bubble,rng.randf_range(-1.74,1.74),rng.randf_range(-1.18,1.18),rng.randf_range(.53,1.46),rng.randf_range(.63,1.12)])
	window.hide()

func animate():
	var weight=smoothstep(.62,1.18,time)*(1.-smoothstep(.04,.84,reveal))
	cover.material.set_shader_parameter("weight",weight)
	cover.material.set_shader_parameter("shade",fade)
	window.visible=time>.5 and reveal<1.37
	if not window.visible: return
	window.modulate.a=1.-smoothstep(.68,1.37,reveal)
	for b in bubbles:
		var age=(time-b[3])*b[4]
		var node=b[0]
		var u=fposmod(age,1.)
		node.visible=age>=0. and (age<1. or reveal<.25)
		if not node.visible: continue
		node.position=Vector3(b[1]+.068*sin(time*5.+b[2]*11.),b[2]-.49+.71*u+.036*cos(time*8.+b[1]),-5.8*(1.-u)-.09)
		node.rotation.z=b[1]*.3+.13*sin(time*4.)
		node.rotation.x=.14*cos(time*6.+b[1])
