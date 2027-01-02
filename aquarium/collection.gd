extends RefCounted

const Soft=preload("res://upholstery.gd")
var n

func bulb(p,r):
	var m=n.part(n,p.x,p.y,p.z,1,1,1,"fff1c4")
	m.mesh=SphereMesh.new()
	m.mesh.radius=r
	m.mesh.height=r*2.
	n.glow(m)

func build(host,i,a,b):
	n=host
	match i:
		44: driftwood()
		45,46: reading(i==46)
		47: sofa(a,b)
		48:
			n.contact(0,0,7.9,3.9)
			Soft.soften(n.part(n,0,.9,0,7.9,1.8,3.9,"392924"),.28)
			Soft.soften(n.part(n,0,1.83,0,8.6,.09,4.33,b),.046)
			var slab=Soft.soften(n.part(n,0,2.17,0,9.,.55,4.8,a),.15)
			preload("res://mineral.gd").apply(slab,1)
			tray(.0,2.45,.0)
		49: bar(a,b)
		50: stool(a,b)
	if i in [44,45,46]:
		var light=OmniLight3D.new()
		n.add_child(light)
		light.position=Vector3(-.45,6.4 if i==44 else 8.1,.94)
		light.omni_range=10.
		light.light_color=Color("ffd789")
		light.light_energy=3.

func trunk(t):
	return Vector3(.44+.22*sin(t*8.)-.25*t,.62+11.67*t,.16*cos(t*9.))

func driftwood():
	var base=Soft.soften(n.part(n,.3,.39,0,3.24,.78,2.7,"a69782"),.15)
	preload("res://mineral.gd").apply(base,3)
	# Uneven bark ridges spiral along the stem. The light follows the split.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 97:
		var t=j/96.
		for k in 33:
			var a=k*TAU/32.+.31*sin(t*14.)
			var r=(.38-.24*t+.038*sin(k*4.3+t*5.))*(1.+.22*cos(t*21.+k*.8))
			var out=Vector3(sin(a),0,cos(a))
			st.set_normal(out)
			st.set_color(Color("573629").lightened(.09*cos(k*3.+t*4.)).srgb_to_linear())
			st.add_vertex(trunk(t)+out*r)
			if j and k:
				var q=j*33+k
				for idx in [q-34,q-1,q,q-34,q,q-33]: st.add_index(idx)
	var m=MeshInstance3D.new()
	n.add_child(m)
	m.mesh=st.commit()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://villa_finish.gdshader")
	mat.set_shader_parameter("kind",2)
	m.material_override=mat
	var last
	for j in 33:
		var t=j*.0303
		var a=.36*sin(t*14.)
		var q=trunk(t)+Vector3(sin(a),0,cos(a))*(.39-.24*t)
		if j: n.glow(n.beam(n,last,q,.084+.045*cos(t*19.),"ffdfa4"))
		last=q
	for j in 3:
		var p=trunk(.42+j*.173)
		var dir=1. if j==1 else -1.
		for k in 5:
			var end=p+Vector3(dir*(.38+.11*sin(j+k)),.66-.102*k,.141*cos(j+k))
			n.beam(n,p,end,.154-.028*k,"593727")
			if k>0:
				var fork=p+Vector3(dir*.106,.57,.142)
				n.beam(n,p,fork,.057,"593727")
				n.beam(n,fork,fork+Vector3(dir*.24,.274,.137),.025,"593727")
			p=end

func reading(leaf):
	n.round_part(n,1.,.135,0,1.31,.27,"493328")
	n.round_part(n,1.,.30,0,1.22,.069,"b08a4e")
	n.round_part(n,1.,1.68,0,.71,2.78,"d7c6a5",.54)
	var last=Vector3(1.,3.,0.)
	for k in 36:
		var t=(k+1)/36.
		var p=Vector3(1.+.43*sin(t*3.7)-1.97*pow(t,5.),3.+(8.5 if leaf else 9.1)*sin(t*1.75),0.)
		n.beam(n,last,p,.111,"947545")
		last=p
	if not leaf:
		for j in 5:
			var at=last+Vector3((j-2)*.407,-.36*abs(j-2),.55*sin(2.4*j))
			var p=at-Vector3.UP*(1.8+posmod(j*3,5)*.75)
			n.beam(n,last,at,.058,"c79a55")
			n.beam(n,at,p,.028,"947545")
			bulb(p,.329)
		return
	n.round_part(n,.0,4.11,0,1.78,.24,"563927")
	n.round_part(n,.0,3.96,0,1.72,.065,"c69a56")
	var hub=last-Vector3.UP*.72
	n.beam(n,last,hub,.074,"66432d")
	bulb(hub-Vector3.UP*.77,.43)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 17:
		var t=j/16.
		for k in 97:
			var a=k*TAU/96.
			var r=1.27*t*(1.+.053*cos(a*9.))
			st.add_vertex(hub+Vector3(r*cos(a),-.91*t*t+.147*t*sin(a*9.),r*sin(a)))
			if j and k:
				var q=j*97+k
				for idx in [q-98,q-1,q,q-98,q,q-97]: st.add_index(idx)
	st.generate_normals()
	var shade=n.part(n,0,0,0,1,1,1,"99a463")
	shade.mesh=st.commit()
	shade.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	shade.material_override.backlight_enabled=true
	shade.material_override.backlight=Color("e9bb6c")

func sofa(a,b):
	preload("res://house_collection.gd").new().build(n,47,n.finish_index)
	Soft.soften(n.part(n,0,.43,0,15.,.82,5.6,b),.27)
	Soft.soften(n.part(n,0,1.26,0,15.92,1.23,6.16,a),.46,true)
	for i in [-1,0,1]:
		Soft.soften(n.part(n,i*4.52,2.18,.48,4.48,1.04,5.07,a),.43,true)
		Soft.soften(n.part(n,i*4.53,3.72,-2.21,4.49,3.66,1.39,a),.55,true).rotation.x=-.112
	for side in [-1,1]:
		Soft.soften(n.part(n,side*7.36,2.58,0,1.21,2.74,6.11,a),.57,true)
		Soft.soften(n.part(n,side*5.15,3.89,-.56,2.48,2.51,.97,"b18555" if side>0 else "daceb6"),.36,true,true).rotation=Vector3(-.23,.21*side,.15*side)

func tray(x,h,z):
	n.round_part(n,x,h+.05,z,1.14,.1,"bc9556")
	for j in [-1.,1.]:
		n.round_part(n,x+.44*j,h+.31,z,.25,.45,"ecdfc4",.31)
		n.round_part(n,x+.44*j,h+.54,z,.263,.012,"723c28")

func bar(a,b):
	for y in [.18,3.31,6.48,6.94]:
		var top=y>6.7
		var m=n.round_part(n,0,y,0,2.96 if top else 2.69,6.18 if y==3.31 else .31,b)
		m.scale.x=2.61
		if y==3.31 or top: preload("res://mineral.gd").apply(m,1 if top else 2)
	var strip=n.round_part(n,0,.39,0,2.7,.091,"ffdd99")
	strip.scale.x=2.61
	n.glow(strip)
	tray(.0,7.1,.0)
	var petals=[]
	for j in [-1.,1.]:
		n.round_part(n,4.72*j,7.96,0,.592,1.74,"d7b47d",.33)
		n.round_part(n,4.72*j,8.82,0,.36,.046,"634927")
		for k in 13:
			var p=Vector3(j*4.72,8.6,0)
			var q=p+Vector3(cos(k*2.4),1.62+.65*sin(k),sin(k*2.4))
			n.beam(n,p,q,.035,"667547")
			var turn=Basis(Vector3.UP,k*2.4)*Basis(Vector3.BACK,.49+.45*sin(k))
			petals.append([q,turn,Vector3(.21,.23,.21),"d29c3a"])
			for i in 9:
				var rot=turn*Basis(Vector3.UP,i*2.4)*Basis(Vector3.BACK,.48+.071*i)
				petals.append([q-rot.x*.165,rot,Vector3(.42,.093,.24),a if i%2 else "fff9e3"])
			petals.append([q.lerp(p,.41)-turn.x*.19,turn,Vector3(.69,.083,.28),"536a38"])
	var mesh=SphereMesh.new()
	mesh.radial_segments=10
	mesh.rings=5
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mesh.material=mat
	var mm=MultiMesh.new()
	mm.mesh=mesh
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.instance_count=petals.size()
	for k in petals.size():
		var v=petals[k]
		mm.set_instance_transform(k,Transform3D(v[1].scaled_local(v[2]),v[0]))
		mm.set_instance_color(k,Color(v[3]).srgb_to_linear())
	var bouquet=MultiMeshInstance3D.new()
	bouquet.multimesh=mm
	n.add_child(bouquet)

func stool(a,b):
	for j in 4:
		var v=Vector3(cos(j*PI*.5),0,sin(j*PI*.5))
		n.beam(n,v*1.21,v*.89+Vector3.UP*4.26,.112,b)
	var rest=n.part(n,0,1.55,0,1,1,1,b)
	rest.mesh=TorusMesh.new()
	rest.mesh.inner_radius=1.08
	rest.mesh.outer_radius=1.19
	n.round_part(n,0,4.19,0,1.37,.18,b)
	Soft.soften(n.part(n,0,4.59,0,2.84,.72,2.76,a),.35,true)
	Soft.soften(n.part(n,0,5.51,-1.22,2.8,2.07,.54,a),.26,true)
