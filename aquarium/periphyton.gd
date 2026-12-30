extends RefCounted
const NAMES=["褐藻 · 硅藻","绿斑藻","绿尘藻","丝藻","黑毛藻","鹿角藻","蓝绿菌膜","绿水"]
const NOTES=["新缸褐粉，成熟后逐渐退去","硬绿圆点，强光下缓慢累积","缸壁薄绿雾，长照易复发","翠绿长丝，强光富营养时扩张","暗色短刷，留意有机负担与供碳","灰绿分叉，关注残饵与供碳","底床黏膜，低流速积污区易蔓延","悬浮藻，减光、控饵并换水"]
const COLORS=["99622a","52872a","7caa32","74b82d","282433","617465","107568"]
var layer
var signature=[]
var rng=RandomNumberGenerator.new()
var st
var count=0
var soft_spots=[]
var glass=[]
var tint=Color.WHITE

func traces(mat,spots):
	var marks=PackedVector4Array(spots)
	marks.resize(16)
	mat.set_shader_parameter("bite_count",spots.size())
	mat.set_shader_parameter("bites",marks)

func bite(g,obj,p,size):
	var film=g.shop.state.get("film")
	if not film or film.mass[0]+film.mass[2]<=0.: return
	var spots=glass
	var mat
	var radius=.108*size
	if obj:
		p=obj.transform.affine_inverse()*p
		radius/=obj.scale.x
		if not obj.has_meta("traces"): obj.set_meta("traces",[])
		spots=obj.get_meta("traces")
		mat=obj.get_child(0).material_override
	elif is_instance_valid(layer): mat=layer.material_override
	var total=film.mass[0]+film.mass[2]
	for k in [0,2]:
		film.mass[k]=maxf(0.,film.mass[k]-.00064*size*film.mass[k]/total)
	spots.append(Vector4(p.x,p.y,p.z,radius))
	if spots.size()>16: spots.pop_front()
	if mat: traces(mat,spots)

static func initial():
	var history=[]
	history.resize(24)
	history.fill(0.)
	return {"age":0.,"history":history,"slot":0,"hour":0.,"mass":[0.,0.,0.,0.,0.,0.,0.,0.],"dose":0.,"shade":0.,"food":0.}

# One bucket per simulated hour. Exposure integrates actual dimming and switching.
static func advance(a,days,light,density,nutrients,cover,flow,carbon):
	a.age+=days
	var remaining=days*24.
	while remaining>0.:
		var part=minf(remaining,1.-a.hour)
		a.history[int(a.slot)]+=part*light
		a.hour+=part
		remaining-=part
		if a.hour>=1.:
			a.hour=0.
			a.slot=(int(a.slot)+1)%24
			a.history[a.slot]=0.
	a.dose=a.history.reduce(func(x,y):return x+y,0.)
	a.shade=1.-exp(-cover*1.85)
	var supply=.09+.28*density+.68*nutrients
	a.food=lerpf(a.food,supply,1.-exp(-days*(2.+3.*cover)))
	var fresh=exp(-a.age*.54)
	var excess=smoothstep(6.,16.,a.dose)
	var energy=light*(.52+.8*excess)
	var load_factor=.28+a.food+.25*density
	var stress=energy*load_factor*(1.-.56*a.mass[7])
	var risks=[
		(.16+minf(light,.9))*(.98*fresh+.06)*load_factor,
		energy*energy*.52*(.68+.32*load_factor),
		stress*(.32+.55*excess)*(1.-.65*a.mass[1]),
		stress*(.34+.54*a.food),
		stress*(.22+.38*flow+.31*(1.-carbon))*(1.-.82*fresh),
		stress*(.12+.44*nutrients+.18*(1.-carbon))*(1.-.65*a.mass[4]),
		stress*(.18+.94*(1.-flow))*a.food,
		stress*(.22+excess*.42+fresh*.28)*a.food]
	for i in risks.size():
		var pressure=risks[i]*(1.-.94*a.shade)
		var ceiling=(1.-.83*a.shade)*smoothstep(.09,[.83,1.27,1.32,1.,1.25,1.03,.87,1.16][i],pressure)
		var mass=a.mass[i]
		var bloom=[.7,.16,.82,.86,.29,.42,1.12,1.4][i]
		var rate=bloom*minf(2.,pressure)*(.22+mass*2.8) if mass<ceiling else (.15+.63*a.shade+.25*(1.-minf(light,1.)))
		a.mass[i]=lerpf(mass,ceiling,1.-exp(-days*rate))

func step(g,seconds,light,carbon):
	var s=g.shop.state
	if not s.has("film"):
		s.film=initial()
		if s.get("cycled",0.)>=60.: s.film.age=2.
	var area=0.
	for e in s.decor:
		if e.kind<4: continue
		var grown=clampf(1.-(e.ready-g.shop.now())/g.TIME[int(e.kind)],0.,1.)
		area+=(.4+.6*grown)*[1.,.62,1.65][int(e.get("mount",0))]
	var density=float(g.shop.residents().size())/maxi(1,g.shop.CAP)
	var sun=.23 if fmod(s.playtime,1200.)<720. else .012
	advance(s.film,seconds/g.shop.Climate.DAY,light+sun,density,(s.waste+s.burden)*.005,area/(8.+4.*s.tier),float(s.devices[0]),carbon)
	draw(g)

func tri(a,b,c,tint):
	for v in [a,b,c]: emit(v,tint)
	count+=1

func emit(v,tint):
	st.set_color(tint)
	st.add_vertex(v)

func disk(p,r,c,flat,rough,side=false):
	var axis=Vector3.BACK if side else Vector3.RIGHT
	var last=p+axis*r
	for j in range(1,15):
		var t=j*TAU/14.
		var v=p+(axis*cos(t)+(Vector3.BACK if flat else Vector3.UP)*sin(t))*r*(1. if j==14 else rng.randf_range(1.-rough,1.+rough))
		tri(p,last,v,c)
		last=v

func strand(p,dir,size,width,c,fork):
	var prev=p
	for j in 7:
		var t=(j+1)/7.
		var next=p+(dir*t+Vector3(.17*t*t+.058*sin(8.*t),-.31*t*t,.05*sin(6.*t)))*size
		var w=Vector3(1.,0.,.36*sin(dir.x*13.))*width*(1.-t*.82)
		var color=c.lightened(.048*t)
		tri(prev-w,prev+w,next+w,color)
		tri(next+w,next-w,prev-w,color)
		if fork and j in [2,4]: strand(next,Vector3(-.7 if j==2 else .7,.75,.1),size*.48,width*.7,c,false)
		prev=next

func draw(g):
	var s=g.shop.state
	if not s.has("film"): return
	var a=s.film
	g.tank.water.get_node("ClearWater").material_override.set_shader_parameter("bloom",a.mass[7])
	var stages=a.mass.map(func(v):return floori(v*25.))
	stages.append(floori(g.waterline()*10.))
	if is_instance_valid(layer):
		tint=Color.WHITE.lerp(Color("8597bb"),1.-clampf(g.tank.sun.light_energy+float(s.devices[2])*.46,0.,1.))
		layer.material_override.set_shader_parameter("light_tint",Vector3(tint.r,tint.g,tint.b))
	if signature==stages: return
	soft_spots.clear()
	if stages[0]+stages[2]==0: glass.clear()
	signature=stages
	if is_instance_valid(layer): layer.queue_free()
	layer=null
	var hard=[]
	var leaves=[]
	for n in g.models:
		if n.has_meta("points") and n.get_meta("points").size():
			hard.append(n)
			var surface=n.get_child(0).material_override
			surface.set_shader_parameter("film",Vector2(a.mass[0],a.mass[2]))
			if stages[0]+stages[2]==0:
				n.set_meta("traces",[])
				surface.set_shader_parameter("bite_count",0)
		elif not n.has_meta("sheet"):
			var plant=n.get_node_or_null("Crop")
			if not plant: plant=n
			if plant.get_child_count() and plant.get_child(0) is MeshInstance3D:
				leaves.append(plant.get_child(0))
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	count=0
	for i in 7:
		for patch in stages[i]:
			rng.seed=1249+patch*117+i*3271
			var c=Color(COLORS[i]).srgb_to_linear()
			var x=rng.randf_range(-3.78,3.78)
			var p=Vector3(x,rng.randf_range(.55,2.94),1.455)
			if i<3:
				if i==2:
					p.x=signf(x)*(3.52-.069*patch)+rng.randf_range(-.17,.17)
				if i==0 and patch%2:
					p.z=rng.randf_range(-1.,1.)
				if i!=1 and p.z>1.4 and p.y<g.waterline()-.21: soft_spots.append(p)
				for j in 24:
					var v=p+Vector3(rng.randfn(0.,.31 if i==2 else .118),rng.randfn(0.,.49 if i==2 else .134),0.)
					if absf(v.x)>4.05 or (p.z<1.4 and absf(p.z+v.y-p.y)>1.39) or v.y<.24 or v.y>g.waterline()-.14: continue
					c.a=[.16,.86,.04][i]
					if p.z<1.4:
						v.z+=v.y-p.y
						v.y=g.height_at(v)+.006
					var radius=rng.randf_range(.38,1.)*[.052,.021,.161][i]
					disk(v,radius,c,p.z<1.4,.05 if i==1 else .33)
					if i!=1 and p.z>1.4 and j%3==0:
						var save=rng.state
						disk(Vector3(4.12 if patch%4<2 else -4.12,v.y,v.x*.3),radius,c,false,.25,true)
						rng.state=save
				continue
			p.z=rng.randf_range(-1.,1.)
			p.y=g.height_at(p)+.008
			if i==6:
				c.a=.74
				for j in 10:
					var v=p+Vector3(rng.randf_range(-.14,.14),0,rng.randf_range(-.08,.08))
					v.y=g.height_at(v)+.01
					disk(v,rng.randf_range(.04,.14),c,true,.31)
				continue
			if leaves and (not hard or patch%3==2):
				var leaf=leaves[patch%leaves.size()]
				var verts=leaf.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				if verts.size():
					var v=g.root.to_local(leaf.to_global(verts[rng.randi_range(0,verts.size()-1)]))
					if v.y<g.waterline()-.32 and absf(v.z)<1.23: p=v
			elif hard:
				var obj=hard[patch%hard.size()]
				var pts=obj.get_meta("points")
				var best=-INF
				for attempt in 12:
					var v=obj.transform*pts[rng.randi_range(0,pts.size()-1)]
					if v.y+v.z>best and v.y<2.91 and absf(v.z)<1.25 and absf(v.x)<3.85:
						best=v.y+v.z
						p=v
			for j in [10,29,5][i-3]:
				var dir=Vector3(rng.randf_range(-.78,.78),rng.randf_range(.66,1.2),rng.randf_range(.12,.56))
				var length=minf([.39,.081,.19][i-3]*rng.randf_range(.63,1.1)*g.unit,minf(g.waterline()-p.y,1.43-p.z))
				if length<.01: continue
				strand(p,dir,length,[.004,.006,.009][i-3]*g.unit,c,i==5)
	if count:
		layer=MeshInstance3D.new()
		layer.mesh=st.commit()
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://film_surface.gdshader")
		mat.set_shader_parameter("light_tint",Vector3(tint.r,tint.g,tint.b))
		traces(mat,glass)
		mat.render_priority=3
		layer.material_override=mat
		g.root.add_child(layer)
	st=null
