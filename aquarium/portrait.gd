extends Control
var palette: Array
var locked := false

func _draw():
	var s = min(size.x/220,size.y/112)
	draw_set_transform(size/2,0,Vector2.ONE*s)
	var ink = Color("152329")
	var tail = Color(palette[5])
	var body = Color(palette[4])
	var edge = Color(palette[6])
	var shape = func(points,c): draw_colored_polygon(PackedVector2Array(points),Color.BLACK if locked else c)
	var base = Vector2(35,0)
	for i in 18:
		var a = (i-9)*.082
		var v = Vector2.from_angle(a)*64
		var w = Vector2.from_angle(a+.084)*64
		shape.call([base,base+v,base+w],tail.lightened(.07*(i%3)))
		shape.call([base+v*.93,base+v,base+w,base+w*.93],edge)
		if not locked and i%2==0:
			draw_line(base,base+v*.93,Color(1,1,1,.28),1.1,true)
			for j in 3:
				if (i+j)%3:
					draw_circle(base+v*(.35+j*.19),2.1,edge)
	shape.call([Vector2(-32,-13),Vector2(-12,-33),Vector2(20,-25),Vector2(7,-8)],tail)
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
