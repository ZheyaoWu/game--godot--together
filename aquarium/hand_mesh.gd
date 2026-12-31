extends RefCounted
# Profiles run from the wrist down the palm. A local frame follows each
# bent finger so that its nail and creases turn with the last phalanx.
static var cache={}
var st=SurfaceTool.new()
var side=1.
var index=0
func build(parent,s,gripping):
	side=s
	var key=int(s)+(4 if gripping else 0)
	if not cache.has(key):
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		hand(gripping)
		var mesh=st.commit()
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://dermis.gdshader")
		mesh.surface_set_material(0,mat)
		cache[key]=mesh
	var part=MeshInstance3D.new()
	part.mesh=cache[key]
	parent.add_child(part)

func section(points,width,depth,axis,nail=false):
	var steps=(points.size()-1)*5
	var path=[]
	for j in steps:
		var i=j/5
		var v=(j%5)*.2
		path.append(points[i].cubic_interpolate(points[i+1],points[maxi(0,i-1)],points[mini(i+2,points.size()-1)],v))
	path.append(points[-1])
	for j in steps+1:
		var u=j/float(steps)
		var s=mini(points.size()-2,j/5)
		var v=(j-s*5)*.2
		var w=lerpf(width[s],width[s+1],v)
		var d=lerpf(depth[s],depth[s+1],v)
		var dir=(path[mini(j+1,steps)]-path[maxi(j-1,0)]).normalized()
		var along=axis.slide(dir).normalized()
		var out=along.cross(dir).normalized()*side
		var crease=exp(-pow(absf(u-.36)*48.,2.))+.74*exp(-pow(absf(u-.62)*48.,2.))
		var fold=1.-(.049*crease if nail else 0.)
		for k in 25:
			var a=TAU*k/24.
			var n=(along*sin(a)+out*cos(a)).normalized()
			var pos=path[j]+(along*w*sin(a)+out*d*cos(a))*fold
			var tint=Color("f3cab5").lerp(Color("e2a698"),.22+.15*cos(a))
			if nail:
				var plate=pow(absf(u-.815)*7.9,3.)+pow(absf(minf(k,24-k))*.333,3.)
				var strength=1.-smoothstep(.63,1.26,plate)
				pos+=out*.00064*strength
				tint=tint.darkened(.14*crease)
				tint=tint.lerp(Color("efb5a0").lerp(Color("f6d6bd"),smoothstep(.858,.915,u)),strength)
				n=(n+dir*smoothstep(.85,1.,u)).normalized()
			else:
				var tendon=pow(maxf(0.,cos(a)),3.)*sin(u*PI)*cos(11.*a)
				pos+=out*tendon*.0012
			st.set_color(tint.srgb_to_linear())
			st.set_uv(Vector2(k/24.,u))
			st.set_normal(n)
			st.add_vertex(pos)
			if k*j:
				for idx in [-26,-25,0,0,-1,-26]:st.add_index(index+idx)
			index+=1

func hand(gripping):
	var axis=Vector3.BACK
	if gripping:
		section([Vector3(.041*side,-.009,.098),Vector3(.04*side,0,.06),Vector3(.036*side,.004,.019),Vector3(.039*side,-.004,-.018),Vector3(.03*side,-.01,-.043)],[.022,.032,.037,.034,.012],[.023,.026,.021,.017,.005],Vector3.UP*side)
	else:
		section([Vector3(0,-.238,0),Vector3(0,-.27,0),Vector3(.003*side,-.306,0),Vector3(.004*side,-.337,0),Vector3(.002*side,-.348,0)],[.032,.03,.043,.042,.034],[.026,.024,.021,.016,.009],axis)
	for i in 4:
		var z=(i-1.5)*.0205
		var length=[.076,.086,.079,.064][i]
		var w=[.0097,.01,.0093,.0084][i]
		var points=[]
		for u in [0.,.35,.62,.83,.93,1.]:
			if gripping:
				var a=.14+2.49*u
				points.append(Vector3(side*.037*cos(a),-.035*sin(a),z+.005*u))
			else:
				var x=.005-length*(.05*u+(.32+i*.079)*u*u)
				points.append(Vector3(x*side,-.334-length*(u-.144*u*u*u)+.005*absf(i-1.),z*(1.+.126*u)))
		section(points,[w,w*1.03,w*.88,w*.81,w*.69,.00015],[w*1.12,w,w*.91,w*.87,w*.65,.00018],axis,true)
	var thumb=[Vector3(-side*.008,-.282,-.009),Vector3(-side*.018,-.296,-.028),Vector3(-side*.026,-.316,-.047),Vector3(-side*.024,-.333,-.054),Vector3(-side*.019,-.343,-.053),Vector3(-side*.017,-.347,-.052)]
	if gripping:
		thumb=[Vector3(.036*side,.005,.057),Vector3(.027*side,.028,.033),Vector3(.013*side,.039,.014),Vector3(-.006*side,.037,-.008),Vector3(-.02*side,.03,-.019),Vector3(-.024*side,.026,-.021)]
	section(thumb,[.018,.019,.014,.012,.01,.0002],[.019,.017,.014,.012,.009,.0002],Vector3.LEFT*side if not gripping else Vector3.FORWARD,true)
