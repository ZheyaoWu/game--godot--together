extends RefCounted

static func dress(s,right,top,rear,opening):
	var blue=s.index==5
	var p=s.palette
	var h=top+4.8
	for x in [5.,35.]:
		s.pool_of_light(Vector3(x,8.7,34.),"ffdbad",17.,3.6)
	# Slim vertical lights wash the tall back wall from above the artwork.
	var art_x=20. if blue else 19.
	for side in [-1.,1.]:
		var rail=Vector3(art_x+side*5.43,h*.5-5.,rear-.39)
		if absf(rail.x-opening)<6.: continue
		s.piece(4,rail,Vector3(.115,h,.12),p[4])
		s.box(rail+Vector3(.16*side,0,0),Vector3(.077,h,.113),"ffdda7",true)
	s.pool_of_light(Vector3(art_x,9.,rear-3.2),"ffdaae",12.,3.3)
	var mid=(right-11.)*.5
	if blue:
		# Slatted bays alternate with luminous cross beams.
		for j in 5:
			var z=4.+j*11.8
			s.box(Vector3(mid,top-.28,z),Vector3(right+16.,.49,10.3),"342723")
			for i in 26:
				var x=20.+(i-12.5)*1.54
				s.box(Vector3(x,top-.65,z),Vector3(.38,.56,10.29),p[1])
			for x in [1.,39.]:
				s.box(Vector3(x,top-.99,z),Vector3(.144,.073,10.19),"ffd185",true)
			s.box(Vector3(mid,top-.59,z+5.6),Vector3(right+19.,1.11,1.31),"b58157")
	else:
		# Continuous curved light coves flank the floral bar.
		for side in [-1.,1.]:
			var last
			for j in 97:
				var t=j/96.
				var q=Vector3(19.+side*(13.+3.3*sin(t*TAU-1.9)),top-.23,lerpf(-5.,rear-4.,t))
				if j:
					var rot=Vector3(0,atan2(q.x-last.x,q.z-last.z),0)
					var d=q.distance_to(last)
					s.piece(0,(q+last)*.5,Vector3(2.33,.58,d+.14),"ddc9b2",rot)
					s.piece(0,(q+last)*.5-Vector3.UP*.32,Vector3(.23,.08,d+.029),"ffe5bb",rot,true)
					s.piece(4,(q+last)*.5+Vector3(.23,-.34,0),Vector3(.074,.09,d+.029),p[4],rot)
				last=q
	# Stone piers frame the garden window. Keep the glass door clear.
	for k in 4:
		var z=19.6+(rear-24.)*k/3.
		var center=Vector3(-10.05,h*.5-5.,z)
		s.box(center,Vector3(.27,h,6.45),p[1])
		var slab=MeshInstance3D.new()
		slab.mesh=BoxMesh.new()
		slab.mesh.size=Vector3(.25,h-1.,5.48)
		slab.position=center+Vector3.RIGHT*.192
		preload("res://mineral.gd").apply(slab,0 if blue else 2)
		s.zone.add_child(slab)
		for side in [-1.,1.]:
			s.piece(4,center+Vector3(.24,0,side*2.87),Vector3(.19,h,.15),p[4])
			s.box(center+Vector3(.28,0,side*3.17),Vector3(.16,h,.092),"ffd798",true)
		if blue:
			for j in 7:
				s.box(center+Vector3(.33,0,(j-3)*.69),Vector3(.25,h,.175),p[1])
