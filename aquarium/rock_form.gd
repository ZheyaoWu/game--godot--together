extends RefCounted
# Local axes for one outcrop. Ribs share a bedding direction; the top
# follows an oblique fracture instead of collapsing each rib to a point.
const PROFILES=[
		[[0,0,.46,.43,.33,.03],[.41,.09,.24,.26,.21,.04],[-.33,.21,.17,.18,.15,0]],
		[[-.17,0,.4,1.38,.32,.31],[.27,.07,.29,.84,.26,.16],[-.48,.04,.19,.63,.2,.13]],
		[[-.45,0,.29,1.15,.17,.99],[-.23,.22,.22,.72,.12,.68],[-.56,-.17,.17,.6,.1,.53],[.06,-.02,.32,.29,.21,.13]],
		[[-.22,0,.39,.88,.36,.21],[.31,0,.35,.58,.31,-.06],[.02,.31,.29,.37,.21,.07]],
		[[-.26,0,.47,1.07,.35,.31],[.29,-.03,.34,.79,.29,.04],[.24,.27,.24,.51,.18,-.1],[-.48,.24,.18,.35,.14,0]],
		[[0,0,.82,.29,.57,.02]],
		[[-.23,0,.32,1.21,.31,.37],[.24,.08,.23,.89,.28,.32],[-.52,.08,.17,.74,.17,.28],[.08,.29,.2,.46,.18,.23]],
		[[0,0,.53,.72,.43,.06],[-.45,.12,.28,.43,.28,.07],[.4,.18,.22,.34,.2,-.05]]]

func rock(id,form,seed_value,magnify=1.):
	var parts=PROFILES[id].duplicate(true)
	# Broken-off toes are rooted in the same bed as the dominant slab.
	if id in [1,4]:
		parts.append([-.35,.29,.185,.43,.112,.14])
		parts.append([.08,.34,.19,.24,.094,.09])
		parts.append([.16,-.29,.22,.52,.112,.16])
	elif id==2:
		parts.append([-.19,.34,.15,.39,.077,.34])
	elif id==5:
		parts=[[.044,-.031,.74,.37,.49,-.08],[-.16,.074,.71,.22,.55,.025],[.2,.07,.62,.12,.52,.046]]
	if form==1: parts.append([-.24,-.28,.26,.46,.22,-.14])
	if form==2: parts.append([.34,.18,.31,.33,.23,.17])
	for part in parts:
		if form:
			part[3]*=1.23 if form==1 else .71
			part[5]=part[5]*-.66 if form==1 else part[5]+.17
			part[0]*=.84 if form==1 else 1.14
	return generate(parts,id,seed_value,magnify)

var points=[]
var caps=[]
var swim=[]
var stream=SurfaceTool.new()
var count=0
var noise=FastNoiseLite.new()
var rand=RandomNumberGenerator.new()
var scale_v=1.
var phase=0.
var style=0

func generate(parts,id,seed_value,magnify=1.):
	style=id
	scale_v=magnify
	rand.seed=seed_value
	noise.seed=seed_value%2100000000
	noise.frequency=1.
	noise.fractal_octaves=3
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	phase=rand.randf_range(-PI,PI)
	stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in parts: block(part)
	stream.generate_normals()
	return stream.commit()

func triangle(a,b,c):
	stream.add_index(a)
	stream.add_index(b)
	stream.add_index(c)

func emit(p,color,uv):
	stream.set_color(color)
	stream.set_uv(uv)
	stream.set_uv2(Vector2(0.,.41*phase))
	stream.add_vertex(p*scale_v)
	count+=1

func block(data):
	var origin=Vector3(data[0],0,data[1])
	var size=Vector3(data[2],data[3],data[4])
	var lean=Vector3(data[5],size.y,rand.randf_range(-.08,.08)*size.y)
	var p0=rand.randf_range(0.,6.28)
	var slate=style==2 or style==5
	var roundish=style==3
	var honey=style==6
	var sides=64 if honey or style==7 else 48 if size.y>.54 or size.x>.45 else 24
	var steps=48 if honey or style==7 else 33 if sides==48 else 15
	var start=count
	var prev=origin
	var prev_r=0.
	var pigment=Color(["80786b","606765","383c43","b8844b","565e64","746354","ac743e","593c35"][style]).srgb_to_linear()
	var cut=rand.randf_range(-.36,-.13) if not roundish else .065
	var cap=rand.randf_range(.33,.61) if not slate else (.87 if style==5 else .46)
	var split_phase=rand.randf_range(.55,.95)
	var seed_v=rand.randf_range(0.,30.)
	var tilt=.34 if style in [1,4] else -.14
	var shell=rand.randf_range(-.4,.4)
	var shear=rand.randf_range(-.21,.21)
	var lode=style in [1,4]
	var span=maxf(size.x,size.z)
	for j in steps+1:
		var t=j/float(steps)
		var center=origin+lean*t
		var radius=0.
		for i in sides:
			var a=TAU*i/sides
			var d=Vector2(cos(a),sin(a))
			# Intersect planes of unequal steepness. Weather softer faces
			# back into the rock and keep short harder shelves proud.
			var facet=d.rotated(shell)
			var edge_dist=maxf(absf(facet.x),absf(facet.y))
			edge_dist=maxf(edge_dist,.92*absf(facet.x*.73+facet.y*.84))
			edge_dist=maxf(edge_dist,.95*absf(facet.x*.88-facet.y*.64))
			edge_dist=maxf(edge_dist,.72*facet.x-.82*facet.y+.23*t)
			var cross_section=1./lerpf(1.,edge_dist,.41 if roundish else 1.)
			var form=1.-(1.-cap)*maxf(.34*t,1.28*t-.28)
			if roundish: form=pow(maxf(.018,1.-pow(t,2.61)),.32)
			elif style==5: form=.96+.04*sin(t*9.+p0)
			elif style==7: form=1.-.12*t-.39*maxf(0.,(t-.74)/.26)
			if not roundish:
				form*=1.-.14*smoothstep(.966,1.,t)
			var uncropped=Vector3(size.x*d.x,0,size.z*d.y)*cross_section*form
			var v=uncropped+center
			var bed=(v.y-v.x*tilt+.14*v.z)*11.+phase
			var contour=noise.get_noise_3d(v.x*4.,v.y*2.1,v.z*4.+seed_v)
			var broken=noise.get_noise_3d(v.x*13.,v.y*11.+seed_v,v.z*13.)
			var ridge=sin(a*3.+p0+.93*t)*.079+.064*cos(a*5.-1.6*t+p0)
			var joint=1.-smoothstep(.0,.16,absf(d.x*.68+d.y*.58+.17*t+.07*broken))
			var chip=maxf(0.,.6*contour+.44*broken)
			var flake=sin(bed*1.91+.53*contour)
			var relief=.19*contour+.132*broken+ridge-.16*joint-.23*chip
			var cleft=0.
			if lode or slate:
				# Narrow incisions along two families of sheared fracture planes.
				var plane=v.x-(lean.x/size.y+shear)*v.y+.36*v.z+.048*contour+.017*broken
				var crack=absf(fposmod(plane*(5.7 if lode else 8.)+split_phase,1.)-.5)
				var ledge=absf(fposmod(bed*.49+.13*contour+.13*broken,1.)-.5)
				cleft=(1.-smoothstep(.012,.113,crack))*(.56+.39*sin(bed*.43+p0))
				cleft+=.49*(1.-smoothstep(.0,.11,ledge))
				relief+=.065*absf(contour)-.245*cleft+.067*signf(contour+.6*broken)
				if slate: relief-=.12*(1.-smoothstep(.01,.23,absf(flake)))
			var pit=0.
			if slate:
				relief=relief*.55+.036*flake-.105*smoothstep(.48,.8,flake)
			elif honey or style==7:
				var u=(v.x-v.y*.32)*10.+v.z*2.61
				var cavity=noise.get_noise_3d(u+seed_v,v.y*(3.3 if honey else 18.),v.z*13.)
				pit=smoothstep(.025,.45,cavity)
				relief=relief*.62+(.058-.49*pit if honey else .046-.27*pit)
			elif roundish: relief*=.51
			var p=center+uncropped*(1.+relief)
			var crown=(d.x*cut+.193*d.y+.095*contour+.064*broken)*form
			p.y+=size.y*crown*smoothstep(.05,.94,t)
			if lode or honey:
				p.y-=size.y*.105*smoothstep(.63,.97,t)*smoothstep(.04,.21,d.y-.42*d.x+shear)
			if style==5: p.y+=.077*p.x*t
			p.y+=minf(span*.12,size.y*.068)*(contour+.67*broken)*sin(PI*t)
			p.y=maxf(0.,p.y)
			radius=maxf(radius,p.distance_to(center))
			var occlusion=clampf(.83+.18*t+.63*relief-.59*pit-.23*cleft,.23,1.19)
			emit(p,pigment*occlusion,Vector2(a,t))
			if (i%2==0 and j%2==0) or j==steps: points.append(p)
			if j==0: continue
			var idx=start+(j-1)*sides+i
			var next=idx+1 if i+1<sides else idx+1-sides
			triangle(idx,next,idx+sides)
			triangle(next,next+sides,idx+sides)
		if j>0 and j%3==0:
			var reach=maxf(radius,prev_r)
			caps.append([prev,center,reach])
			swim.append([prev,center,reach])
			prev=center
			prev_r=0.
		else: prev_r=maxf(prev_r,radius)
	# A broken crown, with a dark underside. Keep support samples inside
	# the perimeter so flat ledges still read as load-bearing surfaces.
	for top in [false,true]:
		var middle=origin+lean if top else origin
		var idx=count
		emit(middle,pigment*(1.07 if top else .58),Vector2(.5,float(top)))
		points.append(middle)
		var base=start+(steps*sides if top else 0)
		for j in sides:
			var k=(j+1)%sides
			if top: triangle(idx,base+j,base+k)
			else: triangle(idx,base+k,base+j)
