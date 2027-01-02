extends RefCounted

# Each cell has a central sample and four shared vertices. Collision uses
# the very same four triangles as the visible surface.
var corners=PackedFloat32Array()
var peak=.15
var centers=PackedFloat32Array()
var width=0
var rows=0
var dx=0.
var dz=0.
var material=ShaderMaterial.new()
const DIR=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]

func _init():
	material.shader=preload("res://sediment.gdshader")

func sync(g):
	width=g.cols
	rows=g.rows_z
	dx=g.dx
	dz=g.dz
	centers.resize(width*rows)
	centers.fill(.15)
	corners.resize((width+1)*(rows+1))
	corners.fill(0.)
	var count=PackedInt32Array()
	count.resize(corners.size())
	tint(g,g.shop.state.dividers)
	origins.clear()
	for i in g.shop.state.dividers.size():
		var a=g.shop.state.dividers[i]
		if a.size()>8:
			for key in a[8]: origins[key]=i+1
	peak=.15
	var deposits=preload("res://deposition.gd")
	var heaps=deposits.ordinary(g)
	var edge_limit=.15+.56*minf(dx,dz)
	var edge_caps=PackedFloat32Array()
	edge_caps.resize(centers.size())
	for key in g.beds:
		var ij=key.split(",")
		var x=int(ij[0])
		var z=int(ij[1])
		if x>=width or z>=rows: continue
		var layers=g.shop.state.strata.get(key,[]).size()+1
		var h=.275+.09*(layers-1)
		h+=heaps[x+z*width]+.023*deposits.ripple(x*dx*3.,z*dz*3.)
		peak=maxf(peak,h+.03)
		# Preserve existing slopes while giving taller banks a rising shoulder.
		edge_caps[x+width*z]=edge_limit+.035*maxi(0,layers-6)
		centers[x+width*z]=h
	# Redistribute steep steps between neighbours, preserving layer history.
	# Unconfined edges taper into the bare bottom. The glass supports a bank.
	var exposed=PackedByteArray()
	exposed.resize(centers.size())
	for i in centers.size():
		if centers[i]<.2: continue
		var x=i%width
		if (x>0 and centers[i-1]<.2) or (x+1<width and centers[i+1]<.2) or (i>=width and centers[i-width]<.2) or (i+width<centers.size() and centers[i+width]<.2):
			exposed[i]=1
	for iteration in 8:
		var altered=false
		for z in rows:
			for x in width:
				var i=x+z*width
				if centers[i]<.2: continue
				if exposed[i] and centers[i]>edge_caps[i]:
					centers[i]=edge_caps[i]
					altered=true
				if x+1<width and relax(i,i+1,dx): altered=true
				if z+1<rows and relax(i,i+width,dz): altered=true
		if not altered: break
	for i in centers.size():
		if centers[i]<.2: continue
		var h=centers[i]
		var k=i+floori(float(i)/width)
		for j in [k,k+1,k+width+1,k+width+2]:
			corners[j]+=h
			count[j]+=1
	for i in count.size():
		if not count[i]: continue
		var x=(i%(width+1))*dx
		var z=floorf(float(i)/(width+1))*dz
		var neighbours=(1 if i%(width+1) in [0,width] else 2)*(1 if i<=width or i>=rows*(width+1) else 2)
		if count[i]<neighbours:
			corners[i]=.159
			continue
		corners[i]=corners[i]/count[i]+.013*sin(4.*x+z)*cos(5.*z)+.009*sin(7.*z+x)
	for i in centers.size():
		if centers[i]<.2: continue
		var k=i+floori(float(i)/width)
		var avg=(corners[k]+corners[k+1]+corners[k+width+1]+corners[k+width+2])*.25
		centers[i]=lerpf(centers[i],avg,.64)

func relax(a,b,span):
	if centers[b]<.2: return false
	var diff=centers[a]-centers[b]
	if absf(diff)<=span*.38+.00001: return false
	var shift=signf(diff)*(absf(diff)-span*.38)*.5
	centers[a]-=shift
	centers[b]+=shift
	return true

const STEPS=8
const W=1024
const H=384
var masks=Image.create(W,H*8,false,Image.FORMAT_L8)
var atlas:ImageTexture
var cached={}
var scanlines={}
var origins={}

func stroke(a):
	var pts=[]
	for i in range(0,a[7].size(),2): pts.append(Vector2(a[7][i],a[7][i+1]))
	var line=PackedVector2Array()
	for i in pts.size()-1:
		for j in STEPS:
			line.append(pts[i].cubic_interpolate(pts[i+1],pts[maxi(0,i-1)],pts[mini(pts.size()-1,i+2)],j/float(STEPS)))
	line.append(pts[-1])
	return line

# Close along the right side in chord coordinates. Scan convert once per edit.
func raster(a,index):
	var line=stroke(a)
	var d=(line[-1]-line[0]).normalized()
	var n=d.orthogonal()*24.
	var start=line[0]-24.*d
	var end=line[-1]+24.*d
	line.append_array(PackedVector2Array([end,end+n,start+n,start]))
	var spans=[]
	for y in H: spans.append([])
	var scale2=Vector2(W/8.4,H/3.)
	var prev=line[-1]*scale2+Vector2(W,H)*.5
	for point in line:
		var cur=point*scale2+Vector2(W,H)*.5
		var lo=maxi(0,ceili(minf(prev.y,cur.y)-.5))
		var hi=mini(H,ceili(maxf(prev.y,cur.y)-.5))
		for y in range(lo,hi):
			var x=lerpf(prev.x,cur.x,(y+.5-prev.y)/(cur.y-prev.y))
			spans[y].append(clampi(ceili(x-.5),0,W))
		prev=cur
	scanlines[index]=spans
	masks.fill_rect(Rect2i(0,index*H,W,H),Color.BLACK)
	for y in H:
		var xs=spans[y]
		xs.sort()
		for j in range(1,xs.size(),2):
			if xs[j]>xs[j-1]: masks.fill_rect(Rect2i(xs[j-1],index*H+y,xs[j]-xs[j-1],1),Color.WHITE)

# Convert the same pixel spans used by the shader to occupied bed cells.
# Include boundary cells even when the stroke misses their centre.
func filled_cells(g,index,flip):
	var result={}
	for y in H:
		var z=floori(((y+.5)/H-.5)*3./g.dz+g.rows_z*.5)
		if z<0 or z>=g.rows_z: continue
		var xs=scanlines[index][y]
		var first=0
		for j in range(0,xs.size()+1):
			var end=W if j==xs.size() else xs[j]
			if end>first and (j%2==1)==(flip>0):
				var lo=maxi(0,floori(((first+.5)/W-.5)*8.4/g.dx+g.cols*.5))
				var hi=mini(g.cols-1,floori(((end-.5)/W-.5)*8.4/g.dx+g.cols*.5))
				for x in range(lo,hi+1): result[x+z*g.cols]=true
			first=end
	var keys=[]
	for id in result: keys.append("%d,%d"%[id%g.cols,floori(float(id)/g.cols)])
	return keys

func tint(g,paths):
	var dirty=false
	var axes=PackedVector4Array()
	var settings=PackedVector4Array()
	var pigments=PackedColorArray()
	for row in g.SANDS: pigments.append(Color(row[2]).srgb_to_linear())
	material.set_shader_parameter("pigments",pigments)
	material.set_shader_parameter("millimeters",400./g.unit)
	axes.resize(8)
	settings.resize(8)

	for i in paths.size():
		var a=paths[i]

		axes[i]=Vector4(a[0],a[1],a[2]-a[0],a[3]-a[1])
		settings[i]=Vector4(a[4],a[5],float(a[6]),float(a.size()>7))
		if a.size()>7 and cached.get(i)!=a[7]:
			raster(a,i)
			cached[i]=a[7].duplicate()
			dirty=true

	if dirty:
		if atlas==null:
			atlas=ImageTexture.create_from_image(masks)
			material.set_shader_parameter("masks",atlas)
		else: atlas.update(masks)
	material.set_shader_parameter("axes",axes)
	material.set_shader_parameter("settings",settings)

	material.set_shader_parameter("cuts",paths.size())

func kind_at(g,p):
	var key=g.cell(p)
	var kind=int(g.shop.state.sand.get(key,-1))
	if kind<0: return kind
	var first=origins.get(key,0) if not g.shop.state.strata.has(key) else 0
	if first: kind=-1
	for i in range(maxi(0,first-1),g.shop.state.dividers.size()):
		var a=g.shop.state.dividers[i]
		if a.size()>7:
			var x=clampi(floori((p.x/8.4+.5)*W),0,W-1)
			var y=clampi(floori((p.z/3.+.5)*H),0,H-1)
			if (masks.get_pixel(x,i*H+y).r-.5)*a[5]>=0.: kind=int(a[6])
			continue
		var v=Vector2(p.x-a[0],p.z-a[1])
		var d=Vector2(a[2]-a[0],a[3]-a[1])
		var t=clampf(v.dot(d)/d.length_squared(),0.,1.)
		if (v.dot(d.normalized().orthogonal())-4.*a[4]*t*(1.-t))*a[5]>=0.: kind=int(a[6])
	return kind

func height(p):
	if not width: return .15
	var x=clampf(p.x/dx+width*.5,0.,width-.00001)
	var z=clampf(p.z/dz+rows*.5,0.,rows-.00001)
	var mid=centers[int(x)+width*int(z)]
	if mid<.151: return .15
	var k=int(x)+(width+1)*int(z)
	var u=x-int(x)-.5
	var v=z-int(z)-.5
	if absf(u)>absf(v):
		if u>0: k+=1
		return mid*(1.-2.*absf(u))+corners[k]*(absf(u)-v)+corners[k+width+1]*(absf(u)+v)
	if v>0: k+=width+1
	return mid*(1.-2.*absf(v))+corners[k]*(absf(v)-u)+corners[k+1]*(absf(v)+u)

func draw(g):
	var st=SurfaceTool.new()
	# A palette index for the visible top layer. Keep divider masks and holes exact.
	var cells=Image.create(width,rows,false,Image.FORMAT_R8)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for key in g.beds:
		var ij=key.split(",")
		var x=int(ij[0])
		var z=int(ij[1])
		if x>=width or z>=rows: continue
		var kind=int(g.shop.state.sand[key])
		cells.set_pixel(x,z,Color((kind+1.)/255.,0.,0.))
		st.set_uv2(Vector2(0. if g.shop.state.strata.has(key) else origins.get(key,0),0.))

		var k=x+z*(width+1)
		var a=Vector3((x-width*.5)*dx,0.,(z-rows*.5)*dz)
		var mid=a+Vector3(dx*.5,centers[x+width*z],dz*.5)
		var v=[a+Vector3(0,corners[k],0),a+Vector3(dx,corners[k+1],0),a+Vector3(dx,corners[k+width+2],dz),a+Vector3(0,corners[k+width+1],dz)]
		for j in 4:
			var p=v[j]
			var q=v[(j+1)%4]
			st.set_uv(Vector2(kind,1.))
			for point in [mid,p,q]: st.add_vertex(point)
			if g.beds.has("%d,%d"%[x+DIR[j].x,z+DIR[j].y]): continue
			st.set_uv(Vector2(kind,.63))
			var b=Vector3(p.x,.145,p.z)
			var c=Vector3(q.x,.145,q.z)
			for point in [p,b,c,p,c,q]: st.add_vertex(point)
	material.set_shader_parameter("cells",ImageTexture.create_from_image(cells))
	st.index()
	st.generate_normals()
	var node=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=material
	g.ground.add_child(node)
