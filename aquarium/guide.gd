extends Node
const STEPS=[
	["开缸","点击主缸顶部的水滴「注入清水」。",30,10],
	["安装设备","商店 → 设备，安装循环过滤器。",60,15],
	["养水","让过滤器在水中运行 60 秒。\n游戏加速计时，现实养水需要更久。",30,15],
	["挑选亲鱼","常规商店里各买一尾公鱼和母鱼。\n不同品系的孔雀鱼也可以配对。",50,20],
	["完成检疫","在检疫池等待公母鱼各完成 5 分钟检疫。",25,15],
	["移入主缸","在检疫池点击「移入主缸」，放入一公一母。",30,20],
	["迎接鱼苗","留在主缸，点四格菜单 → 繁殖看孕期。\n新生小鱼会自动进入育苗区。",80,30]]
var shop
var xp=ProgressBar.new()
var amount=Label.new()
var button=Button.new()
var panel=Panel.new()
var title=Label.new()
var detail=Label.new()
var claim=Button.new()
var opened=true
var hover=Control.new()

func _ready():
	shop=get_parent()
	var s=shop.state
	s.merge({"step":0,"cycled":0,"born":not s.fry.is_empty(),"done":[]})
	shop.put(shop.hud,hover,0,0,78,57)
	hover.mouse_default_cursor_shape=Control.CURSOR_HELP
	shop.put(shop.hud,xp,133,17,104,23)
	xp.show_percentage=false
	xp.max_value=50
	xp.add_theme_stylebox_override("background",shop.style("112f2c","50806b",8))
	xp.add_theme_stylebox_override("fill",shop.style("548642","aade87",8))
	shop.caption(shop.put(xp,amount,0,0,104,23),"",14,"fffbe4")
	shop.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	button.offset_left=22
	button.offset_right=270
	button.offset_top=-78
	button.offset_bottom=-27
	shop.btn(button,"新手任务",toggle)
	shop.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left=22
	panel.offset_right=354
	panel.offset_top=-272
	panel.offset_bottom=-88
	panel.add_theme_stylebox_override("panel",shop.style("fff6df","d9bc89",18))
	shop.caption(shop.put(panel,title,8,10,316,30),"",19)
	shop.caption(shop.put(panel,detail,6,43,320,71),"",15)
	shop.btn(shop.put(panel,claim,17,121,298,48),"",collect,true)
	opened=s.step==0
	update()

func toggle():
	opened=not opened
	update()

func update():
	var s=shop.state
	xp.visible=not shop.viewing
	hover.visible=not shop.viewing and not shop.garden.editing
	xp.value=int(s.xp)%50
	amount.text="%d / 50"%int(xp.value)
	var masks=[0,0,0]
	for e in s.owned:
		var flag=2 if e.female else 1
		masks[0]|=flag
		if e.inside or e.until<=shop.now(): masks[1]|=flag
		if e.inside: masks[2]|=flag
	var checks=[s.wet,s.devices[0],s.cycled>=60,masks[0]==3,masks[1]==3,masks[2]==3,s.born]
	for j in checks.size():
		if checks[j] and not j in s.done: s.done.append(j)
	var i=int(s.step)
	button.visible=i<STEPS.size() and shop.page<0 and hover.visible and shop.elapsed<0
	panel.visible=button.visible and opened
	if i>=STEPS.size(): return
	var task=STEPS[i]
	var earned=i in s.done
	button.text=("收起" if opened else "新手任务")+"  %d/7  ·  "%(i+1)+("可领取" if earned else task[0])
	title.text=task[0]+("   %d / 60 秒"%int(s.cycled) if i==2 else "")
	detail.text=task[1]
	claim.text=("领取" if earned else "奖励")+"   %d 金币   +%d 经验"%[task[2],task[3]]
	claim.disabled=not earned

func collect():
	var s=shop.state
	var i=int(s.step)
	if i>=STEPS.size() or not i in s.done: return
	var old=s.duplicate(true)
	s.coins+=STEPS[i][2]
	s.xp+=STEPS[i][3]
	s.step+=1
	if not shop.save_game():
		shop.state=old
		detail.text="保存失败，请重新领取。"
		return
	shop.refresh()
