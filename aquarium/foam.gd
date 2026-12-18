extends Control
var time=0.
var fade=0.
var dots=[]
func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var rng=RandomNumberGenerator.new()
	rng.seed=17
	for i in 135:
		dots.append(Vector4(rng.randf(),rng.randf_range(.67,1.48),rng.randf_range(.012,.13),rng.randf_range(.84,1.64)))

func _draw():
	if fade>0: draw_rect(Rect2(Vector2.ZERO,size),Color(.006,.045,.068,fade))
	if time<=.68: return
	var cover=smoothstep(.7,1.19,time)*(1.-smoothstep(1.38,2.23,time))
	draw_rect(Rect2(Vector2.ZERO,size),Color(.43,.83,.89,cover))
	for d in dots:
		var t=(time-d.y)*d.w
		if t<=0. or t>1.3: continue
		var a=smoothstep(0.,.2,t)*(1.-smoothstep(.58,1.3,t))*(1.-smoothstep(2.14,2.55,time))
		var p=size*Vector2(d.x+.043*sin(d.w*20.+t*5.)+(d.x-.5)*t*.4,1.15-t*1.22)
		var r=size.y*d.z*(.34+1.61*t)
		draw_circle(p,r,Color(.17,.69,.84,.23*a))
		draw_arc(p,r,0,TAU,48,Color(.9,1,1,.55*a),1.4,true)
		draw_arc(p,r*.84,3.58,4.91,20,Color(1,1,1,.86*a),maxf(1.,r*.085),true)
		draw_arc(p,r*.92,.6,1.67,20,Color(.78,1,1,.73*a),maxf(1.,r*.048),true)
		draw_circle(p+Vector2(.3,-.65)*r,r*.07,Color(1,1,1,a))
