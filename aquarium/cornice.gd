extends RefCounted

# Sweep a stepped plaster section around a continuous rounded rectangle.
# Each stop is (inset, drop, finish). Alpha separates the lit field from its frame.
var salon
var st=SurfaceTool.new()
var half_span
var curve
var tint
var gold
var dark

func dress(s,center,width,depth,main=false):
	salon=s
	half_span=Vector2(width,depth)*.5
	curve=[3.1,3.85,5.7,2.51,3.2,4.,8.1][s.index]
	dark=s.index==3
	tint=Color(["e0ccaf","f7e7d1","d5d4be","948476","af8761","6f4836","e5d3b8"][s.index])
	gold=Color(s.palette[4])
	var shadow=tint.darkened(.36)
	var line=Color("fff1bd")
	var field=Color(1.,1.,1.,1.)
	var section=[
		[-.01,.13,shadow],[.29,.17,tint],[.33,.22,shadow],[.43,.22,tint],
		[.47,.36,shadow],[.53,.405,tint],[.63,.405,tint],[.69,.47,shadow],
		[.79,.53,tint],[1.68,.53,tint],[1.73,.49,shadow],[1.75,.48,gold],
		[1.81,.48,gold],[1.83,.52,tint],[1.94,.52,tint],[1.98,.48,shadow],
		[1.98,.29,Color("ffca76")],[2.01,.28,line],[2.09,.28,line],
		[2.09,.02,Color("ffde9a")],[2.19,.02,Color("ffde9a")]]
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in section.size()-1:
		band(section[j],section[j+1])
	var inner=outline(2.19,.02)
	for i in (0 if main and s.index in [2,4] else inner.size()):
		for pt in [Vector3.DOWN*.02,inner[i-1],inner[i]]:
			st.set_color(field)
			st.add_vertex(pt)
	var face=MeshInstance3D.new()
	face.mesh=st.commit()
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.position=center
	s.zone.add_child(face)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://cove.gdshader")
	mat.set_shader_parameter("half_span",half_span)
	mat.set_shader_parameter("corner",curve)
	mat.set_shader_parameter("bronze",dark)
	mat.set_shader_parameter("plaster",tint.darkened(.25) if dark else tint)
	face.material_override=mat
	for axis in 2:
		var along=Vector3.RIGHT if axis==0 else Vector3.BACK
		var across=Vector3.BACK if axis==0 else Vector3.RIGHT
		var run=half_span[axis]-curve
		var n=maxi(2,ceili(run*.26))
		for signum in [-1.,1.]:
			var edge=center+across*(half_span[1-axis]-1.22)*signum
			for j in n:
				var p=edge+along*run*(2.*(j+.5)/n-1.)-Vector3.UP*.535
				spot(p)
				if s.index==1:
					for k in [-1.,1.]:
						s.piece(1,p+along*k*.48,Vector3(.16,.08,.16),gold,Vector3.ZERO,2)
	# Plaster water lily with a fluted brass calyx.
	var size=minf(half_span.x,half_span.y)
	if not main and s.index==1: rosette(center,minf(4.9,size*.228)*(1.22 if s.index==1 else 1.))

func spot(p):
	for layer in 3:
		var r=[.47,.385,.23][layer]
		salon.piece(2,p-Vector3.UP*layer*.032,Vector3(r,.043,r),[gold,"362a23","fff9d9"][layer],Vector3.ZERO,true)

func outline(inset,drop):
	var path=PackedVector3Array()
	for side in 4:
		var c=Vector2(1 if side in [0,3] else -1,1 if side<2 else -1)*(half_span-Vector2.ONE*curve)
		for j in 21:
			var angle=(side+j*.05)*PI*.5
			var q=c+Vector2.from_angle(angle)*(curve-inset)
			path.append(Vector3(q.x,-drop,q.y))
	return path

func band(a,b):
	var outer=outline(a[0],a[1])
	var inner=outline(b[0],b[1])
	for i in inner.size():
		for j in [0,1,2,2,1,3]:
			var c=(a[2] if j<2 else b[2]).srgb_to_linear()
			c.a=0.
			st.set_color(c)
			st.add_vertex((outer if j<2 else inner)[i-(j%2)])

func rosette(c,r):
	var span=minf(4.32,r*.92)
	preload("res://luminaire.gd").new().chandelier(salon.zone,c,span,[9,12,9,9][salon.index])
	r*=.48
	var count=[16,24,12,16][salon.index]
	var porcelain=tint.lightened(.1)
	for j in 5:
		var radius=r*[2.02,1.96,1.88,1.83,1.72][j]
		salon.piece(3,c-Vector3.UP*(.038+.025*j),Vector3(radius,.075,radius),[tint.darkened(.25),porcelain,gold,porcelain,tint.darkened(.16)][j],Vector3.ZERO,2)
	for i in count:
		var a=TAU*i/count
		var axis=Vector3(cos(a),0,sin(a))
		var p=c+axis*r*.49-Vector3.UP*.186
		var w=r*2.24/count
		for side in [-1.,1.]:
			var offset=axis.cross(Vector3.UP)*w*side*.39
			salon.piece(3,p+offset,Vector3(.69*r,.172,w*1.29),porcelain if side>0 else tint,Vector3(0,-a+side*.105,.031),2)
		salon.piece(1,p-Vector3.UP*.085,Vector3(.46*r,.037,w*.23),gold,Vector3(0,-a,.031),2)
		if salon.index==1:
			salon.piece(1,c+axis*r*1.06-Vector3.UP*.05,Vector3.ONE*.15,gold,Vector3.ZERO,true)
	var bulb=OmniLight3D.new()
	salon.zone.add_child(bulb)
	bulb.position=c-Vector3.UP*(span*.63+.88)
	bulb.light_color=Color("ffdda2")
	bulb.omni_range=23.
	bulb.omni_attenuation=.79
	bulb.light_energy=4.65
