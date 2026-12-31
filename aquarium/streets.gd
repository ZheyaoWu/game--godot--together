extends RefCounted

# All dimensions use the same district coordinates as the traffic and bridges.
const ROAD=-42.83
const WALK=ROAD+.085
const MAIN=[-81.,9.,99.]
const IRON="263138"
const STONE="afa89b"
var city
var parts=[]
var posts=[]
var leaves=[]
var plan=Image.create(960,960,false,Image.FORMAT_R8)
var shade_map=Image.create(960,960,false,Image.FORMAT_R8)
var rng=RandomNumberGenerator.new()

func _init(host):
	city=host
	rng.seed=17407

func box(p,size,hex,kind=0.,basis=Basis.IDENTITY):
	var color=Color(hex).srgb_to_linear()
	color.a=kind
	city.piece(parts,p,size,color,basis)

func detailed(x,z):
	return absf(x)<70. and (z>=-57. or z==-151.)

# Use the same bay and floor pitch as the glazing shader, starting at the shop canopy.
func elevation(origin,b,span,height,tint,j,stone):
	if height<.8:return
	var office=tint.b>.53
	var count=maxi(1,roundi(height/1.82))
	var pitch=height/count
	var bays=maxi(3,roundi(span/(.95+.53*tint.r)))
	var trim="43464a" if office else stone
	var o=origin+b.y*1.72
	for k in bays+1:
		var p=o+b.x*span*(float(k)/bays-.5)+b.y*height*.5
		var wide=k%3==0 or k==bays
		box(p+b.z*.032,Vector3(.118 if wide else .043,height,.19 if wide else .105),trim if wide else IRON,11.,b)
	for k in count+1:
		var p=o+b.y*k*pitch
		box(p+b.z*.035,Vector3(span+.13,.098 if office else .175,.221),trim,11.,b)
		box(p+b.y*.082+b.z*.135,Vector3(span+.175,.036,.105),"b7b2a6",11.,b)
		if k==count or office or j!=0 or k%4==3:continue
		var length=span*(.67 if tint.g>.43 else .47)
		p+=b.x*span*(.12 if tint.r>.5 else -.12)
		box(p+b.z*.36,Vector3(length,.108,.73),stone,11.,b)
		box(p+b.y*.49+b.z*.69,Vector3(length,.035,.038),IRON,11.,b)
		for m in 7:
			box(p+b.y*.25+b.z*.69+b.x*length*(m/6.-.5),Vector3(.027,.49,.029),IRON,11.,b)
		for sign_x in [-1.,1.]:
			box(p+b.y*.49+b.z*.38+b.x*sign_x*length*.5,Vector3(.034,.031,.65),IRON,11.,b)
		if (k+j)%3==1:
			var pot=p+b.x*length*.31+b.y*.14+b.z*.42
			box(pot,Vector3(.72,.19,.275),"805342",11.,b)
			for n in 4:
				city.piece(leaves,pot+b.x*(n-1.5)*.158+b.y*.17,Vector3(.34,.31,.34),Color(.09,.21,.05,1.))

# Populate a building height map, independent of the camera and sun.
func lot(col,x,z,w,d,h,tint):
	var rect=Rect2i(floori((x-w*.5+160.)*3.),floori((z-d*.5+233.)*3.),ceili(w*3.),ceili(d*3.))
	rect=rect.intersection(Rect2i(0,0,960,960))
	if rect.has_area():plan.fill_rect(rect,Color(h/96.,0,0))
	if absf(x)>146. or z< -250.:return
	var left=col*18.-9.
	var right=left+18.
	var west=left+(3.3 if left in MAIN else 1.64)
	var east=right-(3.3 if right in MAIN else 1.64)
	var front=z+7.36
	var back=z-7.36
	if z==-43.:back=-48.36
	if z==-57.:
		front=-51.64
		back=-65.
	if z==-151.:front=-143.
	if z==-205.:back=-221.
	if z==-241.:front=-227.
	var size=Vector3(east-west,.12,front-back)
	var center=Vector3((west+east)*.5,WALK-.06,(front+back)*.5)
	box(center,size,STONE,1.)
	if absf(x)>102. or z< -190.:return
	# Wrap street-level glazing around all four sides. Depth follows the real setback.
	for j in 4:
		var b=Basis(Vector3.UP,j*PI*.5)
		var span=w if j%2==0 else d
		var origin=Vector3(x,WALK,z)+b.z*(d if j%2==0 else w)*.5
		var space=[front-z-d*.5,east-x-w*.5,z-back-d*.5,x-west-w*.5][j]
		var roof=minf(.74,space*.54)
		var stone=["aaa497","716660","b7b7ab","8f8377"][int(tint.g*3.99)]
		if detailed(x,z):elevation(origin,b,span,h-44.-WALK-1.72,tint,j,stone)
		box(origin+b.y*.79,Vector3(span+.06,1.58,.086),"192e34",2.,b)
		box(origin+b.y*1.63,Vector3(span+.13,.19,.15),stone,0.,b)
		box(origin+b.y*.083,Vector3(span+.14,.165,.16),IRON,0.,b)
		if roof>.14:
			box(origin+b.y*1.4+b.z*roof*.5,Vector3(span+.12,.092,roof+.07),IRON,0.,b)
			box(origin+b.y*1.35+b.z*roof*.9,Vector3(span,.021,.041),"ffdb99",3.,b)
		if absf(x)>70. or z< -160.:continue
		var bays=maxi(3,roundi(span/1.6))
		for k in bays+1:
			var lintel=origin+b.x*span*(float(k)/bays-.5)
			box(lintel+b.y*.8+b.z*.048,Vector3(.168 if k%3==0 else .052,1.6,.165),stone if k%3==0 else IRON,0.,b)
		box(origin+b.y*1.18+b.z*.066,Vector3(span,.044,.054),IRON,0.,b)
		if j==0 or j==1:
			var door=origin+b.z*.082
			for s in [-1.,1.]:
				box(door+b.x*s*.59+b.y*.63,Vector3(.083,1.26,.14),IRON,0.,b)
				box(door+b.x*s*.077+b.y*.54+b.z*.035,Vector3(.02,.36,.04),"c6b08c",0.,b)
			box(door+b.y*.6,Vector3(.034,1.2,.068),IRON,0.,b)
			box(door+b.y*1.24,Vector3(1.26,.104,.17),IRON,0.,b)
		# Tree wells only where the actual frontage has room for a clear path.
		if space<1.56:continue
		for s in [-1.,1.]:
			var p=origin+b.x*s*span*.344+b.z*(space-.64)
			box(p+b.y*.032,Vector3(1.12,.07,.89),"635d52",0.,b)
			box(p+b.y*.071,Vector3(1.,.024,.76),"322c21",0.,b)
			var start=posts.size()
			var leaf=leaves.size()
			city.street_tree(rng,posts,leaves,p)
			var scale=rng.randf_range(.59,.86)
			for k in 2:
				var group=posts if k==0 else leaves
				for idx in range(start if k==0 else leaf,group.size()):
					var item=group[idx]
					item[0].origin=p+(item[0].origin-p)*scale
					item[0].basis=item[0].basis.scaled(Vector3.ONE*scale)
			var center_px=Vector2i(Vector2(p.x+160.,p.z+233.)*3.)
			for px in range(-5,6):
				for py in range(-5,6):
					var uv=center_px+Vector2i(px,py)
					var strength=1.-smoothstep(.6,5.3,Vector2(px,py).length())
					shade_map.set_pixelv(uv,Color(strength,0,0))
			if s<0. and space>2.28:
				var seat=p+b.x*1.61
				for side in [-1.,1.]:
					box(seat+b.x*side*.43+b.y*.1,Vector3(.09,.2,.31),IRON,0.,b)
				for slat in 3:box(seat+b.y*.22+b.z*(slat-1)*.108,Vector3(1.25,.047,.098),"855734",0.,b)

func junction(x,z):
	var center=Vector3(x,ROAD,z)
	for j in 4:
		var b=Basis(Vector3.UP,j*PI*.5)
		var corner=center+b*Vector3(2.98,.086,2.06)
		# Mast, horizontal arm, backing, three hooded lenses facing oncoming traffic.
		box(corner+b.y*1.39,Vector3(.052,2.78,.052),IRON)
		box(corner+b.y*.19,Vector3(.14,.38,.14),IRON)
		box(corner+b.y*2.61-b.x*1.14,Vector3(2.29,.046,.046),IRON,0.,b)
		var head=corner+b.y*2.47-b.x*2.15
		box(head,Vector3(.32,.89,.153),"14191a",0.,b)
		for lamp in 3:
			var lens=head+b.y*(1-lamp)*.264+b.z*.089
			box(lens,Vector3(.225,.225,.04),"293337",4.+lamp+3.*(j%2),b)
			box(lens+b.y*.12+b.z*.04,Vector3(.25,.024,.161),IRON,0.,b)
		var lamp_base=center+b*Vector3(5.83,.085,2.02)
		box(lamp_base+b.y*1.67,Vector3(.055,3.34,.055),IRON)
		box(lamp_base+b.y*3.34-b.z*.36,Vector3(.082,.069,.83),IRON,0.,b)
		box(lamp_base+b.y*3.31-b.z*.78,Vector3(.24,.09,.56),IRON,0.,b)
		box(lamp_base+b.y*3.26-b.z*.78,Vector3(.21,.025,.51),"ffdda9",3.,b)
		for stripe in 9:
			var paint=center+b*Vector3((stripe-4)*.342,.011,2.22)
			box(paint,Vector3(.188,.012,.77),"e7e4d6",10.,b)
		box(center+b*Vector3(.81,.011,2.96),Vector3(1.43,.012,.114),"edead9",10.,b)
		for side in [-1.,1.]:
			box(center+b*Vector3(1.81*side,.091,2.24),Vector3(.235,.018,.81),"cfa459",0.,b)

func build():
	for col in range(-5,6):
		var x=9.+18.*col
		if x in MAIN:continue
		for z in [-16.,-34.,-50.,-160.,-178.]:
			junction(x,z)
	# Give the expressways a soffit and piers instead of a floating sheet.
	for x in MAIN:
		for z in range(-328,14,2):
			if z>=-158 and z< -54:continue
			box(Vector3(x,-41.68,z+1.),Vector3(5.96,.336,2.),"666563")
			if z%18==0:
				box(Vector3(x,-42.39,z),Vector3(.65,1.08,.87),"999588")
				box(Vector3(x,-41.91,z),Vector3(4.64,.22,.92),"77756d")
	var map=ImageTexture.create_from_image(plan)
	var ground=city.material(preload("res://streets.gdshader"))
	var detail=city.material(preload("res://streets.gdshader"))
	var cover=ImageTexture.create_from_image(shade_map)
	for mat in [ground,detail]:
		mat.set_shader_parameter("buildings",map)
		mat.set_shader_parameter("tree_shade",cover)
	ground.set_shader_parameter("asphalt",true)
	var plane=PlaneMesh.new()
	plane.size=Vector2(1000.,890.)
	city.shape(city,plane,Vector3(0,ROAD,-70),Vector3.ONE,ground)
	city.batch(BoxMesh.new(),detail,parts)
	var mat=city.material(preload("res://landscape.gdshader"))
	mat.set_shader_parameter("distance_scale",.2)
	mat.set_shader_parameter("grove",true)
	city.batch(BoxMesh.new(),mat,posts)
	city.batch(preload("res://copse.gd").spray(4),mat,leaves)
	return [ground,detail]
