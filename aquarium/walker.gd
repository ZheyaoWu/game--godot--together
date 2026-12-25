extends Node3D

var limbs=[]
var beat=0.
var weight=0.
var rise=0.
var speed=0.
var held=false
signal footfall(surface,fast)
var ground="oak"
var samples={}
var foot=AudioStreamPlayer.new()
var body=Node3D.new()
var offset=0.

func oval(parent,p,size,color):
	var m=MeshInstance3D.new()
	m.mesh=SphereMesh.new()
	m.mesh.radial_segments=36
	m.mesh.rings=20
	m.material_override=StandardMaterial3D.new()
	m.material_override.albedo_color=Color(color)
	m.material_override.roughness=.84
	m.material_override.metallic_specular=.16
	if color in ["247771","32938a","28756f","2e4254","364e60","eeb658","c78336","342f31"]:
		var fabric=ShaderMaterial.new()
		fabric.shader=preload("res://suit.gdshader")
		fabric.set_shader_parameter("dye",Color(color))
		fabric.set_shader_parameter("boot",color in ["c78336","342f31"])
		m.material_override=fabric
	parent.add_child(m)
	m.position=p
	m.scale=size
	return m

# Horizontal sections give shoulders, cuffs and trouser legs a continuous outline.
func garment(parent,rows,color):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows.size():
		var r=rows[j]
		for i in 33:
			var u=i/32.
			var a=TAU*u
			var slope=rows[mini(j+1,rows.size()-1)]
			var back=rows[maxi(j-1,0)]
			var tangent=Vector3(r[1]*cos(a),0,-r[2]*sin(a))
			var along=Vector3((slope[1]-back[1])*sin(a),slope[0]-back[0],(slope[2]-back[2])*cos(a))
			st.set_normal(tangent.cross(along).normalized())
			st.set_uv(Vector2(u,(r[0]-rows[0][0])/(rows[-1][0]-rows[0][0])))
			var fold=1.+(.023*sin(7.*a+j*.75)+.015*sin(13.*a-j))*sin(PI*j/(rows.size()-1.))
			st.add_vertex(Vector3(r[1]*sin(a)*fold,r[0],r[2]*cos(a)*fold))
			if j*i:
				var k=j*33+i
				for idx in [k-34,k-33,k,k,k-1,k-34]: st.add_index(idx)
	var shell=oval(parent,Vector3.ZERO,Vector3.ONE,color)
	shell.mesh=st.commit()

func joint(parent,p):
	var j=Node3D.new()
	parent.add_child(j)
	j.position=p
	return j

func _ready():
	add_child(body)
	body.position.z=.135
	garment(body,[[.90,.14,.104],[.94,.197,.13],[1.,.183,.127],[1.09,.166,.118],[1.24,.202,.148],[1.312,.218,.129],[1.37,.17,.101],[1.406,.081,.084]],"247771")
	garment(body,[[.924,.197,.134],[.961,.199,.132]],"2e4254")
	var kit=preload("res://field_models.gd")
	kit.shape(body,BoxMesh.new(),Vector3(0,.945,-.138),Vector3(.071,.046,.014),"c99351",.59)
	kit.bar(body,Vector3(0,1.342,0),Vector3(0,1.466,0),.083,"d79870")
	kit.bar(body,Vector3(0,1.371,0),Vector3(0,1.421,0),.101,"165357",.092)
	kit.hoop(body,Vector3(0,1.416,0),.093,.005,"ffc46e")
	for side in [-1.,1.]:
		kit.bar(body,Vector3(.011*side,1.01,-.128),Vector3(.011*side,1.24,-.149),.004,"12393d")
		kit.bar(body,Vector3(.011*side,1.24,-.149),Vector3(.011*side,1.396,-.099),.004,"12393d")
		kit.bar(body,Vector3(.054*side,1.06,-.12),Vector3(.135*side,1.132,-.091),.007,"e5bd76")
	kit.shape(body,BoxMesh.new(),Vector3(0,1.32,-.135),Vector3(.02,.036,.008),"f6b844",.44)
	oval(body,Vector3(0,.89,0),Vector3(.39,.27,.272),"2e4254")
	for pair in [[1.53,"e8aa83"],[1.632,"54392d"]]:
		var h=oval(body,Vector3(0,pair[0],0),Vector3(.27,.25,.28),pair[1])
		h.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for side in [-1.,1.]:
		var arm=joint(body,Vector3(side*.208,1.32,0))
		garment(arm,[[-.326,.03,.038],[-.292,.06,.062],[-.231,.063,.068],[-.135,.075,.081],[-.045,.081,.084],[.025,.066,.065],[.058,.008,.008]],"32938a")
		kit.hoop(arm,Vector3(0,-.125,0),.078,.006,"f6c476")
		var elbow=joint(arm,Vector3(0,-.29,0))
		elbow.rotation.x=.34
		garment(elbow,[[-.257,.05,.05],[-.207,.057,.059],[-.089,.067,.069],[-.018,.064,.064],[.04,.034,.034]],"28756f")
		garment(elbow,[[-.262,.052,.054],[-.255,.061,.062],[-.222,.064,.065],[-.219,.057,.059]],"eeb658")
		kit.hoop(elbow,Vector3(0,-.242,0),.063,.004,"604b36")
		oval(elbow,Vector3(0,-.315,0),Vector3(.097,.119,.098),"eeb58e")
		oval(elbow,Vector3(-side*.045,-.29,-.032),Vector3(.053,.087,.048),"e5a57b")
		for finger in 4:
			var tip=oval(elbow,Vector3(side*.009,-.365+.005*absf(finger-1.4),.021*(finger-1.5)),Vector3(.036,.085-.011*absf(finger-1.4),.024),"eab087")
			tip.rotation.z=-side*.22
		oval(arm,Vector3(side*.072,-.064,0),Vector3(.023,.081,.086),"165357")
		oval(arm,Vector3(side*.081,-.064,0),Vector3(.012,.048,.052),"eeb658")
		var leg=joint(body,Vector3(side*.104,.88,0))
		garment(leg,[[-.442,.04,.052],[-.389,.081,.086],[-.274,.082,.091],[-.119,.097,.111],[.014,.093,.102],[.061,.054,.063]],"2e4254")
		var knee=joint(leg,Vector3(0,-.401,0))
		garment(knee,[[-.35,.056,.059],[-.251,.061,.066],[-.117,.081,.088],[0.,.073,.082],[.05,.032,.031]],"364e60")
		oval(knee,Vector3(0,-.033,-.064),Vector3(.125,.151,.062),"2e4254")
		garment(knee,[[-.39,.071,.079],[-.279,.076,.079],[-.224,.078,.081]],"c78336")
		kit.hoop(knee,Vector3(0,-.225,0),.081,.008,"543827")
		for i in 3:
			kit.bar(knee,Vector3(.036,-.272-i*.024,-.074),Vector3(-.036,-.282-i*.024,-.074),.003,"e5ac68")
			kit.bar(knee,Vector3(-.036,-.272-i*.024,-.073),Vector3(.036,-.282-i*.024,-.073),.004,"f8ce83")
		oval(knee,Vector3(0,-.37,-.045),Vector3(.151,.188,.294),"c78336")
		oval(knee,Vector3(0,-.441,-.051),Vector3(.155,.074,.303),"342f31")
		limbs.append([arm,leg,knee,side])
	add_child(foot)
	foot.max_polyphony=4
	for key in ["oak","grass","grass2","wade"]:
		var path="res://step_"+key+".ogg"
		samples[key]=load(path) if ResourceLoader.exists(path) else AudioStreamOggVorbis.load_from_file(path)

func step(fast):
	var key="grass2" if ground=="grass" and floori(beat/PI)%2 else ground
	if ground=="rock": key="oak"
	if foot.stream!=samples[key]: foot.stream=samples[key]
	foot.volume_db=(-7 if fast else -11)+randf_range(-1.,1.)
	footfall.emit(ground,fast)
	foot.pitch_scale=(1.03 if fast else .88)+.05*cos(beat)+randf_range(-.035,.035)
	if ground=="rock": foot.pitch_scale*=1.48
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
