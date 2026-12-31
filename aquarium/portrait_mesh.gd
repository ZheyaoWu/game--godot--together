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
			st.set_uv2(row[i][3]*Vector2(.852,.81) if row[i].size()>3 else Vector2.ZERO)
			# Scale about the eye line so all face parts and the dive mask stay aligned.
			var p=row[i][0]-Vector3(0,1.55,0)
			st.add_vertex(p*Vector3(.817,.852,.81)+Vector3(0,1.55,-.016))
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
	[1.421,.001,.079,-.079],[1.424,.026,.092,-.042],
	[1.433,.049,.102,.013],[1.451,.068,.108,.059],
	[1.474,.081,.111,.092],[1.496,.091,.11,.119],
	[1.518,.096,.112,.136],[1.539,.097,.113,.143],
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
	z+=.004*bell(u-.039,.024)*bell(y-1.552,.014)
	z-=.004*cheek*bell(y-1.525+.003*sin(29.*x),.021)
	z-=.005*bell(u-.039,.032)*bell(y-1.57,.009)
	z+=.001*bell(u-.069,.013)*bell(y-1.485,.023)
	# Dorsum, tip, alae, columella and the groove above the upper lip.
	z-=.010*bell(x,.012+.006*bell(y-1.56,.02))*bell(y-1.531,.037)
	z-=.014*bell(x,.0135)*bell(y-1.510,.011)
	z-=.008*bell(u-.014,.006)*bell(y-1.505,.007)
	z-=.003*bell(x,.0047)*bell(y-1.50,.007)
	z-=.0019*bell(u-.005,.004)*bell(y-1.489,.009)
	z-=.004*bell(x,.029)*bell(y-1.476,.015)
	z+=.003*bell(u-.031,.005)*bell(y-1.475,.006)
	z-=.003*bell(x,.023)*bell(y-1.438,.012)
	# The malar pad, tear trough and muzzle do not follow a single oval.
	z-=.002*bell(u-.032,.022)*bell(y-1.538,.0045)
	z+=.001*bell(u-.035,.022)*bell(y-1.533+.125*(u-.036),.0035)
	z+=.0015*bell(u-.02-(1.501-y)*.52,.0045)*bell(y-1.492,.014)
	z+=.001*bell(u-.022,.0029)*bell(y-1.506,.0055)
	z-=.003*bell(x-.001,.014)*bell(y-1.556,.028)
	z+=.0028*bell(x,.018)*bell(y-1.459,.005)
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
			var warm=.34*bell(u-.056,.03)*bell(y-1.522,.018)+.25*bell(x,.021)*bell(y-1.51,.013)
			var dye=skin.lerp(Color("c77062"),warm*f)
			var shade=.22*bell(u-.038,.028)*bell(y-1.554,.017)
			shade+=.09*bell(u-.036,.027)*bell(y-1.541,.004)
			shade+=.23*bell(y-1.5,.0033)*bell(x,.019)+.1*bell(u-.019,.003)*bell(y-1.505,.007)
			shade+=.11*bell(y-1.461,.004)*bell(x,.023)+.15*bell(y-1.618,.016)
			shade+=.14*bell(u-.031,.005)*bell(y-1.475,.004)
			shade+=.055*bell(u-.035,.024)*bell(y-1.532,.005)
			shade+=.18*bell(u-.036,.022)*bell(y-1.575-.003*sin(x*61.),.0045)
			shade+=.084*bell(u-.02-(1.501-y)*.52,.006)*bell(y-1.493,.013)
			dye=dye.darkened(.54*shade*f+.16*(1.-smoothstep(1.421,1.436,y)))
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
				var x=s*(.009+.0033*cos(a)*r)
				var y=1.501+.0018*r*sin(a)+.0011*r*cos(a)
				row.append([Vector3(x,y,face_z(x,y)-.00064),Color("743c31").lerp(Color("bc755a"),pow(r,3.)),Vector2(r,a)])
			nostril.append(row)
		patch(nostril,Vector3.FORWARD)
		var lip=[]
		for j in 13:
			var row=[]
			for i in 65:
				var u=i/32.-1.
				var v=j/12.
				var x=.029*u
				var seam=1.475+.0048*u*u+.00026*cos(PI*u*2.1)+.00052*u
				var size=.004+.0022*bell(absf(u)-.27,.21) if s>0. else .0067-.0006*cos(PI*u*2.1)
				var y=seam+s*v*(1.-u*u)*size
				var z=face_z(x,y)-.00039-(1.-u*u)*(.0018 if s>0 else .0022)*sin(v*2.72+.29)
				var dye=Color("a8574b" if s>0 else "c5756a").darkened(.56*pow(1.-v,6.))
				dye=dye.lerp(skin,.83*smoothstep(.45,.96,v))
				row.append([Vector3(x,y,z),dye,Vector2(u,v)])
			lip.append(row)
		patch(lip,Vector3.FORWARD)
	node(0)
	eyes()

# Upper lid travels across the cornea. UV2 stores the local closing offset.
func lid_point(s,u,lid,v):
	var h=pow(maxf(0.,1.-u*u),.79)
	var x=s*(.0375+.021*u)
	var line=1.552+.0022*u+.00048*s
	var upper=h*(.0095-.0014*u)
	var lower=h*(.0061+.0005*u)
	var y=line+lid*((upper if lid>0 else lower)+v*.0075*h)
	var depth=(.0015+.0038*h)*pow(1.-v,1.6)
	var z=face_z(x,y)-depth-.00035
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
				row.append([p,Color.WHITE,Vector2((p.x-s*.037)/.0109,(p.y-1.553+.00048*-s)/.0109)])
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
					tint=tint.darkened((.17 if lid>0 else .092)*bell(v-.57,.13)*(1.-u*u))
					tint=tint.darkened(.09*v*(1.-u*u))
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
				var p=data[0]+Vector3(s*.002*t*(.5+u),.0039*t*t*(.78+.3*sin(i*7.)),t*-.004)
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
			var root=.014+t*.049
			var drift=.0016*sin(23.*j)+.00041*cos(8.*j)*thick
			var strand=[]
			for k in 5:
				var row=[]
				var v=k*.25
				var u=t+v*(.057+.078*t)
				var y=1.574+.006*sin(u*PI*.83)+.0007*side-.005*t*t+drift+v*.0053*(1.-1.25*t)+.0008*sin(v*PI)
				for sign_x in [-1.,1.]:
					var x=side*(root+.052*(u-t)+sign_x*.00066*(1.-.87*v))
					row.append([Vector3(x,y,face_z(x,y)-.00064),Color("4e382f").lightened(.08*sin(j*5.)),Vector2(t,v)])
				strand.append(row)
			patch(strand,Vector3.FORWARD)
	node(4)

func scalp(a,v):
	var ca=cos(a)
	var edge=-.145+.56*ca+.027*sin(3.*a+.9)+.012*cos(a*6.)-.127*bell(ca-.34,.115)
	edge+=.052*bell(a-.24,.16)+.011*sin(14.*a)*bell(a,.94)+.062*bell(ca-.02,.13)
	var t=lerpf(edge,PI*.5,v)
	var n=Vector3(sin(a)*cos(t),sin(t),-ca*cos(t))
	var puff=(.0045+.003*cos(a*5.+v*8.))*smoothstep(-.04,.23,v)
	var p=Vector3(0,1.55,.008)+n*Vector3(.114,.165,.159)+n*puff
	p.z+=.005*maxf(0.,n.z)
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
			if j==0:p=p.lerp(Vector3(0,1.54,0),.12)
			var part=bell(p.x-.019,.0036)*smoothstep(1.633,1.66,p.y)
			row.append([p,Color("281c18").lerp(Color("93634c"),part*.62),Vector2(a*6.,v)])
		shell.append(row)
	patch(shell,Vector3.ZERO)
	# Swept sections part above the right brow. Short tapered strips bridge
	# the roots, break the silhouette and trail past the ear independently.
	var rng=RandomNumberGenerator.new()
	rng.seed=90078
	for i in 896:
		var fine=i>=294
		var a=rng.randf_range(-PI,PI)
		if fine and i%3: a=rng.randf_range(-1.94,1.94)
		var side=signf(a-.22)
		var front=bell(a-.22,1.15)
		var fly=fine and i%11==0
		var w=rng.randf_range(.024,.086) if not fine else rng.randf_range(.0009,.0051)
		var lift=rng.randf_range(.0029,.014) if not fine else rng.randf_range(.006,.019)
		if fly:lift+=.003
		var offset=rng.randf_range(-.062,.072) if not fine else rng.randf_range(-.084,.10)
		if absf(a)>1.06 and absf(a)<1.38 and fine:offset-=.03
		var bend=rng.randf_range(.61,.91)
		var wave=rng.randf_range(.016,.11)
		var hue=Color("241916").lerp(Color("76523b"),rng.randf_range(.06,.59))
		var length_v=rng.randf_range(.77,1.01) if not fine else rng.randf_range(.35,.91)
		var lock=[]
		for j in 25:
			var v=j/24.
			var t=lerpf(offset,length_v,v)
			var s=sin(PI*v)
			var dir=a-(a-.22)*bend*smoothstep(-.12,.86,t)*bell(a,1.78)
			dir-=side*(.16+.13*front)*sin(v*PI)+wave*sin(t*8.+a*3.)
			var row=[]
			for k in (2 if fine else 5):
				var f=2.*k-1. if fine else k*.5-1.
				var p=scalp(dir+w*f*pow(maxf(.0001,s),.56),t)
				var n=(p-Vector3(0,1.55,.008)).normalized()
				var volume=lift*(.17+.83*sin(PI*v))*(1.-(.0 if fine else .77)*f*f)
				p+=n*(volume-.003-.009*pow(1.-v,4.)-.012*pow(v,9.))
				p.y-=.024*front*s*bell(t-.12,.21)
				row.append([p,hue,Vector2(i*1.77+.5*f,v)])
			lock.append(row)
		patch(lock,Vector3.ZERO)
	# Downy roots hug the brow rather than hovering off its surface.
	for i in 187:
		var a=rng.randf_range(-.98,.98)
		var root=scalp(a,.042)
		var end=scalp(a,rng.randf_range(-.064,.006))
		var strand=[]
		for j in 8:
			var v=j/7.
			var p=root.lerp(end,v)
			p.x+=signf(a-.22)*.008*sin(v*1.6)
			p.z=lerpf(p.z,face_z(p.x,p.y)-.00061,smoothstep(.0,.88,v))
			var row=[]
			for s in [-1.,1.]:
				row.append([p+Vector3.RIGHT*s*.00031*(1.-v),Color("503328"),Vector2(a,v)])
			strand.append(row)
		patch(strand,Vector3.FORWARD)
	# Wisps take their own paths off the compact cap, ending near the
	# outer brow or cheekbone. Small groups follow a common curved guide.
	for bundle in 28:
		var side=1. if bundle%2 else -1.
		var angle=side*rng.randf_range(.67,1.32)
		var curl=rng.randf_range(.08,.28)
		var length_t=rng.randf_range(.062,.214)*smoothstep(.24,1.1,absf(angle))
		for strand in 9:
			var a=angle+rng.randf_range(-.034,.034)
			var w=rng.randf_range(.000084,.00057)
			var lower=length_t*rng.randf_range(.62,1.24)
			var wave=rng.randf_range(.02,.098)
			var tip=[]
			for j in 19:
				var u=j/18.
				var v=lerpf(.37,-lower,u)
				var theta=a-side*(curl*(1.-u)+wave*sin(7.*u))
				var p=scalp(theta,v)
				var n=(p-Vector3(0,1.55,.005)).normalized()
				p+=n*(.011*sin(PI*u)-.004)
				p.x+=side*.005*sin(u*6.2)
				var crosswise=Vector3(cos(theta),.21,sin(theta))
				var row=[]
				for k in [-1.,1.]:
					row.append([p+crosswise*k*w*(1.-u),Color("563625"),Vector2(a+k*.022,u)])
				tip.append(row)
			patch(tip,Vector3.ZERO)
	# Long side-swept fringe. Each layer fans from the part and ends
	# separately, with fine filaments along the outside of the lock.
	for i in 167:
		var group=i%9
		var fine=i>61
		var w=rng.randf_range(.00008,.00038) if fine else rng.randf_range(.0008,.0036)
		var end=rng.randf_range(.81,1.03)
		var fall=-.006+.005*group+rng.randf_range(-.004,.004)
		var tint=Color("31211d").lerp(Color("855d40"),rng.randf_range(.0,.39))
		var strands=[]
		for j in 29:
			var v=j/28.
			var u=v*end
			var a=.28-1.64*u+.015*group*sin(PI*u)
			var t=.246-.18*sin(PI*.84*u)+.033*cos(group*.61)*u
			var p=scalp(a,t)
			p+=Vector3(0,-fall,-.001)*sin(PI*u)
			p+=Vector3(0,0,.004*group/8.)*sin(PI*u)
			p.x-=.003*sin(PI*u)
			var row=[]
			for signum in [-1.,1.]:
				var spread=Vector3(.27,.97,.13)*signum*w*pow(maxf(.0001,sin(PI*v)),.73)
				row.append([p+spread,tint,Vector2(i+signum*.32,v)])
			strands.append(row)
		patch(strands,Vector3.FORWARD)
	node(2)
