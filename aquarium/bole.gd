extends RefCounted
# Surface nets for the coarse root system. Work in specimen space so the
# topology and fibres stay identical at different tank sizes and rotations.
var H=.026
var blend_width=.038
var left=PackedInt32Array()
var right=PackedInt32Array()
var grain=PackedFloat32Array()
var weights=PackedVector2Array()
var field=PackedFloat32Array()
var verts=PackedVector3Array()
var indices=PackedInt32Array()
var cells=PackedInt32Array()
var origin:Vector3
var size:Vector3i
var plane:int

func paint(a:Vector3,b:Vector3,r:float,s:float,cut:bool):
	var margin=Vector3.ONE*(maxf(r,s)+H*1.6)
	var lo=Vector3i(((a.min(b)-margin-origin)/H).floor()).max(Vector3i.ZERO)
	var hi=Vector3i(((a.max(b)+margin-origin)/H).ceil()).min(size)
	var axis=b-a
	var tangent=axis.normalized()
	var vertical=absf(tangent.y)
	var side=tangent.cross(Vector3.RIGHT if vertical>.86 else Vector3.UP).normalized()
	var cross=tangent.cross(side)
	var inv=axis/maxf(axis.length_squared(),.000001)
	for z in range(lo.z,hi.z):
		for y in range(lo.y,hi.y):
			if y<2: continue
			var row=z*size.y+y
			left[row]=mini(left[row],lo.x)
			right[row]=maxi(right[row],hi.x)
			var i=z*plane+y*size.x+lo.x
			var p=origin+Vector3(lo.x,y,z)*H-a
			for x in range(lo.x,hi.x):
				var t=clampf(p.dot(inv),0.,1.)
				var d=p.distance_to(axis*t)-lerpf(r,s,t)
				if cut:
					var u=(p-axis).dot(side)/s
					var v=(p-axis).dot(cross)/s
					var chip=.15*sin(8.*u+v)+.09*cos(14.*v-2.*u)+.11*signf(sin(5.*v+u))
					d=maxf(d,(p-axis).dot(tangent)+s*(chip+.31*u-.19*v))
				var influence=clampf(.5+(field[i]-d)*7.,0.,1.)
				grain[i]=lerpf(grain[i],vertical,influence)
				var blend=maxf(0.,blend_width-absf(field[i]-d))
				field[i]=minf(field[i],d)-blend*blend/(4.*blend_width)
				i+=1
				p.x+=H

func face(i:int,j:int,k:int):
	var a=cells[i]
	var b=cells[i-j]
	var c=cells[i-j-k]
	var d=cells[i-k]
	if field[i]<0:
		indices.append_array(PackedInt32Array([a,c,b,a,d,c]))
	else:
		indices.append_array(PackedInt32Array([a,b,c,a,c,d]))

func build(lines:Array,tint:Color,phase:float,fine=false):
	if fine:
		H=.018
		blend_width=.014
	var box=AABB()
	for line in lines:
		var m=Vector3.ONE*(maxf(line[2],line[3])+H*3.)
		box=box.expand(line[0].min(line[1])-m).expand(line[0].max(line[1])+m)
	origin=box.position
	origin.y=-1.5*H
	size=Vector3i((box.size/H).ceil())+Vector3i.ONE
	plane=size.x*size.y
	left.resize(size.y*size.z)
	left.fill(size.x)
	right.resize(left.size())
	field.resize(plane*size.z)
	field.fill(1.)
	cells.resize(field.size())
	grain.resize(field.size())
	for l in lines: paint(l[0],l[1],l[2],l[3],l[4])
	var w=size.x
	var stride=PackedInt32Array([1,w,plane])
	var offsets=PackedInt32Array([0,1,w,w+1,plane,plane+1,plane+w,plane+w+1])
	var corners=PackedVector3Array()
	for n in 8: corners.append(Vector3(n&1,(n>>1)&1,n>>2))
	for z in size.z-1:
		for y in size.y-1:
			var row=z*size.y+y
			var lo=mini(mini(left[row],left[row+size.y]),mini(left[row+1],left[row+1+size.y]))
			var hi=maxi(maxi(right[row],right[row+size.y]),maxi(right[row+1],right[row+1+size.y]))
			for x in range(maxi(0,lo-1),mini(w-1,hi)):
				var i=z*plane+y*w+x
				var inside=field[i]<0.
				if (field[i+1]<0.)==inside and (field[i+w]<0.)==inside and (field[i+w+1]<0.)==inside and (field[i+plane]<0.)==inside and (field[i+plane+1]<0.)==inside and (field[i+plane+w]<0.)==inside and (field[i+plane+w+1]<0.)==inside: continue
				var p=Vector3.ZERO
				var count=0
				var flow=0.
				for axis in 3:
					var bit=1<<axis
					for n in 8:
						if n&bit: continue
						var a=field[i+offsets[n]]
						var b=field[i+offsets[n+bit]]
						if (a<0.)==(b<0.): continue
						p+=corners[n]
						p[axis]+=a/(a-b)
						flow+=grain[i+offsets[n if a<0 else n+bit]]
						count+=1
				p=origin+(Vector3(x,y,z)+p/count)*H
				# Broad fluting and fine erosion across the entire crotch.
				p.z+=(.28 if fine else 1.)*(.012*sin(p.x*18.+sin(p.y*9.)+phase)+.005*sin(47.*p.y+11.*p.x))
				p.x+=(.004 if fine else .014)*sin(22.*p.z+4.*p.y+phase)
				p.y=maxf(.001,p.y+(.003 if fine else .009)*sin(p.z*31.+p.x*14.))
				cells[i]=verts.size()
				verts.append(p)
				weights.append(Vector2(flow/count,0.))
				for axis in 3:
					if (field[i+stride[axis]]<0.)!=inside:
						face(i,stride[(axis+1)%3],stride[(axis+2)%3])
	var normals=PackedVector3Array()
	normals.resize(verts.size())
	for i in range(0,indices.size(),3):
		var a=verts[indices[i]]
		var normal=(verts[indices[i+2]]-a).cross(verts[indices[i+1]]-a)
		for j in 3: normals[indices[i+j]]+=normal
	var colors=PackedColorArray()
	for i in verts.size():
		normals[i]=normals[i].normalized()
		colors.append(tint.srgb_to_linear())
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=weights
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
