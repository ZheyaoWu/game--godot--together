extends Control

var data
var gear
var stock
const SAND=["dcb788","90634a","eba34b","443b37","eee3c8","564739"]

func setup(host,tank):
	gear=host.gear
	stock=host.STOCK
	data=tank
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true

func _draw():
	var tier=int(data.tier)
	var dims=gear.SIZE[tier].split("×")
	var rect=Vector2(float(dims[0]),float(dims[1]))
	rect*=minf((size.x-8.)/rect.x,(size.y-8.)/rect.y)
	var corner=(size-rect)*.5
	draw_rect(Rect2(corner,rect).grow(3),Color("386464"))
	draw_rect(Rect2(corner,rect),Color("83cbc6" if data.wet else "d6d5be"))
	var tile=rect/Vector2(12*(tier+1),gear.ROWS_Z[tier])
	for key in data.get("sand",{}):
		var p=key.split(",")
		if p.size()!=2: continue
		var pos=corner+tile*Vector2(float(p[0]),float(p[1]))
		var shade=Color(SAND[clampi(int(data.sand[key]),0,SAND.size()-1)])
		draw_rect(Rect2(pos,tile+Vector2.ONE*.3),shade.lightened(.04*data.get("strata",{}).get(key,[]).size()))
	for e in data.get("decor",[]):
		var p=corner+rect*(Vector2(.5,.5)+Vector2(e.x/8.36,e.z/3.))
		var radius=clampf(rect.x*.06*e.get("unit",1.),2.,rect.y*.24)
		var axis=Vector2.from_angle(-e.rot)
		match int(e.kind):
			2:
				draw_circle(p,radius,Color("616d70"))
				draw_circle(p-axis*radius*.19,radius*.7,Color("93a3a2"))
			3:
				draw_line(p-axis*radius,p+axis*radius,Color("794b30"),radius*.62,true)
				draw_line(p,p+axis.rotated(.74)*radius,Color("95603e"),radius*.3,true)
			_:
				for j in 5: draw_circle(p+axis.rotated(j*TAU/5.)*radius*.44,radius*.42,Color("317045"))
				draw_circle(p,radius*.44,Color("e5875f" if int(e.kind) in [11,16,25] else "97ce50"))
	if data.wet: draw_rect(Rect2(corner,rect),Color("74cee82d"))
	var number=0
	for e in data.owned:
		if not e.inside: continue
		if number>=12: break
		var p=corner+rect*Vector2(.13+.74*fmod(.31+number*.618,1.),.18+.64*fmod(.52+number*.431,1.))
		var tone=Color(e.get("colors",stock[int(e.id)].slice(4))[0])
		var d=Vector2.from_angle(number*1.9)*clampf(rect.x*.032,1.6,6.3)
		draw_line(p-d*.45,p+d*.6,Color("1f443f"),d.length()*.85,true)
		draw_line(p-d*.45,p+d*.6,tone.lightened(.23),d.length()*.55,true)
		draw_colored_polygon(PackedVector2Array([p-d*.35,p-d+d.orthogonal()*.43,p-d-d.orthogonal()*.43]),tone)
		number+=1
	draw_rect(Rect2(corner,rect),Color("d7fff8"),false,1.4)
