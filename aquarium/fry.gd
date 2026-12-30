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
	var rings=[[-.48,.035],[-.21,depth*.63],[.14,depth],[.39,depth*.91],[.54,.033]]
	for i in 4:
		for j in 8:
			var points=[]
			for r in [rings[i],rings[i+1]]:
				for a in [j*PI/4,(j+1)*PI/4]:
					points.append(Vector3(r[0],r[1]*cos(a),r[1]*.81*sin(a)))
			var col=belly if j in [2,3,4,5] else back
			tri(st,points[0],points[1],points[2],col)
			tri(st,points[1],points[3],points[2],col)
	var crest=Vector3(-.43,.161,0) if family=="雷龙鱼" else Vector3(-.17,.22,0)
	if family in ["神仙鱼","七彩"]:
		crest=Vector3(-.24,.367 if family=="神仙鱼" else .299,0)
		tri(st,Vector3(-.43,-.05,0),-Vector3(.26,crest.y,0),Vector3(.16,-depth,0),fin)
	tri(st,Vector3(-.45,.03,0),crest,Vector3(.16,depth,0),fin)
	finish(st,self)
	for side in [-1,1]:
		oval(self,Vector3(.347,.03,.072*side),Vector3(.177,.177,.105),"1b2231")
		oval(self,Vector3(.37,.064,.122*side),Vector3.ONE*.049,"ffffff")
		pectoral(side)
		fins.back().scale=Vector3.ONE*.52
	add_child(tail)
	tail.position.x=-.47
	var fan=SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 10:
		var edge=[]
		for a in [(j-5)*.09,(j-4)*.09]:
			var length=.54 if family=="灯鱼" else .51
			if family=="灯鱼": length-=.22*(1-absf(a)/.45)
			edge.append(Vector3(-length*cos(a),length*sin(a),0))
		tri(fan,Vector3.ZERO,edge[0],edge[1],fin)
	finish(fan,tail)
	rng.randomize()
