extends CanvasLayer
var step=0
var value=0.
var clock=0.
var held=false
var spin=false
var aim=Vector2(-110,30)
var canvas=Control.new()
var title=Label.new()
var lesson=Label.new()
var action=Label.new()
var feedback=Label.new()
const HEAD=["找到落点","辨认试探","抓住咬口","收线","应对突进","把鱼带近","抄鱼","练习完成"]
const TEXT=[
"朝向深水，避开石头。按住左键决定距离。\n力度越大，落点越远。练习时在绿色区松手。",
"浮漂轻点时先等。提前提竿会惊走鱼。\n等浮漂沉入水中，再按左键。",
"浮漂沉下去了！现在按住左键提竿。\n练习没有倒计时，实钓时请在几秒内出手。",
"保持按住，观察张力上升。太松会脱钩。\n鱼还在游动时，尽量把张力留在绿色区。",
"鱼在冲刺！松开左键卸力，避免断线。\n实钓时向反方向侧拉，鱼跃出水时压低竿尖。",
"再次按住左键收线。余线不足就用 Shift 追鱼。\n滚轮向下可调松泄力。鱼疲惫后收近到 2 米内。",
"鱼影变黄，可以抄了。移动鼠标对准鱼身。\n这时按右键抄鱼，无需切换工具。",
"实钓按 B 换饵，R 收回或放生。\n空闲时按 T 可重练，按住 H 查看操作。"]
const KEY=["按住左键 → 绿区松手","等一等","按住左键提竿","按住左键收线","松开左键","按住左键收近","瞄准后按右键","左键开始实钓"]

func start(r):
	layer=91
	spin=r.fishing.mode==2
	r.add_child(self)
	r.ui.hide()
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(paint)
	for row in [[title,30,25,"ffdb91"],[lesson,92,18,"f6f5df"],[action,281,21,"c9f796"],[feedback,333,15,"ffda97"]]:
		r.shop.caption(r.shop.put(canvas,row[0],0,row[1],650,62),"",row[2],row[3])
	refresh()

func refresh():
	title.text="岸边练习   %d / 8     %s"%[step+1,HEAD[step]]
	lesson.text=TEXT[step]
	if spin and step==0: lesson.text="朝深水按住左键，移动鼠标甩竿。\n甩得越快，落点越远。绿区内松手。"
	if spin and step==1: lesson.text="左键慢收，松开停顿。右键短抽诱鱼。\n试一次右键短抽，然后等待咬口。"
	if spin and step==2: lesson.text="拟饵被咬住了。松开再按住左键提竿。\n实钓看到咬口提示，及时提竿。"
	action.text="右键短抽" if spin and step==1 and clock==0. else KEY[step]
	feedback.text="练习不耗氧、不计渔获     ·     Esc 跳过"
	canvas.queue_redraw()

func advance():
	step+=1
	clock=0.
	refresh()

func tick(dt):
	canvas.position=canvas.size*.5-Vector2(325,203)
	if step==0 and held and not spin:
		clock+=dt
		value=.5-.5*cos(clock*2.5)
	if step==1 and (not spin or clock>0.):
		clock+=dt
		if clock>2.6: advance()
	elif step==3 and held:
		value+=dt*.32
		if value>=.79: advance()
	elif step==4 and not held:
		value-=dt*.32
		if value<=.32: advance()
	elif step==5 and held:
		value+=dt*.28
		if value>=.65: advance()
	canvas.queue_redraw()

func handle(e):
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		finish()
	elif e is InputEventMouseMotion:
		if spin and step==0 and held: value=minf(1.,value+e.relative.length()/320.)
		if step==6: aim=(aim+e.relative).clamp(Vector2(-210,-46),Vector2(210,46))
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			var released=held and not e.pressed
			held=e.pressed
			if step==0 and released:
				if value>=.25 and value<=.75: advance()
				else:
					feedback.text="太近了，再多蓄一点力   ·   Esc 跳过" if value<.25 else "太远了，下次早点松手   ·   Esc 跳过"
					value=0.
					clock=0.
			elif step==2 and held:
				value=.32
				advance()
			elif step==7 and held: finish()
		elif e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
			if spin and step==1:
				clock=.01
				action.text="等待咬口"
			if step==6:
				if aim.length()<35.: advance()
				else: action.text="再靠近鱼身一点"

func finish():
	var r=get_parent()
	r.ui.show()
	r.school=null
	r.shop.state.outfit.trained=true
	r.fishing.holding=false
	r.until=0.
	if not r.shop.write_state(r.shop.state): r.say("教学进度将在回家时重试保存")
	queue_free()

func paint():
	var c=canvas
	var mid=Vector2(325,226)
	var style=get_parent().shop.style("103635f9","95c2a5",24)
	c.draw_style_box(style,Rect2(0,0,650,406))
	if step in [0,3,4,5]:
		c.draw_rect(Rect2(115,219,420,14),Color("96544b"))
		c.draw_rect(Rect2(220,219,210,14),Color("81c986"))
		c.draw_circle(Vector2(115+420*value,226),11,Color("fff3c4"))
	elif step in [1,2] and not spin:
		var y=263. if step==2 else 211.+12.*sin(clock*6.)
		c.draw_line(Vector2(325,y-23),Vector2(325,y+23),Color("ff9166"),7.)
		c.draw_circle(Vector2(325,y),10,Color("fff1b7"))
		c.draw_line(mid-Vector2(154,0),mid+Vector2(154,0),Color("62cdda"),3.)
	else:
		var p=mid+Vector2(30*sin(clock*5.),0)
		c.draw_colored_polygon(PackedVector2Array([p+Vector2(-20,0),p+Vector2(-58,-18),p+Vector2(-58,18)]),Color("efae58"))
		c.draw_set_transform(p,0,Vector2(1.7,1))
		c.draw_circle(Vector2.ZERO,22,Color("ffda78"))
		c.draw_set_transform(Vector2.ZERO)
		c.draw_circle(p+Vector2(20,-5),4,Color("213d39"))
		if step==6: c.draw_circle(mid+aim,15,Color.WHITE,false,3.)
