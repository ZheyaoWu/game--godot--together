extends Node3D
# Two batches for all the masonry, trim, loose rock and vegetation.
var batches=[[],[]]
var rng=RandomNumberGenerator.new()

func piece(p,d,c,turn=Vector3.ZERO,round_shape=false):
	batches[int(round_shape)].append([Transform3D(Basis.from_euler(turn).scaled_local(d),p),Color(c).srgb_to_linear()])

func finish():
	var orb=SphereMesh.new()
	orb.radial_segments=8
	orb.rings=4
	for k in 2:
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=[BoxMesh.new(),orb][k]
		m.instance_count=batches[k].size()
		for i in m.instance_count:
			m.set_instance_transform(i,batches[k][i][0])
			m.set_instance_color(i,batches[k][i][1])
		var node=MultiMeshInstance3D.new()
		node.multimesh=m
		var paint=StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo=true
		paint.roughness=.92
		node.material_override=paint
		add_child(node)
	batches.clear()

func base(left,right,start,end):
	piece(Vector3((right+left)*.5,-10.,(start+end)*.5),Vector3(right-left,9.4,end-start),"897463")
	piece(Vector3((right+left)*.5,-5.48,(start+end)*.5),Vector3(right-left+.48,.41,end-start+.48),"bfab87")

func shutter(x,z,index):
	var tint=["387370","417674","33635c","386668"][index]
	var flower=["ed4777","fff6df","e4496c","fe9061"][index]
	piece(Vector3(x-.25,3.5,z),Vector3(.29,7.6,6.5),"563f33")
	for s in [-1,1]:
		piece(Vector3(x-.52,3.5,z+s*3.04),Vector3(.45,7.8,.36),"ac6744")
		piece(Vector3(x-.52,3.5+s*3.82,z),Vector3(.54,.39,6.85),"f5d3a0")
		for i in 13:
			piece(Vector3(x-.43,.23+i*.54,z+s*1.5),Vector3(.28,.44,2.64),tint,Vector3(0,0,.46))
	piece(Vector3(x-.59,3.5,z),Vector3(.37,7.4,.28),"784431")
	for s in [-1,1]:
		for y in [.44,6.64]:
			piece(Vector3(x-.75,y,z+s*2.61),Vector3(.12,.21,1.14),"543c2e")
	if index==2: return
	piece(Vector3(x-.85,-.83,z),Vector3(1.46,1.09,6.97),"ac5234")
	piece(Vector3(x-.85,-.36,z),Vector3(1.68,.24,7.26),"e18d5d")
	for i in 14:
		var p=Vector3(x-1.24,.15,z+(i-6.5)*.49)
		var n=rng.randi_range(1,4)+(3 if i%6==0 else 0)
		for j in n:
			var q=p+Vector3(-minf(j*.53,.62),-.36*j,.2*sin(i+j))
			var a=rng.randf_range(-1.2,1.2)
			piece(q,Vector3(.82,.72,.83),["448149","749c40","296854"][j%3],Vector3(.4,i,.35),true)
			piece(q+Vector3(-.29,.15,.19),Vector3(.54,.21,.93),"92b837",Vector3(a,.63,.28),true)
			if (j==0 or rng.randf()<.24) and rng.randf()<.73:
				var bud=q+Vector3(-.46,.38,0)
				for k in 5:
					var b=a+TAU*k/5.
					piece(bud+Vector3(0,sin(b),cos(b))*.16,Vector3(.19,.28,.43),flower,Vector3(-b,.25,.18),true)
				piece(bud+Vector3.LEFT*.08,Vector3.ONE*.21,"ffba42",Vector3.ZERO,true)

func facade(x,start,end,top,doors):
	var length=end-start
	var mid=(start+end)*.5
	piece(Vector3(x-.51,top+.18,mid),Vector3(2.52,.54,length+.83),"6b4731")
	piece(Vector3(x-.47,top-.66,mid),Vector3(.79,1.17,length),"b26a3c")
	piece(Vector3(x-.92,top-.29,mid),Vector3(.22,.19,length+.22),"ffdb9d")
	var count=ceili(length/.73)
	for i in count:
		var z=start+(i+.5)*length/count
		piece(Vector3(x-.84,top+.55,z),Vector3(2.85,.39,length/count+.04),["b75c40","d6794c","c06043"][rng.randi_range(0,2)],Vector3(0,0,.24))
		if i%3==0: piece(Vector3(x-.95,top-.4,z),Vector3(1.56,.41,.36),"62402c",Vector3(0,0,.26))
	for i in 5:
		var z=start+i*length/4.
		if doors and z>-.5 and z<16.5: continue
		piece(Vector3(x-.31,(top-5.)*.5,z),Vector3(.53,top+5.,.53),"855538")
		piece(Vector3(x-.61,(top-5.)*.5,z-.12),Vector3(.09,top+5.,.12),"c88d5d")
	for i in 4:
		var z=start+(i+.5)*length/4.
		if length<31. or (doors and z<20.): continue
		shutter(x,z,i)
		if top>13.:
			var y=(top+6.6)*.5
			piece(Vector3(x-.24,y,z),Vector3(.24,2.47,5.73),"78523c")
			for j in 9:
				piece(Vector3(x-.43,y,z+(j-4)*.59),Vector3(.3,2.28,.26),"c78a58")
			for side in [-1,1]:
				piece(Vector3(x-.52,y+side*1.22,z),Vector3(.61,.23,6.12),"ffe0aa")
	for j in 7:
		var cursor=start
		while cursor<end:
			var w=minf(end-cursor,rng.randf_range(1.5,4.1))
			var lo=cursor
			var hi=cursor+w
			if doors:
				if lo<0.: hi=minf(hi,-.25)
				else: lo=maxf(lo,16.25)
			if hi-lo>.05:
				piece(Vector3(x-.39,-8.9+j*.91,(lo+hi)*.5),Vector3(rng.randf_range(.62,.85),.87,hi-lo-.045),["ae8f73","c8ac87","957d6b","d1b696"][rng.randi_range(0,3)])
			cursor+=w

var mid_x
var radius
var rear
func land(x,z):
	var west=1.-smoothstep(-39.,-11.,x)
	var lip=lerpf(rear+9.,39.,west)+4.*sin(x*.14)+2.*sin(x*.33)
	var t=smoothstep(lip,lip+70.+18.*sin(.076*x),z)
	var y=-6.35+(.6*sin(x*.29)+1.6*sin(x*.11+z*.13)+.45*cos(z*.46))*smoothstep(lip-9.,lip+9.,z)
	y+=8.*smoothstep(84.,125.,absf(x-mid_x))*(.67+.32*sin(x*.15+z*.08))
	# Leave room for the sunken koi pond beneath the timber deck.
	y-=6.65*smoothstep(-80.,-74.,x)*(1.-smoothstep(-18.,-11.,x))*(1.-smoothstep(30.,33.,z))
	y=lerpf(-5.14,y,smoothstep(-8.,-1.,z))
	y=lerpf(y,-67.,t)
	return lerpf(y,-66.,smoothstep(radius-46.,radius,absf(x-mid_x)))

func beach():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var depth=ceili((rear+112.)/3.)
	for i in range(-int(radius/4.),int(radius/4.)):
		for j in depth:
			for id in [0,1,3,0,3,2]:
				var x=mid_x+(i+(id&1))*4.
				var z=-8.+(j+(id>>1))*3.
				var y=land(x,z)
				var col=Color("537548").lerp(Color("a7b746"),.5+.26*sin(.42*x+z*.31)+.22*cos(z*.28))
				col=col.lerp(Color("d6a873"),smoothstep(22.,41.,-y))
				col=col.lerp(Color("ffe1a1"),smoothstep(41.,52.,-y))
				st.set_color(col.srgb_to_linear())
				st.add_vertex(Vector3(x,y,z))
	st.generate_normals()
	var node=MeshInstance3D.new()
	node.mesh=st.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=mat
	add_child(node)
	for i in 660:
		var x=rng.randf_range(mid_x-radius,mid_x+radius)
		var z=rng.randf_range(1.,rear+92.)
		if x> -83. and x<mid_x+84. and z<(34. if x< -16. else rear+3.): continue
		var y=land(x,z)
		if y< -60.: continue
		var p=Vector3(x,y,z)
		var size=rng.randf_range(2.,6.)
		if y< -19. or rng.randf()<.24:
			piece(p,Vector3(1.6,1.21,1.64)*size,["90745f","ba9774","776a5e"][i%3],Vector3(.21,x,.33),true)
			continue
		if absf(x-mid_x)>90. and rng.randf()<.26:
			var h=rng.randf_range(8.,19.)
			piece(p+Vector3.UP*h*.17,Vector3(.85,h*.67,.85),"654736")
			piece(p+Vector3.UP*h*.57,Vector3(size,h,size),"275743",Vector3(0,x,.09),true)
		for k in 5:
			var q=p+Vector3(cos(k*2.4),0,sin(k*2.4))*size*.53
			q.y=land(q.x,q.z)
			var width=size*rng.randf_range(.58,1.22)
			piece(q,Vector3(1.32,1.31,1.1)*width,["577b38","739136","95ab47","487647","365f42"][k],Vector3(.16,x,.25),true)

		if y> -12. and x< -11. and x> -84.:
			for k in 16:
				var angle=k*2.4
				var pos=p+Vector3(cos(angle),0,sin(angle))*size*.86
				pos.y=land(pos.x,pos.z)+.27
				piece(pos,Vector3(.52,1.75,.22),["597737","99b442","729337"][k%3],Vector3(.6,angle,.34),true)

func build(a):
	rng.seed=631
	var left=a.ward_center-a.ward_half
	rear=a.back+40.
	var sea=int(a.shop.state.vista)==2
	base(-11.,a.right_edge,-8.,a.back)
	base(a.right_edge,a.right_edge+a.brood.length,-8.,16.)
	base(left,left+2.*a.ward_half,a.back,rear)
	# Perimeter beams stay clear of the actual pond basin.
	for s in [-1,1]:
		base(-78.9,-11.1,7.+s*22.68,9.+s*22.68)
		base(-46.+s*32.9,-44.+s*32.9,-13.8,29.8)
	if sea:
		facade(-11.,-8.,a.back,11.+a.gallery.taller,true)
		facade(left,a.back,rear,a.ward_top,false)
		mid_x=a.gallery.extent*.5
		radius=ceili(maxf(195.,(a.gallery.extent+22.)*1.7)/4.)*4.
		beach()
	finish()
