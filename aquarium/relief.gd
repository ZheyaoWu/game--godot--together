extends RefCounted
# In cape coordinates the mean sea surface is y=0. Outcrops, village plots
# and vegetation are sampled from the same eroded coastal shelf.
const PLOTS=[[-55.,8.,-144.,.15],[-68.,11.,-149.,.37],[-77.,14.,-153.,-.12],
	[-99.,19.,-143.,.52],[-114.,17.,-126.,.29],[-128.,24.,-142.,.05],
	[-149.,28.,-128.,.41],[-164.,24.,-111.,.63],[-186.,32.,-129.,.47]]
var bed=FastNoiseLite.new()
var scree=FastNoiseLite.new()

func _init():
	bed.seed=78421
	bed.frequency=.029
	bed.fractal_octaves=5
	bed.fractal_gain=.51
	scree.seed=6723
	scree.frequency=.084
	scree.fractal_octaves=4
	scree.fractal_type=FastNoiseLite.FRACTAL_RIDGED

func edge(x):
	return -125.-minf(0.,x+44.)*.181+5.7*sin(x*.075)+3.2*bed.get_noise_2d(x,0.)

func altitude(x,z):
	var dist=edge(x)-z
	var h=clampf((-x-31.)*.196,0.,28.)+2.8*sin(x*.132)
	var g=bed.get_noise_2d(x,z)
	var fault=scree.get_noise_2d(x*1.15,z*.52)
	var ravine=scree.get_noise_2d(x*.48+z*.27,z*.21)
	var foot=smoothstep(-2.1,7.6,dist+2.31*fault+3.8*ravine)
	var bluff=foot*.41+.59*smoothstep(-3.,17.,dist+2.7*ravine)
	var y=-2.8+bluff*(6.+h+5.2*g+1.26*fault)+smoothstep(18.,52.,dist)*(6.6+g*12.)
	# Grain and drainage at two scales, fading into the graded villa plots.
	y+=bluff*(.74*scree.get_noise_2d(x*2.32+z,z*1.23)+1.67*ravine-.73)
	y=lerpf(y,-2.,smoothstep(54.,69.,dist))
	y*=smoothstep(25.,47.,-x)
	if x> -42.:y-=3.*(1.-smoothstep(25.,42.,-x))
	var blend=0.
	var total=0.
	var grade=0.
	for site in PLOTS:
		if absf(x-site[0])>11.:continue
		var d=Vector2(x-site[0],z-site[2]).rotated(site[3])
		var apron=1.-smoothstep(4.1,9.7,maxf(absf(d.x)*.85,absf(d.y)))
		var influence=apron*apron/(1.01-apron)
		blend=maxf(blend,apron)
		grade+=(site[1]+.94+.27*g)*influence
		total+=influence
	return lerpf(y,grade/total,blend) if total>0. else y

func point(side,radius,bearing,peak,t,u):
	if not side:
		var x=-26.-t*190.
		var z=edge(x)+6.-u*76.
		return Vector3(x,altitude(x,z),z)
	# Offset each cross section along an oblique spine. Carve branching
	# gullies with ridged noise instead of stacking round overlapping caps.
	var arc=bed.get_noise_2d(t*316.,peak)*.062
	var x=side*radius*(bearing+t*1.46+u*.086+arc*.21)
	var z=radius*(-.915+.54*t+.071*sin(t*11.)+arc-.43*u)
	var rim=.54+bed.get_noise_2d(x*.61,peak)*.145
	var cover=pow(maxf(0.,1.-pow(absf(u-rim)*1.94,1.48)),1.1)*smoothstep(0.,.16,u)*(1.-smoothstep(.78,1.,u))
	var ridge=scree.get_noise_2d(x*.42+z*.19,z*.18)
	var ridge_height=.91+.19*sin(t*14.+bearing*7.)+.39*bed.get_noise_2d(x*.48,z*.37)+.16*ridge
	var h=peak*pow(t,.59)*ridge_height*(1.-.67*smoothstep(.78,1.,t))
	return Vector3(x,-2.4+cover*(h+3.1)+.94*ridge+cover*(1.36*scree.get_noise_2d(x*.94,z*.78)-.6),z)

# The four contours are identical in all rooms. Share their immutable geometry.
static var ridges={}
func mass(side=0,radius=0.,bearing=0.,peak=0.):
	var key=Vector4(side,radius,bearing,peak)
	if ridges.has(key):return ridges[key]
	var columns=541 if not side else 321
	var rows=159 if not side else 91
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var indices=PackedInt32Array()
	var colors=PackedColorArray()
	for i in rows:
		var u=i/float(rows-1)
		if not side:u=u*(.33+.67*u)
		for j in columns:
			var p=point(side,radius,bearing,peak,j/float(columns-1),u)
			vertices.append(p)
			var hue=bed.get_noise_2d(p.x*1.3,p.z*1.3)
			var c=Color("344635").lerp(Color("8c884f"),clampf(.43+.74*hue,0.,1.))
			if side:c=c.lerp(Color("31473d"),.46)
			colors.append(c.srgb_to_linear())
	for i in rows:
		for j in columns:
			var k=i*columns+j
			var along=vertices[k+int(j<columns-1)]-vertices[k-int(j>0)]
			var across=vertices[k+columns*int(i<rows-1)]-vertices[k-columns*int(i>0)]
			var normal=along.cross(across).normalized()
			normals.append(-normal if normal.y<0. else normal)
			# Bake soft sky occlusion into the concave parts of the terrain.
			var occlusion=0.
			for step in [3,11]:
				var left=vertices[k-mini(step,j)]
				var right=vertices[k+mini(step,columns-j-1)]
				var behind=vertices[k+columns*mini(step,rows-i-1)]
				var front=vertices[k-columns*mini(step,i)]
				var valley=(left.y+right.y+behind.y+front.y)*.25-vertices[k].y
				occlusion+=maxf(0.,valley)/(step*.36)
			colors[k].a=clampf(1.-occlusion*.58,.36,1.)
			if i*j>0:
				for index in [k-columns-1,k-columns,k,k,k-1,k-columns-1]:indices.append(index)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	var out=ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	ridges[key]=out
	return out

# A fractured block with sloping bedding, a chipped cap and pinched base.
static func slab():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var levels=[[-.54,0.],[-.49,.72],[-.31,.94],[-.075,.86],[.003,.96],[.28,1.],[.39,.87],[.48,.54],[.49,0.]]
	for row in levels.size():
		for i in 25:
			var a=TAU*(i%24)/24.
			var dir=Vector2(cos(a),sin(a))
			var cut=maxf(maxf(absf(dir.x),absf(dir.y)),.82*absf(dir.x+.91*dir.y))
			var width=levels[row][1]*(.46+.049*sin(a*4.+.26*row)+.021*sin(row*4.+a*7.))
			var v=dir*width/cut
			var y=levels[row][0]+.16*v.x-.08*v.y+.032*cos(5.*a)*width
			var normal=Vector3(dir.x,levels[row][0]*1.46,dir.y)
			if row==0 or row==levels.size()-1:normal=Vector3.UP*signf(y)
			st.set_normal(normal.normalized())
			st.add_vertex(Vector3(v.x+.141*y,y,v.y+.083*y))
			if row*i>0:
				var k=row*25+i
				if row>1:
					for index in [k-26,k-25,k]:st.add_index(index)
				if row<levels.size()-1:
					for index in [k,k-1,k-26]:st.add_index(index)
	return st.commit()
