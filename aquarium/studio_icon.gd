extends Control
var mode=0
func _draw():
	var ink=Color("277264")
	var c=Vector2(12,12)
	if mode==1:
		for i in 3:
			draw_line(Vector2(3,4+8*i),Vector2(21,4+8*i),ink,1.6,true)
			draw_line(Vector2(4+8*i,3),Vector2(4+8*i,21),ink,1.6,true)
	else:
		draw_arc(c,9,-2.9,2.2,36,ink,2,true)
		draw_colored_polygon(PackedVector2Array([Vector2(0,10),Vector2(6,15),Vector2(7,7)]),ink)
		if mode==0:
			draw_circle(c,4,ink)
			draw_circle(c+Vector2(1,-1),1,Color.WHITE)
		else:
			draw_line(Vector2(9,13),Vector2(13,9),ink,2,true)
			draw_line(Vector2(13,9),Vector2(18,14),ink,2,true)
