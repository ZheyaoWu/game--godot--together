extends RefCounted
# Vertical accents stay beyond the edit plane and out of the doorway.
# Positions on the upper walls are measured from the finished floor.
var s
var timber
var gilt
var wash
var trim

func dress(host,right,top,rear,opening):
	s=host
	timber=s.palette[1]
	gilt=s.palette[4]
	wash=s.palette[2]
	trim=s.palette[3]
	var stairs=s.staircase
	var end=stairs.first if stairs.has_river else 16.
	var height=top-1.7
	# Portal and ribbed tympanum around the nursery, including the tall
	# return wall behind the first turn of the migration tank.
	for ends in [Vector2(-7.7,6.),Vector2(15.39,end)]:
		var w=ends.y-ends.x
		if w<1.2: continue
		var center=(ends.y+ends.x)*.5
		s.box(Vector3(right-.188,(height-5.)*.5,center),Vector3(.118,height+5.,w),trim)
		for j in ceili(w/.61):
			var z=ends.x+.26+j*.61
			if z>ends.y-.11 or (z>1.1 and z<4.41): continue
			s.box(Vector3(right-.32,(height-5.)*.5,z),Vector3(.16,height+4.9,.17),timber)
		for y in [-4.63,10.73,height-.3]:
			s.box(Vector3(right-.44,y,center),Vector3(.23,.24,w),gilt)
			s.box(Vector3(right-.47,y-.154,center),Vector3(.21,.064,w),"ffce88",true)
		if center>16.:
			medallion(Vector3(right-.54,6.,center),minf(7.3,w*.36))
			s.pool_of_light(Vector3(right-3.65,6.7,center),"ffdba1",17.,4.1)
	var door=Vector3(right-.27,10.84,10.7)
	s.box(door,Vector3(.48,.51,10.23),timber)
	s.box(door+Vector3(-.27,-.12,0),Vector3(.086,.081,9.83),"ffdb93",true)
	for j in 13:
		var u=(j-6)*.692
		var len=height-11.
		s.box(door+Vector3(0,.29+len*.5,u),Vector3(.25,len,.49),timber)
	s.pool_of_light(Vector3(right-4.,8.8,10.7),"ffca84",16.,4.7)

	# A floating frieze above the rear wall, below the reading gallery.
	var edge=stairs.left-1.
	var start=opening+6.
	var span=edge-start
	if span>5.:
		var c=Vector3(start+span*.5,15.24,rear-.68)
		s.box(c,Vector3(span,.53,1.01),timber)
		s.box(c+Vector3(0,-.32,-.37),Vector3(span,.12,.14),"ffe2ab",true)
		var count=ceili(span/12.)
		for j in count:
			var x=start+span*(j+.5)/count
			var h=height-16.4
			s.box(Vector3(x,16.+h*.5,rear-.46),Vector3(span/count-.19,h,.26),trim)
			for offset in [-.43,.43]:
				s.piece(4,Vector3(x+span/count*offset,16.+h*.5,rear-.62),Vector3(.054,h,.08),gilt)
			if j%2==0:
				s.pool_of_light(Vector3(x,13.,rear-4.),"ffd69b",15.,3.76)
				for b in 3: s.vine(Vector3(x+.84*b,15.62,rear-1.25),j+3*b)
	if stairs.has_river:
		for x in [stairs.left+12.,stairs.left+36.]:
			s.pool_of_light(Vector3(x,9.5,stairs.edge+10.),"ffcd8e",17.,4.1)
			for j in 4: s.vine(Vector3(x+j*.64,16.61,stairs.edge-.4),j+3)
	# Light the full run of aquarium benches, even with the drapes closed.
	for x in [16.,51.,89.]:
		s.box(Vector3(x,top-.73,-3.),Vector3(26.,.36,.48),timber)
		s.box(Vector3(x,top-.95,-3.),Vector3(25.6,.085,.24),"ffda9c",true)
		s.pool_of_light(Vector3(x,8.,3.),"ffe1b2",24.,3.2)
	# Suspended shades are independent so a saved dining table can move.
	s.bake()
	s.start(Vector3.ZERO)
	s.shades=s.zone
	var p=Vector3.ZERO
	var cap=top-(1.94 if s.index==3 else .81)
	for j in [-1.,0.,1.]:
		var bulb=p+Vector3(5.43*j,9.82+absf(j)*1.32+.34*j,.56*j)
		var span_y=cap-bulb.y
		s.piece(9,bulb+Vector3.UP*span_y*.5,Vector3(.055,span_y,.055),timber)
		s.piece(3,bulb,Vector3(1.31,1.7,1.31),"ffe3a9",Vector3.ZERO,true)
		var r=2.46 if j==0 else 1.92
		var basket=s.index in [0,2,4]
		var n=36 if basket else 17
		for k in n:
			var a=k*TAU/n
			var dir=Vector3(cos(a),0,sin(a))
			var q=bulb+Vector3.UP*3.5+dir*.45
			for level in 9:
				var t=(level+1)/9.
				var radius=lerpf(.45,r,smoothstep(0.,1.,t))+.24*sin(t*PI)
				var next=bulb+Vector3.UP*(3.5-t*4.74)+dir*radius
				var basis=Basis(Quaternion(Vector3.UP,q.direction_to(next)))
				s.piece(4,(q+next)*.5,Vector3(.073,q.distance_to(next)+.024,.073),s.palette[0] if basket else gilt,basis.get_euler())
				if basket and level%2==0:
					s.piece(4,next,Vector3(.045,.063,TAU*radius/n+.035),gilt,Vector3(0,-a,0))
				q=next

func medallion(c,r):
	for j in 80:
		var a=j*TAU/80.
		var off=Vector3(0,sin(a),cos(a))*r
		s.piece(4,c+off,Vector3(.14,r*.081,.14),gilt,Vector3(-a,0,0))
		s.piece(0,c+off*.96+Vector3.LEFT*.04,Vector3(.11,r*.079,.06),"ffdc99",Vector3(-a,0,0),true)
	for j in 27:
		var u=(j-13)/15.
		var h=r*(.29+.13*sin(13.*u)+.24*cos(6.*u)+.24*cos(3.*u))
		s.box(c+Vector3(-.04,h*.5-r*.31,u*r*.92),Vector3(.19,h,r*.046),gilt)
