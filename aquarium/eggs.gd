extends Control
var host
func _process(_dt):
	queue_redraw()

func _draw():
	var s=host.shop.state
	var c=s.clutch
	var t=Time.get_unix_time_from_system()
	if s.tools[2]: draw_rect(Rect2(Vector2.ZERO,size),Color("10162c69"))
	if s.rain_end>t:
		for i in 40:
			var y=fposmod(t*92+i*37.,166.)
			draw_line(Vector2(i*19,y),Vector2(i*19-3,y+9),Color("a0ecff50"))
	for i in 92:
		var root=Vector2(i*8,166)
		var tip=root+Vector2(8*sin(i+t),-12-16*sin(i*17.)**2)
		draw_line(root,tip,Color("68ac6c"),2,true)
		draw_line(root.lerp(tip,.53),tip+Vector2(-6,5),Color("9ecd77"),2,true)
	if s.tools[0]:
		for i in 74: draw_line(Vector2(i*10,113),Vector2(i*10+6,118),Color("a7dfd7"),1.3)
	if not c: return
	var elapsed=t-c.spawn
	if elapsed<0: return
	for f in host.shop.journal.swimmers:
		if is_instance_valid(f): f.visible=not c.returned
	if c.returned: draw_rect(Rect2(Vector2.ZERO,size),Color("082530ce"))
	for i in 26:
		var drop=elapsed-i*.23
		if drop<0: continue
		var u=smoothstep(0.,4.,drop)
		var end=Vector2(40+i%13*54+sin(i*4.)*11,88+int(i/13.)*43+sin(i*13.)*11)
		var p=Vector2(370+203*sin(i*.23*.95-.25+.11*sin(i*.92)),78).lerp(end,u)
		var grow=clampf(elapsed/(c.hatch-c.spawn),0.,1.)
		var r=3.+7.*smoothstep(10.,15.,elapsed)
		var hatch=t-c.hatch-i*.28
		var white=not c.ok and grow>.4
		if hatch<0 or white:
			draw_circle(p,r,Color("efecdddc" if white else "ebfff770"))
			draw_arc(p,r,0,TAU,30,Color("faffd7"),1.2,true)
			draw_circle(p+Vector2(-.32,-.44)*r,.18*r,Color.WHITE)
			if grow>.18 and not white:
				draw_arc(p,r*.59,.3,1.+4.*grow,19,Color("ebb664"),3.,true)
				if grow>.48:
					for side in [-1,1]: draw_circle(p+Vector2(side*2,-3),1.65,Color("102427"))
		else:
			if hatch<4.:
				for side in [-1,1]:
					draw_arc(p+Vector2(side*hatch*5,0),r,side*1.57,side*1.57+PI,20,Color(1,1,1,1.-hatch*.25),2.,true)
			var swim=smoothstep(0.,6.,hatch)
			p+=Vector2(14*sin(t*2+i),-swim*(40+18*sin(i+t)))
			draw_line(p,p+Vector2(13,3*sin(t*9.+i)),Color("e1eed9"),2.5,true)
			draw_circle(p,4,Color("cce5dd"))
			draw_circle(p+Vector2(3,3),3*(1.-smoothstep(0.,300.,hatch)),Color("f5c265"))
			draw_circle(p,1.8,Color("10243a"))
