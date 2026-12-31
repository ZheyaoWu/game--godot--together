extends RefCounted

# Local +Y up, -Z forward. Keep all submeshes direct children so field_face()
# can move them with the mask to the existing neck joint.
var count=0
var st
var skin=Color("d7a183")
# The equipment viewer rebuilds the avatar for every try-on.
static var surfaces=[]
func start():
	count=0
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func node(mode):
	var mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://portrait_skin.gdshader")
	mat.set_shader_parameter("mode",mode)
	mesh.surface_set_material(0,mat)
	surfaces.append(mesh)

func patch(grid,axis):
	var base=count
	var stride=grid[0].size()
	for j in grid.size():
		for i in stride:
			var row=grid[j]
			var dx=row[mini(i+1,stride-1)][0]-row[maxi(0,i-1)][0]
			var dy=grid[mini(j+1,grid.size()-1)][i][0]-grid[maxi(j-1,0)][i][0]
			var n=dx.cross(dy).normalized()
			var aim=axis if axis!=Vector3.ZERO else (row[i][0]-Vector3(0,1.554,0)).normalized()
			var reverse=n.dot(aim)>0.
			if not reverse:n=-n
			st.set_normal(n if n.length_squared()>.7 else aim)
			st.set_color(row[i][1].srgb_to_linear())
			st.set_uv(row[i][2])
			st.set_uv2(row[i][3] if row[i].size()>3 else Vector2.ZERO)
			st.add_vertex(row[i][0])
			count+=1
			if i*j:
				var k=base+j*stride+i
				var indices=[k-stride-1,k-stride,k,k,k-1,k-stride-1]
				if reverse: indices.reverse()
				for idx in indices:st.add_index(idx)

func bell(x,w):
	return exp(-x*x/(w*w))

# Cross sections from the point of the chin to the crown.
# Width, distance to the facial plane, then depth behind the ear.
const RINGS=[
	[1.421,.001,.087,-.087],[1.424,.031,.104,-.049],
	[1.433,.053,.112,.013],[1.451,.069,.111,.059],
	[1.474,.079,.118,.092],[1.496,.086,.115,.119],
	[1.518,.095,.112,.136],[1.539,.097,.113,.143],
	[1.554,.094,.114,.144],[1.576,.095,.119,.143],
	[1.604,.096,.117,.134],[1.633,.092,.105,.118],
	[1.657,.083,.087,.097],[1.679,.062,.063,.064],
	[1.694,.033,.031,.037],[1.699,.001,.0,.0]]
func section(y):
	var i=0
	while i<RINGS.size()-2 and RINGS[i+1][0]<y: i+=1
	var k=clampf(inverse_lerp(RINGS[i][0],RINGS[i+1][0],y),0.,1.)
	var shape=Vector3.ZERO
	for dim in range(1,4):
		shape[dim-1]=cubic_interpolate(RINGS[i][dim],RINGS[i+1][dim],RINGS[maxi(0,i-1)][dim],RINGS[mini(i+2,RINGS.size()-1)][dim],k)
	return shape

func sculpt(x,y,c,depth):
	var u=absf(x)
	var cheek=bell(u-.049,.033)
	var z=-depth*pow(c,.66)
	z+=.0105*bell(u-.039,.024)*bell(y-1.552,.014)
	z-=.008*cheek*bell(y-1.525,.021)
	z-=.005*bell(u-.039,.032)*bell(y-1.57,.009)
	z+=.004*bell(u-.069,.013)*bell(y-1.485,.023)
	# Dorsum, tip, alae, columella and the groove above the upper lip.
	z-=.018*bell(x,.012+.006*bell(y-1.56,.02))*bell(y-1.531,.037)
	z-=.018*bell(x,.0135)*bell(y-1.510,.011)
	z-=.013*bell(u-.014,.006)*bell(y-1.505,.007)
	z-=.007*bell(x,.0047)*bell(y-1.50,.007)
	z-=.0019*bell(u-.005,.004)*bell(y-1.489,.009)
	z-=.006*bell(x,.029)*bell(y-1.476,.015)
	z+=.003*bell(u-.031,.005)*bell(y-1.475,.006)
	z-=.006*bell(x,.023)*bell(y-1.438,.012)
	return z

func face_z(x,y):
	var sec=section(y)
	var c=sqrt(maxf(0.,1.-pow(x/sec.x,2.)))
	return sculpt(x,y,c,sec.y)

func build(b):
	if surfaces.is_empty():
		face()
		hair()
	for mesh in surfaces:
		var piece=MeshInstance3D.new()
		piece.mesh=mesh
		if mesh==surfaces[2]: piece.set_meta("eyelids",true)
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		b.add_child(piece)

func face():
	start()
	var head=[]
	for j in 181:
		var y=lerpf(1.421,1.699,j/180.)
		var sec=section(y)
		var row=[]
		for i in 225:
			var a=TAU*i/224.
			var x=sec.x*sin(a)
			var u=absf(x)
			var f=maxf(0.,cos(a))
			var z=sculpt(x,y,f,sec.y) if f>0. else -sec.z*cos(a)
			var p=Vector3(x,y,z)
			# Round the jaw into the skull behind the chin.
			p.y+=.019*(1.-f)*bell(y-1.426,.055)*smoothstep(1.421,1.438,y)
			var warm=.38*bell(u-.056,.03)*bell(y-1.522,.018)+.25*bell(x,.021)*bell(y-1.51,.013)
			var dye=skin.lerp(Color("c77062"),warm*f)
			var shade=.31*bell(u-.038,.028)*bell(y-1.554,.017)
			shade+=.09*bell(u-.036,.027)*bell(y-1.541,.004)
			shade+=.23*bell(y-1.5,.0033)*bell(x,.019)+.1*bell(u-.019,.003)*bell(y-1.505,.007)
			shade+=.11*bell(y-1.461,.004)*bell(x,.023)+.15*bell(y-1.618,.016)
			shade+=.14*bell(u-.031,.005)*bell(y-1.475,.004)
			dye=dye.darkened(shade*f+.24*(1.-smoothstep(1.421,1.436,y)))
			row.append([p,dye,Vector2(i/224.,j/180.)])
		head.append(row)
	patch(head,Vector3.ZERO)
	for s in [-1.,1.]:
		var ear=[]
		for j in 21:
			var row=[]
			var r=(j+.01)/20.01
			for i in 49:
				var a=TAU*i/48.
				var fold=.008*bell(r-.82,.14)+.004*bell(r-.45,.12)
				var x=s*(.093+(.012*cos(a)+.003*sin(a))*r+fold*.52)
				var z=-.006+(.012*cos(a)+.007*sin(a))*r-fold
				var y=1.523+.032*r*sin(a)
				row.append([Vector3(x,y,z),skin.darkened(.33*(1.-r)),Vector2(r,a)])
			ear.append(row)
		patch(ear,Vector3.FORWARD)
		var nostril=[]
		for j in 8:
			var row=[]
			var r=(j+.01)/7.01
			for i in 33:
				var a=TAU*i/32.
				var x=s*(.011+.0047*cos(a)*r)
				var y=1.501+.0018*r*sin(a)+.0011*r*cos(a)
				row.append([Vector3(x,y,face_z(x,y)-.00064),Color("441f20").lerp(Color("bc755a"),pow(r,3.)),Vector2(r,a)])
			nostril.append(row)
		patch(nostril,Vector3.FORWARD)
		var lip=[]
		for j in 13:
			var row=[]
			for i in 65:
				var u=i/32.-1.
				var v=j/12.
				var x=.031*u
				var seam=1.474+.0013*u*u+.00054*cos(PI*u*2.1)+.00052*u
				var size=.004+.0028*bell(absf(u)-.27,.21) if s>0. else .0073-.0009*cos(PI*u*2.1)
				var y=seam+s*v*(1.-u*u)*size
				var z=face_z(x,y)-.00039-(1.-u*u)*(.0029 if s>0 else .0036)*sin(v*2.72+.29)
				var dye=Color("a8574b" if s>0 else "c5756a").darkened(.48*pow(1.-v,6.))
				dye=dye.lerp(skin,.87*smoothstep(.54,1.,v))
				row.append([Vector3(x,y,z),dye,Vector2(u,v)])
			lip.append(row)
		patch(lip,Vector3.FORWARD)
	node(0)
	eyes()

# Upper lid travels across the cornea. UV2 stores the local closing offset.
func lid_point(s,u,lid,v):
	var h=pow(maxf(0.,1.-u*u),.79)
	var x=s*(.0375+.018*u)
	var line=1.552+.0017*u
	var upper=h*(.0065-.0015*u)
	var lower=h*(.0038+.00046*u)
	var y=line+lid*((upper if lid>0 else lower)+v*.0075*h)
	var depth=(.0015+.0038*h)*pow(1.-v,1.6)
	var z=face_z(x,y)-depth-.00046
	return [Vector3(x,y,z),Vector2(-(upper+lower),-.0035*h)*pow(1.-v,1.7) if lid>0 else Vector2.ZERO]

func eyes():
	start()
	for s in [-1.,1.]:
		var eye=[]
		for j in 19:
			var row=[]
			for i in 49:
				var u=i/24.-1.
				var v=j/18.
				var p=lid_point(s,u,-1.,0.)[0].lerp(lid_point(s,u,1.,0.)[0],v)
				p.z+=.00055-.0027*(1.-u*u)*sin(PI*v)
				row.append([p,Color.WHITE,Vector2((p.x-s*.037)/.00765,(p.y-1.553)/.00765)])
			eye.append(row)
		patch(eye,Vector3.FORWARD)
	node(1)
	start()
	for s in [-1.,1.]:
		for lid in [-1.,1.]:
			var fold=[]
			for j in 11:
				var row=[]
				var v=j*.1
				for i in 49:
					var u=i/24.-1.
					var data=lid_point(s,u,lid,v)
					var tint=Color("bd7b66").lerp(skin,smoothstep(.13,.92,v))
					if lid<0: tint=tint.lerp(skin,.56)
					tint=tint.darkened((.34 if lid>0 else .092)*bell(v-.57,.13)*(1.-u*u))
					tint=tint.darkened(.21*v*(1.-u*u))
					tint=tint.lerp(Color("3d241e" if lid>0 else "a65946"),pow(1.-v,6.))
					row.append([data[0],tint,Vector2(u,v),data[1]])
				fold.append(row)
			patch(fold,Vector3.FORWARD)
		for i in 51:
			var u=-.83+i*.035
			var data=lid_point(s,u,1.,0.)
			var lash=[]
			for j in 4:
				var row=[]
				var t=j/3.
				var p=data[0]+Vector3(s*.002*t*(.5+u),.0027*t*t*(.78+.3*sin(i*7.)),t*-.004)
				for k in [-1.,1.]:
					row.append([p+Vector3.RIGHT*k*.00031*(1.-t),Color("3f291c"),Vector2.ZERO,data[1]])
				lash.append(row)
			patch(lash,Vector3.FORWARD)
	node(3)
	start()
	for side in [-1.,1.]:
		for j in 117:
			var t=j/116.
			var thick=sin(PI*(.14+.86*t))
			var root=.017+t*.052
			var drift=.0021*sin(23.*j)*thick
			var strand=[]
			for k in 5:
				var row=[]
				var v=k*.25
				var u=t+v*(.057+.078*t)
				var y=1.571+.007*sin(u*PI*.91)-.002*t+drift+v*.0037*(1.-1.25*t)+.0008*sin(v*PI)
				for sign_x in [-1.,1.]:
					var x=side*(root+.052*(u-t)+sign_x*.00045*(1.-.84*v))
					row.append([Vector3(x,y,face_z(x,y)-.00064),Color("493127").lightened(.08*sin(j*5.)),Vector2(t,v)])
				strand.append(row)
			patch(strand,Vector3.FORWARD)
	node(4)

func scalp(a,v):
	# Roll the hairline over the temples, reveal the ear and taper at the nape.
	var ca=cos(a)
	var edge=-.16+.63*ca+.024*sin(3.*a+.9)+.012*cos(a*6.)-.16*bell(ca-.25,.12)
	edge+=.024*bell(a-.33,.18)+.024*sin(10.*a)*bell(a,.93)+.024*cos(17.*a)*bell(absf(a)-1.5,.42)
	var t=lerpf(edge,PI*.5,v)
	var volume=bell(ca-1.,.61)*sin(PI*v)
	var swept=sin(PI*v)*(.41+.22*cos(a+.54))
	var dir=a+swept
	var n=Vector3(sin(dir)*cos(t),sin(t),-cos(dir)*cos(t))
	var puff=(.007+.007*volume+.003*cos(a*5.+v*8.))*smoothstep(-.026,.19,v)
	var fold=.0021*bell(n.x-.27,.052)*smoothstep(.12,.59,n.y)*(1.-smoothstep(.15,.51,n.z))
	var p=Vector3(0,1.55,.011)+n*Vector3(.108,.161,.154)+n*(puff-fold)
	p.x-=.003*volume
	p.z+=.009*maxf(0.,n.z)
	return p

func hair():
	start()
	var shell=[]
	for j in 33:
		var row=[]
		var v=j/32.
		for i in 161:
			var a=TAU*i/160.-PI
			var p=scalp(a,v)
			if j==0: p=p.lerp(Vector3(0,1.54,0),.16)
			if j==1: p.y-=.0075
			row.append([p,Color("31231e"),Vector2(a*6.,v)])
		shell.append(row)
	patch(shell,Vector3.ZERO)
	# Fine baby hairs sit on the skin, between the larger swept locks.
	for i in 123:
		var a=-.91+i*.0149
		var root=scalp(a,.039)
		var end=scalp(a,-.004-.032*pow(.5+.5*cos(i*7.58),4.))
		var fine=[]
		for j in 8:
			var v=j/7.
			var p=root.lerp(end,v)
			p.x-=.006*sin(v*1.9)*(.64+.36*cos(i*3.6))
			p.z=lerpf(p.z,face_z(p.x,p.y)-.00079,smoothstep(.0,.88,v))
			var row=[]
			for s in [-1.,1.]:
				var point=p+Vector3.RIGHT*s*.00048*(1.-v)
				row.append([point,Color("594033"),Vector2(a,v)])
			fine.append(row)
		patch(fine,Vector3.FORWARD)
	var rng=RandomNumberGenerator.new()
	rng.seed=8933
	for i in 384:
		var a=rng.randf_range(-PI,PI)
		var w=rng.randf_range(.022,.081)
		var lift=rng.randf_range(.0014,.0059)
		var offset=rng.randf_range(-.012,.092)
		var length_v=rng.randf_range(.69,1.07)
		var hue=Color("281c18").lerp(Color("66432f"),rng.randf_range(.05,.64))
		var loose=i>272
		if loose:
			a=rng.randf_range(-1.6,1.6)
			offset=rng.randf_range(-.032,.023)
			w=rng.randf_range(.0018,.009)
			lift=rng.randf_range(.003,.009)
			length_v=.58
		var wave=rng.randf_range(-.067,.061)
		var lock=[]
		for j in 25:
			var v=j/24.
			var t=lerpf(offset,minf(length_v,.998),v)
			var s=sin(v*PI)
			var bend=wave*sin(5.*v+a*6.)+.048*sin(9.*v+a*2.)-.13*maxf(0.,cos(a))*(1.-v)*(1.-v)
			var row=[]
			for k in (2 if loose else 5):
				var f=(2.*k-1.) if loose else k*.5-1.
				var p=scalp(a+bend+w*f*pow(maxf(.0001,s),.49),t)
				var n=(p-Vector3(0,1.55,.01)).normalized()
				p+=n*(lift*(.24+.76*s)*(.91 if loose else 1.-f*f)-.0013)
				row.append([p,hue,Vector2(i*1.73+.5*f,v)])
			lock.append(row)
		patch(lock,Vector3.ZERO)
	# Short locks overlap the front contour and break up the edge above the ears.
	for i in 97:
		var a=rng.randf_range(-1.74,1.74)
		var temple=smoothstep(.7,1.43,absf(a))
		var hook=.049+.032*cos(4.*a+.23)
		var drop=(.019+.029*temple)*rng.randf_range(.31,1.)
		var w=rng.randf_range(.003,.021)
		var lock=[]
		for j in 19:
			var v=j/18.
			var row=[]
			var t=lerpf(-drop,.36,v)
			for k in 4:
				var f=2.*k/3.-1.
				var dir=a-hook*pow(1.-v,2.)+f*w*pow(sin(.999*PI*v),.66)
				var p=scalp(dir,t)
				var n=(p-Vector3(0,1.55,.01)).normalized()
				p+=n*(.004*sin(PI*v)*(1.-.51*f*f)-.002*v-.008*pow(1.-v,4.))
				row.append([p,Color("38251d"),Vector2(i+.5*f,v)])
			lock.append(row)
		patch(lock,Vector3.ZERO)
	node(2)
