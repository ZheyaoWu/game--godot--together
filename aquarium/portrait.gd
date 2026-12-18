extends Control
var palette: Array
var female=false
var locked := false

func _draw():
	var s = min(size.x/220,size.y/112)
	draw_set_transform(size/2,0,Vector2.ONE*s)
	var ink = Color("152329")
	var tail = Color(palette[5])
	var body = Color(palette[4])
	var edge = Color(palette[6])
	var form=palette[7] if palette.size()>7 else "普通"
	if female:
		body=Color("98a795")
		tail=tail.lerp(Color("baa982"),.52)
	var shape = func(points,c): draw_colored_polygon(PackedVector2Array(points),Color.BLACK if locked else c)
	var base = Vector2(35,0)
	for i in 18:
		var a = (i-9)*.082
		var v = Vector2.from_angle(a)*(42 if female else 64)
		var w = Vector2.from_angle(a+.084)*(42 if female else 64)
		shape.call([base,base+v*.91,base+w*.91],tail.lightened(.07*(i%3)))
		shape.call([base+v*.93,base+v,base+w,base+w*.93],Color(tail,.32))
		if not locked and i%2==0:
			draw_line(base,base+v*.93,Color(1,1,1,.28),1.1,true)
			for j in 3:
				if palette[0]=="黄虎纹":
					draw_line(base+v*(.28+j*.21),base+w*(.36+j*.21),edge,3,true)
				elif palette[0] not in ["全红","黑礼服","樱花粉"] and (i+j)%3:
					draw_circle(base+v*(.35+j*.19),2.1,edge)
	if form in preload("res://guppy.gd").FORMS:
		var spec=preload("res://guppy.gd").FORMS[form]
		for side in [-1,1]:
			if side==-1 and form=="缎带": continue
			var p=Vector2(-22,side*12)
			for i in 24:
				var t=(i+1)/24.
				var q=Vector2(-22,side*12).bezier_interpolate(Vector2(-28,side*spec[1]*122),Vector2(17,side*spec[1]*138),Vector2(-22+spec[0]*107,side*19),t)
				draw_line(p,q,Color.BLACK if locked else tail,1+spec[2]*87*sin(PI*t),true)
				p=q
	else: shape.call([Vector2(-32,-13),Vector2(-12,-33),Vector2(20,-25),Vector2(7,-8)],tail)
	shape.call([Vector2(-85,-7),Vector2(-56,-20),Vector2(-21,-22),Vector2(33,-6),Vector2(43,-6),Vector2(43,6),Vector2(-18,18),Vector2(-52,19),Vector2(-78,7)],body)
	shape.call([Vector2(-85,-7),Vector2(-56,-20),Vector2(-21,-22),Vector2(33,-6),Vector2(-40,-4)],body.lightened(.32))
	shape.call([Vector2(-78,7),Vector2(-40,-4),Vector2(32,5),Vector2(-18,18),Vector2(-52,19)],Color("ffe7b7"))
	shape.call([Vector2(-42,2),Vector2(-17,25),Vector2(-12,11)],body.lightened(.45))
	if locked: return
	draw_arc(Vector2(-33,-2),14,2.1,4.1,15,Color("ba7853"),2,true)
	draw_circle(Vector2(-62,-6),7,Color("ffe9a1"))
	draw_circle(Vector2(-62,-6),5,ink)
	draw_circle(Vector2(-64,-8),2,Color.WHITE)
	for i in 5:
		draw_circle(Vector2(-27+i*12,-4+i%2*4),2.8,edge if i%2 else tail)
