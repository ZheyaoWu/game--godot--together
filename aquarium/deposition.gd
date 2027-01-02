extends RefCounted
# An asymmetric apron around the buried part of each rock. Stored apart
# from the painted layers so moving a stone cannot consume any material.
const RADII=[.41,.53,.52,.52,.58,.77,.48,.59]

static func apron(dst,w,h,sx,sz,x,z,angle,radius,lift):
	var rx=maxf(radius,sx*.71)
	var rz=maxf(radius*.78,sz*.64)
	var center=Vector2(x/sx+w*.5-.5,z/sz+h*.5-.5)
	var span=Vector2(rx*1.85/sx+1.,rx*1.85/sz+1.)
	var lo=Vector2i((center-span).floor()).max(Vector2i.ZERO)
	var hi=Vector2i((center+span).ceil()).min(Vector2i(w,h))
	var a=cos(angle)
	var b=sin(angle)
	for j in range(lo.y,hi.y):
		for i in range(lo.x,hi.x):
			var u=(i-center.x)*sx
			var v=(j-center.y)*sz
			var p=(u*a-v*b)/rx
			var q=(u*b+v*a)/rz
			var d=sqrt(p*p+q*q)*(1.+.085*sin(4.*p+2.*q)+.083*cos(6.*q-p))
			var bank=smoothstep(.26,.84,d)*(1.-smoothstep(.84,1.56+.17*q,d))
			var shelter=.67+.19*cos(3.*q+p)+.14*sin(5.*p-1.71*q)
			var idx=i+w*j
			dst[idx]=maxf(dst[idx],bank*lift*shelter)

static func ordinary(g):
	var heights=PackedFloat32Array()
	heights.resize(g.cols*g.rows_z)
	for e in g.shop.state.decor:
		if e.kind!=2: continue
		var r=RADII[int(e.get("model",0))]*e.get("factor",1.)*e.get("unit",1.)
		apron(heights,g.cols,g.rows_z,g.dx,g.dz,e.x,e.z,e.rot,r,minf(.078,r*.21))
	return heights

static func ripple(x,z):
	return .53*sin(1.31*x-.56*z+.81*sin(1.34*z))+.29*cos(2.47*z+.59*x)+.18*sin(3.3*x+2.84*z)
