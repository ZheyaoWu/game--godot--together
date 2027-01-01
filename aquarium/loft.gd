extends RefCounted

# Twin pitches share the ridge but not the span. Leave real openings in
# both the flat deck and the slopes. The glazed lights sit above the reveals.
const RIDGE=24.
const RISE=6.8
const FRONT=13.
const END=49.

static func roof(g,y):
	var left=RIDGE-RISE/.38
	var right=RIDGE+RISE/.27
	for rect in [Vector4(-11,-8,left,g.back_z()),Vector4(right,-8,g.extent+11.,g.back_z()),Vector4(left,-8,right,FRONT),Vector4(left,END,right,g.back_z())]:
		g.block(Vector3((rect.x+rect.z)*.5,y,(rect.y+rect.w)*.5),Vector3(rect.z-rect.x,.25,rect.w-rect.y),"dfceb5")
	for side in [-1.,1.]:
		var pitch=.38 if side<0. else .27
		var span=RISE/pitch
		var slope=atan(pitch)
		var run=span/cos(slope)
		for bay in 6:
			var z=FRONT+bay*6.+3.
			var slit=bay in [1,2,3,4]
			for strip in ([[0.,.6,0.,6.],[.91,1.,0.,6.],[.6,.91,-2.51,.98],[.6,.91,2.51,.98],[.6,.91,0.,4.04]] if slit else [[0.,1.,0.,6.]]):
				var glass=strip[3]==4.04
				var t=(strip[0]+strip[1])*.5
				var p=Vector3(RIDGE+side*span*t,y+RISE*(1.-t),z+strip[2])
				var m=g.block(p+Vector3.UP*(.43 if glass else .18),Vector3((strip[1]-strip[0])*run+.034,.104 if glass else .68,strip[3]+.019),"9bcdec39" if glass else "b17a51")
				m.rotation.z=-side*slope
				if glass:
					m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					m.material_override.roughness=.13
				else:
					var wood=ShaderMaterial.new()
					wood.shader=preload("res://wood.gdshader")
					wood.set_shader_parameter("honey",Color("c5905e"))
					m.material_override=wood
		# Seal both end gables, even from above the courtyard.
		for z in [FRONT,END]:
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for p in [Vector3(RIDGE,y-.12,z),Vector3(RIDGE+side*span,y-.12,z),Vector3(RIDGE,y+RISE+.31,z)]:
				st.set_normal(Vector3.BACK if z==FRONT else Vector3.FORWARD)
				st.add_vertex(p)
			var gable=MeshInstance3D.new()
			gable.mesh=st.commit()
			var mat=StandardMaterial3D.new()
			mat.albedo_color=Color("ac744b")
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			gable.material_override=mat
			g.add_child(gable)

static func dress(s,right,top,rear):
	var ridge=Vector3(RIDGE,top+RISE,(END+FRONT)*.5)
	for side in [-1.,1.]:
		var pitch=.38 if side<0. else .27
		var span=RISE/pitch
		var rot=Vector3(0.,0.,-side*atan(pitch))
		var length_v=span*sqrt(1.+pitch*pitch)
		for k in 7:
			var p=ridge+Vector3(side*span*.5,-RISE*.5-.25,k*6.-18.)
			s.piece(0,p,Vector3(length_v,.71,.36),s.palette[1],rot)
			s.piece(0,p-Vector3.UP*.373,Vector3(length_v,.044,.074),"ffd692",rot,true)
		for k in 4:
			var p=ridge+Vector3(side*span*.755,-RISE*.755,6.*k-9.)
			for j in [-1.,0.,1.]:
				s.piece(4,p+Vector3.BACK*1.996*j,Vector3(.31*length_v,.34,.114),"503829",rot)
			for j in [.6,.91]:
				var edge=ridge+Vector3(side*span*j,-RISE*j,6.*k-9.)
				s.piece(4,edge,Vector3(.146,.31,4.14),"604527",rot)
		s.box(ridge+Vector3(side*span,-RISE-.21,0),Vector3(.52,.62,36.4),s.palette[1])
	s.box(ridge,Vector3(.63,.73,36.1),s.palette[1])
	var suite=new().layout(right,rear)
	suite.stairs(s,top)

# Distances in the house use 6.8 scene units per metre.
const WIDTH=56.
const DEPTH=22.
const FLOOR=-5.08
const LEVEL=16.68
const STEPS=20
const RUN=1.8
const RISE_STEP=(LEVEL-FLOOR)/STEPS
var START
var right
var edge
var left
var first

var has_river=true

func layout(r,rear,style=4):
	has_river=style==4
	right=r if has_river else r-6.-preload("res://home_plan.gd").CORNER[style]
	left=right-WIDTH
	edge=rear-DEPTH
	first=edge-RUN*STEPS
	START=first-.5*RUN
	return self

func step_at(z):
	return clampi(floori((z-START)/RUN+.5),0,STEPS)

func level(i):
	return FLOOR+clampi(i,0,STEPS)*RISE_STEP

func on_run(p):
	return p.z>=first and p.z<edge and absf(right-p.x-6.)<=3.76

func height(p):
	if on_run(p): return FLOOR+RISE_STEP*clampf((p.z-first)/RUN,0.,STEPS)
	return LEVEL if p.y>15. and p.z>=edge else FLOOR

func river_center():
	return Vector3(right-34.,FLOOR,first+15.)

func river_base():
	var c=river_center()
	return Rect2(c.x-12.,c.z-18.,24.,36.)

func allowed(p):
	if has_river and river_base().grow(1.).has_point(Vector2(p.x,p.z)): return false
	var x=p.x-left
	var z=p.z-edge
	if on_run(p): return true
	if p.y<7. and p.z<first: return true
	if p.y>5.461:
		if x<1.6 or x>WIDTH-1.66 or z<0. or z>DEPTH-1.5: return false
		if z<1.3 and absf(x-50.)>3.76: return false
		if x>44.05 and x<46.1 and z<1.8: return false
		if absf(z-8.)<1.34 and x<32. and absf(x-19.)>4.15: return false
		if absf(x-31.)<1.4 and z>6.8: return false
		if z>18.48 and x<32.: return false
		if z>10.2 and x<7.35: return false
		if z>14.99 and x>34. and x<47.: return false
		return true
	if not has_river and absf(p.x-right)<1.2 and p.z>=first-.5: return false
	if x>43.85 and x<WIDTH+1. and z>=-STEPS*RUN and z<1.: return false
	for u in [1.,26.,44.8]:
		if absf(x-u)<1.9 and absf(z-1.1)<1.95: return false
	return true

func footprints(high):
	var areas=[Rect2(right-13.,first-5.,14.,edge-first+6.)]
	if has_river: areas.append(river_base())
	else: areas.append(Rect2(right-.6,edge,1.2,DEPTH))
	if high: areas.append(Rect2(left,edge,WIDTH,DEPTH))
	for u in [1.,26.,44.8]:
		areas.append(Rect2(left+u-1.,edge,2.,2.16))
	return areas

func reserved(poly,high):
	for box in footprints(high):
		var bounds=PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)])
		if not Geometry2D.intersect_polygons(poly,bounds).is_empty(): return true
	return false

func stairs(s,top):
	var timber=s.palette[1]
	var gold=s.palette[4]
	var mid=right-6.
	if not has_river:
		var length=DEPTH+RUN*STEPS
		s.box(Vector3(right+.1,(top+FLOOR)*.5,first+length*.5),Vector3(.42,top-FLOOR,length),s.palette[3])
		for j in 12:
			s.box(Vector3(right+.35,7.3,first+2.+j*4.7),Vector3(.11,24.8,.15),gold)
		s.box(Vector3(right+.39,18.,first+length*.5),Vector3(.15,.12,length),"ffdeae",true)
	var plane=Vector3(left+28.,LEVEL,edge+11.)
	s.box(plane-Vector3.UP*1.23,Vector3(WIDTH,2.28,DEPTH),timber)
	for i in 22:
		s.box(plane+Vector3(0,-.096,i-10.5),Vector3(WIDTH,.192,.992),"b68962" if i%3 else "b38662")
	for i in [1.,26.,44.8]:
		var p=Vector3(left+i,4.26,edge+1.1)
		s.box(p,Vector3(1.48,18.68,1.56),timber)
		for side in [-1.,1.]:
			s.box(p+Vector3(.58*side,0,-.791),Vector3(.059,18.68,.025),gold)
		s.box(p+Vector3.UP*8.7,Vector3(2.12,1.57,2.07),timber)
		s.box(p+Vector3.UP*7.96,Vector3(2.16,.093,2.13),gold)
	for x in [left+13.5,left+35.4]:
		s.box(Vector3(x,14.,edge+1.05),Vector3(24.,1.35,1.78),timber)
	for z in [edge+.28,edge+10.7,edge+19.8]:
		s.box(Vector3(left+27.9,14.24,z),Vector3(55.8,.33,.31),"ffe2b3",true)
	for y in [LEVEL-.28,LEVEL-2.12]:
		s.piece(4,Vector3(left+28.,y,edge-.044),Vector3(WIDTH,.096,.092),gold)
	# Open stringers flank solid nosings, each with a recessed step light.
	for k in STEPS:
		var p=Vector3(mid,level(k+1),first+(k+.5)*RUN)
		s.box(p-Vector3.UP*.23,Vector3(9.45,.46,RUN-.014),["b78960","d3b793","a97b4f","835737","aa7652","304662","254239"][s.index])
		s.box(p-Vector3.UP*.76,Vector3(9.25,.84,RUN),timber)
		s.box(p+Vector3(0,-.49,-RUN*.5-.01),Vector3(8.45,.063,.068),"ffd796",true)
		for side in [-1.,1.]:
			var post=p+Vector3(4.57*side,-.54,0.)
			s.piece(4,post+Vector3.UP*3.24,Vector3(.11,7.56,.11),gold)
			s.piece(4,post+Vector3(0,3.52,RUN*.5),Vector3(.074,8.13,.074),gold)
	for side in [-1.,1.]:
		var angle=-atan(RISE_STEP/RUN)
		var span=RUN*STEPS/cos(angle)
		for y in [-1.16,6.56,6.79]:
			var p=Vector3(mid+side*4.57,(FLOOR+LEVEL)*.5+y,(edge+first)*.5)
			s.piece(4 if y==6.56 else 0,p,Vector3(.43,1.73 if y<0. else .22,span+.42),gold if y==6.56 else timber,Vector3(angle,0,0))
	for i in 2:
		var n=51 if i==0 else 25
		var length=45.43 if i==0 else DEPTH
		var axis=Vector3.RIGHT if i==0 else Vector3.BACK
		var base=Vector3(left+.13,LEVEL,edge+.14)
		s.box(base+axis*length*.5+Vector3.UP*6.8,Vector3(.28,.29,.28)+axis*length,timber)
		s.box(base+axis*length*.5+Vector3.UP*.28,Vector3(.18,.27,.18)+axis*length,timber)
		for j in n+1:
			s.piece(4,base+axis*length*j/n+Vector3.UP*3.36,Vector3(.083,6.72,.083),gold)
	# An ascending oak dado below an illuminated reveal. Align each
	# joint to the tread below and leave clear space at the nursery door.
	for j in STEPS:
		var z=first+(j+.5)*RUN
		var h=level(j+1)-FLOOR+7.61
		s.box(Vector3(right-.29,FLOOR+h*.5,z),Vector3(.31,h,RUN-.042),timber)
		s.box(Vector3(right-.48,FLOOR+h-.05,z),Vector3(.069,.19,RUN-.042),"ffd19b",true)
		for l in 4:
			s.box(Vector3(right-.48,FLOOR+h*.5,z-.663+.444*l),Vector3(.096,h-.51,.145),"7c5941")
		if j%5==1:
			var line=top-FLOOR-h-2.1
			var p=Vector3(right-.48,top-line*.5-.98,z)
			s.piece(4,p,Vector3(.17,line,.41),gold)
			s.box(p-Vector3.RIGHT*.1,Vector3(.14,line-.23,.224),"ffdeae",true)
	for j in 11:
		s.box(Vector3(right-.34,(top+LEVEL)*.5,edge+1.+j*2.),Vector3(.36,top-LEVEL,1.94),"785539")
	# Full-height study with a wide door behind the viewing gallery.
	var h=top-LEVEL
	var base=Vector3(left,LEVEL,edge)
	s.box(base+Vector3(.64,0.,7.91),Vector3(1.5,1.,1.54),timber)
	for j in 12:
		s.box(base+Vector3(31.39,h*.5,8.61+j*1.09),Vector3(.26,h,.27),"684634")
	s.box(base+Vector3(31,h*.5,15),Vector3(.61,h,14.),"957150")
	s.box(base+Vector3(.27,h*.5,15),Vector3(.54,h,14.),timber)
	s.box(base+Vector3(15.5,h-1.,15),Vector3(31.,2.,14.),"bd956c")
	s.box(base+Vector3(15.5,(h+15.)*.5,8.),Vector3(31.,h-15.,.68),timber)
	for bounds in [Vector2(0,13.8),Vector2(24.2,31.3)]:
		var w=bounds.y-bounds.x
		var x=bounds.x+w*.5
		s.box(base+Vector3(x,2.,8),Vector3(w,4.,.52),timber)
		s.box(base+Vector3(x,4.12,8),Vector3(w,.24,.91),gold)
		for i in 2:
			s.box(base+Vector3(x,14.89,7.6+.82*i),Vector3(w,.122,.121),"ffdc9d",true)
		var count=ceili(w/2.05)
		for j in count+1:
			s.box(base+Vector3(bounds.x+j*w/count,9.5,8.),Vector3(.207,11.,.47),timber)
	# Shelves recessed into a second wall, with variable runs of bound volumes.
	var rng=RandomNumberGenerator.new()
	rng.seed=83412
	s.box(base+Vector3(15.5,8.5,21.5),Vector3(30.2,17.,.31),"443029")
	for i in 6:
		s.box(base+Vector3(.64+i*5.92,8.45,20.57),Vector3(.261,16.9,2.19),timber)
	for j in 6:
		var q=base+Vector3(15.45,.74+3.1*j,20.5)
		s.box(q,Vector3(29.84,.26,2.26),timber)
		s.box(q+Vector3(0,-.16,-.89),Vector3(29.63,.064,.12),"ffe6bd",true)
		if j==5: continue
		for i in 5:
			var slot=base+Vector3(1.1+i*5.92,.87+3.1*j,20.41)
			if (i*7+j*5)%8==2:
				s.piece(3,slot+Vector3(2.3,.93,0),Vector3(1.86,1.86,1.86),"a6b9ac")
				s.piece(9,slot+Vector3(2.3,1.81,0),Vector3(.69,.65,.69),gold)
				continue
			var x=.0
			for k in rng.randi_range(6,10):
				var w=rng.randf_range(.22,.46)
				var b=rng.randf_range(1.54,2.53)
				var center=slot+Vector3(x,b*.5,0)
				s.box(center,Vector3(w,b,1.32),["cdb593","8c4a36","384c51","6e594a","677565"][rng.randi_range(0,4)])
				s.box(center+Vector3(0,.51,-.675),Vector3(w,.047,.044),gold)
				x+=w+.049
	# A cushioned bay inside and a second bench overlooking the tanks.
	for seat in [Vector3(3.33,0,14.02),Vector3(41.,0,18.51)]:
		var c=base+seat
		var axis=Vector3.BACK if seat.x<10. else Vector3.RIGHT
		var back=Vector3.LEFT if seat.x<10. else Vector3.BACK
		var extra=axis*(1.27 if seat.x<10. else 5.52)
		s.box(c+Vector3.UP*.921,Vector3(4.6,1.84,4.61)+extra,timber)
		s.box(c+Vector3.UP*2.,Vector3(4.91,.41,4.92)+extra,gold)
		s.piece(3,c+Vector3.UP*2.41,Vector3(5.75,1.43,5.75)+extra*1.25,s.palette[3])
		for i in [-1.,0.,1.]:
			s.piece(3,c+back*1.89+axis*i*(1.87 if seat.x<10. else 3.42)+Vector3.UP*3.53,Vector3(1.76,4.09,1.76)+axis*3.26,s.palette[1])
	for x in [6.,22.,41.]:
		var anchor=base+Vector3(x,14.39,13.9)
		s.piece(9,anchor+Vector3.UP*(h-14.39)*.5,Vector3(.069,h-14.39,.069),gold)
		s.piece(3,anchor,Vector3(2.5,1.83,2.5),"fff0c8",Vector3.ZERO,true)
		s.pool_of_light(anchor-Vector3.UP*1.56,"ffe2b7",14.,3.28)
	s.pool_of_light(Vector3(mid,11.,first+18.),"ffe5c5",24.,4.2)
	s.pool_of_light(Vector3(left+23.,8.,edge+8.),"ffe3ba",24.,4.6)
