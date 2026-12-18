extends Node3D

var spots=[]
var female := false
var subadult=false
# Tail spread, radius, number of body markings, alternating ray spacing.
const YOUNG={
	"橙斑":[.067,.83,3,4],"礼服":[.074,.85,2,6],
	"草尾":[.081,.79,4,2],"紫蓝":[.073,.89,2,5],
	"玫瑰":[.078,.83,2,3],"金属蓝":[.072,.88,3,6],
	"白金":[.076,.87,1,4],"蛇纹":[.069,.82,5,2],
	"马赛克":[.081,.86,4,3],"玻璃种":[.066,.84,1,5]}
var courting := false
var lean := 0.0
var anal_fin: Node3D
var tail := Node3D.new()
var fins: Array[Node3D] = []
var palette := []
var time := 0.0
var skins: Array[ShaderMaterial] = []
var marks := {}

func oval(parent, p, size, color):
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 10
	mesh.rings = 5
	node.mesh = mesh
	node.scale = size
	node.position = p
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	node.material_override = mat
	parent.add_child(node)
	return node

func tri(st, a, b, c, color):
	st.set_color(Color(color).srgb_to_linear())
	st.set_normal((b-a).cross(c-a).normalized())
	for v in [a,b,c]:
		st.add_vertex(v)

func finish(st,parent):
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = false
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	parent.add_child(node)

	if skins.is_empty() or parent == tail:
		var skin := ShaderMaterial.new()
		skin.shader = preload("res://swim.gdshader")
		skin.set_shader_parameter("origin", -.47 if parent == tail else 0.0)
		node.material_override = skin
		skins.append(skin)

func pectoral(side):
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position = Vector3(.14,-.036,.118*side)
	var fan := SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 12:
		var a = -.45+j*.09
		var b = a+.09
		var v = Vector3(-.31*cos(a),.25*sin(a),side*.046)
		var w = Vector3(-.31*cos(b),.25*sin(b),side*.046)
		tri(fan,Vector3.ZERO,v,w,"b7e6eb50")
		tri(fan,Vector3.ZERO,v.lerp(w,.19),v,"fffad99a")
		tri(fan,v,w,w*1.05,"fffde3aa")
		tri(fan,v,w*1.05,v*1.05,"fffde3aa")
	finish(fan,pivot)
	var surface = pivot.get_child(0)
	surface.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fins.append(pivot)

func _ready():
	scale = Vector3.ONE * .75
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 从尾柄到吻部的横截面
	var rings = [[-.49,.048,.025],[-.28,.089,.02],[-.07,.144,.01],[.16,.176,0],[.34,.135,.016],[.452,.047,.058]]
	if female:
		rings[1]=[-.28,.115,.005]
		rings[2]=[-.07,.224,-.055]
		rings[3]=[.16,.222,-.042]
		palette=palette.duplicate()
		palette[4]="98a795"
		palette[5]=Color(palette[5]).lerp(Color("baa982"),.52).to_html(false)
		palette[6]="685a46"
	var profile=YOUNG[palette[0]] if subadult else []
	if subadult:
		palette=palette.duplicate()
		for j in [4,5,6]:
			palette[j]=Color(palette[j]).lerp(Color("ecdac5"),.23 if j==5 else .37).to_html(false)
		for ring in rings:
			ring[1]*=.77 if female else .86
			ring[2]*=.65
	var colors = ["207184","219baf","74e5db","ffe49b","fff2bf","fff2bf","ffe49b","74e5db","219baf","207184"]
	if not palette.is_empty():
		for index in [0,1,2,7,8,9]:
			colors[index] = Color(palette[4]).lightened((index%3)*.13).to_html(false)
	for i in 5:
		for j in 10:
			var q := []
			for k in [i,i+1]:
				var r = rings[k]
				for h in [j,j+1]:
					var a = h*TAU/10
					q.append(Vector3(r[0],r[2]+r[1]*cos(a),r[1]*.69*sin(a)))
			var col = colors[j] if i<4 else "ffc06e"
			tri(st,q[0],q[1],q[2],col)
			tri(st,q[1],q[3],q[2],col)
	tri(st,Vector3(-.3,.1,0),Vector3(-.36,.29,0),Vector3(.06,.16,0),"ff761d" if palette.is_empty() else palette[5])
	tri(st,Vector3(-.36,.29,0),Vector3(-.13,.28,0),Vector3(.06,.16,0),"25394a")
	if female:
		tri(st,Vector3(-.14,-.19,0),Vector3(-.26,-.26,0),Vector3(-.04,-.22,0),"ef992e")
	else:
		anal_fin=Node3D.new()
		add_child(anal_fin)
		anal_fin.visible=not subadult
		anal_fin.position=Vector3(-.075,-.127,0)
		oval(anal_fin,Vector3(-.125,0,0),Vector3(.28,.021,.037),"ffbf53")
	finish(st,self)
	# 上位口，前伸的下颌与深色口裂
	oval(self,Vector3(.477,.036,0),Vector3(.173,.039,.104),"ff974d").rotation.z = .66
	oval(self,Vector3(.475,.062,0),Vector3(.164,.019,.099),"471f2c").rotation.z = .61
	oval(self,Vector3(.465,.089,0),Vector3(.125,.025,.09),"ffb055").rotation.z = .44
	for side in [-1,1]:
		# 两侧鳃盖，深色后缘与金色反光
		var gill := SurfaceTool.new()
		gill.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 8:
			var points := []
			for k in [j,j+1]:
				var u = k/4.0-1.0
				var edge = Vector3(.15+.07*u*u,.103*u-.012,side*(.122-.031*u*u))
				for offset in [0,.019,.059]:
					points.append(edge+Vector3(offset,0,side*(.004-offset*.11)))
			for k in 2:
				var tint = ["903933","ff9864"][k]
				tri(gill,points[k],points[k+1],points[k+3],tint)
				tri(gill,points[k+1],points[k+4],points[k+3],tint)
		finish(gill,self)
		for eye in [[.083,.12,"ffca51"],[.096,.092,"15223a"],[.122,.029,"ffffff"]]:
			oval(self,Vector3(.34,.052,side*eye[0]),Vector3(1,.86,.6)*eye[1],eye[2])
		if female and not subadult:
			spots.append(oval(self,Vector3(-.182,-.112,side*.105),Vector3(.101,.059,.046),"62483c"))
		for i in (profile[2] if subadult else (1 if female else 5)):
			var mark = oval(self,Vector3(-.38+.102*i,.026+.029*sin(i*2),side*(.044+.017*i)),Vector3(.085,.039,.028),("ff7115" if i%2==0 else "142f46") if palette.is_empty() else palette[5+i%2])
			marks[mark] = mark.position
		pectoral(side)
	add_child(tail)
	tail.position = Vector3(-.47,.025,0)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 18:
		var spread=profile[0] if subadult else .085
		var a = (i-9)*spread
		var b = a+spread
		var v = Vector3(-cos(a),sin(a),.035*sin(i*2))
		var w = Vector3(-cos(b),sin(b),.035*sin((i+1)*2))
		if female:
			v *= .57
			w *= .57
		if subadult:
			v*=profile[1]
			w*=profile[1]
		for n in 12:
			var r = n*.59/12
			var s = (n+1)*.59/12
			var tint = ["ff7108","ff9a18","ff5417"][i%3]
			if not palette.is_empty():
				tint = Color(palette[5]).lightened(.07*(i%3)).to_html(false)
			if subadult and i%profile[3]==0 and n>4: tint=palette[6]
			tri(st,v*r,v*s,w*s,tint)
			if n > 0:
				tri(st,v*r,w*s,w*r,tint)
		tri(st,v*.59,v*.625,w*.59,"222a41")
		tri(st,w*.59,v*.625,w*.625,"222a41")
		for j in 3:
			if (not subadult or (j==2 and i%profile[3]==0)) and (i*7+j*3)%5 < 2 and (not female or j==2):
				var p = (v+w)*(.12+.06*j)
				var spot = oval(tail,p,Vector3(.064,.027,.056),"222237" if palette.is_empty() else palette[6])
				marks[spot] = p+tail.position
	finish(st,tail)
	rng.randomize()
	position = Vector3(0,2,.4)
	choose_goal()

var rng := RandomNumberGenerator.new()
var detour=0.0
var goal := Vector3.ZERO
var heading := 0.0
var speed := 0.0
var phase := 0.0
var effort := 0.0
var pitch := 0.0
var steering := 0.0
var age := 0.0

var bay := -1
var ceiling := 3.42
var servicing := false
var inspect := false
var intake := Vector3.ZERO
var reaction_time := 0.0
var approach := false

func choose_goal():
	detour=0.0
	if bay>=0:
		var center = (bay-1)*2.78
		goal = Vector3(center+(.52 if position.x<center else -.52),rng.randf_range(1.15,2.55),rng.randf_range(-.38,.38))
		age=0
		return
	var side := 1 if cos(heading)>=0 else -1
	if rng.randf()<.25 or abs(position.x+side*.95)>3.0:
		side *= -1
	goal = Vector3(clampf(position.x+side*rng.randf_range(1.1,2.6),-3,3),
		clampf(position.y+rng.randf_range(-.55,.55),.9,2.72),rng.randf_range(-.46,.46))
	age = 0

var route: Array[Vector3] = []
var escape_side := 1.0

func react(tip:Vector3, curious:bool):
	servicing=true
	inspect=curious
	approach=false
	reaction_time=0
	intake=tip
	route.clear()
	escape_side=-1.0 if position.x<tip.x else 1.0
	var y=clampf(position.y,1.05,1.7)
	var space=(3.05-position.x*escape_side)
	if space<.85 or absf(tip.x+escape_side*1.85)>3.05:
		var lane=.59 if tip.z<0 else -.59
		route.append(Vector3(position.x,y,lane))
		escape_side *= -1
		route.append(Vector3(tip.x+escape_side*.54,y,lane))
	var end_x=clampf(tip.x+escape_side*1.96,-2.95,2.95)
	if route.is_empty():
		end_x=escape_side*minf(2.98,maxf(escape_side*end_x,escape_side*position.x+.72))
	route.append(Vector3(end_x,y,-tip.z))
	goal=route.pop_front()

func _process(delta):
	var dt := minf(delta,.05)
	time += dt
	if not courting or servicing:
		swim(dt)
	effort = minf(1.23,.48+.64*speed+.12*absf(steering))
	phase += dt*(6.5+7*speed)
	rotation.y = heading+.026*sin(phase)+lean*.26
	rotation.x = lean*.49
	if anal_fin!=null:
		anal_fin.rotation.z=.26+absf(lean)*1.96
		anal_fin.rotation.y=lean*(.96+.14*sin(time*15))
	rotation.z = pitch+.012*sin(time*3)
	for skin in skins:
		skin.set_shader_parameter("phase",phase)
		skin.set_shader_parameter("power",effort)
		skin.set_shader_parameter("steering",steering)
	# 斑点和网格共用同一条波形
	for mark in marks:
		var p: Vector3 = marks[mark]
		var u := clampf((.12-p.x)/.59,0,1)
		var r := maxf(0,-p.x-.47)
		var wave := phase-1.32*u-3.65*r
		var amp := effort*(.145*u*u+.34*r)
		var shift := Vector3(amp*.37*sin(wave)*sin(wave),r*.052*sin(wave+p.y*5),amp*sin(wave)-steering*(.045*u*u+.16*r))
		mark.position = p+shift-(tail.position if mark.get_parent()==tail else Vector3.ZERO)
	for i in 2:
		var beat := phase+.38*i
		fins[i].rotation.y = (2*i-1)*(.63+.43*sin(beat))
		fins[i].rotation.z = .42+.23*cos(beat)







func swim(dt):
	age += dt
	if servicing:
		reaction_time+=dt
		if route.size() and position.distance_to(goal)<.09:
			goal=route.pop_front()
		if inspect and route.is_empty() and reaction_time>2.05 and absf(position.x-intake.x)>.65:
			approach=true
		if approach:
			var reach=.64-.15*pow(maxf(0,sin(reaction_time*6)),4)
			goal=intake+Vector3(escape_side*reach,-.03,0)
		goal.y=minf(goal.y,ceiling-.47)
	var offset := goal-position
	if not servicing and (Vector2(offset.x,offset.z).length()<.29 or age>9):
		choose_goal()
		offset = goal-position
	var angle := angle_difference(heading,atan2(-offset.z,offset.x))
	if servicing and offset.length()<.12: angle=0
	if approach: angle=angle_difference(heading,atan2(position.z-intake.z,intake.x-position.x))
	var turn := clampf(angle*7,-6.8,6.8) if servicing else clampf(angle*3.3,-3.1,3.1)
	heading += turn*dt
	steering = lerpf(steering,turn/3.1,1-exp(-7*dt))
	var target := (.46+.11*sin(time*1.64)+.06*sin(time*.71))*maxf(.18,cos(angle))
	if servicing:
		var peak=1.08 if approach else 1.54
		target=peak if not route.is_empty() else minf(peak,offset.length()*3.1)
		speed=lerpf(speed,target,1-exp(-dt*5.4))
		position=position.move_toward(goal,speed*dt)
	else:
		if detour>position.y+.04:
			target*=.48
			position.y=move_toward(position.y,detour,.48*dt)
		else: detour=0.0
		speed = lerpf(speed,target,1-exp(-3*dt))
		position += Vector3(cos(heading),clampf(offset.y*.85,-.32,.32),-sin(heading))*speed*dt
	position = position.clamp(Vector3(-3.1,.8,-.6),Vector3(3.1,2.9,.6))
	if bay>=0:
		position.x=clampf(position.x,(bay-1)*2.78-.62,(bay-1)*2.78+.62)
	position.y = minf(position.y,ceiling-.46)
	pitch = lerpf(pitch,clampf(offset.y*.35,-.13,.13),1-exp(-4*dt))





func pregnancy(t):
	skins[0].set_shader_parameter("gravid",t)
	for spot in spots:
		spot.scale=Vector3(.09,.055,.047)*(1.0+.82*t)
		spot.position.y=-.112-.044*t
		spot.position.z=signf(spot.position.z)*(.105+.035*t)
		spot.material_override.albedo_color=Color("977759").lerp(Color("301c28"),t)
