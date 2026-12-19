extends RefCounted
var st=SurfaceTool.new()

func grow(parent,k):
	for shoot in (1 if k==11 else 2):
		st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in [8,15,12,17][k-11]:
			var v=Vector3(cos(j*2.4),0,sin(j*2.4))
			var h=.72+.22*sin(3.7*j)
			var base=v*(.05+.1*absf(sin(j)))
			if k==11:
				var tip=base+Vector3.UP*.69*h+v*.09
				stem(base,tip)
				for i in 6:
					var dir=v.rotated(Vector3.UP,i*2.39)
					var c=Color("78283e").lerp(Color("f77b63"),i*.18)
					leaf(base.lerp(tip,.21+i*.15),dir,.19,.056,.13,.06,c)
			elif k==14:
				leaf(base,v,.19,.042,1.47*h,.06,Color("60aa39").lightened(.11*(j%3)),true)
			else:
				var tip=base+Vector3.UP*h*(.31 if k==12 else .54)+v*.08
				stem(base,tip)
				if k==12:
					for l in [-1,0,1]:
						leaf(tip,v.rotated(Vector3.UP,l*1.28),.102,.061,.03,.023,Color("7bc43d").lightened(.11*(j%3)))
				else:
					leaf(tip,v,.215,.104,.09,.075,Color("24612c").lightened(.09*(j%4)))
		var model=MeshInstance3D.new()
		model.mesh=st.commit()
		var mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.41 if k==13 else .67
		model.material_override=mat
		if shoot:
			model.name="Shoot"
			model.position=Vector3(.19,0,.04)
			model.rotation.y=1.4
		parent.add_child(model)

func stem(a,b):
	for v in [Vector3.RIGHT,Vector3.BACK]:
		quad(a-v*.008,b-v*.005,b+v*.005,a+v*.008,Color("537434"),Color("759a46"))

func leaf(base,dir,length_x,width,rise,arch,c,tape=false):
	var last=[]
	for i in 11:
		var t=i*.1
		var mid=base+dir*length_x*t*t+Vector3.UP*(rise*t+arch*sin(t*PI))
		var axis=dir.cross(Vector3.UP)
		if tape:
			axis=axis.rotated(Vector3.UP,5*t)
			mid+=axis*.062*sin(t*TAU)
		var w=width*(pow(1.-t,.32) if tape else pow(maxf(.001,sin(t*PI)),.63))
		var row=[]
		for f in [-1.,-.065,.065,1.]:
			row.append(mid+w*(axis*f-dir*.17*absf(f) if tape else axis*f-Vector3.UP*.23*absf(f)))
		if i>0:
			for j in 3:
				var tint=c.lightened(.24) if j==1 else c.darkened(.13 if j==0 else 0.)
				quad(last[j],row[j],row[j+1],last[j+1],tint.darkened(.17*(1.-t)),tint.lightened(.1*t))
		last=row

func quad(a,b,c,d,dark,light):
	var n=(c-a).cross(b-a).normalized()
	if n.y<0: n=-n
	st.set_normal(n)
	for i in [0,1,2,0,2,3]:
		st.set_color((light if i in [1,2] else dark).srgb_to_linear())
		st.add_vertex([a,b,c,d][i])
