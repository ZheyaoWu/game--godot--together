extends RefCounted

# An overhead attenuation map shared only by shoots in this tank. Four channels
# record soft coverage above 0, 1, 2 and 3 tank units. Refresh on growth, not per frame.
const GRID=Vector2i(72,26)
const TANK=Vector2(8.28,2.96)
var texture=ImageTexture.new()
var previous=[]
var bounds=[]
var materials=[]

func include_shoot(blade,xf):
	var box=xf*blade.get_aabb()
	if box.size.y<.01: return
	blade.set_instance_shader_parameter("bed_y",Vector2(xf.basis.y.y,xf.origin.y))
	if not materials.has(blade.material_override):
		materials.append(blade.material_override)
	var p=box.get_center()
	var radius=Vector2(box.size.x,box.size.z)*.4
	var center=Vector2(p.x,p.z)
	bounds.append([center.snapped(Vector2.ONE*.025),radius.snapped(Vector2.ONE*.025),snappedf(box.position.y,.035),snappedf(box.end.y,.035)])

func bake():
	if bounds!=previous and not bounds.is_empty():
		var img=Image.create(GRID.x,GRID.y,false,Image.FORMAT_RGBA8)
		var scale=Vector2(GRID)/TANK
		for patch in bounds:
			var origin=(patch[0]+TANK*.5)*scale
			var radius=patch[1]*scale+Vector2.ONE*.78
			var lo=Vector2i(origin-radius).clamp(Vector2i.ZERO,GRID)
			var hi=Vector2i((origin+radius).ceil()).clamp(Vector2i.ZERO,GRID)
			var weight=Color(0.,0.,0.,0.)
			for k in 4:
				var column=maxf(0.,patch[3]-maxf(patch[2],k))
				weight[k]=.49*(1.-exp(-1.43*column))
			for z in range(lo.y,hi.y):
				for x in range(lo.x,hi.x):
					var d=((Vector2(x+.5,z+.5)-origin)/radius).length_squared()
					if d>=1.: continue
					var cover=weight*(1.-d)*(1.-d)
					var old=img.get_pixel(x,z)
					img.set_pixel(x,z,old+(Color.WHITE-old)*cover)
		if texture.get_width()>0: texture.update(img)
		else: texture.set_image(img)
	for mat in materials:
		mat.set_shader_parameter("coverage",texture)
	previous=bounds
	bounds=[]
	materials.clear()
