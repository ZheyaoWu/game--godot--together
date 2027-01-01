extends RefCounted

# Local heights share the gallery's 6.8 units/metre. The centre of the wall
# art is 1.5 m above finished floor. No transverse trim enters the walking zone.
static func dress(s,right,top,rear,opening):
	var style=s.index
	if style!=4: preload("res://loft.gd").new().layout(right,rear,style).stairs(s,top)
	var p=s.palette
	var span=right+11.
	var mid=right-span*.5
	var cut=preload("res://home_plan.gd").CORNER[style]
	var angle=Vector3(0,PI*.25,0)
	if cut>0.:
		var center=Vector3(right-cut*.5,(top-5.)*.5,rear-cut*.5)
		var face=Vector3(1,0,1).normalized()
		var tangent=Vector3(1,0,-1).normalized()
		var width=cut*sqrt(2.)
		s.piece(0,center-face*.17,Vector3(width,top+5.,.144),p[3],angle)
		for side in [-1.,1.]:
			var edge=center+tangent*(width*.5-.44)*side
			s.piece(4,edge-face*.31,Vector3(.24,top+5.,.18),p[4],angle)
			s.piece(0,edge-face*.42,Vector3(.06,top+4.,.092),"ffe7bc",angle,true)
		for i in 7:
			var reed=center+tangent*(i-3)*.67-face*.36
			reed.y=5.1+.45*sin(i*.95)
			s.piece(4,reed,Vector3(.19,4.3+1.59*cos(i*1.7),.19),p[4],angle)
	# The seating area gets a low, warm pool of light after sunset.
	var lamp=OmniLight3D.new()
	s.zone.add_child(lamp)
	lamp.position=Vector3(18,9.2,28)
	lamp.light_color=Color(["ffedcd","ffe4bd","ffedcc","ffbe79","ffd79e","ffebcf","ffdc9c"][style])
	lamp.omni_range=26.
	lamp.light_energy=[1.92,2.38,1.8,3.24,3.67,3.51,2.89][style]
	lamp.light_specular=.27
	lamp.shadow_enabled=false
	if style==0:
		for j in 5:
			s.box(Vector3(mid,top-.36,-1.+j*1.14),Vector3(span-.42,.47,.29),p[0])
	elif style==1:
		# A shallow elliptical vault with two stepped, gilded reveals.
		for z in [14.7,rear-7.7]:
			for j in 48:
				var a=PI*j/48.
				var b=PI*(j+1)/48.
				var u=Vector3(mid+(span*.5-.34)*cos(a),top-5.6+5.*sin(a),z)
				var v=Vector3(mid+(span*.5-.34)*cos(b),top-5.6+5.*sin(b),z)
				var rot=Vector3(0,0,atan2(v.y-u.y,v.x-u.x))
				s.piece(0,(u+v)*.5,Vector3(u.distance_to(v)+.16,.64,1.2),"ebdabd",rot)
				for side in [-1.,1.]:
					s.piece(4,(u+v)*.5+Vector3(0,-.19,side*.61),Vector3(u.distance_to(v)+.08,.062,.05),p[4],rot)
	elif style==2:
		for x in [17.,35.]:
			s.box(Vector3(x,top-.42,27.),Vector3(.56,1.64,22.7),p[1])
		for z in [16.,38.]:
			s.box(Vector3(26.,top-.42,z),Vector3(18.6,1.64,.52),p[1])
		for j in 7:
			s.box(Vector3(26.,top+.14,16.+j*22./6.),Vector3(18.,.41,.21),p[1])
		for j in 3:
			s.box(Vector3(21.5+j*4.5,top-.04,27.),Vector3(.19,.39,22.),p[1])

	elif style>=5:
		preload("res://salons_stone.gd").dress(s,right,top,rear,opening)
	elif style==4:
		preload("res://loft.gd").dress(s,right,top,rear)
	else:
		# A floating walnut canopy with recessed light blades above the lounge.
		var w=span-9.
		s.box(Vector3(mid,top-1.17,28.),Vector3(w,.27,18.),"44332b")
		for j in ceili(w/.71):
			var x=mid-w*.5+.35+j*.71
			s.box(Vector3(x,top-1.46,28.),Vector3(.32,.51,17.98),p[1])
		for z in [19.,37.]:
			s.box(Vector3(mid,top-1.41,z),Vector3(w,.75,.34),p[0])
			s.box(Vector3(mid,top-1.81,z),Vector3(w,.08,.19),"ffdb94",true)
		for j in 6:
			var x=right-.48
			var y=.48+j*1.84
			s.box(Vector3(x,y,25.),Vector3(.96,.18,14.),p[1])
			s.box(Vector3(x-.48,y,25.),Vector3(.052,.038,14.),p[4])
			for k in 26:
				var h=1.+.41*sin(5.4*k+2.2*j)
				if k%9<2: continue
				s.box(Vector3(x,y+.09+h*.5,18.6+k*.501),Vector3(.72,h,.42),["bc7950","9a9883","52423b","395556","ccaf83"][(k*k+j*2)%5])
