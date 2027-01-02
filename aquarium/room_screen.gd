extends "res://house_collection.gd"

# Positions in room coordinates. Only the two jambs occupy the floor at the tank.
# The arch frames the centre of the river tank. The rear screen meets the wall.
const AXIS=57.
const GATE=Rect2(101.8,27.,2.4,73.)
const OPEN=20.
static func panels(home):
	match home:
		0: return [Rect2(49.28,27.,1.26,16.)]
		1: return [Rect2(49.94,25.5,2.12,19.)]
	return [GATE,Rect2(17.5,62.,25.,1.6)]

static func bases(rect):
	if rect!=GATE: return [rect]
	return [Rect2(rect.position,Vector2(rect.size.x,AXIS-OPEN-rect.position.y)),
		Rect2(rect.position.x,AXIS+OPEN,rect.size.x,rect.end.y-AXIS-OPEN)]

func install(parent,site_rect,palette,h):
	var center=site_rect.get_center()
	var length_v=maxf(site_rect.size.x,site_rect.size.y)
	walnut=Color(palette[1]).lerp(Color("502b19"),.57)
	accent="c59957"
	dark="321e16"
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if site_rect==GATE:
		center.y=AXIS
		portal(h)
	elif length_v==19.:
		moon_screen(h,length_v,Color(palette[2]).lerp(Color("d2bfaa"),.43))
	else:
		lattice(0.,length_v,h,site_rect.size.x<1.5)
	var m=MeshInstance3D.new()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://house_surface.gdshader")
	st.set_material(mat)
	m.mesh=st.commit()
	m.position=Vector3(center.x,-5.08,center.y)
	m.rotation.y=-PI*.5 if site_rect.size.x<site_rect.size.y else 0.
	parent.add_child(m)
	for base in bases(site_rect):
		var span=maxf(base.size.x,base.size.y)
		shadow(m,(base.get_center()-center).length()*signf(base.get_center().y-center.y),span)

# Mortised post-and-rail bays. Both elevations are finished; keep the
# lattice and its hardware within the existing collision envelope.
func bay(x,w,base,top,depth):
	var mid=(base+top)*.5
	var rise=top-base
	var pitch=w/roundi(w/1.85)
	var n=roundi(w/pitch)
	for i in n:
		var u=x+(i+.5-n*.5)*pitch
		block(Vector3(u,mid,0),Vector3(.59,rise,depth*.74),.061,walnut,9)
		for face in [-1.,1.]:
			block(Vector3(u,mid,face*depth*.38),Vector3(.29,rise,.11),.026,dark,9)
	# Interlocking shoulders below the lintel, repeated above the sill.
	for side in [-1.,1.]:
		var y=mid+side*(rise*.5-minf(2.35,rise*.25))
		block(Vector3(x,y,0),Vector3(w,.35,depth*.88),.04,walnut)
		for i in range(1,n,2):
			var u=x+(i-n*.5)*pitch
			var v=side*minf(1.46,rise*.14)
			block(Vector3(u,y+v*.5,0),Vector3(.24,absf(v),depth*.51),.03,walnut,9)
			block(Vector3(u,y+v,0),Vector3(pitch,.22,depth*.52),.024,walnut)

func rail(x,width,y,t,d):
	block(Vector3(x,y,0),Vector3(width,t,d),.063,dark)
	for face in [-1.,1.]:
		block(Vector3(x,y,face*d*.5),Vector3(width-.1,t*.58,.064),.026,walnut)
		block(Vector3(x,y+t*.16,face*(d*.5+.04)),Vector3(width-.19,.053,.022),.01,accent,3)

func lattice(x,span,h,thin=false):
	var depth=1.13 if thin else 1.46
	var sill=4.45
	var painted=span>20.
	var upper=16.7 if painted else h*.67
	var frame=.84
	var clear=span-frame*2.
	for side in [-1.,1.]:
		var post=x+side*(span-frame)*.5
		block(Vector3(post,h*.5,0),Vector3(frame,h,depth),.072,walnut,9)
		for face in [-1.,1.]:
			block(Vector3(post,h*.5,face*.5*depth),Vector3(.28,h-.45,.072),.019,dark,9)
	block(Vector3(x,.51,0),Vector3(span,1.,depth),.065,"47443b",8)
	block(Vector3(x,2.7,0),Vector3(clear,3.6,depth*.58),.052,dark,9)
	var n=roundi(clear/4.25)
	for j in n:
		block(Vector3(x+clear*((j+.5)/n-.5),2.7,0),Vector3(clear/n-.27,2.87,depth*.76),.09,walnut)
	for y in [1.11,sill,upper,h-.51]:
		rail(x,clear,y,1.04 if y==h-.51 else .65,depth)
	if painted:
		# A continuous landscape across three recessed silk leaves.
		var width=17.4
		block(Vector3(x,(sill+upper)*.5,0),Vector3(width,upper-sill,.46),.03,"dbc7a1",10)
		for sign_x in [-1.,1.]:
			var post=x+sign_x*width*.5
			block(Vector3(post,(sill+upper)*.5,0),Vector3(.47,upper-sill,1.17),.042,walnut,9)
			block(Vector3(x+sign_x*width/6.,(sill+upper)*.5,0),Vector3(.095,upper-sill,.58),.019,dark,9)
			for face in [-1.,1.]:
				block(Vector3(post-.28*sign_x,(sill+upper)*.5,.279*face),Vector3(.11,upper-sill,.12),.02,accent,3)
			bay(x+sign_x*(clear+width)*.25,(clear-width)*.5,sill,upper,depth)
	else:
		bay(x,clear,sill,upper,depth)
	bay(x,clear,upper,h-.95,depth)
	for face in [-1.,1.]:
		block(Vector3(x,upper-.36,.48*face),Vector3(clear-.24,.091,.12),.018,"ffc680",4)

# A continuous timber arch. The concave reveal, brass fillet and raised outer
# bead are swept from one stone foot to the other, with no sill across the floor.
func portal(h):
	var spring=13.6
	var beam=spring+OPEN+1.84
	for base in bases(GATE):
		var side=signf(base.get_center().y-AXIS)
		var bays=2 if side>0. else 1
		var width=(base.size.y-2.)/bays
		for j in bays:
			lattice((OPEN+2.+(j+.5)*width)*side,width,h)
		block(Vector3(21.*side,h*.5,0),Vector3(1.94,h,2.02),.13,walnut,9)
		block(Vector3(21.*side,.64,0),Vector3(2.,1.28,2.39),.07,"51453a",8)
		block(Vector3(21.*side,1.38,0),Vector3(2.,.18,2.17),.023,accent,3)
		for face in [-1.,1.]:
			block(Vector3(21.*side,(h+1.52)*.5,face*1.01),Vector3(.09,h-1.55,.042),.015,accent,3)
	var profile=[[0.,0.,9],[0.,.76,9],[.12,.92,9],[.22,.92,3],[.32,1.05,9],[.49,1.05,9],[.61,.92,9],[1.46,.92,9],[1.61,1.01,9],[1.79,1.01,9],[1.89,.84,9],[1.89,0.,9]]
	for face in [-1.,1.]:
		for j in range(1,profile.size()):
			var k=profile[j][2]
			ink(accent if k==3 else walnut if j in [1,7,11] else dark,k)
			var cross_section=Vector2(profile[j][0]-profile[j-1][0],profile[j][1]-profile[j-1][1]).normalized()
			for i in 129:
				var theta=i*PI/128.
				var radial=Vector3(cos(theta),sin(theta),0)
				var normal=Vector3.BACK*face*cross_section.x-radial*cross_section.y
				for t in [j-1,j]:
					point(UP*spring+radial*(OPEN+profile[t][0])+Vector3.BACK*face*profile[t][1],normal)
				if i: quad(count-4,count-3,count-1,count-2)
	for y in [beam+.34,h-.35]:
		block(UP*y,Vector3(44.,.76,1.93),.067,walnut)
		for side in [-1.,1.]:
			block(Vector3(0,y,.978*side),Vector3(43.76,.08,.053),.017,accent,3)
	# Open spandrels follow the curvature. A paired key-fret band sits above them.
	for j in range(-12,13):
		var x=j*1.61
		var low=spring+sqrt(21.72*21.72-x*x)
		if beam-low>.18:
			block(Vector3(x,(beam+low)*.5,0),Vector3(.43,beam-low,1.13),.028,walnut,9)
	for j in range(-5,6):
		var x=j*3.95
		var rise=h-beam-1.39
		block(Vector3(x,beam+.69+rise*.5,0),Vector3(.48,rise+.1,1.12),.033,walnut,9)
		for sign_x in [-1.,1.]:
			var y=beam+.65
			var start=x+sign_x*1.02
			block(Vector3(start,y+rise*.31,0),Vector3(.32,rise*.62,.89),.025,walnut,9)
			block(Vector3(start+sign_x*.93,y+rise*.62,0),Vector3(2.05,.32,.89),.025,walnut)
			block(Vector3(start+sign_x*.93,y+rise*.81,0),Vector3(.32,rise*.38,.89),.025,walnut,9)
			block(Vector3(x+sign_x*.5,y+rise*.41,0),Vector3(1.09,.32,.89),.025,walnut)

func moon_screen(h,length_v,stone):
	block(UP*.27,Vector3(length_v-.46,.54,1.64),.08,dark)
	block(UP*.57,Vector3(length_v-.31,.09,1.73),.03,"e6ab65",4)
	block(UP*.96,Vector3(length_v,.73,2.12),.09,stone,8)
	oculus(Vector3(0,10.3,0),9.,6.36,stone)
	# Open oak transom follows the actual clear height and seats into a ceiling rail.
	for side in [-1.,1.]:
		block(Vector3(side*9.21,(h+1.24)*.5,0),Vector3(.48,h-1.24,1.81),.055,walnut,9)
	block(UP*19.45,Vector3(length_v,.38,1.79),.035,walnut)
	for face in [-1.,1.]:
		block(Vector3(0,19.44,.905*face),Vector3(length_v-.12,.062,.035),.012,accent,3)
		block(Vector3(0,h-.46,1.03*face),Vector3(length_v,.073,.025),.011,"ffde9c",4)
	rail(0.,18.02,h-.51,1.04,1.79)
	bay(0.,18.02,19.6,h-.97,1.76)

func shadow(m,x,length_v):
	# Grounding shadow under the recessed plinth.
	var patch=MeshInstance3D.new()
	patch.mesh=PlaneMesh.new()
	patch.mesh.size=Vector2(length_v+2.4,4.8)
	patch.position=Vector3(x,.014,0)
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow=GradientTexture2D.new()
	glow.gradient=Gradient.new()
	glow.gradient.colors=PackedColorArray([Color("180f09a0"),Color("180f0900")])
	glow.fill=GradientTexture2D.FILL_RADIAL
	glow.fill_from=Vector2(.5,.5)
	glow.fill_to=Vector2(.5,1.)
	var shade=StandardMaterial3D.new()
	shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_texture=glow
	patch.material_override=shade
	m.add_child(patch)

# Project concentric edge loops onto a square border. Keeping the four
# diagonals in the sample set makes the outer corners exactly square.
func oculus(center,reach,r,stone):
	var rings=[[reach,0.,8],[reach,.78,8],[r+.33,.78,8],[r+.24,.83,3],
		[r+.13,.83,3],[r+.095,.755,0],[r+.075,.69,4],[r+.075,.58,4],[r,.52,0],[r,0.,0]]
	for side in [-1.,1.]:
		for j in range(1,rings.size()):
			var k=rings[j][2]
			ink(stone if k==8 else accent if k==3 else "ffc273" if k==4 else walnut,k)
			for i in 97:
				var ray=Vector3(cos(TAU*i/96.),sin(TAU*i/96.),0)
				var outer=ray/maxf(absf(ray.x),absf(ray.y))
				var normal=Vector3.BACK*side
				if j==1: normal=Vector3(signf(ray.x),0,0) if absf(ray.x)>absf(ray.y) else Vector3(0,signf(ray.y),0)
				elif j==9 or j==7: normal=-ray
				elif j not in [2,4]: normal=(normal-ray).normalized()
				for t in [j-1,j]:
					point(center+(outer if t<2 else ray)*rings[t][0]+Vector3.BACK*side*rings[t][1],normal)
				if i: quad(count-4,count-3,count-1,count-2)
