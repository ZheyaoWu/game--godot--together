extends RefCounted

# Local +Y up, -Z forward. Keep all submeshes direct children so field_face()
# can move them with the mask to the existing neck joint.
var count=0
var host
var st
var skin=Color("deab86")
func start():
	count=0
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

func node(mode):
	var piece=MeshInstance3D.new()
	piece.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://portrait_skin.gdshader")
	mat.set_shader_parameter("mode",mode)
	piece.material_override=mat
	host.add_child(piece)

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
			if n.dot(aim)<0.:n=-n
			st.set_normal(n if n.length_squared()>.7 else aim)
			st.set_color(row[i][1].srgb_to_linear())
			st.set_uv(row[i][2])
			st.add_vertex(row[i][0])
			count+=1
			if i*j:
				var k=base+j*stride+i
				for idx in [k-stride-1,k-stride,k,k,k-1,k-stride-1]:st.add_index(idx)

func bell(x,w):
	return exp(-x*x/(w*w))

func width(y):
	var t=(y-1.555)/.146
	return .111*sqrt(maxf(.00001,1.-t*t))*(.815+.185*smoothstep(1.421,1.521,y))

func face_z(x,y):
	var t=(y-1.555)/.146
	var c=sqrt(maxf(0.,1.-pow(x/width(y),2.)))
	var z=.012-.145*sqrt(maxf(0.,1.-t*t))*pow(c,.68)
	var cheek=absf(x)-.053
	z-=.039*bell(y-1.444,.049)*c
	z+=.009*bell(cheek+.009,.027)*bell(y-1.553,.014)
	z-=.007*bell(cheek,.039)*bell(y-1.513,.025)
	z-=.005*bell(cheek+.006,.043)*bell(y-1.573,.012)
	z-=.017*bell(x,.012)*bell(y-1.532,.034)
	z-=.021*bell(x,.014)*bell(y-1.509,.012)
	z-=.011*bell(absf(x)-.014,.008)*bell(y-1.504,.008)
	z-=.005*bell(x,.032)*bell(y-1.474,.012)
	return z

func build(b):
	host=b
	start()
	var head=[]
	for j in 121:
		var t=PI*(j/120.-.5)
		var y=1.555+.146*sin(t)
		var row=[]
		for i in 193:
			var a=TAU*i/192.
			var x=width(y)*sin(a)
			var z=face_z(x,y) if cos(a)>0. else .012-.129*cos(t)*cos(a)
			var cheek=bell(absf(x)-.062,.031)*bell(y-1.512,.018)*maxf(0.,cos(a))
			var dye=skin.lerp(Color("c16b5a"),.41*cheek)
			var front=maxf(0.,cos(a))
			dye=dye.darkened(front*(.28*bell(y-1.501,.0034)*bell(x,.018)+.093*bell(absf(x)-.015,.006)*bell(y-1.513,.014)))
			dye=dye.darkened(.19*bell(y-1.61,.025)*front+.14*bell(absf(x)-.039,.025)*bell(y-1.54,.009))
			dye=dye.darkened(.15*bell(absf(x)-.043,.027)*bell(y-1.552,.018))
			dye=dye.darkened(.38*bell(absf(x)-.011,.005)*bell(y-1.501,.002))
			dye=dye.darkened(.21*bell(y-1.453,.008)*bell(x,.027))
			row.append([Vector3(x,y,z),dye,Vector2(i/192.,j/120.)])
		head.append(row)
	patch(head,Vector3.ZERO)
	for s in [-1.,1.]:
		var ear=[]
		for j in 15:
			var row=[]
			var r=(j+.01)/14.01
			for i in 37:
				var a=TAU*i/36.
				var x=s*(.106+(.018*cos(a)+.005*sin(a))*r)
				var z=-.006-.009*bell(r-.79,.147)-.005*bell(r-.43,.15)+.003*cos(a)
				var y=1.526+.031*r*sin(a)
				row.append([Vector3(x,y,z),skin.darkened(.29*(1.-r)),Vector2(r,a)])
			ear.append(row)
		patch(ear,Vector3.FORWARD)
		for lid in [-1.,1.]:
			var skin_fold=[]
			for j in 7:
				var row=[]
				for i in 33:
					var u=i/16.-1.
					var v=j/6.
					var h=1.-u*u
					var x=s*(.043+.023*u)
					var y=1.551+.002*u+lid*h*((.008 if lid>0 else .0053)+v*.008)
					var z=face_z(x,y)-.001-(.002+.002*h)*pow(1.-v,2)
					var dye=skin.lerp(Color("502c23"),(.95 if lid>0 else .52)*pow(1.-v,6))
					dye=dye.darkened(.21*bell(v-.78,.13)*h)
					row.append([Vector3(x,y,z),dye,Vector2(u,v)])
				skin_fold.append(row)
			patch(skin_fold,Vector3.FORWARD)
	for s in [-1.,1.]:
		var lip=[]
		for j in 7:
			var row=[]
			for i in 49:
				var u=i/24.-1.
				var v=j/6.
				var x=.032*u
				var y=1.474+.0038*u*u+s*v*(1.-u*u)*(.0053+.0017*bell(absf(u)-.28,.23))
				var z=face_z(x,y)-.00045-.0032*(1.-u*u)*sin(v*2.7+.34)
				var dye=Color("ae6256" if s>0 else "c77a67").darkened(.58*pow(1.-v,5.))
				row.append([Vector3(x,y,z),dye,Vector2(u,v)])
			lip.append(row)
		patch(lip,Vector3.FORWARD)
	node(0)
	start()
	for s in [-1.,1.]:
		var eye=[]
		for j in 15:
			var row=[]
			for i in 33:
				var u=i/16.-1.
				var v=j/14.
				var x=s*(.043+.023*u)
				var y=1.551+.002*u+(1.-u*u)*lerpf(-.0053,.008,v)
				var z=face_z(x,y)-.002-(1.-u*u)*(.0009+.0041*sin(PI*v))
				row.append([Vector3(x,y,z),Color.WHITE,Vector2((x-s*.043)/.009,(y-1.552)/.009)])
			eye.append(row)
		patch(eye,Vector3.FORWARD)
	node(1)
	hair()

func scalp(a,v):
	var edge=-.279+.709*cos(a)+.049*sin(a*3.)+.028*cos(a*7.)
	var t=lerpf(edge,PI*.5,v)
	var turn=a+.37*v+.26*sin(PI*v)
	var ridge=.0034*cos(14.*a+1.4*v)+.0013*sin(31.*a)
	var tuft=.019*bell(cos(a)-1.,.39)*sin(PI*v)
	return Vector3((.121+ridge)*sin(turn)*cos(t),1.553+(.163+ridge)*sin(t)+tuft,.01-(.164+ridge+tuft)*cos(turn)*cos(t))

func hair():
	start()
	var shell=[]
	for j in 33:
		var row=[]
		var v=j/32.
		for i in 161:
			var a=i*TAU/160.
			row.append([scalp(a,v),Color("392720"),Vector2(a,v)])
		shell.append(row)
	patch(shell,Vector3.ZERO)
	for i in 93:
		var a=TAU*i/93.
		var lock=[]
		for j in 21:
			var row=[]
			var v=j/20.
			var t=lerpf(-.003-.031*bell(cos(a)-1.,.36)*pow(.5+.5*sin(i*13.73),4.),.98,v)
			for k in 5:
				var f=k*.5-1.
				var angle=a+.052*f*(.046+.95*pow(maxf(0.,sin(v*PI)),.48))+.045*sin(5.*v+a*7.)
				var p=scalp(angle,t)
				p+=.006*(1.-f*f)*(.16+.84*sin(v*PI))*(p-Vector3(0,1.555,0)).normalized()
				row.append([p,Color("38211a").lerp(Color("6c4630"),.47+.31*sin(i*8.)),Vector2(angle,v)])
			lock.append(row)
		patch(lock,Vector3.ZERO)
	for s in [-1.,1.]:
		var brow=[]
		for j in 4:
			var row=[]
			for i in 24:
				var u=i/23.
				var x=s*(.017+.058*u)
				var y=1.573+.006*sin(PI*u)-.002*u+(j-1.5)*(.0021-.00186*u*u)*smoothstep(0.,.17,u)
				row.append([Vector3(x,y,face_z(x,y)-.001),Color("573827"),Vector2(x*10.,u)])
			brow.append(row)
		patch(brow,Vector3.FORWARD)
	node(2)
