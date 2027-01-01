extends RefCounted

const SECONDS=3.8
var room
var panels=[]
var pools=[]
var door_panels=[]
var door_cover=-1.
var progress=0.
var cover=0.

func install(host,mid,width):
	room=host
	progress=float(room.shop.state.quiet_view)
	cover=progress
	for old in room.coast.curtains: old.hide()
	install_pair(Vector3(mid,-5.05,-6.56),width,room.coast.window_head+5.34,0.)
	var bay=room.annex.shore.bay_limits(16.,room.back_z(),true)
	install_pair(Vector3(-10.59,-2.,(bay.x+bay.y)*.5),bay.y-bay.x+.39,13.59,PI*.5)
	install_pair(Vector3(-10.18,-5.05,8.),16.,16.69,PI*.5,true)
	for side in [-1.,1.]:
		var wash=OmniLight3D.new()
		room.add_child(wash)
		wash.position=Vector3(mid+side*width*.278,8.,.73)
		wash.light_color=Color("ffcd91")
		wash.light_specular=.16
		wash.omni_range=width*.29+6.
		wash.omni_attenuation=.87
		wash.light_energy=0.
		pools.append(wash)

func install_pair(origin,width,height,yaw,door=false):
	var style=int(room.shop.state.finish)
	var reach=width*.5+.39
	var pleats=roundi(reach/1.33)
	for side in [-1.,1.]:
		var cloth=ShaderMaterial.new()
		cloth.shader=preload("res://damask.gdshader")
		cloth.set_shader_parameter("linen",Color(["cabcaa","e5d6bb","b2b59b","9c8876","ab9781","627183","859384"][style]))
		cloth.set_shader_parameter("side",side)
		cloth.set_shader_parameter("reach",reach)
		cloth.set_shader_parameter("pleats",float(pleats))
		cloth.set_shader_parameter("cover",cover)
		if door: door_panels.append(cloth)
		else: panels.append(cloth)
		var fabric=MeshInstance3D.new()
		var mesh=QuadMesh.new()
		mesh.size=Vector2(reach,height)
		mesh.subdivide_width=pleats*14-1
		mesh.subdivide_depth=23
		fabric.mesh=mesh
		fabric.material_override=cloth
		fabric.rotation.y=yaw
		fabric.position=origin+fabric.basis*Vector3(side*(width-reach)*.5,height*.5,side*.018)
		fabric.extra_cull_margin=.6
		room.add_child(fabric)

func toggle():
	if room.locked or room.leaving: return
	room.shop.state.quiet_view=not room.shop.state.quiet_view
	room.nav.context=-1

func advance(dt,day):
	var target=float(room.shop.state.quiet_view)
	if progress!=target:
		progress=move_toward(progress,target,dt/SECONDS)
		cover=smoothstep(0.,1.,progress)
		for mat in panels: mat.set_shader_parameter("cover",cover)
	var at_door=cover*(1.-smoothstep(0.,.72,room.annex.slide))
	if door_cover!=at_door:
		door_cover=at_door
		for mat in door_panels: mat.set_shader_parameter("cover",at_door)
	var dimmer=smoothstep(.02,.98,cover)
	for lamp in pools: lamp.light_energy=dimmer*(5.4-2.1*day)
	var salon=room.salon
	if salon.skylight:
		salon.skylight.light_energy=lerpf(.41+day*5.7,2.4,dimmer)
		salon.skylight.light_color=Color("d6eaff").lerp(Color("ffe1ba"),dimmer)
	if salon.main_light:
		salon.main_light.light_energy=salon.base_energy+dimmer*5.8
		salon.diffuser.set_shader_parameter("glow",dimmer)
