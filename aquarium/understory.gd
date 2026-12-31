extends RefCounted

# Sample the two triangles of each half-metre cell, including the diagonal.
# The analytic bank can differ enough to leave the small fragments airborne.
var heights=PackedFloat32Array()
var meshes={}
var rng=RandomNumberGenerator.new()
var stride:int
var half_rows:int

func height(x:float,z:float) -> float:
	var u=x*2.+float(stride>>1)
	var v=z*2.+half_rows
	var i=floori(v)*stride+floori(u)
	var a=u-floorf(u)
	var b=v-floorf(v)
	return heights[i]*(1.-maxf(a,b))+heights[i+stride+1]*minf(a,b)+heights[i+1]*maxf(a-b,0.)+heights[i+stride]*maxf(b-a,0.)

func mesh_for(kind):
	if meshes.has(kind): return meshes[kind]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if kind=="rice":
		# Paired arching culms and alternating rows of hanging grain.
		for j in 2:
			var side=1. if j else -1.
			var centre=Vector3.ZERO
			for i in 16:
				var t=i/15.
				var tip=Vector3(side*(.12*t+.29*t*t*t*t),1.68*t-.58*t*t-.29*pow(t,6.),.21*sin(2.6*t+j)*t)
				if i:
					var width=Vector3(.003,0.,.009)
					st.set_uv(Vector2(.51,t))
					for v in [centre-width,centre+width,tip+width,centre-width,tip+width,tip-width]:
						st.add_vertex(v)
					if i>9:
						for k in [-1.,1.]:
							var a=tip.lerp(centre,.34+.22*k)
							var point=a+Vector3(.021*side,-.064,.037*k)
							var rib=a.lerp(point,.48)
							var edge=Vector3(.014,0.,.006*k)
							st.set_uv(Vector2(0.,t))
							for v in [a,rib-edge,point,a,point,rib+edge]: st.add_vertex(v)
				centre=tip
	elif kind=="scree":
		# Irregular, chipped flakes with a bevel and sloped crown.
		for j in 4:
			for i in 7:
				var a=i*TAU/7.
				var r=[.76,1.,.86,.49][j]*(.9+.16*sin(i*4.2))
				var h=[-.76,.04,.56,.78][j]+.16*cos(2.*a+.4*j)
				st.set_uv(Vector2(cos(a),h))
				st.add_vertex(Vector3(cos(a)*r+.127*h,h,sin(a)*r))
				if j>0:
					var k=(j-1)*7
					var n=(i+1)%7
					for index in [i,n,n+7,i,n+7,i+7]: st.add_index(k+index)
		for j in range(1,6):
			for index in [0,j,j+1]: st.add_index(21+index)
	else:
		var grass=kind=="tuft"
		var count=17 if grass else 9 if kind=="herbage" else 1
		for j in count:
			var d=Vector3.FORWARD.rotated(Vector3.UP,j*2.399)
			var across=d.cross(Vector3.UP)
			var h=.77+.24*sin(j*4.81)
			var base=d*(.21+.19*cos(j*13.)) if grass else Vector3.ZERO
			var steps=4 if grass else 8
			var start=j*(steps+1)*2
			for i in steps+1:
				var t=float(i)/steps
				var arc=t*(1.-(.39+.32*sin(j*7.6))*t)
				var p=base+d*(.22*t+.54*t*t)*h+Vector3.UP*(h*arc-.044)
				var width=.019*(1.-.93*t)
				if not grass:
					width=(.22 if count==1 else .103)*pow(maxf(.001,sin(t*PI)),.81)
					if count==1: p=Vector3(.07*sin(PI*t),.087*sin(PI*t*1.4),t-.5)
				for side in [-1.,1.]:
					st.set_uv(Vector2(side,t))
					st.add_vertex(p+width*side*(across+Vector3.UP*.46*sin(j+t*3.)))
				if i>0:
					for index in [0,1,3,0,3,2]: st.add_index(start+2*(i-1)+index)
	st.generate_normals()
	meshes[kind]=st.commit()
	return meshes[kind]

func rnd(a,b):
	return rng.randf_range(a,b)

func dress(w):
	rng.seed=135091+w.climate*311
	var green=Color(w.brush)
	for section in range(-7,7):
		for side in [-1.,1.]:
			for j in 321:
				var z=section*24.+rnd(.4,23.6)
				var edge=w.bend(z)+side*w.width(z)
				var path=w.path_x(side,z)
				var shore=j%3==0
				var x=edge+side*rnd(-.87,2.51) if shore else (path+side*rnd(-2.4,2.4) if j%3==1 else lerpf(edge,side*27.,rnd(.0,1.)))
				var bare=absf(x-path)<.68
				var stone=(shore and j%2==0) or j%7==0 or (bare and j%2==0)
				var litter=not stone and (bare or j%6==1)
				var size=rnd(.029,.145) if stone else rnd(.073,.21) if litter else rnd(.135,.68)
				var tint=Color(["746754","aca08b","706f69","50493f"][j%4]) if stone else (Color(["986538","af893d","685032"][j%3]) if litter else green.lerp(Color("d1d66d"),rnd(-.24,.38)))
				for n in (10 if stone else 9):
					var a=x+rnd(-.57,.57)
					var b=z+rnd(-.61,.61)
					if absf(a)>28.: continue
					var y=height(a,b)
					if y<-.34 or (y<.07 and not stone): continue
					var trail=absf(a-w.path_x(side,b))
					var s=size*rnd(.37,1.17)
					var turn=Basis(Vector3.UP,rnd(0.,TAU))
					var col=tint.darkened(rnd(-.12,.22))
					if stone or litter:
						var up=Vector3(height(a-.032,b)-height(a+.032,b),.064,height(a,b-.032)-height(a,b+.032)).normalized()
						turn=Basis(Quaternion(Vector3.UP,up))*turn
						if litter:
							w.piece("duff",Vector3(a,y+.004,b),Vector3.ONE*s,col,turn.get_euler())
						else:
							if trail<.7: s*=.39
							w.piece("scree",Vector3(a,y-.052*s,b),Vector3(s,s*rnd(.32,.79),s*rnd(.54,1.17)),col,turn.get_euler())
					elif trail>.52:
						s*=smoothstep(.49,.96,trail)
						if s<.04: continue
						w.piece("herbage" if j%5==2 else "tuft",Vector3(a,y-.012,b),Vector3.ONE*s,col,turn.get_euler())
			w.flush()
	heights.clear()
