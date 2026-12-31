extends Control
var host
var outline=PackedVector2Array()
var zones=[]
var paths=[]
var elapsed=0.
func link(scene):
	host=scene
	position=Vector2(20,118)
	size=Vector2(207,391)
	mouse_filter=MOUSE_FILTER_IGNORE
	for side in [-1.,1.]:
		var trail=PackedVector2Array()
		for i in int(host.world.LIMIT)+1:
			var z=(host.world.LIMIT-2.*i)*side
			trail.append(point(host.world.path_x(side,z),z))
			outline.append(point(host.world.bend(z)+side*host.world.width(z),z))
		paths.append(trail)
	for z in [-139.,-91.,-51.,-9.,41.,91.,139.]:
		zones.append([point(0.,z).y,host.Logbook.spot(Vector3(0,0,z),host.area())])
	hide()

func flip():
	visible=not visible
	queue_redraw()

func point(x,z): return Vector2(58.+1.69*x,202.+161.*z/host.world.LIMIT)
func _process(dt):
	if not visible: return
	elapsed+=dt
	if elapsed>.08:
		elapsed=0.
		queue_redraw()

func _draw():
	if not host: return
	var face=get_theme_default_font()
	draw_style_box(host.shop.style("102f31e9","98b9a4",13),Rect2(Vector2.ZERO,size))
	for trail in paths: draw_polyline(trail,Color("c4b38f"),1.4,true)
	draw_colored_polygon(outline,Color("357f8a"))
	draw_polyline(outline,Color("80c8bd"),1.3,true)
	draw_string(face,Vector2(16,25),"河道图     M 收起",0,184,16,Color("ffe6ac"))
	for zone in zones:
		draw_string(face,Vector2(109,zone[0]+4),zone[1],0,92,14,Color("d8efe1"))
	if host.route!="":
		for j in range(0,host.fish.size(),3):
			var p0=host.fish[j].home
			draw_circle(point(p0.x,p0.z),1.85,Color("8eeecc"))
	for item in host.samples:
		var v=item.obj.position
		draw_circle(point(v.x,v.z),1.9,Color("ade179"))
	var p=host.cam.position
	var pos=point(p.x,p.z)
	var look=-host.cam.basis.z
	var d=Vector2(1.69*look.x,161.*look.z/host.world.LIMIT).normalized()
	draw_circle(pos,6.,Color("10383e"))
	draw_circle(pos,4.,Color("ffe086"))
	draw_line(pos,pos+d*14.,Color("ffe086"),2.4,true)
	draw_string(face,Vector2(13,382),"● 你   ·   绿点为栖息带" if host.route!="" else "● 你   ·   绿点为采集物" if host.local or host.river else "● 你   ·   短线为朝向",0,186,13,Color("ffedc4"))
