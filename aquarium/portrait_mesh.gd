extends RefCounted

# Local +Y up, -Z forward. Keep all submeshes direct children so field_face()
# can move them with the mask to the existing neck joint.
var count=0
var st
var skin=Color("f3c3a7")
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
	[1.421,.001,.079,-.079],[1.424,.018,.092,-.042],
	[1.433,.037,.103,.013],[1.451,.059,.108,.059],
	[1.474,.077,.111,.092],[1.496,.089,.11,.119],
	[1.518,.096,.112,.136],[1.539,.098,.113,.143],
	[1.554,.098,.114,.144],[1.576,.098,.119,.143],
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
	var z=-depth*pow(c,.57)
	z+=.0027*bell(u-.04,.03)*bell(y-1.55,.019)
	z-=.003*bell(u-.052,.031)*bell(y-1.52,.025)
	z-=.007*bell(x,.012)*bell(y-1.529,.032)
	z-=.012*bell(x,.010)*bell(y-1.509,.011)
	z-=.002*bell(x,.018)*bell(y-1.478,.012)
	z+=.0016*bell(x,.019)*bell(y-1.461,.006)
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
			var warm=.46*bell(u-.056,.033)*bell(y-1.523,.016)+.29*bell(x,.015)*bell(y-1.509,.01)
			var dye=skin.lerp(Color("f38980"),warm*f)
			var shade=.14*bell(u-.04,.028)*bell(y-1.565,.014)
			shade+=.11*bell(y-1.503,.004)*bell(x,.009)+.11*bell(y-1.624,.019)
			dye=dye.darkened(shade*f+.15*(1.-smoothstep(1.421,1.439,y)))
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
		var lip=[]
		for j in 13:
			var row=[]
			for i in 65:
				var u=i/32.-1.
				var v=j/12.
				var x=.023*u
				var seam=1.479+.0038*u*u+.00026*cos(PI*u*2.1)+.00052*u
				var size=.002+.0011*bell(absf(u)-.27,.21) if s>0. else .0044-.0006*cos(PI*u*2.1)
				var y=seam+s*v*(1.-u*u)*size
				var z=face_z(x,y)-.00039-(1.-u*u)*(.0018 if s>0 else .0022)*sin(v*2.72+.29)
				var dye=Color("b75852" if s>0 else "f29181").darkened(.68*pow(1.-v,3.))
				dye=dye.lerp(skin,.83*smoothstep(.45,.96,v))
				row.append([Vector3(x,y,z),dye,Vector2(u,v)])
			lip.append(row)
		patch(lip,Vector3.FORWARD)
	node(0)
	eyes()

# Upper lid travels across the cornea. UV2 stores the local closing offset.
func lid_point(s,u,lid,v):
	var h=pow(maxf(0.,1.-u*u),.79)
	var x=s*(.0405+.0275*u)
	var line=1.551+.003*u+.00048*s
	var upper=h*(.016+.00045*u)
	var lower=h*(.0118+.0003*u)
	var y=line+lid*((upper if lid>0 else lower)+v*.0088*h)
	var depth=(.0015+.0038*h)*pow(1.-v,1.6)
	var z=face_z(x,y)-depth-.00035
	return [Vector3(x,y,z),Vector2(-(upper+lower),-.009*h)*pow(1.-v,1.7) if lid>0 else Vector2.ZERO]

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
				row.append([p,Color.WHITE,Vector2((p.x-s*.0385)/.0147,(p.y-1.553+.00048*-s)/.0165)])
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
					tint=tint.lerp(Color("24182c" if lid>0 else "9b554e"),(1.-smoothstep(.24+.1*u,.39+.1*u,v)) if lid>0 else pow(1.-v,5.))
					row.append([data[0],tint,Vector2(u,v),data[1]])
				fold.append(row)
			patch(fold,Vector3.FORWARD)
		# Lashes follow the same blink curve as the upper lid.
		for j in 5:
			var u=.54+.092*j
			var data=lid_point(s,u,1.,0.)
			var lash=[]
			for i in 7:
				var t=i/6.
				var p=data[0]+Vector3(s*t*(.003+j*.0012),.0048*t*t+.001*t,-.0018*t)
				var row=[]
				for k in [-1.,1.]:
					row.append([p+Vector3.UP*k*.00195*(1.-t),Color("261829"),Vector2.ZERO,data[1]])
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
				var y=1.578+.006*sin(u*PI*.83)+.0007*side-.005*t*t+drift+v*.0053*(1.-1.25*t)+.0008*sin(v*PI)
				for sign_x in [-1.,1.]:
					var x=side*(root+.052*(u-t)+sign_x*.00066*(1.-.87*v))
					row.append([Vector3(x,y,face_z(x,y)-.00064),Color("422733").lightened(.08*sin(j*5.)),Vector2(t,v)])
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
	# Curved, tapered locks. The broad centre catches a ribbon of skylight.
	var rng=RandomNumberGenerator.new()
	rng.seed=90214
	for layer in 3:
		var n=[41,34,86][layer]
		for i in n:
			var a=TAU*(i+.43*layer)/n-PI
			var front=bell(a,1.03)
			var part=.24
			var curl=signf(a-part)
			var spread=rng.randf_range(.102,.205) if layer<2 else rng.randf_range(.006,.034)
			var length_v=rng.randf_range(.12,.32)+.115*bell(absf(a)-1.16,.29)
			var end=-length_v+.064*front+.10*bell(absf(a)-.45,.26)
			if absf(a)<.77:
				end=lerpf(-.274,-.164,bell(absf(a)-.45,.29))+rng.randf_range(-.043,.064)
			if layer==1: end+=.082
			var lift=rng.randf_range(.011,.021)+layer*.004
			var curve=rng.randf_range(.061,.21)
			var tone=Color("241d33").lerp(Color("88534a"),rng.randf_range(.26,.81))
			var rowset=[]
			for j in 29:
				var t=j/28.
				var u=lerpf(.94,end,t)
				var q=sin(t*PI)
				var phi=a-(a-part)*front*.82*(1.-t)-curl*curve*sin(t*PI*1.39)+.063*sin(t*6.+a)+.138*front*t*t*t
				var row=[]
				for k in 7:
					var f=(k-3)/3.
					var theta=phi+spread*f*pow(maxf(.00001,q),.69)
					var pt=scalp(theta,u)
					var normal=(pt-Vector3(0,1.55,.008)).normalized()
					var depth=lift*(1.-.58*f*f)*pow(q if q>0. else .0001,.57)
					pt+=normal*(depth+.004+layer*.00072+.003*t-.019*pow(1.-t,5.))
					pt.x+=curl*.012*t*t*(1.-front)
					pt.z-=.006*t*t*front
					row.append([pt,tone,Vector2(f,t)])
				rowset.append(row)
			patch(rowset,Vector3.ZERO)
	node(2)
