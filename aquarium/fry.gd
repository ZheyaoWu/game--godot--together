extends "res://guppy.gd"

# Each family shares one silhouette. Pigment follows the adult palette.
var family="孔雀鱼"

func _ready():
	set_meta("plain_fry",true)
	var dark=Color(palette[4]).v<.38 or Color(palette[5]).v<.32
	var back="494c58" if dark else "efc6af"
	var belly="858892" if dark else "fff3e5"
	var fin="636771" if dark else "ffdfc7"
	var depth=float({"神仙鱼":.206,"七彩":.232,"溪鱼":.146,"孔雀鱼":.133,"灯鱼":.167,"雷龙鱼":.099}[family])
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings=[[-.48,.026,.006],[-.32,.045,.005],[-.11,depth*.81,0.],[.14,depth,-.009],[.33,depth*.91,.005],[.467,.076,.012],[.54,.017,.021]]
	var tint=Color(palette[4])
	for i in 49:
		var k=mini(5,i/8)
		var row=profile_at(rings,k,i/8.-k)
		for j in 25:
			var a=TAU*j/24.
			var p=Vector3(row.x,row.z+row.y*cos(a),row.y*.79*sin(a))
			var pigment=Color(belly).lerp(Color(back),smoothstep(-.69,.82,cos(a)))
			pigment=pigment.lerp(tint,.31*smoothstep(-.48,.13,row.x))
			pigment=pigment.darkened(.14*smoothstep(-.2,.82,cos(a)))
			st.set_color(pigment.srgb_to_linear())
			st.set_normal(Vector3(.52*smoothstep(.31,.54,row.x),cos(a),sin(a)/.79).normalized())
			st.set_uv(Vector2(i*.64,j*.51))
			st.add_vertex(p)
			if i*j>0:
				var n=i*25+j
				for idx in [n-26,n-25,n,n,n-1,n-26]:st.add_index(idx)
	# Close the mouth and peduncle when seen head-on.
	for j in range(1,23):
		for idx in [0,j,j+1,1200,1201+j,1200+j]:
			st.add_index(idx)
	finish(st,self)
	var crest=.367 if family=="神仙鱼" else .299 if family=="七彩" else .161 if family=="雷龙鱼" else .22
	for s in ([1.,-1.] if family in ["神仙鱼","七彩"] else [1.]):
		var dorsal=SurfaceTool.new()
		dorsal.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 21:
			var t=i/20.
			var root=Vector3(lerpf(-.432,.14,t),s*lerpf(.025,depth*.81,t),0.)
			var tip=root+Vector3(-.124,s*(crest-absf(root.y)),0.)*pow(maxf(0.,sin(t*PI)),1.8)
			for j in 4:
				dorsal.set_normal(Vector3.BACK)
				dorsal.set_color(Color(fin).srgb_to_linear())
				dorsal.set_uv(Vector2(j/3.,t))
				dorsal.add_vertex(root.lerp(tip,j/3.))
				if i*j>0:
					var n=i*4+j
					for idx in [n-5,n-4,n,n,n-1,n-5]:dorsal.add_index(idx)
		finish(dorsal,self,.19)
	for side in [-1,1]:
		glass_eye(Vector3(.347,.037,side*(depth*.69+.001)),Vector3(.113,.112,.051),-1,"77675a")
		pectoral(side)
		fins.back().position.z=side*depth*.64
		fins.back().scale=Vector3.ONE*.52
	add_child(tail)
	tail.position.x=-.47
	var fan=SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 33:
		var a=(j-16)*.031
		var reach=.515-.055*pow(absf(a)*2.,3)
		if family=="灯鱼":reach-=.18*exp(-absf(a)*5.)
		for i in 8:
			var u=i/7.
			fan.set_normal(Vector3.BACK)
			fan.set_uv(Vector2(u,j/32.))
			fan.set_color(Color(fin).lerp(tint,.24*u).srgb_to_linear())
			fan.add_vertex(Vector3(-reach*cos(a)*u,(.043+reach*u)*sin(a),.011*u*sin(j*PI*.5)))
			if i*j>0:
				var n=j*8+i
				for idx in [n-9,n-8,n,n,n-1,n-9]:fan.add_index(idx)
	finish(fan,tail)
	rng.randomize()
