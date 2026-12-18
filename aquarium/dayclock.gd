extends Control
var shop
var hour=0
var minute=0
var pulse=0.
var night=false
var status=""
var test_hour=-1

func _ready():
	shop=get_parent()
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left=-242
	offset_right=-22
	offset_top=85
	offset_bottom=165
	mouse_filter=Control.MOUSE_FILTER_PASS
	tooltip_text="本地时间  ·  06:00 日出，18:00 日落\n每天首次完成换水获得 60 金币\n每满 5 天未换水，黄度增加 20 个百分点\n商店 › 设备可购买蛋白棉或活性炭"
	refresh_time()

func _process(dt):
	visible=shop.page<0 and not shop.garden.editing and not shop.viewing and not shop.journal.shade.visible
	if not visible: return
	pulse+=dt
	if pulse>.1:
		pulse=0
		refresh_time()

func refresh_time():
	var local=Time.get_time_dict_from_system(false)
	hour=local.hour if test_hour<0 else test_hour
	minute=local.minute
	night=hour<6 or hour>=18
	var s=shop.state
	var gear=shop.gear
	var stamp=shop.now()
	if stamp<gear.message_end: status=gear.message
	elif not s.wet: status="注水后开启养护"
	else:
		var left=0
		for d in s.doses: left=maxi(left,int(d.start+180-stamp))
		var text="净化 "+shop.clock_text(left) if left else ("换水 +60" if Time.get_date_string_from_system(false)>s.reward_date else "已领奖")
		status="黄度 %.1f%%   ·   %s"%[gear.yellow_at(stamp),text]
	queue_redraw()

func star(p,r,col):
	var points=PackedVector2Array()
	for i in 8:
		points.append(p+Vector2.from_angle(i*PI/4.)*r*(.32 if i%2 else 1.))
	draw_colored_polygon(points,col)

func _draw():
	var ink=Color("fff3d2" if night else "603f31")
	var sky=Color("493471" if night else "fff4d9")
	var gold=Color("ffd570")
	var edge=Color("b68ae2" if night else "e6ac54")
	var rect=Rect2(0,0,220,78)
	var frame=shop.style(sky,edge,23)
	frame.shadow_color=Color("291c3e55")
	frame.shadow_size=4
	frame.shadow_offset=Vector2(0,3)
	draw_style_box(frame,rect)
	draw_arc(Vector2(24,24),17,PI,PI*1.46,16,Color("ffffff94"),2,true)
	var t=Time.get_ticks_msec()*.002
	if night:
		for i in 28:
			var p=Vector2(14+(i*53)%190,9+(i*29)%35)
			draw_circle(p,.55+.46*sin(t+i),Color("f5cbff99"))
		draw_circle(Vector2(36,29),16,Color("eb963e"))
		draw_circle(Vector2(36,28),15,gold)
		draw_circle(Vector2(43,22),14,sky)
		star(Vector2(48,24),6+sin(t),gold)
	else:
		for i in 12:
			var d=Vector2.from_angle(i*TAU/12.)
			draw_line(Vector2(36,28)+d*16,Vector2(36,28)+d*20,Color("ef9933"),2.8,true)
		draw_circle(Vector2(36,28),13,Color("f19434"))
		draw_circle(Vector2(36,27),11,gold)
		draw_circle(Vector2(32,23),3,Color("fff9bc"))
	for i in 3:
		star([Vector2(177,21),Vector2(193,31),Vector2(169,37)][i],5+sin(t+i),gold if night else Color("e89b36"))
	draw_string(ThemeDB.fallback_font,Vector2(57,38),"%02d:%02d"%[hour,minute],HORIZONTAL_ALIGNMENT_CENTER,104,28,ink)
	draw_line(Vector2(18,49),Vector2(202,49),Color(edge,.6),1.5)
	draw_string(ThemeDB.fallback_font,Vector2(5,68),status,HORIZONTAL_ALIGNMENT_CENTER,210,14,ink)
