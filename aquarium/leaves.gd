extends RefCounted
var st
var vertex_count=0
var blades=[]

func start_mesh():
	blades.clear()
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2.ZERO)
	vertex_count=0

# Cache the clump's overhead light with its mesh. Only the laminae participate.
# A sparse height field avoids rasterizing thousands of stem and bubble triangles.
func finish_mesh():
	if blades.is_empty():return st.commit()
	var data=st.commit_to_arrays()
	var points=data[Mesh.ARRAY_VERTEX]
	var colors=data[Mesh.ARRAY_COLOR]
	var overhead={}
	for strip in blades:
		for j in range(strip.x,strip.x+strip.y,2):
			var p=points[j]
			var key=Vector2i(floori(p.x*31.),floori(p.z*31.))
			overhead[key]=maxf(overhead.get(key,-1.),p.y)
	for strip in blades:
		for j in range(strip.x,strip.x+strip.y):
			var p=points[j]
			var key=Vector2i(floori(p.x*31.),floori(p.z*31.))
			var shade=0.
			for off in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
				var gap=overhead.get(key+off,-1.)-p.y
				shade+=smoothstep(.064,.21,gap)*(1.-.65*smoothstep(.41,1.8,gap))
			var c=colors[j]
			c.r*=1.-.112*shade
			c.g*=1.-.087*shade
			c.b*=1.-.059*shade
			colors[j]=c
	data[Mesh.ARRAY_COLOR]=colors
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func patch(a,b,c,d):
	for index in [a,b,c,a,c,d]: st.add_index(index)

func grow(parent,k):
	for shoot in (1 if k==11 else 2):
		start_mesh()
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
		model.mesh=finish_mesh()
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://macrophyte.gdshader")
		model.material_override=mat
		if shoot:
			model.name="Shoot"
			model.position=Vector3(.28,0,.08) if k in [15,16] else Vector3(.19,0,.04)
			model.rotation.y=1.4
		parent.add_child(model)

func stem(a,b,tint=Color("526b39"),radius=0.,taper=.86):
	var tangent=(b-a).normalized()
	var u=tangent.cross(Vector3.FORWARD if absf(tangent.z)<.95 else Vector3.UP).normalized()
	var v=tangent.cross(u)
	var r=radius if radius>0. else (.007 if a.distance_squared_to(b)>.004 else .0043)
	var base=vertex_count
	for j in 5:
		var angle=TAU*j/5.
		var n=u*cos(angle)+v*sin(angle)
		st.set_normal(n)
		st.set_color(tint.srgb_to_linear())
		st.add_vertex(a+n*r)
		st.set_color(tint.lerp(Color("b5bd6a"),.089).srgb_to_linear())
		st.add_vertex(b+n*r*taper)
		var next=base+(j+1)%5*2
		patch(vertex_count,vertex_count+1,next+1,next)
		vertex_count+=2

# Oxygen pearls share the clump's draw call. UV.x encodes the radius,
# UV.y the light / carbon activity at which the pearl grows to full size.
func pearl(center,r,threshold):
	st.set_uv(Vector2(3.+r*64.,threshold))
	st.set_color(Color.WHITE)
	for ring in 6:
		var a=PI*ring/5.
		var first=vertex_count
		for i in 8:
			var phi=TAU*i/8.
			var n=Vector3(cos(phi)*sin(a),cos(a),sin(phi)*sin(a))
			st.set_normal(n)
			st.add_vertex(center+n*r)
			if ring>0:
				var prev=first+(i+7)%8
				patch(prev-8,prev,vertex_count,vertex_count-8)
			vertex_count+=1
	st.set_uv(Vector2.ZERO)

func leaf(base,dir,length_x,width,rise,arch,c,tape=false,ruffled=false):
	var fine=width<.025
	var steps=26 if ruffled or tape else (11 if fine else 18)
	var seed=base.x*34.+base.z*11.7+dir.z*4.+rise*7.5
	var roll=sin(seed)*.69
	var copper=c.r>c.g*1.28 and not tape
	var crimp=.5+.5*sin(seed*1.87)
	var offset=dir.cross(Vector3.UP)
	var span=Vector2(length_x,rise).length()
	var lean=cos(seed*3.13)*span*.136
	var columns=[-1.,0.,1.] if fine else [-1.,-.73,-.36,-.082,0.,.082,.36,.73,1.]
	var round_leaf=not tape and length_x<.159 and width>.034
	var scar=fposmod(seed*1.36,1.)
	var older=clampf(.85-rise*2.1+roll*.36,0.,1.)
	var twist=.19*sin(seed*4.71)
	var previous_mid=base
	var last=[]
	var bead=fposmod(seed*7.731,1.)
	var old_t=0.
	var prev_start=0
	for i in steps+1:
		var t=.5-.5*cos(PI*float(i)/steps)
		var bow=sin(t*PI)
		var mid=base+dir*length_x*t*(t if tape else .74+.26*t)+Vector3.UP*(rise*t+arch*bow)
		mid+=offset*lean*bow*(.45+t)
		mid.y+=span*.05*sin(seed+t*3.)*bow
		if not tape:
			# The younger lamina uncurls at the tip. Old leaves sag at the outer third.
			mid.y+=span*(.085*crimp-.149*older)*t*t*t
			mid+=offset*(width*.31*sin(seed+4.7*t)*t*t)
		var axis=offset
		if tape:
			axis=axis.rotated(Vector3.UP,(1.37+roll*2.1 if width>.05 else 4.2+roll)*t)
			mid+=axis*(.041+.039*roll)*sin(t*TAU)
			mid+=dir*(.068*sin(t*8.+seed)*bow+.09*sin(seed)*t*t)
		var tangent=(dir*length_x*(2.*t if tape else .74+.52*t)+Vector3.UP*(rise+PI*arch*cos(t*PI))).normalized()
		axis=axis.rotated(tangent,roll*t+.13*sin(t*5.+seed)+.19*crimp*bow+twist*sin(PI*t*1.64))
		var up=axis.cross(tangent).normalized()
		if i>0 and mid.distance_squared_to(previous_mid)>.000000001:
			tangent=(mid-previous_mid).normalized()
			axis=(axis-axis.dot(tangent)*tangent).normalized()
			up=axis.cross(tangent).normalized()
		previous_mid=mid
		var outline=pow(maxf(.0001,bow),.71+.18*roll)*(1.03-.18*t)
		if round_leaf: outline=pow(maxf(.0001,bow),.45)*(.71+.52*t)
		elif copper:
			outline=pow(maxf(.0001,bow),.71+.19*roll)*(.71+.41*t+.22*crimp*bow)
			outline*=1.-.14*smoothstep(.88,1.,t)
		elif not tape and not fine:
			outline=pow(maxf(.0001,bow),.64+.09*roll)*(.82+.34*t)
		var w=width*(pow(maxf(.0001,1.-t),.38) if tape else outline)
		w*=1.+.043*sin(t*13.+seed)+.034*sin(t*26.+seed)
		if tape and width>.05: w*=(.39+.88*bow)*(.93+.078*sin(21.*t+seed))
		if ruffled: w*=1.+.13*sin(t*32.)
		var row=[]
		var row_start=vertex_count
		if not fine:blades.append(Vector2i(row_start,columns.size()))
		var cupping=.19*sin(seed+2.6*t)-.1+.12*bow+.19*float(round_leaf)
		cupping+=.16*sin(seed*2.34+t*3.)+.21*smoothstep(.09,.23,rise)*bow-.12*older*t
		var tint=c.darkened(.18*(1.-t)).srgb_to_linear()
		var vein_tint=Color("d68a59" if copper else "a6b948").srgb_to_linear()
		for f in columns:
			var ripple=(.32 if ruffled else .079)*sin(t*(32. if ruffled else 17.)+seed+2.9*f)
			var x=f*(1.+.14*f*sin(t*5.+seed))
			var notch=1.-smoothstep(.01,.09,absf(t-.33-.4*scar))
			if scar<.31 and f>.64: x*=1.-.18*older*notch
			var lip=sin(t*36.+3.2*f+seed)*.047+twist*.34*t*f
			var fold=cupping*f*f-.119*absf(f)+(ripple+lip)*f*f+.024*float(f==0.)*bow
			var p=mid+w*(axis*x+up*fold-tangent*(.06+.22*float(round_leaf))*f*f)
			var n=(up+axis*(.119*signf(f)-2.*f*(cupping+ripple+lip))).normalized()
			if i>0 and i<steps:
				var along=(p-last[row.size()][0]).normalized()
				n=(n-along*n.dot(along)).normalized()
			var pigment=tint.lerp(Color(.21,.13,.025),older*pow(absf(f),4.)*.096)
			if not fine:
				pigment=pigment.lerp(vein_tint,.19*float(f==0.)*(1.-t)+.035*(1.+f*roll)*bow)
			pigment.a=.5 if tape else ( .75 if round_leaf else 1.)
			st.set_normal(n)
			st.set_color(pigment)
			st.set_uv(Vector2(f,t))
			st.add_vertex(p)
			vertex_count+=1
			row.append([p,n])
		if i>0:
			for j in columns.size()-1:
				patch(prev_start+j,row_start+j,row_start+j+1,prev_start+j+1)
			if not fine and bead>.86 and i%3==0 and t>.22 and t<.89:
				var lip_point=row[0 if roll>0 else -1]
				var size=.0022+.0039*fposmod(seed*1.51+i*.731,1.)
				pearl(lip_point[0]+lip_point[1]*size*.77,size,.47+.46*t)
			if not fine and bead<.185 and old_t<.41+bead*2.4 and t>=.41+bead*2.4:
				var at=row[1 if roll>0 else -2]
				var r=.004+.009*fposmod(seed*2.13,1.)
				pearl(at[0]+at[1]*r*.73,r,.18+bead*4.)
				if bead<.063:
					var smaller=last[1 if roll>0 else -2]
					if smaller[0].distance_to(at[0])>1.5*r:
						pearl(smaller[0]+smaller[1]*r*.33,r*.46,.51+bead*6.)
		last=row
		prev_start=row_start
		old_t=t
	st.set_uv(Vector2.ZERO)

func quad(a,b,c,d,dark,light):
	var n=(c-a).cross(b-a).normalized()
	if n.y<0: n=-n
	st.set_normal(n)
	patch(vertex_count,vertex_count+1,vertex_count+2,vertex_count+3)
	vertex_count+=4
	for i in 4:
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
