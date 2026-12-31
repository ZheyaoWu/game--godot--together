extends RefCounted
const Art=preload("res://field_models.gd")
var host
var rng=RandomNumberGenerator.new()
var large
var depth
var terrace_mode=false
var linked=false
var detail
var water_mat
var lamps=[]
var leaf_count=0
var petal_count=0
var leaves=SurfaceTool.new()
var blooms=SurfaceTool.new()

func bank(t):
	var r=1.
	if large:
		r+=.13*sin(t*3.-.9)-.065*cos(t*5.+.37)+.045*sin(t*8.)-.23*exp(-pow(abs(tanh(4.*sin(t+1.26)))*1.2,2.))*maxf(0.,-sin(t))
		return Vector3(4.43*cos(t),0,2.67*sin(t))*r
	return Vector3(2.5*cos(t),0,1.6*sin(t))

func surface(st,mat):
	var m=MeshInstance3D.new()
	m.mesh=st.commit()
	m.material_override=mat
	host.add_child(m)
	return m

func triangle(st,a,b,c,n):
	for p in [a,b,c]:
		st.set_normal(n)
		st.add_vertex(p)

func basin():
	var deck=SurfaceTool.new()
	var water=SurfaceTool.new()
	var wall=SurfaceTool.new()
	for st in [deck,water,wall]: st.begin(Mesh.PRIMITIVE_TRIANGLES)
	water.set_normal(Vector3.UP)
	water.add_vertex(Vector3.ZERO)
	for ring in range(1,49):
		for i in 192:
			water.add_vertex(bank(TAU*i/192.)*(ring/48.))
			var a=1+(ring-1)*192+i
			var b=a+1 if i<191 else a-191
			if ring==1:
				for k in [0,a,b]: water.add_index(k)
			else:
				for k in [a-192,a,b,a-192,b,b-192]: water.add_index(k)
	for i in 192:
		var a=bank(TAU*i/192.)
		var b=bank(TAU*(i+1)/192.)
		var u=a.normalized()*15.
		var v=b.normalized()*15.
		if linked:
			u/=maxf(absf(u.x)/5.,absf(u.z)/3.5)
			v/=maxf(absf(v.x)/5.,absf(v.z)/3.5)
		elif terrace_mode:
			var edge=5.8 if large else 4.
			if u.z< -edge: u*=edge/-u.z
			if v.z< -edge: v*=edge/-v.z
		triangle(deck,a,u,v,Vector3.UP)
		triangle(deck,a,v,b,Vector3.UP)
		var drop=Vector3.DOWN*depth
		triangle(wall,a,b,b+drop,-a.normalized())
		triangle(wall,a,b+drop,a+drop,-a.normalized())
	var stone=StandardMaterial3D.new()
	stone.albedo_color=Color("29514d")
	stone.cull_mode=BaseMaterial3D.CULL_DISABLED
	surface(wall,stone)
	var wood=preload("res://floor_finish.gd").finish(surface(deck,null),.195,"a66c41")
	wood.position.y=-.025
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://garden_water.gdshader")
	water_mat=mat
	surface(water,mat).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func stone(p,size,c):
	var rock=Art.oval(host,p,size,c)
	rock.rotation=Vector3(rng.randf_range(-.22,.22),rng.randf_range(0.,TAU),rng.randf_range(-.18,.18))
	rock.material_override.roughness=.95
	return rock

func rim(rocks):
	# Step by distance along the bank so bends don't get a necklace of tiny boulders.
	var length=0.
	var arc=PackedFloat32Array([0.])
	for i in 192:
		length+=bank(TAU*i/192.).distance_to(bank(TAU*(i+1)/192.))
		arc.append(length)
	var spans=[]
	var total=0.
	while total<length:
		var span=rng.randf_range(.26,.63)
		spans.append(span)
		total+=span
	var offset=0.
	for span in spans:
		var mid=(offset+.5*span)*length/total
		offset+=span
		var i=arc.bsearch(mid)
		var t=TAU*(i-1+inverse_lerp(arc[i-1],arc[i],mid))/192.
		var a=bank(t)
		var axis=bank(t+.023)-bank(t-.023)
		var outward=Vector3(axis.z,0,-axis.x).normalized()
		var yaw=atan2(-axis.z,axis.x)+rng.randf_range(-.17,.17)
		var p=a+outward*rng.randf_range(-.016,.105)
		var height=rng.randf_range(.27,.49)+.15*span
		if sin(t)<-.38 and cos(t)<-.2: height+=.43*pow(sin(t*8.),2)
		if sin(t)>.52: height*=.73
		var tint=["545958","636361","646253","4b5451","716b5c"][rng.randi_range(0,4)]
		var size=Vector3(span*1.28,height,rng.randf_range(.38,.59))
		rocks.add(p+Vector3.DOWN*.072,size,yaw,tint)
		if rng.randf()<.37:
			rocks.add(p+outward*.217,Vector3(.28,.17,.207),yaw+.4,"50574c")
		if rng.randf()>.29 or (sin(t)>.4 and absf(cos(t))<.7): continue
		for j in 9:
			var blade=Art.oval(host,a+a.normalized()*.33+Vector3.UP*.14,Vector3(.06,rng.randf_range(.44,.98),.028),["5a823d","9ba944","3d653a"][j%3])
			blade.rotation=Vector3(rng.randf_range(-.68,.68),t,rng.randf_range(-1.,1.))

func pad(p,r,angle):
	var start=leaf_count
	leaf_count+=41*5
	var hue=rng.randf()
	for i in 41:
		var t=.14+i*(TAU-.28)/40.
		var edge=r*(.97+.028*sin(5.*t)+.016*cos(t*11.))
		for j in 5:
			var f=j/4.
			var d=Vector3(cos(t+angle),0,sin(t+angle))
			var lift=r*(.12+.067*cos(t*4.)+.027*sin(11.*t))*f*f*f
			leaves.set_color(Color(hue,1,1))
			leaves.set_normal((Vector3.UP-d*lift*10.).normalized())
			leaves.set_uv(Vector2(.5,.5)+Vector2(cos(t),sin(t))*.5*f)
			leaves.add_vertex(p+d*edge*f+Vector3.UP*lift)
			if i and j:
				var k=start+i*5+j
				for id in [k-6,k-5,k,k-6,k,k-1]: leaves.add_index(id)

func lotus(p,r):
	Art.bar(host,p-Vector3.UP*.23,p,.009,"728239")
	for layer in 3:
		var count=11-layer*2
		for i in count:
			var a=i*TAU/count+layer*.48
			var d=Vector3(cos(a),0,sin(a))
			var cross=Vector3(-d.z,0,d.x)
			var start=petal_count
			petal_count+=8*5
			for j in 8:
				var t=j/7.
				for h in 5:
					var u=h*.5-1.
					var point=p+r*(d*(.07+t*(.95-.29*layer))+cross*u*.29*pow(maxf(.0,sin(PI*t)),.66)+Vector3.UP*(t*t*(.28+layer*.26)+u*u*.083*sin(t*PI)+.1*t))
					var tint=Color("fff5d7").lerp(Color("ef5786"),clampf(t*t*.95+absf(u)*.11,0.,1.))
					blooms.set_color(tint)
					blooms.set_normal((Vector3.UP-d*(layer*.42+t)-cross*u*.54).normalized())
					blooms.add_vertex(point)
					if j and h:
						var k=start+j*5+h
						for id in [k-6,k-5,k,k-6,k,k-1]: blooms.add_index(id)
	Art.oval(host,p+Vector3.UP*r*.36,Vector3(.4,.44,.4)*r,"ffc247")
	for i in 9:
		var a=i*TAU/9.
		Art.oval(host,p+r*Vector3(.21*cos(a),.49,.21*sin(a)),Vector3(.077,.2,.077)*r,"ffe67c")

func plant():
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	blooms.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in ([-2.95,-2.45,-1.14,-.42,.48,2.36] if large else [-2.85,-1.85,-.42,.36,2.54]):
		var c=bank(t)*(.794 if large else .735)
		for j in (rng.randi_range(5,10) if large else 4):
			var a=j*2.4+t
			var pos=c+Vector3(cos(a),0,sin(a))*.19*sqrt(j)
			pos.y=.014+.004*j
			pad(pos,rng.randf_range(.125,.21),a)
		lotus(c+Vector3.UP*.108,.195 if large else .15)
		if large and t<0.: lotus(c+Vector3(.24,.2,-.19),.12)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://lily.gdshader")
	surface(leaves,mat)
	var pink=StandardMaterial3D.new()
	pink.cull_mode=BaseMaterial3D.CULL_DISABLED
	pink.vertex_color_use_as_albedo=true
	pink.vertex_color_is_srgb=true
	surface(blooms,pink)

func block(p,size,color):
	var m=Art.shape(host,BoxMesh.new(),p,size,color)
	m.material_override.roughness=.8
	return m

func sunlight(day):
	for lamp in lamps:
		lamp.visible=day<.92
		lamp.light_energy=(1.-day)*.93*(23.12 if linked else 1.)
	water_mat.set_shader_parameter("day",day)

func lantern(p):
	var glow=OmniLight3D.new()
	glow.light_color=Color("ffb468")
	glow.position=p+Vector3.UP*.52
	glow.omni_range=1.85*(6.8 if linked else 1.)
	host.add_child(glow)
	lamps.append(glow)
	block(p+Vector3.UP*.16,Vector3(.17,.41,.17),"553c2f")
	block(p+Vector3.UP*.37,Vector3(.34,.06,.34),"432e2a")
	var light=block(p+Vector3.UP*.51,Vector3(.22,.26,.22),"ffbd5b")
	light.material_override.emission_enabled=true
	light.material_override.emission=Color("ffb13d")*2.
	for a in [-.11,.11]:
		for b in [-.11,.11]:
			block(p+Vector3(a,.51,b),Vector3(.023,.27,.023),"532f20")
	for y in [.404,.457,.551,.614]:
		block(p+Vector3.UP*y,Vector3(.235,.016,.235),"61432f")
	for side in [-1,1]:
		for i in [-1,0,1]:
			block(p+Vector3(i*.052,.51,side*.114),Vector3(.008,.233,.009),"704532")
	var cap=Art.bar(host,p+Vector3.UP*.64,p+Vector3.UP*.81,.3,"343b3a",.05)
	cap.material_override.roughness=.86
	Art.oval(host,p+Vector3.UP*.82,Vector3.ONE*.09,"bc7e3a")

func court():
	var z=-4.75 if large else -3.55
	for side in [-1,1]:
		block(Vector3(side*5.,1.08,z),Vector3(8.,2.29,.19),"ede5ca")
		block(Vector3(side*8.,1.,1.),Vector3(.23,2.03,14.),"e3dcc6")
		for x in [2.4,5.2]:
			var base=Vector3(side*x,1.18,z+.108)
			block(base,Vector3(1.45,1.27,.06),"383936")
			for j in range(-3,4):
				block(base+Vector3(j*.21,0,.05),Vector3(.034,1.23,.04),"a67449")
				block(base+Vector3(0,j*.2,.05),Vector3(1.43,.035,.04),"a67449")
		for angle in [-.49,.49]:
			block(Vector3(side*5.,2.33,z+angle*.41),Vector3(8.36,.112,.55),"404649").rotation.x=angle
		for t in [-.62,.62]:
			var q=bank(t if side>0 else PI-t)
			lantern(q+q.normalized()*.66)
	# Round moon gate with a continuous plaster infill outside the opening.
	for i in 56:
		var x=(i+.5)/28.-1.
		var h=sqrt(1.-x*x)
		for side in [-1,1]:
			block(Vector3(x,1.08+side*(1.11+h)*.5,z),Vector3(.036,1.11-h,.19),"ede5ca")
	for j in 56:
		var a=TAU*j/56.
		block(Vector3(cos(a),1.08+sin(a),z+.04),Vector3(.13,.113,.28),"4e504a").rotation.z=a
	block(Vector3(0,2.26,z),Vector3(2.3,.15,.71),"363b40")
	for i in 22:
		var a=TAU*i/22.
		var p=Vector3(9.*cos(a),-.12,(10. if sin(a)>.1 else 6.)*sin(a))
		Art.bar(host,p,p+Vector3.UP*3.,.18,"583d31",.08)
		for j in 5:
			var q=p+Vector3(rng.randf_range(-.8,.8),rng.randf_range(2.,4.2),rng.randf_range(-.8,.8))
			stone(q,Vector3(2.38,1.81,2.1),["71884c","537552","385e49","b7af5d","cf7044"][i%5])
		if absf(p.x)>1.7 or p.z>0.: stone(p*1.04,Vector3(1.6,2.1,1.6),"527451")
	for side in [-1,1]:
		var base=Vector3(side*(5.38 if large else 3.41),0,-1.65)
		detail.maple(base,1.18 if large else .96,side<0)
		for k in 4:
			var origin=base+Vector3(.33*cos(k*1.58),0,.37*sin(k*1.58))
			detail.rosette(origin,.51)
	# Slender tile ends and a ridge line along the garden wall.
	block(Vector3(0,2.48,z),Vector3(17.91,.091,.16),"3c4148")
	for j in range(-37,38):
		var x=j*.23
		Art.bar(host,Vector3(x,2.51,z),Vector3(x,2.23,z+.49),.054,"556067")
		if j%4==0:
			block(Vector3(x,2.14,z+.17),Vector3(.085,.12,.45),"764735")
	for side in [-1,1]:
		block(Vector3(4.53*side,.22,z+.125),Vector3(7.05,.31,.11),"757467")
		for j in 3:
			block(Vector3((1.13+j*2.95)*side,1.23,z+.1),Vector3(.106,2.09,.114),"844c32")


func bamboo(z):
	# Two small bamboo beds beneath the lattice windows.
	for side in [-1,1]:
		var base=Vector3(side*3.43,0,z+.53)
		block(base,Vector3(1.92,.26,.68),"474946")
		block(base+Vector3.UP*.135,Vector3(1.83,.05,.61),"5d7338")
		for i in 9:
			var p=base+Vector3(rng.randf_range(-.79,.79),.14,rng.randf_range(-.22,.22))
			var top=p+Vector3(rng.randf_range(-.29,.29),rng.randf_range(1.43,2.86),.09)
			Art.bar(host,p,top,.033,"68702d",.018)
			for j in range(3,8):
				var node=p.lerp(top,j/7.)
				Art.bar(host,node,node+Vector3.UP*.024,.032,"a8ae56")
				var d=1 if (i+j)%2 else -1
				var blade=Art.oval(host,node+Vector3(.14*d,.013,.05),Vector3(.073,.45,.054),["617c30","96a739","74893a"][j%3])
				blade.rotation.z=d*rng.randf_range(.95,2.44)
	for i in 4:
		var p=Vector3(.2*sin(i*1.9),.007,z-.6+i*.48)
		var slab=Art.oval(host,p,Vector3(.87,.094,.5),"98917d")
		slab.rotation.y=.14*cos(i*2.)
		slab.material_override.roughness=.95

func terrace(theme):
	var edge=5.8 if large else 4.
	var rail=["","344851","e3d2a7","8b603b"][theme]
	for j in range(-8,9):
		block(Vector3(j,.45,-edge),Vector3(.054,.96,.05),rail)
		if theme==2 and j<8:
			for k in 4: block(Vector3(j+.2*(k+1),.44,-edge),Vector3(.021,.88,.021),"77614c")
	for y in [.12,.93]: block(Vector3(0,y,-edge),Vector3(16.1,.055,.072),rail)
	for side in [-1,1]:
		for j in 2:
			var box_pos=Vector3(side*(2.47+j*1.61),.63,-edge+.18)
			block(box_pos,Vector3(1.42,.24,.4),rail)
			for dx in [-.51,.51]:
				block(box_pos+Vector3(dx,-.316,0.),Vector3(.082,.64,.11),rail)
			block(box_pos+Vector3.UP*.08,Vector3(1.48,.052,.43),"d2ad75")
			detail.bed(box_pos+Vector3.UP*.13,Vector2(1.37,.36),theme)
		block(Vector3(side*7.6,.52,1.),Vector3(.36,1.,15.),rail)
		for j in 5:
			var p=Vector3(side*(5.9+.6*sin(j*1.6)),0,-edge+.55+j*2.)
			block(p+Vector3.UP*.27,Vector3(1.1,.55,1.54),["","65777d","d7855d","996338"][theme])
			block(p+Vector3.UP*.55,Vector3(1.23,.1,1.62),rail)
			detail.bed(p+Vector3.UP*.6,Vector2(1.1,1.54),theme)
			if theme==3:
				for n in 4:
					var q=p+Vector3(.52*sin(n),rng.randf_range(2.6,4.4),.48*cos(n))
					Art.bar(host,p,q,.06,"665436",.03)
					for a in 7: stone(q+Vector3(.46*sin(a),-.12*a,.55*cos(a)),Vector3(1.03,.78,1.),["678949","496937","8bad5b"][a%3])
		for j in 2:
			lantern(Vector3(side*(4.25 if large else 3.25),0.,(-1.+j*2)*edge*.71))
	block(Vector3(0,1.6,7.),Vector3(16,3.2,.2),"e4d4ae")
	for j in range(-4,5):
		block(Vector3(j*1.6,1.47,6.87),Vector3(1.49,2.78,.06),"346069")
		block(Vector3(j*1.6,1.47,6.81),Vector3(.048,2.78,.07),rail)
	block(Vector3(0,3.08,6.41),Vector3(16,.19,1.87),rail)

func build(parent,big,theme=0):
	terrace_mode=theme!=0
	host=parent
	rng.seed=4810
	large=big
	depth=2.2 if large else .8
	detail=preload("res://garden_detail.gd").new(host)
	basin()
	var rocks=preload("res://stone_batch.gd").new()
	rim(rocks)
	if linked: await host.get_tree().process_frame
	plant()
	detail.shoal(self,rocks)
	var stone=MeshInstance3D.new()
	stone.mesh=rocks.build()
	stone.material_override=ShaderMaterial.new()
	stone.material_override.shader=preload("res://court_stone.gdshader")
	host.add_child(stone)
	detail.spout(self)
	if linked:
		await host.get_tree().process_frame
		if theme in [0,3]: detail.orchard(self,theme)
		await host.get_tree().process_frame
		for j in 6:
			detail.bed(Vector3(-4.43,.48,-2.76+j*1.09),Vector2(.85,1.02),theme)
		for side in [-1,1]: detail.maple(Vector3(-4.11,0,side*2.86),.92,side<0 and theme!=3)
	elif theme!=0:
		terrace(theme)
	else:
		court()
		bamboo(-4.75 if large else -3.55)
	detail.finish()
