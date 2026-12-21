extends Node3D

var limbs=[]
var beat=0.
var weight=0.
var rise=0.
var speed=0.
var held=false
var foot=AudioStreamPlayer.new()
var body=Node3D.new()
var offset=0.

func oval(parent,p,size,color):
	var m=MeshInstance3D.new()
	m.mesh=SphereMesh.new()
	m.mesh.radial_segments=14
	m.mesh.rings=8
	m.material_override=StandardMaterial3D.new()
	m.material_override.albedo_color=Color(color)
	parent.add_child(m)
	m.position=p
	m.scale=size
	return m

func joint(parent,p):
	var j=Node3D.new()
	parent.add_child(j)
	j.position=p
	return j

func _ready():
	add_child(body)
	body.position.z=.135
	oval(body,Vector3(0,1.14,0),Vector3(.39,.59,.265),"247771")
	oval(body,Vector3(0,.89,0),Vector3(.39,.27,.272),"2e4254")
	for pair in [[1.53,"e8aa83"],[1.632,"54392d"]]:
		var h=oval(body,Vector3(0,pair[0],0),Vector3(.27,.25,.28),pair[1])
		h.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for side in [-1.,1.]:
		var arm=joint(body,Vector3(side*.208,1.32,0))
		oval(arm,Vector3(0,-.155,0),Vector3(.136,.36,.145),"32938a")
		var elbow=joint(arm,Vector3(0,-.29,0))
		elbow.rotation.x=.34
		oval(elbow,Vector3(0,-.116,0),Vector3(.119,.31,.121),"28756f")
		oval(elbow,Vector3(0,-.224,0),Vector3(.124,.072,.126),"eeb658")
		oval(elbow,Vector3(0,-.315,0),Vector3(.108,.164,.11),"eeb58e")
		oval(elbow,Vector3(-side*.045,-.29,-.032),Vector3(.053,.087,.048),"e5a57b")
		var leg=joint(body,Vector3(side*.104,.88,0))
		oval(leg,Vector3(0,-.192,0),Vector3(.184,.51,.2),"2e4254")
		var knee=joint(leg,Vector3(0,-.401,0))
		oval(knee,Vector3(0,-.19,0),Vector3(.137,.46,.15),"364e60")
		oval(knee,Vector3(0,-.37,-.045),Vector3(.151,.188,.294),"c78336")
		oval(knee,Vector3(0,-.441,-.051),Vector3(.155,.074,.303),"342f31")
		limbs.append([arm,leg,knee,side])
	add_child(foot)
	var wave=AudioStreamWAV.new()
	wave.mix_rate=22050
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes=PackedByteArray()
	bytes.resize(8820)
	var noise=0.
	var rng=RandomNumberGenerator.new()
	for i in 4410:
		var t=i/22050.
		noise=lerpf(noise,rng.randf_range(-1.,1.),.34)
		var impact=sin(TAU*(124.-210.*t)*t)*exp(-34.*t)
		var sole=noise*(exp(-44.*t)+.54*exp(-58.*abs(t-.058)))
		bytes.encode_s16(i*2,int((impact*.5+sole*.56)*minf(1.,t*300.)*22000))
	wave.data=bytes
	foot.stream=wave

func step(fast):
	foot.volume_db=-8 if fast else -12
	foot.pitch_scale=(1.03 if fast else .88)+.05*cos(beat)
	foot.play()

func reset():
	speed=0.
	rise=0.
	offset=0.
	weight=0.
	held=Input.is_key_pressed(KEY_SPACE)
	hide()

func pose(dt,eye,heading,distance,wet,fast):
	var unit=scale.x
	var down=Input.is_key_pressed(KEY_SPACE)
	if wet:
		rise=0.
		speed=0.
	elif down and not held and rise<=0.:
		speed=2.85
	held=down
	if speed!=0. or rise>0.:
		speed-=10.*dt
		rise=maxf(0.,rise+speed*dt)
		if rise<=0.:
			step(true)
			speed=0.
	var old=floori(beat/PI)
	weight=move_toward(weight,1. if distance>.00001 else 0.,dt*7.)
	beat+=distance/unit*PI/(.91 if fast else .63)
	if not wet and rise==0. and floori(beat/PI)!=old: step(fast)
	var bob=-.013*cos(beat*2.)*weight if not wet and rise==0. else 0.
	offset=(rise+bob)*unit
	position=eye+Vector3.UP*(rise-1.55)*unit
	rotation.y=heading
	show()
	body.rotation.x=-1.12 if wet else 0.
	body.position=Vector3(0.,1.55,.135)-body.basis.y*1.55
	for pair in limbs:
		var swing=sin(beat)*weight*pair[3]
		pair[0].rotation.x=(2.05+swing*.22) if wet else -swing*.45+rise*1.6
		pair[1].rotation.x=swing*.43+rise*.92
		pair[2].rotation.x=-maxf(0.,cos(beat)*pair[3])*.44*weight-rise*1.2
	return offset
