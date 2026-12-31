extends RefCounted

# All shore props go through the same per-reach MultiMesh batches as the original banks.
static func shore(w,side,z,f):
	var x=w.bend(z)+w.width(z)*side*f
	return Vector3(x,w.ground(x,z),z)

static func fringe(w,base,top,r):
	# Fan roots and broken layers of glossy leaves underneath the rainforest canopy.
	for i in 6:
		var a=base.z+i*2.4
		var d=Vector3(cos(a),0,sin(a))
		var tip=base+d*(r*4.8+.53)
		tip.y=w.ground(tip.x,tip.z)-.1
		var elbow=base.lerp(tip,.72)+Vector3.UP*(.72+.28*sin(a))
		w.limb(base.lerp(top,.32),elbow,r*.57,"563a29")
		w.limb(elbow,tip,r*.38,"674128")
		var p=base+d*1.3
		p.y=w.ground(p.x,p.z)
		for j in 8:
			var theta=j*2.4+i
			var v=Vector3(cos(theta),0,sin(theta))
			var size=.52+.19*cos(3.7*j+base.z)
			var b=p+v*size+Vector3.UP*size*(1.07+.63*sin(theta))
			w.limb(p,b,.019,"577133")
			w.piece("leaf",b,Vector3(.171,.039,size),["316337","558235","84a23d","3b804a"][j%4],Vector3(.32*sin(a+j),PI*.5-theta,.19))
		if i%2==1:
			var b=base.lerp(top,.47)+d*1.63
			w.limb(base.lerp(top,.31),b,.11,"523720")
			w.piece("willow",b,Vector3(1.32,2.3+sin(a),1.34),"488336",Vector3(0,a,.13))

static func poplar(w,p):
	var h=w.rand(4.1,10.)
	var lean=Vector3(w.rand(-.64,.64),h,w.rand(-.53,.53))
	w.limb(p-Vector3.UP*.37,p+lean*.93,h*.023,"715140")
	if absf(p.x)<w.BANK_LIMIT+1.: w.trunks.append([p,h*.023])
	var hue=Color(["aca32b","718638","c28631","839839","b66926"][w.rng.randi()%5])
	for i in 9:
		var d=Vector3(cos(i*2.4),0.,sin(i*2.4))
		var pos=p+lean*(.39+.074*i)+d*h*w.rand(.021,.11)*(1.-i*.066)
		w.limb(p+lean*(.27+.074*i),pos,h*.009,"765538")
		w.piece("leaf",pos,Vector3(.097,.176,.102)*h*w.rand(.74,1.23),hue.darkened(.22-.024*i),Vector3(d.z*.28,i,d.x*-.28))
		for j in 4:
			var a=i+j*1.67
			var off=Vector3(.094*cos(a),.12*sin(a*2.4),.084*sin(a))*h
			w.piece("leaf",pos+off,Vector3(.058,.075,.065)*h,hue.darkened(.33-.026*i+.09*cos(a)),Vector3(a,i,.31))

static func reeds(w,p):
	for j in 13:
		var a=p+Vector3(w.rand(-.79,.79),0.,w.rand(-1.51,1.51))
		a.y=w.ground(a.x,a.z)
		if a.y<-.38: continue
		var h=w.rand(.38,1.47)
		w.piece("sedge",a,Vector3(.81,h,.81),["938036","989632","778336"][j%3],Vector3(0,j,0))
		var b=a+Vector3(.17,h,.12)
		w.limb(a,b,.009,"9c853f")
		for k in 5:
			var tip=b+Vector3(.043*cos(2.4*k)+.032*k,.056*k,.038*sin(2.4*k))
			w.piece("leaf",tip,Vector3(.027,.12,.03),["f9e3ac","dac188","fff4d3"][j%3],Vector3(.17,k*.41,-.44))

static func skiff(w,p):
	# Curved gunwales, ribs, cross seats, a split-bamboo canopy and a resting sweep.
	p.y=.126
	for i in 25:
		var t=i/12.-1.
		var beam=.19+.61*(1.-t*t)
		var b=p+Vector3(0,.21*pow(t,4.),t*2.47)
		w.piece("timber",b-Vector3.UP*.11,Vector3(beam*1.87,.17,.219),"6c4025")
		for side in [-1.,1.]:
			w.piece("timber",b+Vector3(side*beam,.022,0),Vector3(.104,.35,.229),"8c4b21",Vector3(0,-side*t*.47,-side*.22))
			w.piece("timber",b+Vector3(side*(beam+.04),.204,0),Vector3(.129,.05,.232),"d39649",Vector3(0,-side*t*.47,0))
		if i in [4,10,19]: w.piece("timber",b+Vector3.UP*.12,Vector3(beam*2,.095,.32),"ae7538")
	for j in 19:
		var a=PI*j/18.
		var r=Vector3(.74*cos(a),.2+.88*sin(a),.56)
		w.piece("timber",p+r,Vector3(.065,.16,1.95),"c29450" if j%2 else "a87637",Vector3(0,0,a))
		for z in [-.38,.56,1.5]:
			w.piece("timber",p+r*1.045+Vector3.BACK*(z-.56),Vector3(.084,.18,.05),"654028",Vector3(0,0,a))
	w.limb(p+Vector3(-1.79,-.24,-2.3),p+Vector3(.56,.7,-.63),.046,"67412b")
	var post=p+Vector3(.84,-.72,-2.48)
	w.limb(post,post+Vector3.UP*2.37,.09,"5a301f")
	w.limb(post+Vector3.UP*1.04,p+Vector3(0,.35,-2.45),.026,"d2a156")
	w.piece("leaf",post+Vector3.UP*1.97,Vector3(.165,.22,.165),"de4320")

static func valley(w):
	for side in [-1.,1.]:
		for i in 76:
			var z=w.rand(-106.,104.)
			var x=w.clear_path(side*w.rand(21.,37.),z)
			poplar(w,Vector3(x,w.ground(x,z)-.12,z))
			if i%3==1: reeds(w,shore(w,side,z,w.rand(.94,1.08)))
		for i in 185:
			var z=w.rand(-106.,106.)
			var p=shore(w,side,z,w.rand(1.04,1.46))
			var h=w.rand(.12,.54)
			for j in 9:
				var a=p+Vector3(w.rand(-1.,1.),0,w.rand(-1.,1.))
				a.y=w.ground(a.x,a.z)
				w.piece("sedge",a,Vector3(.65,h,.65),"95a035",Vector3(0,j,0))
				if j%2:
					var b=a+Vector3(.05,h*.82,.01)
					w.limb(a,b,.005,"6f7a2f")
					w.piece("leaf",b,Vector3(.047,.028,.047),"ffca33" if i%3 else "fff6bd")
		w.flush()
	for z in [-132.,-19.,33.,96.,147.]:
		skiff(w,shore(w,1 if z<60 else -1,z,.72))
	# A long continuous folded skyline behind the alluvial terrace.
	for side in [-1.,1.]:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const W=23
		for i in 381:
			var z=i-190.
			var spine=11.+5.*sin(.058*z+2.*side)+2.6*cos(.135*z)+1.23*sin(.42*z)
			for j in W:
				var x=31.+j*2.55+2.*sin(.093*z+j*.2)
				var scar=sin(1.22*z+j*.19)+.68*cos(z*.68-j*.31)
				var y=spine*smoothstep(1.1,6.2,j+scar*.62)+maxf(0.,j-8.)*(.76+.62*cos(z*.08+side))+.45*scar
				var hue=Color("ab5931").lerp(Color("e0aa62"),.5+.34*sin(y*3.2+.31*z)+.11*scar)
				if j>=6: hue=Color("797f42").lerp(Color("c19253"),.5+.4*cos(z*.19))
				st.set_color(hue)
				st.add_vertex(Vector3(x*side,y-1.2,z))
				if i*j:
					var k=i*W+j
					for ix in ([k-W-1,k-W,k,k-W-1,k,k-1] if side>0 else [k-W-1,k,k-W,k-W-1,k-1,k]): st.add_index(ix)
		st.generate_normals()
		var node=MeshInstance3D.new()
		node.mesh=st.commit()
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://bank_surface.gdshader")
		mat.set_shader_parameter("surface",3)
		node.material_override=mat
		w.add_child(node)

static func extend(w,d):
	w.rng.seed=2208+int(d)*13+int(w.river)*341+int(w.local)*105
	for j in 128:
		var side=1 if j%2 else -1
		var z=d*w.rand(109.,184.)
		var p=shore(w,side,z,w.rand(1.24,2.32 if w.river else 2.13))
		p.x=w.clear_path(p.x,z)
		p.y=w.ground(p.x,z)
		var edge=shore(w,side,z,w.rand(.76,1.08))
		if j%9==0:
			var cover=shore(w,side,z,.34)
			var size=w.rand(.39,.68)
			w.stone(cover.x,z,size)
			var lee=cover+w.current(cover).normalized()*size*1.28
			lee.y=w.ground(lee.x,lee.z)+.21
			w.bucket(w.shelters,lee,[lee,true])
		if w.river:
			if j%15==0: w.flora.willow(w,p,side)
			elif j%3==0: poplar(w,p)
			if j%3==1 or (d>0. and side>0): reeds(w,edge)
			if d<0 and side==1 and p.x>29.:
				var h=w.rand(3.,7.6)+3.*sin(z*.17)
				for k in 5:
					var root=p+Vector3(.65*sin(k*4.),h*(k*.415-1.),.57*cos(k))
					w.piece("scar",root,Vector3(3.25-.13*k,h*.51,4.14),["994322","b57035","9a5128"][k%3],Vector3(.07,z*.17,.052))
				w.piece("leaf",p+Vector3.UP*h,Vector3(1.82,.54,1.33),"7f8132")
		elif w.local:
			if d>0 and j%4==1:
				poplar(w,p)
				for k in 8:
					var b=p+Vector3(w.rand(-2.,2.),w.rand(3.7,5.7),w.rand(-2.,2.))
					w.limb(p+Vector3.UP*2.5,b,.093,"563928")
					w.piece("leaf",b,Vector3(1.39,.75,1.34),["b33815","e88625","e6a229"][k%3])
			else: w.tree_at(p.x,z)
			w.stone(edge.x,z,w.rand(.15,.83))
		else:
			w.tree_at(p.x,z)
			if d>0 and j%4==1:
				for k in 8:
					var q=shore(w,side,z+w.rand(-.78,.78),w.rand(.41,.79))
					if q.y>-.19: continue
					q.y=.031
					w.piece("leaf",q,Vector3(.22,.018,.19),"659244",Vector3(0,k,.065))
					if k==0:
						for b in 10:
							var t=b*TAU/10.
							w.piece("leaf",q+Vector3(.043*cos(t),.042,.043*sin(t)),Vector3(.029,.079,.027),"ffb3b7",Vector3(.88,PI*.5-t,0))
			elif d<0 and j%6==0:
				var apex=edge+Vector3(0,w.rand(4.,7.),0)
				w.limb(p,apex,.158,"603e26")
				for b in 12:
					var a=apex.lerp(p,b*.045)
					w.piece("willow",a,Vector3(.85,w.rand(1.4,3.8),.81),"538336",Vector3(0,b,.05))
		for k in 6:
			var q=shore(w,side,z+k*.21,w.rand(.59,1.15))
			if w.river: w.piece("pondweed" if q.y<-.37 else "sedge",q,Vector3(.85,w.rand(.29,.78),.85),"768e35",Vector3(0,k,0))
			else: w.plants(q.x,q.z,q.y<-.25)
		if j%42==41: w.flush()
	if w.local and d<0.:
		for side in [-1.,1.]:
			for j in 16:
				var a=j*PI/31.
				var p=Vector3(w.bend(-140.)+side*9.*cos(a),9.*sin(a)-1.,-140.)
				w.piece("boulder",p,Vector3(1.64,1.53,w.rand(1.31,2.4)),"857970",Vector3(.19,a,.26))
				if j>8: w.piece("leaf",p+Vector3.UP*1.16,Vector3(1.31,.6,1.34),"63762e")
	# Close the horizon beyond the playable bend.
	for i in 17:
		var x=w.rand(-32.,32.)
		w.piece("boulder",Vector3(x,0,d*w.rand(179.,188.)),Vector3(10.,w.rand(5.,16.),10.),"ac7343" if w.river else "52674b")
