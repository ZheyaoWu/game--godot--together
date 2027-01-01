extends Node3D

# Stable catalogue colours distinguish inherited mixes from the base coats.
const COATS=[
	["橙斑",1,40,0,"218f9e","ff7a19","25293d"],
	["礼服",1,40,0,"354988","ef472a","a32c25"],
	["草尾",2,65,1,"54968b","badd57","30482f"],
	["紫蓝",2,75,1,"5650ad","9462ef","362269"],
	["玫瑰",3,98,2,"df7793","f481af","ba405d"],
	["金属蓝",3,120,2,"294ab3","2997ef","152c88"],
	["白金",4,155,3,"97bcd3","daeefa","729bb8"],
	["蛇纹",2,70,1,"95834c","f6c647","382717"],
	["马赛克",3,110,2,"629591","de5933","221f27"],
	["玻璃种",4,165,3,"8abfc8","a0d2db","467a88"],
	["全红",1,55,0,"cd2222","ff351c","ad131b"],
	["蓝草尾",1,62,1,"1762ab","4aceff","0b2348"],
	["黄虎纹",2,86,1,"a87924","ffce29","322331"],
	["樱花粉",2,94,1,"ed9eaf","ffbad8","d8719b"],
	["黑礼服",3,128,2,"182233","192135","070c18"],
	["银河",3,146,2,"065388","ff8038","1b1834"],
]
var inherited=Vector3.ZERO
# Pattern identifiers match the two fish shaders.
const STRAINS=["橙斑","礼服","草尾","紫蓝","玫瑰","金属蓝","白金","蛇纹","马赛克","玻璃种","全红","蓝草尾","黄虎纹","樱花粉","黑礼服","银河"]
func strain():
	return STRAINS.find(palette[0]) if palette.size() else -1

const FORMS={"小C":[.42,.27,.045],"大C":[.69,.44,.056],"粗C":[.68,.46,.112],"缎带":[.92,.29,.047],"长鳍":[.88,.38,.15]}
var form="普通"

# Fitted show outlines: straightness of the delta edge, scallop, upper lobe,
# and dorsal sweep. Colour genes alone don't determine swimming behaviour.
const SHOW=[
	Vector4(.18,.015,.000,.09),Vector4(.79,.008,.018,.13), # 橙斑 礼服
	Vector4(.76,.012,.000,.12),Vector4(.48,.015,.036,.17), # 草尾 紫蓝
	Vector4(.11,.029,-.008,.07),Vector4(.58,.009,.046,.22), # 玫瑰 金属蓝
	Vector4(.43,.011,.014,.19),Vector4(.59,.019,-.024,.1), # 白金 蛇纹
	Vector4(.83,.017,.009,.21),Vector4(.16,.008,.001,.04), # 马赛克 玻璃
	Vector4(.72,.009,.002,.18),Vector4(.86,.011,.008,.16), # 全红 蓝草
	Vector4(.46,.018,-.033,.12),Vector4(.19,.023,.005,.08), # 黄虎 樱花
	Vector4(.91,.006,.012,.22),Vector4(.53,.021,-.019,.17) # 黑礼服 银河
]
var cadence:=0.
var beat_scale:=1.
var tail_load:=0.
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


func oval(parent, p, size, color):
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 24
	mesh.rings = 12
	node.mesh = mesh
	node.scale = size
	if size.x<.19: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = p
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness=.39 if size.x>.06 else .25
	node.material_override = mat
	parent.add_child(node)
	return node

# Rotate pigment under the stationary cornea. The lens material is shared,
# but each eye has its own optical axis (including the upturned goby eyes).
var eye_nodes:Array[MeshInstance3D]=[]
var eye_axes:Array[Vector2]=[]
var glance_rng=RandomNumberGenerator.new()
var glance_at=0.
var glance_end=0.
var glance_player=false
var glance_offset=Vector2.ZERO
var gaze_wait=0.
var gaze_target=Vector3.INF
var gaze_until=0.

func attend(point:Vector3,seconds:float):
	gaze_target=point
	gaze_until=time+seconds

func look_around(dt):
	if eye_nodes.is_empty(): return
	gaze_wait-=dt
	if gaze_wait>0.: return
	var cam=get_viewport().get_camera_3d()
	if not cam or not is_visible_in_tree():
		gaze_wait=.22
		return
	var distance_to_view=global_position.distance_to(cam.global_position)
	var apparent=global_basis.x.length()/maxf(.01,distance_to_view)
	if apparent<.025:
		gaze_wait=.24
		return
	var step=clampf((.048 if apparent<.1 else 0.)-gaze_wait,.001,.08)
	gaze_wait=.048 if apparent<.1 else 0.
	var close=distance_to_view<4.5 or apparent>.29
	if time>=glance_at:
		glance_player=close and glance_rng.randf()<.48
		glance_offset=Vector2(glance_rng.randf_range(-.14,.18),glance_rng.randf_range(-.11,.1))
		glance_end=time+glance_rng.randf_range(.46,1.76)
		glance_at=glance_end+glance_rng.randf_range(1.1,4.8)
	var target=Vector3.INF
	var drift=Vector2.ZERO
	if is_instance_valid(meal_target):
		target=meal_target.global_position
	elif time<gaze_until:
		target=gaze_target
	elif activity!="夜间休息" and time<glance_end:
		if glance_player and close: target=cam.global_position
		elif is_instance_valid(partner): target=partner.global_position
		else: drift=glance_offset
	for i in eye_nodes.size():
		var eye=eye_nodes[i]
		var side=signf(eye.position.z)
		var aim=drift*(1. if side>0. else .63)
		if target.is_finite():
			var ray=eye.global_basis.orthonormalized().transposed()*(target-eye.global_position).normalized()
			# Only the eye facing the cue fixes on it. Both can catch food ahead.
			var visible_side=smoothstep(-.38,.12,side*ray.z+.23*ray.x)
			aim=Vector2(ray.x*.36,ray.y*.29).limit_length(.263)*visible_side
		aim.x-=side*.044*clampf(steering,-1.,1.)
		var rate=16.+side*2. if target.is_finite() else 6.5
		var axis=eye_axes[i].lerp(aim.limit_length(.27),1.-exp(-step*rate))
		if axis.distance_squared_to(eye_axes[i])>.0000003:
			eye_axes[i]=axis
			eye.set_instance_shader_parameter("gaze",axis)

static var lenses={}
func glass_eye(center,size,code,hue):
	var eye=oval(self,center,size,"101722")
	eye.mesh.radial_segments=40
	eye.mesh.rings=24
	var key=[code,hue]
	if not lenses.has(key):
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://iris.gdshader")
		mat.set_shader_parameter("kind",code)
		mat.set_shader_parameter("iris_color",Color(hue))
		lenses[key]=mat
	if eye_nodes.is_empty():
		glance_rng.seed=get_instance_id()
		glance_at=glance_rng.randf_range(.18,2.5)
	eye_nodes.append(eye)
	eye_axes.append(Vector2.ZERO)
	eye.material_override=lenses[key]
	return eye

func tri(st, a, b, c, color):
	st.set_color(Color(color).srgb_to_linear())
	st.set_normal((b-a).cross(c-a).normalized())
	for v in [a,b,c]:
		st.add_vertex(v)

func finish(st,parent,flex=0.0):
	var node := MeshInstance3D.new()
	node.mesh = st if st is Mesh else st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = false
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	parent.add_child(node)

	if skins.is_empty() or parent == tail or flex>0:
		var skin := ShaderMaterial.new()
		skin.shader = preload("res://swim.gdshader")
		if parent!=tail and flex==0.: skin.set_shader_parameter("adult_dam",female and not subadult and not has_meta("plain_fry"))
		if parent==tail or flex>0:
			skin.shader=preload("res://silk.gdshader")
			skin.set_shader_parameter("flex",flex)
		if palette.size() and not self.has_meta("plain_fry"):
			skin.set_shader_parameter("pattern",strain())
			skin.set_shader_parameter("inherited",inherited)
			skin.set_shader_parameter("individual",fposmod(tag_number*.618034,1.)*.86)
			skin.set_shader_parameter("accent",Color(palette[5]).srgb_to_linear())
			skin.set_shader_parameter("ink",Color(palette[6]).srgb_to_linear())
			skin.set_shader_parameter("intensity",((.56 if parent==tail or flex>0. else .235) if female else 1.)*(.43 if subadult else 1.))
		skin.set_shader_parameter("root_color",Color(palette[4]).srgb_to_linear() if palette.size() else Color("278689"))
		skin.set_shader_parameter("origin", -.47 if parent == tail else 0.0)
		node.material_override = skin
		skins.append(skin)

func pectoral(side):
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position = Vector3(.163,-.02,(.118 if female else .094)*side*(.8 if subadult else 1.))
	var fan := SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Swept, cupped pectoral membrane with individual branching rays.
	for j in 36:
		for k in 6:
			var row=[]
			for q in 4:
				var u=(j+q%2)/36.
				var t=(k+(q>>1))/6.
				var a=lerpf(-.57,.61,u)
				var arc=1.-.21*pow(absf(u*2.-1.),3.)+.024*cos(24.*PI*u)*t
				var z=.054*t+.035*sin(t*PI)+.004*cos(24.*PI*u)*t
				row.append(Vector3(-.181*cos(a)*arc*t,.137*sin(a)*t,side*z))
			var color="d8f9ed42" if k==5 else "bfe7ef4d" if j%3==0 else "add7e21c"
			tri(fan,row[0],row[1],row[2],color)
			tri(fan,row[1],row[3],row[2],color)
	finish(fan,pivot)
	var surface = pivot.get_child(0)
	surface.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fins.append(pivot)

# Staggered rows in the actual ring mesh. A raised trailing lip falls back
# into the next scale. Taper both ends before the gills and tail fan.
static func relief(x,row,column):
	var edge=smoothstep(-.54,-.34,x)*(1.-smoothstep(.14,.31,x))
	var a=posmod(column,4)
	var b=posmod(row+2*(column>>2),4)
	var lift=[-.12,.56,1.,.62][a]*[.18,1.,.66,.39][b]
	return Vector2(edge*(lift-.22),edge*[-.01,-.12,.076,.048][b]*[0.,.7,1.,.7][a])

# Skin geometry is shared, but each fish retains its own swim shader and pose.
static var bodies={}

func profile_at(rings,i,t):
	var a=rings[maxi(0,i-1)]
	var b=rings[i]
	var c=rings[i+1]
	var d=rings[mini(i+2,rings.size()-1)]
	return Vector3(lerpf(b[0],c[0],t),cubic_interpolate(b[1],c[1],a[1],d[1],t),cubic_interpolate(b[2],c[2],a[2],d[2],t))

func scaled_body(rings):
	var key=[female,subadult,palette[0] if palette.size() else "",palette[4] if palette.size() else "",has_meta("plain_fry")]
	if bodies.has(key): return bodies[key]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Smooth longitudinal sections, keeping the original mouth and peduncle anchors.
	var sections=[]
	for i in rings.size()-1:
		for j in 15: sections.append(profile_at(rings,i,j/15.))
	sections.append(rings[-1])
	# Six samples along a scale, four across. UV follows the elliptical
	# section rather than a plane, including the far flank and belly.
	var sides=96
	var last=sections.size()-1
	var base=Color(palette[4]) if palette.size() else Color("219baf")
	var patterned=not female and strain()>=10
	for k in sections.size():
		var r=sections[k]
		var left=sections[maxi(0,k-1)]
		var right=sections[mini(last,k+1)]
		var weight=smoothstep(-.49,-.31,r[0])*(1.-smoothstep(.11,.29,r[0]))
		var col=base.lightened(.08 if k<100 else .24)
		if patterned: col=base.lerp(Color("ffe8cc"),(.06 if k<75 else .52) if strain()!=10 else .13)
		for h in sides+1:
			var uv=Vector2(k/6.,h/4.)
			var row=floori(uv.y)
			var v=uv.y-row-.5
			var arc=fposmod(uv.x+.5*(row%2)+.2-1.32*v*v,1.)
			var shoulder=1.-smoothstep(.24,.5,absf(v))
			var lift=smoothstep(0.,.22,arc)*(1.-smoothstep(.22,1.,arc))*shoulder
			var angle=h*TAU/sides
			var c=cos(angle)
			var s=sin(angle)
			var radius=r[1]*(1.+.023*weight*(lift-.32))
			var slope=(right[1]-left[1]+(right[2]-left[2])*c)/(right[0]-left[0])
			var tilt=weight*shoulder*(.13*sin(TAU*(arc-.22))-.085*cos(TAU*arc))
			var side=weight*v*lift*.38
			st.set_uv(uv)
			st.set_normal(Vector3(-slope+tilt,c-side*s,(s+side*c)/.69).normalized())
			st.set_color(col.lightened(.33 if patterned and c<-.85 else (.12 if patterned and c>.99 else 0.)).srgb_to_linear())
			st.add_vertex(Vector3(r[0]-.064*pow(absf(s),1.27)*(1.-smoothstep(0.,14.,k)),r[2]+radius*c,radius*.69*s*(.043+.957*smoothstep(-.508,-.33,r[0]))))
			if k<last and h<sides:
				var idx=k*(sides+1)+h
				for n in [0,1,sides+1,1,sides+2,sides+1]: st.add_index(idx+n)
	var tip=(last+1)*(sides+1)
	st.set_normal(Vector3.RIGHT)
	st.add_vertex(Vector3(.487,.062,0))
	for j in sides:
		st.add_index(last*(sides+1)+j)
		st.add_index(last*(sides+1)+j+1)
		st.add_index(tip)
	# Close the tail socket before the translucent rays begin.
	var end=tip+1
	st.set_normal(Vector3.LEFT)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(Vector3(-.548,.024,0))
	for j in sides:
		for i in [j+1,j,end]: st.add_index(i)
	# Reuse the same vertices, colours and UV seams at distance. The renderer
	# selects indices per camera, leaving inspector and macro shots intact.
	var reduced=PackedInt32Array()
	for k in range(0,last,5):
		for h in range(0,sides,4):
			var idx=k*(sides+1)+h
			var far=idx+5*(sides+1)
			reduced.append_array([idx,idx+4,far,idx+4,far+4,far])
	for j in range(0,sides,4):
		reduced.append_array([last*(sides+1)+j,last*(sides+1)+j+4,tip])
	for j in range(0,sides,4): reduced.append_array([j+4,j,end])
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,st.commit_to_arrays(),[],{.007:reduced})
	if bodies.size()>=48: bodies.erase(bodies.keys()[0])
	bodies[key]=mesh
	return mesh

var model_built=false

func _ready():
	if not model_built: build_fish()

func build_fish():
	scale = Vector3.ONE * .75
	# Snout, forehead, breast and abdomen are separate stations. A broad
	# caudal peduncle carries the fin, with a slight hollow behind the belly.
	var rings=[[-.482,.078,.024],[-.412,.066,.023],[-.305,.079,.03],[-.18,.091,.035],[-.064,.101,.031],[.057,.131,.009],[.16,.142,.003],[.246,.126,.007],[.34,.097,.025],[.414,.061,.042],[.469,.022,.062]]
	var line=strain()
	if line>=0:
		for k in 3:
			if palette[4+k]!=COATS[line][4+k]: inherited[k]=1.
	if female:
		rings[2]=[-.305,.083,.015]
		rings[3]=[-.18,.115,-.003]
		rings[4]=[-.064,.169,-.025]
		rings[5]=[.057,.192,-.039]
		rings[6]=[.16,.184,-.029]
		rings[7]=[.246,.143,-.009]
		palette=palette.duplicate()
		palette[4]="98a795"
		palette[5]=Color(palette[5]).lerp(Color("baa982"),.3).to_html(false)
		palette[6]="51493c"
	elif line>=0:
		var depth=[.91,1.04,.98,1.045,.965,1.065,1.,.94,1.01,.93,1.075,1.,.94,.98,1.055,.958][line]
		for j in 8: rings[j][1]*=depth
	if palette.size()>7 and not subadult: form=palette[7]
	var profile=YOUNG.get(palette[0],[.075,.86,3,4]) if subadult else []
	if subadult:
		palette=palette.duplicate()
		for j in [4,5,6]:
			palette[j]=Color(palette[j]).lerp(Color("ecdac5"),.23 if j==5 else .37).to_html(false)
		for ring in rings:
			ring[1]*=.77 if female else .86
			ring[2]*=.65
	if not female:
		anal_fin=Node3D.new()
		add_child(anal_fin)
		anal_fin.visible=not subadult
		anal_fin.position=Vector3(-.019,-.065,0)
		for k in 4:
			var raylet=oval(anal_fin,Vector3(-.092+k*.007,-.012+.005*k,0),Vector3(.197-.009*k,.0054,.008),["7d766a","c5c1ad","686d6c","c8c9bd"][k])
			raylet.rotation.z=.038-.019*k
		var veil=oval(anal_fin,Vector3(-.089,-.004,0),Vector3(.176,.036,.014),"8e9eaa63")
		veil.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		anal_fin.rotation.z=.24
	finish(scaled_body(rings),self)
	if form not in FORMS: pelvic_pair()
	if form not in FORMS or form=="缎带": dorsal_fan()
	if form in FORMS:
		if form!="缎带": streamer(1,0.)
		for side in [-1,1]: streamer(-1,.052*side)
	# 上位口，前伸的下颌与深色口裂
	oval(self,Vector3(.464,.051,0),Vector3(.057,.011,.054),"cf996d").rotation.z = .36
	oval(self,Vector3(.463,.061,0),Vector3(.059,.003,.052),"471f2c").rotation.z = .32
	oval(self,Vector3(.46,.073,0),Vector3(.051,.009,.049),"dfb68a").rotation.z = .24
	for side in [-1,1]:
		# 两侧鳃盖，深色后缘与金色反光
		var gill := SurfaceTool.new()
		gill.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in 20:
			var points := []
			for k in [j,j+1]:
				var u=k/10.-1.
				var y=rings[6][2]+rings[6][1]*(u*.64-.04)
				for dx in [0.,.004,.012]:
					var x=.16+.058*u*u+dx*(1.-.72*u*u)
					var section=profile_at(rings,6,(x-.16)/.086)
					var z=.69*sqrt(maxf(0.,section.y*section.y-pow(y-section.z,2.)))
					points.append(Vector3(x,y,side*(z+.0025+(.002 if dx==.004 else 0.))))
			for k in 2:
				var tint = ["775651","d1c59e"][k]
				tri(gill,points[k],points[k+1],points[k+3],tint)
				tri(gill,points[k+1],points[k+4],points[k+3],tint)
		finish(gill,self)
		get_child(-1).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glass_eye(Vector3(.34,.052,side*(.061 if not subadult else .052)),Vector3(.089,.085,.054),-1,"c4ac94")
		pectoral(side)
	add_child(tail)
	tail.position = Vector3(-.47,.025,0)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var variant=strain()
	var area=0.
	var count=108 if not subadult else 48
	var spread=profile[0]*9 if subadult else .74
	var radius=(.354 if female else .598)*(.8 if subadult else 1.)
	if variant>=0 and not subadult and not female:
		spread=[.87,.835,.812,1.566,1.205,.969,.901,.763,.823,.885,.917,.81,.766,1.15,.88,.853][variant]
		radius=[.48,.598,.584,.556,.552,.626,.603,.552,.596,.442,.61,.612,.517,.531,.604,.556][variant]
	# Spanwise arc with a fleshy, oval attachment. Pleats fork partway
	# out along the rays, losing tension independently at the margin.
	var rows=24 if not subadult else 12
	for i in count+1:
		var v=ray(i,count,spread,radius)
		if i<count:
			var w=ray(i+1,count,spread,radius)
			area+=absf(v.x*w.y-v.y*w.x)*.5
		var lane=float(i)/count
		var b=lane*2.-1.
		var root=Vector3(.071-.098*(1.-b*b),rings[0][1]*.74*b+rings[0][2]-.025,0.)
		var tint=Color(palette[5] if palette.size() else "ff7515")
		for n in rows+1:
			var t=float(n)/rows
			var rib=TAU*(18.*lane+.095*sin(lane*29.+t*2.))
			var pos=root.lerp(v,t)
			var curl=sin(t*PI)
			pos.x-=curl*radius*(.019-.047*pow(absf(b),3))
			pos.y-=radius*(.012*curl*b+.028*t*t)
			pos.z+=radius*t*(.016*sin(rib)+.058*sin(8.*PI*lane+t*1.34)+.023*sin(rib*.39-t*2.)+.056*curl*b)
			pos.y+=.004*t*t*cos(rib)*b
			st.set_uv(Vector2(t,lane))
			st.set_color(tint.srgb_to_linear())
			st.set_normal(Vector3.BACK)
			st.add_vertex(pos)
			if n<rows and i<count:
				var base=i*(rows+1)+n
				for k in [0,rows+1,1,1,rows+1,rows+2]: st.add_index(base+k)
	finish(st,tail)
	tail.get_child(0).extra_cull_margin=.67
	tail_load=smoothstep(.13,.55,area)
	if form in FORMS: tail_load+=FORMS[form][0]*.14
	beat_scale=1.12-.26*tail_load
	rng.randomize()
	position = Vector3(0,2,.4)
	choose_goal()

var rng := RandomNumberGenerator.new()
var corridor=Vector3.ZERO
var bypass=Vector3.ZERO
var retreat_floor=.8
var lane_bias=0.
var lane_memory=0.
var cover=false
var goal := Vector3.ZERO
var heading := 0.0
var speed := 0.0
var phase := 0.0
var effort := 0.0
var pitch := 0.0
var steering := 0.0
var turn_velocity:=0.
var trail_turn:=0.
var bank:=0.
var age := 0.0

var bay := -1
var ceiling := 3.42
var servicing := false
var inspect := false
var intake := Vector3.ZERO
var boldness=.5
var food_watch=0.
var watch_wait=0.
var visitor_x=0.
var cooldown=0.
var peel=0.
var chase_left=0.
var meal_target
var chewing=0.
var reaction_time := 0.0
var approach := false

var nature=0
var comfort_speed:=1.
var stride:=1.
var idle_wait=8.
var tag_number=0
var rock_no=-1
var bed=Vector3.ZERO
var rhythm_offset=0.
var next_patrol=0.
var truce=0.
var night_tint=-1.
var spawning=false
var fanning=false
var activity=""
var partner
var destination=Vector3.ZERO
var remaining=0.
var social_side=1.
var guppy_flare=0.
var display_sign=0.
var rest_until=0.
var leading_until=0.

# Short encounters never reserve a breeding slot or force the other fish to stop.
func mingle(peers):
	idle_wait=rng.randf_range(4.8,9.2)
	peers=peers.filter(func(other): return other.time>=other.leading_until)
	if peers.is_empty(): return false
	if not female and not subadult and time>=rest_until and rng.randf()<.76:
		for other in peers:
			if not other.female or other.subadult or other.time<other.rest_until: continue
			if position.distance_to(other.position)>2.55: continue
			partner=other
			social_side=1. if position.z>=other.position.z else -1.
			activity="追随母鱼"
			remaining=4.3
			destination=other.position
			rest_until=time+rng.randf_range(10.,16.)
			other.rest_until=other.time+8.
			other.leading_until=other.time+6.
			other.idle_wait=maxf(other.idle_wait,6.)
			return true
	if rng.randf()>(.69 if female else .49): return false
	for other in peers:
		if position.distance_to(other.position)>1.95: continue
		partner=other
		activity="结伴巡游"
		remaining=rng.randf_range(3.6,6.4)
		social_side=1. if position.z>=other.position.z else -1.
		destination=other.position
		other.leading_until=other.time+remaining
		other.idle_wait=maxf(other.idle_wait,remaining+.3)
		for third in peers:
			if third==partner or third.position.distance_to(other.position)>1.38: continue
			if rng.randf()<.52:
				third.partner=other
				third.social_side=-social_side
				third.activity=activity
				third.remaining=remaining*.86
				third.destination=other.position
				third.idle_wait=remaining+3.
			break
		return true
	return false

func follow_guppy(dt):
	if not is_instance_valid(partner) or partner.is_queued_for_deletion() or not partner.free_to_play() or partner.activity!="":
		finish_activity()
		return
	var forward=Vector3(cos(partner.heading),0,-sin(partner.heading))
	var side=Vector3(-forward.z,0,forward.x)*social_side
	var gap=clampf((scale.x+partner.scale.x)*.63,.27,.78)
	var pair=activity=="结伴巡游"
	var show=activity=="展鳍示爱"
	var offset=forward*(-.63 if pair else .77)*gap+side*gap
	offset.y=gap*(.32*sin(time*1.85+rhythm_offset*TAU) if pair else -.56)
	destination=(partner.position+offset).clamp(Vector3(-3.08,.83,-1.19),Vector3(3.08,ceiling-.45,1.19))
	var delta=destination-position
	if not pair and not show and delta.length()<.25 and bypass.is_zero_approx():
		activity="展鳍示爱"
		remaining=1.65
		show=true
	if show and delta.length()>.8:
		finish_activity()
		return
	var travel=delta if bypass.is_zero_approx() else bypass
	var track=atan2(-travel.z,travel.x)
	var facing=partner.heading+(.53*social_side if show else 0.)
	var aim=lerp_angle(facing,track,smoothstep(.13,.62,travel.length())) if bypass.is_zero_approx() else track
	var yaw=angle_difference(heading,aim)
	turn_velocity=lerpf(turn_velocity,clampf(yaw*6.,-5.6,5.6),1.-exp(-dt*11.))
	heading+=turn_velocity*dt
	steering=turn_velocity/5.6
	var push=1. if pair else 1.52
	var velocity=travel.limit_length(.62)*2.6
	if bypass.is_zero_approx(): velocity+=forward*partner.speed
	velocity=velocity.limit_length(push*stride*comfort_speed)
	speed=lerpf(speed,velocity.length(),1.-exp(-dt*7.))
	position+=velocity.normalized()*minf(speed,velocity.length())*dt*maxf(.16,cos(yaw))
	position=position.clamp(Vector3(-3.1,.8,-1.22),Vector3(3.1,ceiling-.43,1.22))
	pitch=lerpf(pitch,clampf(travel.y,-.38,.38),1.-exp(-dt*6.))
	if show and bypass.is_zero_approx():
		display_sign=social_side*smoothstep(0.,.26,1.65-remaining)*smoothstep(0.,.34,remaining)


func temperament(id,modifier):
	nature=id
	boldness=clampf(fposmod(tag_number*.618034+.217,1.)*.92+[.06,.14,.08,.04,-.05,.11][nature],.02,1.)
	stride=modifier*[.91,1.16,1.06,.96,.88,1.1][nature]
	idle_wait=rng.randf_range(2.,11.)

func free_to_play():
	return visible and not courting and not servicing and not is_instance_valid(meal_target) and bay<0

func finish_activity():
	activity=""
	partner=null
	choose_goal()

func berth_radius():
	return .094+.43*scale.x

func explore(dt):
	remaining-=dt
	if remaining<=0. or (activity in ["追逐","领跑"] and (not is_instance_valid(partner) or not partner.free_to_play())):
		if activity in ["追逐","领跑"] and "kind" in self:
			activity="归群"
			remaining=6.
		else:
			finish_activity()
			return
	if activity in ["追随母鱼","展鳍示爱","结伴巡游"]:
		follow_guppy(dt)
		return
	if activity=="归群":
		var n=0
		destination=Vector3.ZERO
		for f in get_parent().get_children():
			if f!=self and f.get_script()==get_script() and f.kind==get("kind") and f.visible and f.activity=="":
				destination+=f.position
				n+=1
		if n==0 or position.distance_to(destination/n)<.74:
			finish_activity()
			return
		destination/=n
	if activity=="追逐":
		destination=partner.position-partner.basis.x*.92+Vector3(0,.13,.08)
	if activity=="领跑" and position.distance_to(destination)<.38:
		destination=Vector3(-destination.x*.78,rng.randf_range(1.,2.6),-destination.z)
	if activity in ["夜间休息","守石"] and position.distance_to(destination)<berth_radius()+.1:
		if activity=="夜间休息":
			var wave=time*(.68+.39*rhythm_offset)+TAU*rhythm_offset
			var reach=minf(.145,berth_radius()*.68)
			var drift=Vector3(cos(heading)*sin(wave),.44*sin(wave*1.61),-sin(heading)*sin(wave))*reach
			var target=destination+drift
			target.y=clampf(target.y,retreat_floor,ceiling-.2)
			position=position.lerp(target,1.-exp(-dt*1.65))
			heading+=dt*.13*sin(wave*.68)
		speed=move_toward(speed,0.,dt*3.)
		pitch=lerpf(pitch,0.,dt*4.)
		steering=move_toward(steering,0.,dt*4.)
		turn_velocity=0.
		return
	var waypoint=destination if bypass.is_zero_approx() else position+bypass
	var delta=waypoint-position
	var yaw=angle_difference(heading,atan2(-delta.z,delta.x)) if delta.length()>.045 else 0.
	turn_velocity=lerpf(turn_velocity,clampf(yaw*5.,-4.7,4.7),1.-exp(-dt*8.))
	heading+=turn_velocity*dt
	steering=turn_velocity*.21
	pitch=lerpf(pitch,clampf(atan2(delta.y,Vector2(delta.x,delta.z).length()),-.71,.62),dt*6.)
	var aim=waypoint
	var peak=1.32*stride
	if spawning: peak=.62 if fanning else 1.46
	elif activity in ["驱赶同类","退让"]: peak=1.78*stride
	elif activity in ["寻找歇脚处","夜间休息","巡领地"]: peak=.63*stride
	elif activity=="躲藏":
		peak=1.94*stride
	elif activity=="啄食":
		peak=.81*stride
		var tap=pow(maxf(0.,sin(time*11.)),3.)
		aim-=Basis.from_euler(Vector3(0,heading,pitch))*Vector3(.55+.14*(1.-tap),.035,0)*scale.x
		if mouth().distance_to(destination)<(.28 if "kind" in self else .31):
			remaining=minf(remaining,1.65)
			chewing=.19*tap
			peak=1.1
	elif activity=="追逐": peak*=1.3
	speed=lerpf(speed,minf(peak,position.distance_to(aim)*8.),dt*6.)
	position=position.move_toward(aim,speed*dt*maxf(.08,cos(yaw)))
	position=position.clamp(Vector3(-4.05,.38,-1.37),Vector3(4.05,ceiling-.1,1.37))
	goal=destination

func choose_goal():
	bypass=Vector3.ZERO
	cover=false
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
	# Guppies visit neighbours between independent foraging trips.
	if strain()>=0 and is_inside_tree() and not courting:
		goal.y=lerpf(goal.y,ceiling-.74,.29)
		if rng.randf()<.44:
			var near=2.35
			var buddy=null
			for other in get_parent().get_children():
				if other==self or other.get_script()!=get_script() or not other.free_to_play() or other.is_queued_for_deletion(): continue
				var d=position.distance_to(other.position)
				if d<near and d>.54:
					buddy=other
					near=d
			if buddy:
				goal=goal.lerp(buddy.position+Vector3(.62*cos(buddy.heading),.12,-.62*sin(buddy.heading)),.69)
		goal=goal.clamp(Vector3(-2.94,.9,-.5),Vector3(2.94,ceiling-.51,.5))
	age = 0

var route: Array[Vector3] = []
var escape_side := 1.0

func react(tip:Vector3, curious:bool):
	bypass=Vector3.ZERO
	cover=false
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
	display_sign=0.
	time += dt
	if cover or activity!="": retreat_floor=.38
	else: retreat_floor=move_toward(retreat_floor,.8,dt*.38)
	if activity!="" and not free_to_play(): finish_activity()
	chewing=maxf(0.,chewing-dt)
	food_watch=maxf(0.,food_watch-dt)
	watch_wait=maxf(0.,watch_wait-dt)
	cooldown=maxf(0.,cooldown-dt)
	chase_left-=dt
	if not courting and not servicing and is_instance_valid(meal_target):
		chase_food(dt)
	elif cooldown>.4 and peel!=0. and free_to_play() and not spawning and not has_method("gulp"):
		var turn=peel*2.56*minf(1.,cooldown-.4)
		heading+=turn*dt
		steering=turn*.27
		pitch=lerpf(pitch,-.45 if position.y>1.24 else .26,dt*7.)
		speed=lerpf(speed,.71,dt*5.)
		position+=Vector3(cos(heading),pitch,-sin(heading))*speed*dt
	elif food_watch>0. and watch_wait<=0. and free_to_play() and not spawning and activity=="":
		investigate(dt)
	elif activity!="": explore(dt)
	elif not courting or servicing:
		swim(dt)
	effort = minf(1.23,.32+.76*speed+.29*absf(steering))
	var resting=(fanning or activity in ["夜间休息","守石"]) and speed<.12
	if resting: effort=.19+.07*sin(time*2.+rhythm_offset*TAU)
	if strain()>=0:
		var surge=smoothstep(-.61,.95,sin(time*3.47+rhythm_offset*TAU)+.34*sin(time*6.29))
		cadence=lerpf(cadence,(.69+.36*surge) if not resting else .57,1.-exp(-dt*6.))
		effort*=cadence
		phase+=dt*beat_scale*(2.26 if resting else 3.5+cadence*(3.1+8.2*speed+3.2*absf(steering)))
	else:
		var stroke=smoothstep(.07,.86,speed+.39*absf(steering))
		cadence=lerpf(cadence,.55+.45*stroke,1.-exp(-dt*8.))
		effort*=cadence
		phase+=dt*beat_scale*(1.52+rhythm_offset*.56 if resting else 3.7+cadence*(2.1+8*speed+3.4*absf(steering)))
	if strain()>=0:
		if courting: display_sign=lean
		guppy_flare=lerpf(guppy_flare,display_sign,1.-exp(-dt*16.))
		effort*=1.-.63*absf(guppy_flare)
	rotation.y = heading+.026*effort*sin(phase)+lean*.26+guppy_flare*.075*sin(phase*2.8)
	trail_turn=lerpf(trail_turn,steering,1.-exp(-dt*(3.8-1.21*tail_load)))
	bank=lerpf(bank,clampf(steering,-1.,1.)*.28,1.-exp(-dt*9.))
	rotation.x = lean*.49+bank+.035*effort*sin(phase-.7)
	if anal_fin!=null:
		anal_fin.rotation.z=.23+absf(lean)*1.96
		anal_fin.rotation.y=lean*(.96+.14*sin(time*15))
	rotation.z = pitch+.012*sin(time*3)+.14*absf(guppy_flare)
	if activity=="啄食" and strain()>=0: rotation.z+=signf(destination.y-position.y)*.58*chewing
	look_around(dt)
	var displaying=strain()>=0
	for skin in skins:
		skin.set_shader_parameter("phase",phase)
		skin.set_shader_parameter("power",effort)
		skin.set_shader_parameter("steering",steering)
		if displaying:
			skin.set_shader_parameter("drift_time",time+rhythm_offset*4.)
			skin.set_shader_parameter("trail_turn",trail_turn)
			skin.set_shader_parameter("display_bend",guppy_flare)
	for i in 2:
		var beat := phase+(.69-.43*smoothstep(.04,.91,speed))*i+.22*sin(phase*2.)
		fins[i].rotation.y = (2*i-1)*(.63+.43*sin(beat)+.18*steering*(2*i-1)-.27*smoothstep(.3,1.2,speed))
		fins[i].rotation.z = .42+.23*cos(beat)
		if displaying:
			fins[i].rotation.x=(2*i-1)*.28*sin(beat+.55)
			fins[i].scale.y=.86+.14*cos(beat+.71)







func mouth():
	return position+basis*Vector3(.52,.035,0)

func bottom_feeder():
	var id=int(get_meta("record",{}).get("id",0))
	return id in [31,32,33,56,61] or id>=62

func familiarity():
	return clampf(float(get_meta("record",{}).get("hand_meals",0))/6.,0.,1.)

func greet(x,interest):
	if not free_to_play() or activity!="" or spawning or bottom_feeder() or cooldown>0. or has_method("gulp"): return
	var trust=familiarity()
	if boldness<.77-.16*interest-.135*trust: return
	visitor_x=clampf(x*.51+sin(tag_number*2.4)*1.4,-2.08,2.08)
	watch_wait=.17+(1.63-.66*trust)*(1.-boldness)+.11*absf(position.x-visitor_x)
	food_watch=4.8+2.3*boldness+watch_wait

func investigate(dt):
	var a=time*(1.35+boldness*.71)+rhythm_offset*TAU+tag_number
	var aim=Vector3(visitor_x+1.03*sin(a),ceiling-.69+.29*cos(a*1.7),.66+.21*sin(.72*a))
	if not bypass.is_zero_approx(): aim=position+bypass.normalized()
	var d=aim-position
	var turn=angle_difference(heading,atan2(-d.z,d.x))
	turn_velocity=lerpf(turn_velocity,clampf(turn*5.,-4.3,4.3),1.-exp(-dt*9.))
	heading+=turn_velocity*dt
	steering=turn_velocity*.23
	var pace=(.77+.62*maxf(0.,cos(a*2.)))*maxf(.11,cos(turn))
	speed=lerpf(speed,minf(pace,d.length()*1.87),1.-exp(-dt*5.))
	pitch=lerpf(pitch,clampf(d.y*.87+.14,-.37,.69),1.-exp(-dt*5.))
	position+=Vector3(cos(heading),clampf(d.y*1.35,-.65,.68),-sin(heading))*speed*dt

func chase_food(dt):
	var gap=meal_target.position-position
	var yaw=angle_difference(heading,atan2(-gap.z,gap.x))
	if Vector2(gap.x,gap.z).length()<.09: yaw=0.
	turn_velocity=lerpf(turn_velocity,clampf(yaw*5.,-4.5,4.5),1.-exp(-dt*9.))
	heading+=turn_velocity*dt
	steering=lerpf(steering,turn_velocity*.22,dt*7.)
	var reach=Vector2(gap.x,gap.z).length()
	pitch=lerpf(pitch,clampf(atan2(gap.y,reach),-.82,1.04),dt*6.)
	var surge=smoothstep(.24,1.12,reach)
	var thrust=(1.12+.69*boldness)*comfort_speed*(.88+.12*cos(phase*.53))
	speed=lerpf(speed,lerpf(.71,thrust,surge),1.-exp(-dt*7.))
	var aim=meal_target.position-Basis.from_euler(Vector3(0,heading,pitch))*Vector3(.52,.035,0)*scale.x
	if not bypass.is_zero_approx() and reach>1.: aim=position+bypass.normalized()
	var heading_dir=Vector3(cos(heading),sin(pitch),-sin(heading)).normalized()
	var advance=position.direction_to(aim).lerp(heading_dir,.49*surge).normalized()
	position+=advance*minf(position.distance_to(aim),speed*dt*maxf(.16,cos(yaw)))
	position.y=minf(position.y,ceiling-.085)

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
	if not bypass.is_zero_approx(): offset=bypass
	var angle := angle_difference(heading,atan2(-offset.z,offset.x))
	if servicing and offset.length()<.12: angle=0
	if cover and servicing and offset.length()<.12: offset=Vector3.ZERO
	if approach: angle=angle_difference(heading,atan2(position.z-intake.z,intake.x-position.x))
	var turn := clampf(angle*7,-6.8,6.8) if servicing else clampf(angle*2.85,-2.65,2.65)
	turn_velocity=lerpf(turn_velocity,turn,1.-exp(-dt*(12. if servicing else 6.4-1.95*tail_load)))
	turn=turn_velocity
	heading += turn*dt
	steering = lerpf(steering,turn/3.1,1-exp(-7*dt))
	var target := comfort_speed*stride*(.45+.11*sin(time*1.64+goal.x)+.06*sin(time*.71+goal.z))*maxf(.18,cos(angle))
	if servicing:
		var peak=1.08 if approach else 1.54
		target=peak if not route.is_empty() else minf(peak,offset.length()*3.1)
		speed=lerpf(speed,target,1-exp(-dt*5.4))
		position=position.move_toward(position+offset,speed*dt)
	else:
		if strain()>=0 and bay<0:
			var beat=.5+.5*sin(time*(5.7 if female else 7.3)*beat_scale+rhythm_offset*TAU)
			target*=(.74+.69*beat*beat)*(1.08-.17*tail_load)
			target*=1.-.26*tail_load*absf(steering)
		if not bypass.is_zero_approx(): target*=.88
		speed = lerpf(speed,target,1-exp(-3*dt))
		position += Vector3(cos(heading),clampf(offset.y*.85,-.68,.68),-sin(heading))*speed*dt
	position = position.clamp(Vector3(-3.1,retreat_floor,-1.24),Vector3(3.1,2.9,1.24))
	if bay>=0:
		position.z=clampf(position.z,-.6,.6)
		position.x=clampf(position.x,(bay-1)*2.78-.62,(bay-1)*2.78+.62)
	position.y = minf(position.y,ceiling-.46)
	pitch = lerpf(pitch,clampf(offset.y*.35,-.13,.13),1-exp(-4*dt))





func pregnancy(t):
	skins[0].set_shader_parameter("gravid",t)

func ray(i,count,spread,radius):
	var t=2.*i/count-1.
	var a=t*spread
	var length=radius*(1.-.045*pow(abs(t),8)+.014*cos(18.*PI*t+.76*sin(t*9.))+.02*sin(t*12.1)+.012*sin(t*81.2)+.009*cos(149.*t))
	if strain()==3 and not (female or subadult):
		return Vector3(-cos(a),sin(a)-.091*cos(a),.032*sin(t*9.))*length
	match strain():
		4: length*=1.+.025*cos(17*t)
		5: length*=1.+.055*t
		6: length*=.89+.21*abs(t)
		9: length*=.84+.24*t*t
		13: length*=1.-.11*exp(-t*t*27.)
		15: length*=1.+.018*cos(t*24.)
	var tip=Vector3(-cos(a),sin(a),.023*sin(t*10.))*length
	var id=strain()
	if id<0 or subadult: return tip
	var hem=SHOW[id]
	var cut=hem.x*(.22 if female else .69)
	tip.x=lerpf(tip.x,-radius*(.943-.053*pow(absf(t),8.)),cut)
	tip.x-=radius*(hem.y*cos(t*PI*9.)+hem.z*t)
	tip.z+=radius*hem.y*sin(t*PI*4.5)
	return tip

func streamer(side,z):
	var spec=FORMS[form]
	var dorsal=side>0
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev=[]
	var tint=Color(palette[5]).lightened(.17)
	var span=spec[0]*(1.06 if dorsal else .87)*(.78 if female else 1.)
	var height=spec[1]*(.84 if dorsal else .51)*(.73 if female else 1.)
	for i in 33:
		var u=i/32.
		var row=[]
		for j in 17:
			var v=j/16.
			var width=spec[2]
			var root=Vector3(.032-.192*v,.116-.045*v,z)
			var reach=span*(.46+.5*pow(1.-v,1.65)+.12*exp(-v*13.)+.016*cos(v*25.))
			var tip=Vector3(.031-reach,.113+.14*(1.-v)+width*sin(PI*v)-.068*v,.013*sin(8.*v))
			var b=root+Vector3(-.047,height*(1.-.65*v),0)
			var c=tip+Vector3(.15,.098*(1.-v)+width*.44,0)
			if not dorsal:
				# The paired ribbons grow from distinct ventral bases, tapering
				# to a narrow filament. Their leading edges curve independently.
				var lateral=signf(z)
				root=Vector3(.098-.055*v,-.165 if female else -.10,z*.68)
				var ribbon=span*(.66+.4*pow(1.-v,2.)+.053*lateral)
				tip=Vector3(root.x-ribbon,root.y-.076-.043*lateral-.041*v,z*1.67)
				b=root+Vector3(-.087,-height*(.74+.39*v),z)
				c=tip+Vector3(.135,-.023-.071*v-width*.31,z*.46)
			var p=root.bezier_interpolate(b,c,tip,u)
			p.z+=(.018 if dorsal else .006)*sin(v*24.+u*3.)*sin(PI*u)
			row.append(p)
		if i:
			for j in 16:
				for k in [0,2,3,0,3,1]:
					var v=(j+k%2)/16.
					var t=u if k>=2 else u-1./32.
					var col=tint.lightened(.38*exp(-v*16.))
					col.a=(.24+.46*exp(-v*19.)+.17*sin(v*PI))*(1.-.78*smoothstep(.82,1.,t))
					st.set_normal(Vector3.BACK)
					st.set_uv(Vector2(t,v))
					st.set_color(col.srgb_to_linear())
					st.add_vertex((row if k>=2 else prev)[j+k%2])
		prev=row
	finish(st,self,span)

func pelvic_pair():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.,0.]:
		var median=side==0.
		if median and not (female or subadult): continue
		for j in 24:
			for i in 6:
				var row=[]
				for corner in 4:
					var v=(j+(corner>>1))/24.
					var t=(i+corner%2)/6.
					var root=Vector3(-.09-.043*v,-.081,0) if median else Vector3(.096-.035*v,-.174 if female else -.1,.037*side)
					if subadult: root.y*=.76
					var flap=Vector3(-.041-.11*v,-.122+.083*v,.048*side) if not median else Vector3(-.098-.025*v,-.105+.11*v,0)
					if not median: flap.x+=.025*sin(PI*v)
					var p=root+flap*t*(.83+.17*sin(v*PI)+.083*cos(v*16.*PI))
					p.y-=.019*sin(t*PI)
					row.append(p)
				var color="dfebf691" if j%3==0 else "abbfc149"
				for k in [0,1,3,0,3,2]:
					st.set_uv(Vector2((i+k%2)/6.,(j+(k>>1))/24.))
					st.set_normal(Vector3.BACK)
					st.set_color(Color(color).srgb_to_linear())
					st.add_vertex(row[k])
	finish(st,self,.156)
	var m=get_child(-1)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func dorsal_fan():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var id=maxi(0,strain())
	var height=[.147,.188,.18,.286,.206,.221,.184,.155,.205,.133,.209,.201,.165,.189,.21,.166][id]
	var length=.33+SHOW[id].w
	if female or subadult:
		height*=.54
		length*=.67
	var tint=Color(palette[5] if palette.size() else "ff992e")
	for i in 64:
		for j in 12:
			for k in [0,2,3,0,3,1]:
				var u=(i+(k>>1))/64.
				var v=(j+k%2)/12.
				var rib=TAU*(u*12.+.053*sin(17.*u))
				var base=Vector3(.011-.209*u,.111-.044*u,0)
				var arch=pow(maxf(0.,1.-pow(absf(1.79*u-.777),2.)),.59)
				var edge=Vector3(-length*(.225+.775*sin(u*1.46))-.02*sin(PI*u),.078+height*arch+.006*cos(rib),.023*sin(17.*u))
				if id==3 and not female and not subadult:
					edge.x+=.043*u*u-.046*sin(u*PI)
					edge.y+=.017*sin(u*16.)+.013*sin(u*29.)
				var p=base.lerp(edge,v)
				p.y+=.041*sin(PI*v)*(1.-u)
				p.z+=.009*cos(rib+v)*v
				st.set_color(Color(tint,.89-.31*v*v).srgb_to_linear())
				st.set_normal(Vector3(.15*sin(rib)*v,.08,1.).normalized())
				st.set_uv(Vector2(v,u))
				st.add_vertex(p)
	finish(st,self,.26)
