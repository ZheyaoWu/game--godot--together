extends Node3D
const TYPES=["老树根","溪石","水榕","苦草","铁皇冠","红草","枝桠"]
const SAND=1.74
const WATER=26.56
const SEED=14527
const RIVER=[
	[0,-9.,-2.6,1.,0.],[6,11.,-4.,.88,165.],
	[1,-13.,2.,1.21,62.],[1,-8.,2.,.91,-14.],[1,12.,1.,1.13,34.],
	[1,8.,-5.,.85,72.],[1,5.,-6.6,.58,17.],[1,-3.,-4.,.72,47.],
	[2,-11.,4.6,.96,0.],[2,-5.,2.,.78,18.],[2,10.,3.2,1.06,19.],
	[3,-12.,-6.,1.,2.],[3,13.,-6.,1.12,3.],[3,-4.,-7.,.63,21.],
	[4,6.,-4.,.83,18.],[4,13.,3.5,.85,65.],[4,-13.,-1.,1.26,63.],
	[5,-7.,-6.1,1.14,27.],[5,10.,-2.6,.73,47.],[2,-14.1,-6.,.8,155.],
	[3,1.,-8.,.91,-23.],[4,-7.,5.,.76,66.],[2,.8,-3.,.71,93.],
	[1,2.,-4.,.81,18.],[2,5.,-3.,.83,-19.],[4,12.2,6.,.66,21.]]
var mats=[]
var noise_map=NoiseTexture2D.new()
var volume
var canopy=Node3D.new()
var wash
var water_top
var garden=Node3D.new()
var forms={}
var rng=RandomNumberGenerator.new()
var vertices=0

func box(parent,pos,dims,hue,lit=false):
	var node=MeshInstance3D.new()
	var mesh=BoxMesh.new()
	mesh.size=dims
	node.mesh=mesh
	node.position=pos
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(hue)
	mat.roughness=.32
	if lit:
		mat.emission_enabled=true
		mat.emission=Color(hue)
		mat.emission_energy_multiplier=1.56
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func scaffold():
	add_child(garden)
	add_child(canopy)
	var noise=FastNoiseLite.new()
	noise.seed=SEED
	noise.frequency=.023
	noise.fractal_octaves=5
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_map.noise=noise
	noise_map.seamless=true
	for i in 4:
		var m=ShaderMaterial.new()
		m.shader=preload("res://river_bed.gdshader")
		m.set_shader_parameter("field",noise_map)
		m.set_shader_parameter("center",global_position)
		m.set_shader_parameter("kind",i)
		mats.append(m)
	wash=MeshInstance3D.new()
	var pool=PlaneMesh.new()
	pool.size=Vector2(52.,40.)
	wash.mesh=pool
	wash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wash.position.y=.025
	wash.material_override=ShaderMaterial.new()
	wash.material_override.shader=preload("res://river_wash.gdshader")
	wash.material_override.set_shader_parameter("field",noise_map)
	add_child(wash)
	# Stepped stone toe, recessed light slot and black compression frame.
	for row in [[.18,35.,.36,23.,"252220"],[.42,34.46,.18,22.46,"ffcd84"],[.78,35.32,.61,23.32,"25231f"],[1.087,35.34,.044,23.34,"b99865"],[1.13,34.74,.17,22.74,"191e20"],[1.26,34.34,.14,22.34,"9bb9ac"]]:
		box(self,Vector3.UP*row[0],Vector3(row[1],row[2],row[3]),row[4],row[0]==.42)
	var sand=box(self,Vector3.UP*1.47,Vector3(33.98,.54,21.98),"dad2be")
	sand.material_override=mats[0]
	for side in [-1.,1.]:
		for z in [-1.,1.]:
			box(self,Vector3(side*17.,14.02,z*11.),Vector3(.095,25.62,.095),"234749")
			box(self,Vector3(side*17.048,14.02,z*11.049),Vector3(.031,25.62,.031),"95d8ce",true)
		box(self,Vector3(side*17.,26.997,0),Vector3(.149,.065,22.14),"ffe8b2",true)
		box(self,Vector3(0,26.997,side*11.),Vector3(34.,.065,.149),"ffe8b2",true)
		box(self,Vector3(side*17.,26.85,0),Vector3(.13,.21,22.14),"294343")
		box(self,Vector3(0,26.85,side*11.),Vector3(34.,.21,.13),"294343")
		var ceiling=11.+get_parent().taller-position.y
		box(canopy,Vector3(0.,ceiling-.46,side*7.),Vector3(35.,.86,1.05),"553a2a")
		for x in [-14.,14.]:
			box(canopy,Vector3(x,(30.3+ceiling)*.5,side*7.),Vector3(.087,ceiling-30.3,.087),"231a18")
	for z in [-7.,0.,7.]:
		box(canopy,Vector3(0,29.8,z),Vector3(31.,.67,1.3),"302722")
		box(canopy,Vector3(0,29.44,z),Vector3(30.4,.11,.97),"dcffff",true)
	for x in [-14.,14.]:
		box(canopy,Vector3(x,30.26,0),Vector3(.4,.32,16.),"302722")
	# Three suspended bars leave the surface visible from the landing.
	volume=box(self,Vector3.UP*13.91,Vector3(34.,25.3,22.),"ffffff")
	water_top=MeshInstance3D.new()
	var mesh=PlaneMesh.new()
	mesh.size=Vector2(34.,22.)
	mesh.subdivide_width=128
	mesh.subdivide_depth=84
	water_top.mesh=mesh
	water_top.position.y=WATER
	water_top.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water_top)
	for part in [volume,water_top]:
		var m=ShaderMaterial.new()
		m.shader=preload("res://river_water.gdshader")
		m.set_shader_parameter("field",noise_map)
		m.set_shader_parameter("ripple",part==water_top)
		m.render_priority=3 if part==volume else 4
		part.material_override=m
	# A second, inverted face catches light when looking up through the tank.
	var underside=water_top.duplicate()
	underside.rotation.x=PI
	water_top.add_child(underside)
	underside.position=Vector3.ZERO
	gravel()
	for k in TYPES.size():
		rng.seed=SEED+37*k
		forms[k]=make_form(k)
	forms[7]=epiphytes(true)
	forms[8]=epiphytes(false)

func gravel():
	# Batch the river bed into two draws. Leave the winding central channel bare.
	rng.seed=SEED
	for big in [false,true]:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		var pebble=SphereMesh.new()
		pebble.radial_segments=12 if big else 7
		pebble.rings=6 if big else 3
		mm.mesh=pebble
		mm.instance_count=210 if big else 2300
		for j in mm.instance_count:
			var x=rng.randf_range(-15.55,15.55)
			var z=rng.randf_range(-9.84,9.84)
			var side=smoothstep(1.,10.,absf(x+sin(z*.34)*3.))
			var w=rng.randf_range(.66,1.96)*(.18+side*.89) if big else rng.randf_range(.052,.48)*(.46+.63*side)
			var orient=Basis(Vector3.UP,rng.randf_range(-PI,PI))*Basis(Vector3.RIGHT,rng.randf_range(-.28,.28))
			var scale_v=Vector3(w,w*rng.randf_range(.39,.84),w*rng.randf_range(.64,.97))
			mm.set_instance_transform(j,Transform3D(orient.scaled_local(scale_v),Vector3(x,SAND+w*.065,z)))
			mm.set_instance_color(j,Color(["746e5d","a39883","e2d2b6","7c7664","383e36","a89b84","44463e","cabda2"][rng.randi()%8]).srgb_to_linear())
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=mats[1]
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

func surface():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func quad(st,index,stride):
	for k in [0,1,stride,stride,1,stride+1]: st.add_index(index+k)

func twig(st,a,b,c,d,width,thin):
	var start=vertices
	var forward=(b-a).normalized()
	var side=forward.cross(Vector3.FORWARD if absf(forward.z)<.87 else Vector3.RIGHT).normalized()
	var steps=38 if width>.46 else 16
	var sides=28 if width>.46 else 9
	vertices+=(steps+1)*(sides+1)
	var angle=rng.randf()*TAU
	for j in steps+1:
		var t=float(j)/steps
		var center=a.bezier_interpolate(b,c,d,t)
		forward=a.bezier_derivative(b,c,d,t).normalized()
		side=(side-forward*side.dot(forward)).normalized()
		var around=forward.cross(side)
		for k in sides+1:
			var u=float(k)/sides
			var r=u*TAU+angle+1.08*t
			var flutes=.117*sin(5.*r+t*4.)+.127*cos(3.*r-t*1.7)+.052*cos(9.*r+1.6*t)
			var radius=lerpf(width,thin,pow(t,.73))*(1.+flutes+.063*sin(t*PI*5.1))
			st.set_color(Color("71462a").srgb_to_linear().darkened(.23+.12*cos(4.*u*TAU)))
			st.set_uv(Vector2(u,t))
			st.add_vertex(center+radius*(side*cos(r)+around*sin(r)))
			if j<steps and k<sides: quad(st,start+j*(sides+1)+k,sides+1)

func tree(st,old):
	var trunk=Vector3(1.,5.,0.)
	if old:
		twig(st,Vector3(0,-.41,0),Vector3(3.,9.,-1.),Vector3(-3.,16.,-.8),Vector3(2.,23.3,0),3.2,.37)
		twig(st,Vector3(.7,3.,0),Vector3(-1.,12.,3.),Vector3(3.,12.,1.),Vector3(7.,18.,0.),1.34,.13)
	for i in 12:
		var angle=i*2.4
		var unit=Vector3(sin(angle),0,cos(angle))
		var dest=unit*rng.randf_range(3.4,6.6)
		twig(st,trunk+Vector3.UP*rng.randf_range(-2.,2.6),unit*1.4+Vector3.UP*1.3,dest*.56+Vector3.UP*1.1,dest-Vector3.UP*.35,rng.randf_range(.62,1.33),.13)
	for i in (13 if old else 7):
		var high=old and i>=7
		var root=Vector3(.55,rng.randf_range(11.,18.) if high else rng.randf_range(1.,5.),0.)
		var end=Vector3(rng.randf_range(5.,12.) if i%4!=0 else -5.3,rng.randf_range(5.,20.) if old else rng.randf_range(4.,13.),rng.randf_range(-4.6,4.6))
		var bend=Vector3(.14,3.7,-.5)
		var b=root.lerp(end,.24)+bend
		var c=root.lerp(end,.71)-bend*.64
		twig(st,root,b,c,end,rng.randf_range(.35,.89),.034)
		for j in 5:
			var at=root.bezier_interpolate(b,c,end,.38+j*.11)
			var tip=at+Vector3(rng.randf_range(-1.,2.6),rng.randf_range(-3.9,3.8),rng.randf_range(-1.64,1.64))
			twig(st,at,at.lerp(end,.31),tip+Vector3.UP*.7,tip,.19-j*.022,.009)

func plant(st,k,anchor=Vector3.ZERO,factor=1.,tuft=false):
	var strap=k==3
	var broad=k==2
	var reds=k==5
	for i in (19 if tuft else 66 if strap else 46):
		var theta=i*2.4
		var unit=Vector3(cos(theta),0,sin(theta))
		var origin=unit*rng.randf_range(.02,1.35)-Vector3.UP*.23
		var cross=unit.cross(Vector3.UP)
		var h=rng.randf_range(.43,1.)*[0.,0.,3.64,12.4,5.61,6.83][k]
		var w=[0.,0.,.57,.131,.207,.283][k]*rng.randf_range(.57,1.13)
		var arc=unit*rng.randf_range(.74,2.74)
		var hue=Color(["344b17","577a29","668522","99b443","315c25"][rng.randi()%5] if not reds else ["992d19","ba6238","7d3121"][rng.randi()%3]).srgb_to_linear()
		var start=vertices
		vertices+=65
		for j in 13:
			var t=j/12.
			var center=origin+Vector3.UP*h*(t-(.057 if strap else .32)*t*t*t)+arc*t*t
			center+=cross*(sin(5.*t+theta)*t*.27)
			var blade=w*maxf(.012,pow(maxf(.0,sin(PI*t)),.64) if not strap else 1.-.97*pow(t,6))
			for m in 5:
				var u=(m-2)*.5
				st.set_uv(Vector2(m*.25,t))
				st.set_color(hue)
				st.add_vertex(anchor+factor*(center+blade*(cross*u+unit*(u*.48*sin(4.*t+theta)+absf(u)*.28))))
				if j<12 and m<4: quad(st,start+j*5+m,5)

func stone(st):
	for j in 15:
		var angle=(j/14.-.5)*PI
		for i in 25:
			var r=i/24.*TAU
			var p=Vector3(2.78*cos(r)*cos(angle),2.15*sin(angle),2.24*sin(r)*cos(angle))
			var f=.92+.11*cos(2.1*p.x+p.y)+.057*sin(2.*p.z-p.y)+.033*sin(p.x*6.+p.z)
			st.set_color(Color("827867").srgb_to_linear().darkened(.31-.18*sin(p.y)))
			st.set_uv(Vector2(i/24.,j/14.))
			st.add_vertex(p*f+Vector3.UP*.53)
			if i<24 and j<14: quad(st,j*25+i,25)

func epiphytes(old):
	vertices=0
	var st=surface()
	# Anchored moss cushions and miniature shoots travel with the wood.
	var clumps=[Vector3(.38,2.16,1.45),Vector3(-.42,5.41,1.24),Vector3(1.1,3.48,-.92)]
	if old: clumps.append_array([Vector3(.52,9.31,1.37),Vector3(-.41,13.09,-.32),Vector3(.21,13.16,.88),Vector3(1.85,6.35,.36)])
	if old:
		clumps.append_array([Vector3(2.02,8.85,1.37),Vector3(3.21,13.1,1.02),Vector3(-.12,17.65,-.31)])
	for center in clumps:
		for j in 7:
			var a=j*2.4
			var origin=center+Vector3(.53*cos(a),rng.randf_range(-.29,.32),.49*sin(a))
			plant(st,2,origin,rng.randf_range(.108,.186),true)
		plant(st,2,center,.39,true)
		plant(st,4,center,.44,true)
	st.generate_normals()
	return st.commit()

func make_form(k):
	vertices=0
	var st=surface()
	match k:
		0,6: tree(st,k==0)
		1: stone(st)
		_: plant(st,k)
	st.generate_normals()
	return st.commit()
