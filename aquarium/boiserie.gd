extends RefCounted

# Local +X faces into the room. Sweep one moulding along the jambs and arch.
var st=SurfaceTool.new()

func path(r,cap,base,inset):
	var width=r-inset
	var points=[Vector2(base+inset,-width)]
	if cap<0.: return [points[0],Vector2(cap-inset,-width),Vector2(cap-inset,width),Vector2(base+inset,width)]
	for i in 65:
		var a=PI*i/64.
		points.append(Vector2(cap+sin(a)*width,-cos(a)*width))
	points.append(Vector2(base+inset,width))
	return points

func emit(p,depth,tone,normal):
	st.set_normal(normal)
	st.set_uv(Vector2(p.y,p.x))
	st.set_color(Color(tone,tone,tone))
	st.add_vertex(Vector3(depth,p.x,p.y))

func sweep(r,cap,base,profile):
	var outer=path(r,cap,base,profile[0][0])
	for j in range(1,profile.size()):
		var from=profile[j-1]
		var to=profile[j]
		var inner=path(r,cap,base,to[0])
		for i in outer.size():
			var v=(outer[i]-outer[i-1]).normalized()
			var inward=Vector3(0,-v.y,v.x)
			var n=(Vector3.RIGHT*(to[0]-from[0])-inward*(to[1]-from[1])).normalized()
			for k in [0,3,1,0,2,3]:
				var row=from if k<2 else to
				emit((outer if k<2 else inner)[i-1+(k%2)],row[1],row[2],n)
		outer=inner
	for i in outer.size():
		for pt in [Vector2((base+cap)*.5,0),outer[i],outer[i-1]]:
			emit(pt,profile[-1][1],.84,Vector3.RIGHT)

func build(s,edge,side,z,r,cap):
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	sweep(r,cap,.18,[[0.,-.094,.42],[.062,.092,.83],[.09,.133,1.],[.145,.137,.98],[.18,.11,.94],[.211,.046,.68],[.24,.044,.51],[.26,.098,.79],[.29,.112,1.],[.325,.087,.91],[.36,-.005,.55],[.41,-.026,.41],[.46,-.026,.64],[.53,.027,.98],[.55,.032,.97],[.59,.003,.83]])
	sweep(r,-.93,-4.48,[[0.,-.082,.53],[.085,.08,1.],[.155,.092,.91],[.24,.003,.46],[.32,-.021,.63],[.41,.014,.92]])
	st.index()
	var panel=MeshInstance3D.new()
	panel.mesh=st.commit()
	s.zone.add_child(panel)
	panel.position=Vector3(edge,0,z)
	if side>0: panel.rotation.y=PI
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://boiserie.gdshader")
	mat.set_shader_parameter("paint",Color(["f1ede3","fff8ef","e1e8da","594238"][s.index]))
	mat.set_shader_parameter("radius",r)
	mat.set_shader_parameter("spring",cap)
	panel.material_override=mat
	# All relief is placed in the frame's tangent plane, in front of the inset.
	var ceramic=["f4eee0","fff9f1","e4e8da","906e56"][s.index]
	var shadow=["b1a592","c4b29b","a3ad97","402d25"][s.index]
	var crown=Vector3(edge-side*.102,cap+r-1.28,z)
	for hand in [-1.,1.]:
		for i in 13:
			var a=hand*(.144+i*.065)
			var axis=Vector3(0,cos(a),sin(a))
			var p=Vector3(edge-.072*side,cap,z)+axis*(r-1.11)
			s.piece(1,p,Vector3(.148,.076,.36),shadow,Vector3(-a,0,0))
			for flank in [-1.,1.]:
				var size=(1.-.44*pow(i/12.,2))*(1.+.089*cos(i*2.4))
				var q=p+axis*.166*flank*size
				var angle=-a-.76*flank*hand
				s.piece(3,q,Vector3(.194,.188,.526)*size,ceramic,Vector3(angle,0,0))
				s.piece(1,q-Vector3.RIGHT*side*.083*size,Vector3(.046,.034,.443)*size,shadow,Vector3(angle,0,0))
		# Tapering scroll below each branch, tangent to the shell.
		var prev=crown
		for i in 41:
			var t=i/40.
			var a=-TAU*t*1.12-PI*.5
			var q=crown+Vector3(side*.042,-.56+(1.-t)*.53*cos(a),hand*(1.12+.76*(1.-t)*sin(a)))
			if i==0:
				prev=q
				continue
			var d=q-prev
			var thick=.032+.092*(1.-t)
			s.piece(1,(prev+q)*.5,Vector3(thick*1.5,thick,d.length()*1.34),ceramic,Vector3(-atan2(d.y,d.z),0,0))
			prev=q
		s.piece(3,prev,Vector3(.15,.18,.18),s.palette[4])
		for i in 6:
			var a=hand*i*.22
			if hand<0 and i==0: continue
			var q=crown+Vector3(-side*.028,cos(a)*.42-.51,sin(a)*.397)
			s.piece(3,q,Vector3(.279,.76-.041*i,.138),ceramic,Vector3(a,0,0))
		for signum in [-1.,1.]:
			var corner=Vector3(edge-side*.056,-2.705+signum*1.07,z+hand*(r-.706))
			for i in 3:
				var a=hand*(.28+.49*i)
				var q=corner-Vector3(0,signum*cos(a),sin(a))*.217
				s.piece(1,q,Vector3(.12,.59,.117),ceramic,Vector3(signum*a,0,0))
	s.piece(3,crown+Vector3(-side*.12,-.54,0),Vector3(.24,.396,.292),s.palette[4])
