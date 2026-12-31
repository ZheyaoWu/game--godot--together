extends RefCounted

var rotor
var fan_led
var display=[]
var cold_led
var speed=0.

func build(tank,tools,fan,chiller):
	# Rubber-lined rim clamp and a hinged, downward facing axial fan.
	for z in [-.102,.102]:
		tank.box(fan,Vector3(0,3.72,z),Vector3(.46,.52,.13),"284453")
		tank.box(fan,Vector3(0,3.65,z*.45),Vector3(.4,.32,.036),"111f2a")
	tank.box(fan,Vector3(0,3.95,0),Vector3(.46,.12,.28),"b3d4cf")
	for side in [-1,1]:
		tank.box(fan,Vector3(side*.54,4.24,0),Vector3(.07,.65,.14),"29475a")
		var pin=tools.rod(fan,Vector3(side*.54,4.55,0),.086,.15,"87afa9",.4)
		pin.rotation.z=PI*.5
		tools.rod(fan,pin.position+Vector3.RIGHT*side*.076,.048,.018,"2c3942",.54).rotation.z=PI*.5
	tank.box(fan,Vector3(0,3.99,0),Vector3(1.14,.09,.16),"29475a")
	fan_led=tools.ball(fan,Vector3(0,3.98,.145),.044,"83ffe3")
	var head=Node3D.new()
	fan.add_child(head)
	head.position.y=4.55
	head.rotation.x=.54
	rotor=Node3D.new()
	head.add_child(rotor)
	for i in 7:
		var a=i*TAU/7.
		var blade=tools.ball(rotor,Vector3(.271,0,0).rotated(Vector3.BACK,a),.164,"579d9c")
		blade.scale=Vector3(1.08,.52,.097)
		blade.rotation=Vector3(.32,0,a+.36)
	for i in 24:
		var a=i*TAU/24.
		var part=tank.box(head,Vector3(.47,0,0).rotated(Vector3.BACK,a),Vector3(.061,.13,.23),"254555")
		part.rotation.z=a
	for side in [-1,1]:
		for j in 4:
			var bar=tank.box(head,Vector3(0,0,side*.119),Vector3(.94,.018,.018),"b7dad5")
			bar.rotation.z=j*PI/4.
		tools.face(head,Vector3(0,0,side*.13),.137,.056,"153142")
		tools.face(head,Vector3(0,0,side*.162),.085,.014,"b4efe0")
		for radius in [.25,.39,.479]:
			var ring=TorusMesh.new()
			ring.inner_radius=radius-.009
			ring.outer_radius=radius+.009
			ring.rings=32
			ring.ring_segments=6
			tools.part(head,ring,Vector3(0,0,side*.124),"91bdbc",.28).rotation.x=PI*.5

	# Hang-on chiller. The heat exchanger sits outside the glass, with a
	# screened intake below the low-water line and a short return nozzle.
	tank.box(chiller,Vector3(0,2.91,-.445),Vector3(1.35,1.58,.77),"213443")
	for side in [-1,1]:
		tank.box(chiller,Vector3(side*.666,2.91,-.45),Vector3(.065,1.62,.78),"aec5c6")
		for i in 6:
			tank.box(chiller,Vector3(side*.704,2.52+i*.115,-.45),Vector3(.02,.05,.46),"334c58")
		var x=side*.41
		tank.box(chiller,Vector3(x,3.86,0),Vector3(.21,.13,.5),"627780")
		tank.box(chiller,Vector3(x,3.72,.12),Vector3(.19,.29,.1),"223945")
		tools.rod(chiller,Vector3(x,3.87,-.44),.088,.52,"425d64",.32)
		tools.face(chiller,Vector3(x,4.09,-.082),.067,.72,"8dbfc6")
		for z in [-.44,.276]: tools.ball(chiller,Vector3(x,4.09,z),.086,"3f606b")
		var bottom=1.35 if side<0 else 2.77
		tools.rod(chiller,Vector3(x,(4.09+bottom)*.5,.276),.065,4.09-bottom,"9bcecc")
		for y in [3.97,bottom+.05]:
			tools.rod(chiller,Vector3(x,y,.276),.085,.08,"2f4d58")
		if side<0:
			tools.rod(chiller,Vector3(x,1.16,.276),.084,.41,"5d8b8f")
			for i in 7: tools.rod(chiller,Vector3(x,1.+i*.056,.276),.113,.03,"182f3a")
		else:
			tools.face(chiller,Vector3(x,2.77,.377),.096,.235,"243d49")
			tools.face(chiller,Vector3(x,2.77,.498),.071,.014,"101827")
	for z in [-.844,-.056]:
		var side=signf(z+.45)
		tank.box(chiller,Vector3(0,3.4,z),Vector3(1.16,.37,.035),"101f2b")
		display.append(tools.text(chiller,Vector3(0,3.4,z+side*.023),"25.0°",.184,"85eaff",side))
		for j in 10:
			tank.box(chiller,Vector3(0,2.32+.083*j,z),Vector3(1.13,.041,.039),"66838e")
	cold_led=tools.ball(chiller,Vector3(.48,3.42,-.032),.035,"81e7ff")

func sync(s,tools):
	var mode=s.get("thermal_mode","idle") if s.wet else "idle"
	for pair in [[tools.heat_led,"heat","ff8344"],[fan_led,"fan","74ffca"],[cold_led,"chiller","68dfff"]]:
		var mat=pair[0].material_override
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color(pair[2] if pair[1]==mode else "44515a")
	for line in display:
		line.text="%.1f°"%preload("res://climate.gd").goal(s) if s.get("chiller",false) else "OFF"

func spin(s,dt):
	if not rotor: return
	var on=s.wet and s.get("cool_fan",false) and s.get("thermal_mode","")=="fan"
	speed=move_toward(speed,10. if on else 0.,dt*13.)
	if speed>0.: rotor.rotate_z(speed*dt)
