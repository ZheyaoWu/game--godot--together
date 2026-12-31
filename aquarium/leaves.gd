extends RefCounted
var st=SurfaceTool.new()

func grow(parent,k):
	for shoot in (1 if k==11 else 2):
		st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_uv(Vector2.ZERO)
		if k in [15,16]: floating(k)
		for j in ([8,15,12,17][k-11] if k<15 else (24 if k==17 else 0)):
			var v=Vector3(cos(j*2.4),0,sin(j*2.4))
			var h=.72+.22*sin(3.7*j)
			var base=v*(.05+.1*absf(sin(j+shoot*.72)))
			if k==11:
				var tip=base+Vector3.UP*.69*h+v*.09
				stem(base,tip)
				for i in 6:
					var dir=v.rotated(Vector3.UP,i*2.39)
					var c=Color("78283e").lerp(Color("f77b63"),i*.18)
					leaf(base.lerp(tip,.21+i*.15),dir,.19,.056,.13,.06,c)
			elif k==17:
				leaf(base,v,.26+.23*sin(j*2.81),.012,.77*h,.14,Color("53882a").lightened(.092*(j%4)))
			elif k==14:
				leaf(base,v,.19+.48*absf(sin(j*1.3)),.027,3.04*h,.14,Color("18712e").lerp(Color("86ac48"),.22*(j%5)),true)
			else:
				var tip=base+Vector3.UP*h*(1.11 if k==12 else 1.23)+v*.08
				stem(base,tip)
				if k==12:
					for l in [-1,0,1]:
						leaf(tip,v.rotated(Vector3.UP,l*1.28),.102,.061,.03,.023,Color("7bc43d").lightened(.11*(j%3)))
				else:
					leaf(tip,v,.215,.104,.09,.075,Color("24612c").lightened(.09*(j%4)))
		var model=MeshInstance3D.new()
		st.index()
		model.mesh=st.commit()
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://macrophyte.gdshader")
		model.material_override=mat
		if shoot:
			model.name="Shoot"
			model.position=Vector3(.28,0,.08) if k in [15,16] else Vector3(.19,0,.04)
			model.rotation.y=1.4
		parent.add_child(model)

func stem(a,b):
	var tangent=(b-a).normalized()
	var u=tangent.cross(Vector3.FORWARD if absf(tangent.z)<.95 else Vector3.UP).normalized()
	var v=tangent.cross(u)
	var r=.007 if a.distance_squared_to(b)>.004 else .0043
	var last=u
	for j in range(1,6):
		var angle=TAU*j/5.
		var axis=u*cos(angle)+v*sin(angle)
		for k in [0,1,2,0,2,3]:
			var n=last if k<2 else axis
			var tip=k in [1,2]
			st.set_normal(n)
			st.set_color(Color("698444" if tip else "526b39").srgb_to_linear())
			st.add_vertex((b+n*r*.86) if tip else (a+n*r))
		last=axis

# Oxygen pearls share the clump's draw call. UV.x encodes the radius,
# UV.y the light / carbon activity at which the pearl grows to full size.
func pearl(center,r,threshold):
	st.set_uv(Vector2(3.+r*64.,threshold))
	st.set_color(Color.WHITE)
	var old=[]
	for ring in 6:
		var a=PI*ring/5.
		var row=[]
		for i in 8:
			var phi=TAU*i/8.
			row.append(Vector3(cos(phi)*sin(a),cos(a),sin(phi)*sin(a)))
		if ring>0:
			for i in 8:
				for n in [old[i-1],row[i-1],row[i],old[i-1],row[i],old[i]]:
					st.set_normal(n)
					st.add_vertex(center+n*r)
		old=row
	st.set_uv(Vector2.ZERO)

func leaf(base,dir,length_x,width,rise,arch,c,tape=false,ruffled=false):
	var fine=width<.025
	var steps=24 if ruffled or tape else (8 if fine else 14)
	var seed=base.x*34.+base.z*11.7+dir.z*4.+rise*7.5
	var roll=sin(seed)*.69
	var offset=dir.cross(Vector3.UP)
	var span=Vector2(length_x,rise).length()
	var lean=cos(seed*3.13)*span*.136
	var columns=[-1.,0.,1.] if fine else [-1.,-.58,-.115,0.,.115,.58,1.]
	var last=[]
	var bead=fposmod(seed*7.731,1.)
	var old_t=0.
	for i in steps+1:
		var t=.5-.5*cos(PI*float(i)/steps)
		var bow=sin(t*PI)
		var mid=base+dir*length_x*t*(t if tape else .74+.26*t)+Vector3.UP*(rise*t+arch*bow)
		mid+=offset*lean*bow*(.45+t)
		mid.y+=span*.054*sin(seed+t*3.)*bow
		var axis=offset
		if tape:
			axis=axis.rotated(Vector3.UP,(1.37+roll*2.1 if width>.05 else 4.2+roll)*t)
			mid+=axis*(.041+.039*roll)*sin(t*TAU)
			mid+=dir*(.068*sin(t*8.+seed)*bow+.09*sin(seed)*t*t)
		var tangent=(dir*length_x*(2.*t if tape else .74+.52*t)+Vector3.UP*(rise+PI*arch*cos(t*PI))).normalized()
		axis=axis.rotated(tangent,roll*t+.21*sin(t*5.+seed))
		var up=axis.cross(tangent).normalized()
		var w=width*(pow(maxf(.0001,1.-t),.38) if tape else pow(maxf(.0001,bow),.7+.12*roll)*(1.08-.23*t))
		w*=1.+.043*sin(t*13.+seed)+.034*sin(t*26.+seed)
		if tape and width>.05: w*=(.39+.88*bow)*(.93+.078*sin(21.*t+seed))
		if ruffled: w*=1.+.13*sin(t*32.)
		var row=[]
		var cupping=.15*sin(seed+2.*t)-.14+.15*bow
		var tint=c.darkened(.24*(1.-t)).srgb_to_linear()
		for f in columns:
			var ripple=(.32 if ruffled else .079)*sin(t*(32. if ruffled else 17.)+seed+2.9*f)
			var x=f*(1.+.118*f*sin(t*5.+seed))
			var fold=cupping*f*f-.18*absf(f)+ripple*f*f
			var p=mid+w*(axis*x+up*fold-tangent*.076*f*f)
			var n=(up+axis*(.18*signf(f)-2.*f*(cupping+ripple))).normalized()
			row.append([p,n,tint,Vector2(f,t)])
		if i>0:
			for j in columns.size()-1:
				for vert in [last[j],row[j],row[j+1],last[j],row[j+1],last[j+1]]:
					st.set_normal(vert[1])
					st.set_color(vert[2])
					st.set_uv(vert[3])
					st.add_vertex(vert[0])
			if not fine and bead<.185 and old_t<.41+bead*2.4 and t>=.41+bead*2.4:
				var at=row[1 if roll>0 else -2]
				var r=.005+.009*fposmod(seed*2.13,1.)
				pearl(at[0]+at[1]*r*.73,r,.18+bead*4.)
		last=row
		old_t=t
	st.set_uv(Vector2.ZERO)

func quad(a,b,c,d,dark,light):
	var n=(c-a).cross(b-a).normalized()
	if n.y<0: n=-n
	st.set_normal(n)
	for i in [0,1,2,0,2,3]:
		st.set_color((light if i in [1,2] else dark).srgb_to_linear())
		st.add_vertex([a,b,c,d][i])
func floating(k):
	var red=k==16
	for i in (8 if red else 7):
		var dir=Vector3(cos(i*2.4),0,sin(i*2.4))
		var base=dir*.025
		var tint=Color("cd6552").lerp(Color("a2c04a"),i/8.) if red else Color("59a63a").lightened(.07*(i%4))
		var length_x=(.16 if red else .239)*(.82+.17*cos(i*4.3))
		var w=length_x*.42
		var across=dir.cross(Vector3.UP)
		var prev=[]
		for row in 13:
			var t=row/12.
			var center=base+dir*length_x*t+Vector3.UP*(.019+.027*sin(i)*t+.016*t*t)
			var edge=w*sqrt(maxf(0.,1.-pow(2*t-1.,2)))
			var strip=[]
			for x in [-1.,-.62,-.045,.045,.62,1.]:
				strip.append(center+across*edge*x+Vector3.UP*edge*absf(x)*(.47 if red else .23))
			if row>0:
				for j in 5:
					var c=tint.lightened(.32 if j==2 else (.095 if j in [0,4] else 0.))
					quad(prev[j],strip[j],strip[j+1],prev[j+1],c.darkened(.15*(1.-t)),c)
			prev=strip
		var root=base
		var length_y=(.39 if red else .8)*(.69+.29*sin(i*2.67))
		for j in 10:
			var tip=base+dir*(.045*sin(.63*j+i)+.006*j)-Vector3.UP*length_y*(j+1)*.1
			var color=Color("b13737" if red else "acbe76")
			var size=.005*(1.-.079*j)
			for v in [Vector3.RIGHT,Vector3.BACK]:
				quad(root-v*size,tip-v*size,tip+v*size,root+v*size,color,color.lightened(.15))
			if j>1:
				var hair=tip+dir*.029-Vector3.UP*.048
				quad(tip,tip+across*.004,hair+across*.001,hair,color,color)
			root=tip
