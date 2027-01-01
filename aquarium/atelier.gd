extends RefCounted
# All the wires, beads and diffusers are instanced with the room batches.
const BRASS="c59151"
const OPAL="ffe5ae"
var s

func line(a,b,d=.032,lit=false,color=BRASS):
	var dir=b-a
	var rot=Basis(Quaternion(Vector3.UP,dir.normalized())).get_euler()
	s.piece(9 if lit else 4,(a+b)*.5,Vector3(d,dir.length()+d*.28,d),color,rot,lit)

func hang(q,top):
	var p=Vector3(q.x,top,q.z)
	line(p,q,.022,false,"65513f")
	s.piece(9,p-Vector3.UP*.055,Vector3(.14,.13,.14),BRASS)

func light(host,top):
	s=host
	s.diffuser=ShaderMaterial.new()
	s.diffuser.shader=preload("res://filament.gdshader")
	var center=[Vector3(11.,top,22.),Vector3(15.,top,25.),Vector3(26.,top,27.),Vector3(17.,top-1.77,28.),Vector3(24.,top+6.8,32.),Vector3(20.,top,34.),Vector3(19.,top,30.)][s.index]
	match s.index:
		0: ribbons(center)
		1: pearls(center)
		2: lilies(center)
		3: pipes(center)
		4: vortex(center)
		5: constellation(center)
		6: halo(center)
	s.main_light=OmniLight3D.new()
	s.zone.add_child(s.main_light)
	s.main_light.position=Vector3(center.x,[12.,13.5,14.,11.9,15.6,16.,14.][s.index],center.z)
	s.main_light.light_color=Color("ffce92")
	s.main_light.omni_range=29.
	s.main_light.omni_attenuation=.79
	s.main_light.light_specular=.38
	s.base_energy=[2.1,2.8,2.6,3.6,4.4,4.6,3.7][s.index]
	s.main_light.light_energy=s.base_energy

func ribbons(c):
	# Two tilted closed loops sweep over the tea table.
	for j in [-1.,1.]:
		var p=c+Vector3(3.46*j,-3.05+.44*j,1.63*j)
		var prev
		for k in 113:
			var t=TAU*k/112.
			var q=p+Vector3(4.07*cos(t),.91*sin(t*2.)+.46*cos(t)*j,1.56*sin(t))
			if k in [16,51,87]: hang(q,c.y)
			if k:
				line(prev,q,.094,true,OPAL)
				line(prev+Vector3.UP*.078,q+Vector3.UP*.078,.069)
			prev=q
	for x in [-3.,26.]:
		s.box(Vector3(x,c.y-.073,19.),Vector3(.16,.14,22.),"2c2925")
		for j in 4:
			var q=Vector3(x,c.y-.37,10.+j*6.)
			s.piece(9,q,Vector3(.4,.62,.4),"332e28")
			s.piece(9,q-Vector3.UP*.32,Vector3(.31,.036,.31),OPAL,Vector3.ZERO,true)

func pearls(c):
	# Blown oval glass, with a second fine bronze lip on each globe.
	for j in 17:
		var a=2.4*j
		var r=1.32*sqrt(j)
		var q=c+Vector3(cos(a)*r,-6.8+j*.235,sin(a)*r*.83)
		var w=1.04+.39*cos(a*.73)
		hang(q,c.y)
		s.piece(9,q+Vector3.UP*.37,Vector3(.28,.34,.28),BRASS)
		s.piece(3,q,Vector3(w,.73*w,w),OPAL,Vector3.ZERO,true)
		s.piece(9,q,Vector3(w+.04,.051,w+.04),BRASS)

func lilies(c):
	for i in 10:
		var a=i*2.4
		var r=1.86*sqrt(i+.2)
		var q=c+Vector3(r*cos(a),-8.9+.58*i,r*sin(a))
		var hook=Vector3(21.5+4.5*roundf((q.x-21.5)/4.5),c.y,q.z)
		line(hook,q,.031)
		s.piece(9,q,Vector3(.46,.65,.46),BRASS)
		s.piece(3,q-Vector3.UP*.24,Vector3(.7,.69,.7),OPAL,Vector3.ZERO,true)
		var last
		for j in 49:
			var t=j*TAU/48.
			var edge=q+Vector3(1.42*cos(t),-.35+.18*sin(t*4.+a),1.42*sin(t))
			if j:
				line(last,edge,.056,true,OPAL)
				line(q,edge,.022,true,"deb577")
			last=edge

func pipes(c):
	for i in 19:
		var a=i*2.4
		var r=1.17*sqrt(i)
		var q=c+Vector3(cos(a)*r,-5.53+.125*i+.33*cos(i),sin(a)*r*.64)
		var h=1.54+.63*sin(a)
		hang(q+Vector3.UP*h,c.y)
		s.piece(9,q+Vector3.UP*(h+.27),Vector3(.35,.62,.35),BRASS)
		s.piece(9,q+Vector3.UP*h*.5,Vector3(.31,h,.31),OPAL,Vector3.ZERO,true)
		s.piece(9,q,Vector3(.33,.093,.33),BRASS)

func vortex(c):
	# A continuous tapering double helix, with individually suspended crystals.
	for arm in 2:
		var last
		for i in 208:
			var t=i/207.
			var a=t*TAU*1.52+arm*.41
			var r=(1.-pow(t,1.17))*(7.6-arm*.75)
			var q=c+Vector3(r*cos(a),-6.8-20.4*t+.49*arm,r*sin(a))
			var anchor=Vector3(q.x,c.y-.11-absf(q.x-c.x)*(.38 if q.x<c.x else .27),q.z)
			line(anchor,q,.017,false,"dabe88")
			s.piece(1,q,Vector3(.148,.221,.148),OPAL,Vector3.ZERO,true)
			if i: line(last,q,.048,true,"ffc579")
			if i%4==0:
				s.piece(1,q+Vector3.UP*(.36+.61*sin(i)*sin(i)),Vector3(.105,.19,.105),OPAL,Vector3.ZERO,true)
			last=q

func constellation(c):
	var last
	for i in 41:
		var t=i*.025
		var p=c+Vector3((t-.5)*24.,-12.+sin(t*TAU)*2.66,3.1*cos(t*TAU))
		if i%5==0: hang(p,c.y)
		if i: line(last,p,.061)
		last=p
		for j in 4:
			var a=i*2.4+j*1.57
			var q=p+Vector3(sin(a*2.),1.67*sin(a),cos(a)*2.)*(.61+.31*cos(i))
			line(p,q,.038)
			for side in [-1.,1.]:
				var tip=q+Vector3(side*.63,sin(a+side),cos(a+side))*.78
				line(q,tip,.024)
				s.piece(1,tip,Vector3.ONE*(.154+.048*cos(a)),OPAL,Vector3.ZERO,true)

func halo(c):
	for band in 2:
		var r=7.9-1.2*band
		var h=3.1-band*1.34
		for j in 112:
			var a=TAU*j/112.
			var p=c+Vector3(cos(a)*r,-h*.5-.42,sin(a)*r*.73)
			var rot=Vector3(0,-atan2(sin(a),.73*cos(a)),0)
			var w=TAU*r/112.*sqrt(1.-.4671*cos(a)*cos(a))+.019
			s.piece(0,p,Vector3(.23,h,w),"ffe3bf",rot,true)
			for y in [-1.,1.]:
				s.piece(4,p+Vector3.UP*y*h*.5,Vector3(.42,.37,w+.027),"7c5634",rot)
			if j%7==0: s.piece(4,p,Vector3(.29,h,.054),BRASS,rot)
	for i in 7:
		var p=c+Vector3((i-3)*1.53,-5.37-.55*cos(i),0)
		hang(p,c.y)
		s.piece(3,p,Vector3(.74,1.23,.74),OPAL,Vector3.ZERO,true)
