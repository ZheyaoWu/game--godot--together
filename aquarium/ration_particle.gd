extends MeshInstance3D

# Game units. A flake cups as it wets, a wafer rolls off its rim and a
# floating stick stays nearly horizontal. Larger display scale in the river.
const SIZE=[Vector3(.039,.027,.032),Vector3(.086,.017,.081),Vector3(.079,.004,.052),Vector3(.023,.021,.022),Vector3(.082,.028,.026)]
const COLORS=[["d98a38","a65925","e0ae61"],["739235","9da544","667938"],["f58e48","dfb857","c85a30"],["d96236","d34a2f","f2aa52"],["9f5425","cb8036","dc9948"]]
const SOAK=[1.6,.22,5.4,2.1,10.2]
const FALL=[.34,.59,.13,.25,.104]
static var cache={}
var age:float
var flight:float
var soak:float
var terminal:float
var phase:float
var inertia:Vector3
var base:float
var yaw:float
var kind:int
var large:bool
var ring:bool
var rest=0.
var on_bed=0.
var floor_y=-1.
var check=0.
var landed=false
var claimed=false
var size_factor:float
var speed_y=0.
var initial_height:float

static func shape(i,v):
	var key=i*3+v
	if cache.has(key): return cache[key]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seed_r=RandomNumberGenerator.new()
	seed_r.seed=2557+key
	var tint=Color(COLORS[i][v]).srgb_to_linear()
	var count=13 if i!=0 else 8
	var rows=[]
	var jagged=[]
	for j in count: jagged.append(seed_r.randf_range(.67,1.14) if i in [0,2] else seed_r.randf_range(.956,1.026))
	for k in 7:
		var row=[]
		var lat=(k/6.-.5)*PI
		var t=sin(lat)
		var r=cos(lat)
		if i in [1,4]:
			r=pow(maxf(0.,r),.29)
			t=signf(t)*pow(absf(t),.58)
		for j in count:
			var a=TAU*j/count
			var dart=r*jagged[j]
			var p=Vector3(cos(a)*dart,t,sin(a)*dart)
			if i==4: p=Vector3(p.y,p.x,p.z)
			if i==2: p.y+=3.8*p.x*p.x-2.25*p.z*p.z+1.4*sin(a*3.+v)*r
			row.append(p*SIZE[i])
		rows.append(row)
	for k in 6:
		for j in count:
			for idx in [0,1,3,0,3,2]:
				var p=rows[k+idx%2][(j+floori(idx*.5))%count]
				var light=seed_r.randf_range(.75,1.17)
				st.set_color(Color(tint.r*light,tint.g*light,tint.b*light))
				st.add_vertex(p)
	st.generate_normals()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.91
	mat.emission_enabled=true
	mat.emission=Color(COLORS[i][v])
	mat.emission_energy_multiplier=.25
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority=5
	st.set_material(mat)
	cache[key]=st.commit()
	return cache[key]

func launch(parent,i,p,wait,big,show_ring):
	kind=i
	large=big
	ring=show_ring
	mesh=shape(i,randi()%3)
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	size_factor=randf_range(.77,1.19)
	if big: size_factor*=3.46
	scale=Vector3.ONE*size_factor
	age=-wait
	phase=randf()*TAU
	flight=randf_range(.19,.29)*(1.34 if large else 1.)
	soak=SOAK[i]*randf_range(.58,1.48)
	terminal=FALL[i]*randf_range(.78,1.21)*size_factor
	base=p.y
	initial_height=(1.7 if large else .39)*randf_range(.72,1.13)
	yaw=phase
	inertia=Vector3(cos(phase),0.,sin(phase))*randf_range(.22,.55)*size_factor
	position=p+Vector3.UP*initial_height
	visible=wait<=0.
	parent.add_child(self)
	return self

func ripple():
	var circle=MeshInstance3D.new()
	var band=TorusMesh.new()
	band.inner_radius=.055
	band.outer_radius=.061
	band.rings=28
	band.ring_segments=4
	circle.mesh=band
	var water=StandardMaterial3D.new()
	water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	water.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	water.albedo_color=Color(.76,1.,.94,.55)
	water.render_priority=6
	circle.material_override=water
	circle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(circle)
	circle.position=Vector3(position.x,base+.016*size_factor,position.z)
	circle.scale=Vector3.ONE*size_factor
	var tween=circle.create_tween()
	tween.tween_property(circle,"scale",Vector3(5.,.45,4.48)*size_factor,.57).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(water,"albedo_color:a",0.,.57)
	tween.tween_callback(circle.queue_free)

func step(dt,flow_time,pump,bed):
	age+=dt
	if age<0.: return false
	show()
	if rest>0.:
		rest+=dt
		transparency=smoothstep(1.8,3.1,rest)
		return rest>3.1
	# A wet particle stays edible on the substrate before fading out.
	if on_bed>0.:
		on_bed+=dt
		if on_bed>4.6: rest=.001
		return false
	var t=age-flight
	if t<0.:
		position.y=base+initial_height*(1.-pow(age/flight,2.))
		position+=inertia*dt
		rotation=Vector3(phase,t*6.,t*11.)
		return false
	if not landed:
		landed=true
		position.y=base
		if ring: ripple()
	var wave=sin(phase+4.4*t)
	var drift=sin(phase*.7+2.81*t)
	var soaked=smoothstep(soak,soak+.73,t)
	var flutter=[.39,.63,1.,.18,.32][kind]
	var zone=Vector2(16.36,10.23) if large else Vector2(3.99,1.33)
	var x=position.x/zone.x
	var z=position.z/zone.y
	var loop=Vector3(-z+.58*cos(flow_time*.61+z),0.,x+.47*sin(flow_time*.37+x))
	var current=loop*(.028+.092*pump)*size_factor
	current+=Vector3(wave,0.,drift)*(.018+.148*soaked*flutter)*size_factor
	inertia=inertia.lerp(current,1.-exp(-dt*3.7))
	position+=inertia*dt
	position.x=clampf(position.x,-zone.x,zone.x)
	position.z=clampf(position.z,-zone.y,zone.y)
	yaw+=dt*(.24*drift+flutter*(.19+.68*soaked))
	rotation=Vector3(.15*wave+soaked*flutter*drift,yaw,phase*exp(-t*13.)+.13*drift+flutter*soaked*(.81*wave+.4))
	if t<soak:
		position.y=base+size_factor*(.011*wave-.01-.036*sin(t*18.)*exp(-t*7.))
	else:
		speed_y=lerpf(speed_y,terminal*soaked*(1.+.45*wave*flutter),1.-exp(-dt*5.))
		position.y-=dt*speed_y
		if check<=age:
			floor_y=bed.call(position)
			check=age+.32
		if position.y<=floor_y:
			position.y=floor_y
			on_bed=.001
			rotation.x=0.
			rotation.z=0.
	# Fade uneaten crumbs so a very slow flake cannot lock tank controls.
	if on_bed<=0. and t> (25. if large else 20.): rest=.001
	return false
