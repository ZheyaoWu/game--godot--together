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
				leaf(base,v,.21+.31*absf(sin(j*1.3)),.034,3.04*h,.14,Color("18712e").lerp(Color("96cc36"),.22*(j%5)),true)
			else:
				var tip=base+Vector3.UP*h*(1.11 if k==12 else 1.23)+v*.08
				stem(base,tip)
				if k==12:
					for l in [-1,0,1]:
						leaf(tip,v.rotated(Vector3.UP,l*1.28),.102,.061,.03,.023,Color("7bc43d").lightened(.11*(j%3)))
				else:
					leaf(tip,v,.215,.104,.09,.075,Color("24612c").lightened(.09*(j%4)))
		var model=MeshInstance3D.new()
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
	for v in [Vector3.RIGHT,Vector3.BACK]:
		quad(a-v*.008,b-v*.005,b+v*.005,a+v*.008,Color("537434"),Color("759a46"))

func leaf(base,dir,length_x,width,rise,arch,c,tape=false,ruffled=false):
	var last=[]
	var previous=[]
	var steps=24 if ruffled or tape else 13
	for i in steps+1:
		var t=float(i)/steps
		var mid=base+dir*length_x*t*(t if tape else .68+.32*t)+Vector3.UP*(rise*t+arch*sin(t*PI))
		var axis=dir.cross(Vector3.UP)
		if tape:
			axis=axis.rotated(Vector3.UP,(1.12 if width>.1 else 5.)*t)
			mid+=axis*.062*sin(t*TAU)
		var w=width*(pow(1.-t,.32) if tape else pow(maxf(.001,sin(t*PI)),.63))
		var ripple=.04*sin(t*13.+base.x*36.)+.026*sin(t*26.)
		w*=1.+ripple
		if ruffled:
			w*=1.+.16*sin(t*32.)
			axis=axis.rotated(dir,.51*cos(32.*t))
		axis=axis.rotated(dir,.23*sin(t*4.+base.x*11.))
		var row=[]
		for f in [-1.,-.065,.065,1.]:
			row.append(mid+w*(axis*f-dir*.17*absf(f) if tape else axis*f-Vector3.UP*.23*absf(f)))
		var tangent=dir*length_x*(2.*t if tape else .68+.64*t)+Vector3.UP*(rise+PI*arch*cos(t*PI))
		var normal=tangent.cross(axis).normalized()
		if normal.y<0: normal=-normal
		var normals=[]
		for f in [-1.,-.065,.065,1.]: normals.append((normal+axis*.23*f).normalized())
		if i>0:
			for j in 3:
				var tint=c.lightened(.17) if j==1 else c.darkened(.085 if j==0 else 0.)
				var points=[last[j],row[j],row[j+1],last[j+1]]
				var ns=[previous[j],normals[j],normals[j+1],previous[j+1]]
				for index in [0,1,2,0,2,3]:
					st.set_normal(ns[index])
					st.set_uv(Vector2([-1.,-.065,.065,1.][j+int(index>=2)],t-(1./steps if index in [0,3] else 0.)))
					st.set_color(tint.darkened(.18*(1.-t+(.1 if index in [0,3] else 0.))).srgb_to_linear())
					st.add_vertex(points[index])
		last=row
		previous=normals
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
