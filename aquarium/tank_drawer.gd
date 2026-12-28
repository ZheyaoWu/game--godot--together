extends Button

var shop
var panels=[]
var closed=false
var amount=0.
var motion:Tween
var speaker=AudioStreamPlayer.new()
var sounds=[]
var offsets=[]
var width=0.

func _ready():
	shop=get_parent()
	panels=[shop.hud,shop.icons,shop.journal.heart,shop.journal.inbox,shop.feeding.open,shop.diary.entry,shop.room_button,shop.storage.net_button,shop.day_clock,shop.creek_button]
	if shop.settings_button: panels.append(shop.settings_button)
	for panel in panels: offsets.append(panel.offset_left)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left=-72
	offset_right=-22
	offset_top=176
	offset_bottom=218
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	focus_mode=Control.FOCUS_NONE
	for state in ["normal","hover","pressed"]:
		add_theme_stylebox_override(state,shop.style("244c43ee" if state=="normal" else "397661","99c89b",14))
	sounds=[swish(false),swish(true)]
	add_child(speaker)
	speaker.volume_db=-11.
	pressed.connect(toggle)
	tooltip_text="收起顶部工具栏"
	visible=false

func _process(_dt):
	visible=shop.room_button.visible and shop.hud.visible and shop.icons.visible and shop.feeding.selected<0 and not shop.storage.shade.visible
	if get_viewport_rect().size.x!=width:
		width=get_viewport_rect().size.x
		slide(amount)

func _draw():
	var center=size*.5
	var ink=Color("f6ffe0")
	draw_set_transform(center,PI*amount)
	for dx in [-5.,4.]:
		draw_polyline(PackedVector2Array([Vector2(dx-3,-7),Vector2(dx+4,0),Vector2(dx-3,7)]),ink,2.6,true)
	draw_set_transform(Vector2.ZERO)

func toggle():
	closed=not closed
	tooltip_text="展开顶部工具栏" if closed else "收起顶部工具栏"
	if motion: motion.kill()
	var target=1. if closed else 0.
	speaker.stream=sounds[int(closed)]
	speaker.play()
	motion=create_tween()
	motion.tween_method(slide,amount,target,.16+.24*absf(amount-target)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

func slide(progress):
	amount=progress
	for i in panels.size():
		var panel=panels[i]
		var home=offsets[i]
		# Anchor-relative offsets survive viewport changes and preserve modal draw order.
		var shift=(width+24.)*progress
		panel.position.x=width*panel.anchor_left+home+shift
		panel.modulate.a=1.-smoothstep(.22,.96,progress)
	queue_redraw()

# Short brushed glide, with a damped wooden catch at the end.
func swish(shut):
	var audio=AudioStreamWAV.new()
	audio.mix_rate=24000
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	var data=PackedByteArray()
	data.resize(21600)
	var rng=RandomNumberGenerator.new()
	rng.seed=521
	var low=0.
	var high=0.
	for i in 10800:
		var time=i/24000.
		var u=minf(1.,time/.35)
		var input=rng.randf_range(-1.,1.)
		low=lerpf(low,input,.046)
		high=lerpf(high,input,.15+.23*(1.-u if shut else u))
		var sample=(high-low)*.39*pow(sin(PI*u),2.)
		var t=time-.332
		if t>0.:
			var a=TAU*t*(468. if shut else 717.)
			sample+=(sin(a)+.34*sin(2.73*a)+.37*input)*.29*exp(-t*61.)
		data.encode_s16(2*i,roundi(sample*32767.))
	audio.data=data
	return audio
