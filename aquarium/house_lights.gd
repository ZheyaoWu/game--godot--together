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
	alcoves(right,rear,opening,stairs)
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
				planter(Vector3(x,15.52,rear-.77),4.37,5,j,rear)
	if stairs.has_river:
		for x in [stairs.left+12.,stairs.left+36.]:
			s.pool_of_light(Vector3(x,9.5,stairs.edge+10.),"ffcd8e",17.,4.1)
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

# The board stops outside the bookcase and tank footprint. Light is directed
# down the silk and across the mouldings instead of into the viewer's eyes.
func alcoves(right,rear,opening,stairs):
	var center=(opening+10.1+right-.12)*.5
	var low=opening+10.7
	var z=rear-.43
	var span=center-10.-low
	var width=minf(24.,span*.59)
	if width<11.: return
	var x=low+span*.36+(2.35 if stairs.has_river else 0.)
	var p=Vector3(x,7.6,z)
	var w=width/3.
	s.box(p,Vector3(width+1.26,12.24,.33),timber)
	s.box(p+Vector3.FORWARD*.22,Vector3(width+.66,11.6,.18),trim)
	for j in 3:
		var pos=p+Vector3((1-j)*w,0,-.36)
		s.piece(4,pos,Vector3(w-.11,11.14,.23),gilt)
		var panel=MeshInstance3D.new()
		panel.mesh=QuadMesh.new()
		panel.mesh.size=Vector2(w-.31,10.94)
		panel.rotation.y=PI
		panel.position=pos+Vector3.FORWARD*.14
		panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var finish=ShaderMaterial.new()
		finish.shader=preload("res://silk_inlet.gdshader")
		finish.set_shader_parameter("dusk",Color(["617676","656866","3f665d","6e5744","15444c","1a385b","214638"][s.index]))
		finish.set_shader_parameter("bronze",Color(gilt))
		finish.set_shader_parameter("leaf",float(j))
		finish.set_shader_parameter("shift",s.index*.43)
		panel.material_override=finish
		s.zone.add_child(panel)
	for sign_x in [-1.,1.]:
		var side=p+Vector3(sign_x*(width*.5+1.87),0,0)
		for k in 6:
			s.box(side+Vector3(sign_x*k*.29,0,-.16),Vector3(.14,13.3,.21),timber)
		sconce(side+Vector3(.72*sign_x,-.22,-.3))
	for side in [-1.,1.]:
		var bar=p+Vector3(0,6.13*side,-.17)
		s.piece(4,bar,Vector3(width+1.5,.17,.57),gilt)
		s.box(bar+Vector3(0,-.091*side,-.23),Vector3(width+.93,.064,.1),"ffdb9c",true)
	var plant_x=.5*(center-9.+x+width*.5+5.)
	var room_w=center-9.-x-width*.5-6.
	if room_w>=5.:
		var garden=preload("res://living_wall.gd").new()
		garden.build(s,Vector3(plant_x,.52,z),PI,minf(10.7,room_w),12.9,true)
	var last=stairs.left-1.
	if last-center>18.:
		var cx=(last+center+9.)*.5
		var span_r=last-center-10.
		s.box(Vector3(cx,6.9,z),Vector3(span_r,14.6,.32),trim)
		for i in ceili(span_r/.54):
			var at=float(i)*.54
			s.box(Vector3(cx+at-.5*span_r,6.9,z-.32),Vector3(.23,14.6,.23),timber)
		for i in 2:
			sconce(Vector3(cx+(i-.5)*span_r*.61,6.5,z-.54))
	if stairs.has_river:
		# The far alcove is visible through the migration tank. Keep the
		# contrast low so its silhouette remains behind the living school.
		for j in 5:
			var a=stairs.left+4.95+j*9.8
			var at=Vector3(a,5.,z-.06)
			s.box(at,Vector3(9.73,17.9,.26),trim if j%2 else timber)
			for side in [-1.,1.]:
				s.piece(4,at+Vector3(4.58*side,0,-.21),Vector3(.065,17.86,.064),gilt)
			if j%2:
				sconce(at+Vector3(0,1.,-.18))
			else:
				for k in 21:
					var rib=at+Vector3((k-10)*.414,0,-.28)
					s.box(rib,Vector3(.17,17.87,.22),s.palette[0] if j==2 else trim)
				s.medallion(at+Vector3(0,2.,-.74),3.41,j==2)
		for j in 3:
			var from=Vector3(stairs.left+8.+j*15.,13.25,rear-4.63)
			s.pool_of_light(from-Vector3.UP*3.72,"ffd099",12.91,4.68)
			planter(Vector3(from.x,12.22,rear-1.43),4.73,6,41+j,rear)
		# Mount to the front joist. Leave the stair landing clear.
		for i in 3:
			planter(Vector3(stairs.left+6.7+i*15.4,15.56,stairs.edge-.81),10.93,13,72+i,stairs.edge+.62)

func planter(base,w,n,label,wall_z):
	# Tapered cedar trough with a dark liner, rolled lip and two bronze
	# L-brackets. Back plates sit against wall or penetrate the floor joist.
	var depth=wall_z-base.z
	for side in [-1.,1.]:
		var x=side*(w*.5-.49)
		var plate=base+Vector3(x,.39,depth)
		s.piece(4,plate,Vector3(.34,1.46,.23),gilt)
		s.box(base+Vector3(x,-.087,(depth-.69)*.5),Vector3(.27,.192,depth+.79),trim)
		for y in [-.51,.51]:
			s.piece(3,plate+Vector3(0,y,-.134),Vector3(.13,.13,.08),trim)
		s.piece(4,base+Vector3(x,.46,-.657),Vector3(.142,1.11,.122),gilt)
	s.box(base+Vector3.UP*.49,Vector3(w,.98,1.27),timber)
	for i in 5:
		s.box(base+Vector3(0,.123+.172*i,-.633),Vector3(w-.045,.157,.041),s.palette[0] if i%2 else timber)
	s.piece(4,base+Vector3.UP*.921,Vector3(w+.106,.133,1.41),gilt)
	s.box(base+Vector3.UP*.979,Vector3(w-.127,.083,1.21),trim)
	s.box(base+Vector3.UP*1.024,Vector3(w-.224,.044,1.086),"37261e")
	s.trailing(base+Vector3.UP*1.044,PI,w-.36,.771,n,label)

func sconce(p):
	s.box(p,Vector3(1.03,6.1,.45),timber)
	s.piece(4,p+Vector3.FORWARD*.28,Vector3(.7,5.87,.16),gilt)
	var glass=p+Vector3.FORWARD*.71
	s.piece(9,glass,Vector3(.56,4.11,.56),"ffdeb1",Vector3.ZERO,true)
	for dir in [-1.,1.]:
		s.piece(9,glass+Vector3.UP*dir*2.14,Vector3(.68,.38,.68),gilt)
		for k in 3: s.piece(9,glass+Vector3.UP*dir*(1.67+.135*k),Vector3(.61,.045,.61),gilt)
	s.pool_of_light(glass+Vector3.FORWARD*.5,"ffba72",10.4,3.72)
