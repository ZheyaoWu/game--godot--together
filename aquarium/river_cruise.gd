extends Node3D

# Local axes are bow (+X), up (+Y), starboard (+Z).
const PERIOD=240.
const WATER=-43.2
var st=SurfaceTool.new()

func quad(a,b,c,d,tint):
	st.set_color(Color(tint).srgb_to_linear())
	st.set_normal((b-a).cross(d-a).normalized())
	for p in [a,b,c,a,c,d]: st.add_vertex(p)

# Loft a deck around paired half-beams, tapering the stem and curving the transom.
func deck(x,y,length,width,height,tint,flare=1.):
	var profile=[[-.5,.64],[-.477,.91],[-.41,1.],[.24,1.],[.37,.87],[.452,.53],[.5,.012]]
	var axis=Vector3(x,y,0)
	var last
	for section in profile:
		var bottom=axis+Vector3.RIGHT*section[0]*length*flare
		var top=axis+Vector3.RIGHT*section[0]*length+Vector3.UP*height
		var edge=Vector3.BACK*width*.5*section[1]
		var ring=[bottom-edge*flare,top-edge,top+edge,bottom+edge*flare]
		if last:
			for i in 4:
				var j=(i+1)%4
				quad(last[i],ring[i],ring[j],last[j],tint)
		else:
			quad(ring[3],ring[2],ring[1],ring[0],tint)
		last=ring
	quad(last[0],last[1],last[2],last[3],tint)

func build(city):
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	deck(0,-.64,38.,7.7,1.86,"143959",.87)
	deck(0,.29,37.5,7.64,.21,"00dcff")
	deck(0,1.12,38.,7.89,.32,"ebe7d2")
	var rails=[]
	for j in 2:
		var y=1.44+j*1.93
		var length=31.-6.*j
		deck(-.9,y,length,6.38,1.75,"13324b")
		deck(-.9,y+1.63,length+1.9,6.96,.3,"e4ebfc")
		deck(-.9,y+1.68,length+2.,7.1,.15,"38dcff" if j==0 else "fb57bc")
		for side in [-1,1]:
			for i in (13-j*3):
				var x=-length*.414+i*1.74
				city.piece(rails,Vector3(x,y+.89,side*3.201),Vector3(1.47,1.15,.044),Color("ffe3a1" if i%4 else "ffad65").srgb_to_linear())
			for i in 17:
				var x=-length*.44+i*length*.047
				city.piece(rails,Vector3(x,y+.28,side*3.49),Vector3(.065,.64,.065),Color("b9dcff").srgb_to_linear())
			city.piece(rails,Vector3(-length*.064,y+.62,side*3.49),Vector3(length*.76,.072,.072),Color("ffdc92").srgb_to_linear())
	for i in 4:
		city.piece(rails,Vector3(i*4.-8.,5.37,0),Vector3(3.41,.16,4.15),Color("237699").srgb_to_linear())
	deck(7.,5.34,4.2,4.,.48,"19385a")
	deck(7.,5.82,4.6,4.1,.14,"f3e3b7")
	for side in [-1,1]:
		for j in 5:
			var x=10.4+j*1.48
			var z=side*(3.1-.14*j)
			city.piece(rails,Vector3(x,1.83,z),Vector3(.078,.73,.078),Color("c19864").srgb_to_linear())
			city.beam(rails,Vector3(x,2.19,z),Vector3(x+1.48,2.19,z-.14*side),.092,Color("ffda81").srgb_to_linear())
		city.piece(rails,Vector3(8.,5.61,side*2.04),Vector3(1.38,.24,.048),Color("abe9fa").srgb_to_linear())
		for i in 9:
			var x=-13.+i*2.67
			city.piece(rails,Vector3(x,.8,side*3.84),Vector3(.55,.27,.09),Color("ffca72").srgb_to_linear())
	city.piece(rails,Vector3(-13.,5.41,0),Vector3(2.56,.32,2.16),Color("123454").srgb_to_linear())
	var mat=city.material(preload("res://ferry.gdshader"))
	var hull=city.shape(self,st.commit(),Vector3.ZERO,Vector3.ONE,mat)
	hull.name="Promenade"
	var details=city.batch(BoxMesh.new(),mat,rails)
	details.reparent(self,false)

func sail(phase,water):
	# Two night departures. At the wrap the ship is fully beyond either bank.
	var t=fposmod(phase,PERIOD)-PERIOD*.5
	var direction=1. if phase<960. else -1.
	var x=direction*(2.12*t+.00016*t*t*t)
	visible=phase>=720. and absf(x)<504.
	position=Vector3(x,WATER+.052*sin(phase*1.57),-106.+direction*3.)
	rotation=Vector3(.013*sin(phase*1.25),PI if direction<0 else 0.,.004*sin(phase*.88))
	water.set_shader_parameter("cruise",Vector3(x,position.z,direction if visible else 0.))
