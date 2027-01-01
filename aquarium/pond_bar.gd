extends Control

# Original 24-unit line icons, rendered once at high DPI.
const ART={
 "menu":"M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z",
 "close":"M5 5l14 14M5 19L19 5",
 "tank":"M2 5h20M3 5v14h18V5M3 10q4-3 9 0t9 0M8 19l-2-5m2 5 2-4m6 0h.5",
 "fish":"M2 12Q10 2 18 11l4-4v10l-4-4Q10 22 2 12ZM7.2 11h.45M9 7l4-4 2 5",
 "fry":"M4 15Q10 7 16 14l4-3v8l-4-3Q10 23 4 15ZM9 14h.3M5 6a2 2 0 1 0 4 0 2 2 0 1 0-4 0M14 3h.4",
 "health":"M12 2l8 3v6q0 7-8 11-8-4-8-11V5zM9 11h6m-3-3v6",
 "bag":"M4 7h16l1 14H3zM8 10V6a4 4 0 0 1 8 0v4",
 "box":"M3 7l9-4 9 4v10l-9 4-9-4zM3 7l9 4 9-4m-9 4v10M8 5l9 4v4",
 "feed":"M4 12l-2-2 8-8 2 2zM5 11l7-7 6 6-7 7zM16 17h.4M21 15h.4M19 21h.4",
 "water":"M12 2C9 7 5 10 5 14a7 7 0 0 0 14 0c0-4-4-7-7-12ZM9 14q0 3 3 3",
 "plant":"M12 21C3 21 2 14 2 10q10 0 10 11ZM12 21C8 11 11 4 22 3q0 11-10 15m0 0 5-8",
 "trim":"M5 15a3 3 0 1 0 0 6 3 3 0 0 0 0-6M17 15a3 3 0 1 0 0 6 3 3 0 0 0 0-6M7 16L19 3M15 16L3 3",
 "mail":"M2 5h20v14H2zM3 6l9 8 9-8",
 "heart":"M12 21L4 13C-2 6 7 0 12 7c5-7 14-1 8 6z",
 "book":"M12 6Q8 3 2 5v14q6-2 10 1 4-3 10-1V5q-6-2-10 1v14",
 "home":"M2 11l10-9 10 9M5 9v12h14V9M10 21v-8h4v8",
 "camera":"M2 8h5l2-4h6l2 4h5v12H2zM8 14a4 4 0 1 0 8 0 4 4 0 1 0-8 0",
 "map":"M2 6l7-3 6 3 7-3v15l-7 3-6-3-7 3zM9 3v15M15 6v15",
 "net":"M3 8a6 6 0 1 0 12 0A6 6 0 1 0 3 8m10 5 8 8M5 9l5-5m-2 8 5-5",
 "eye":"M2 12q10-15 20 0-10 15-20 0ZM9 12a3 3 0 1 0 6 0 3 3 0 1 0-6 0",
 "gear":"M12 5a7 7 0 1 0 .01 0M12 2v3m0 14v3M2 12h3m14 0h3M5 5l2 2m10 10 2 2M5 19l2-2M17 7l2-2M12 9a3 3 0 1 0 .01 0",
 "yard":"M12 21V10M5 13a4 4 0 0 1 2-7 5 5 0 0 1 10 0 4 4 0 0 1-2 8H8zM3 21h18",
 "drape":"M2 3h20M4 4v17h5L6 14Q11 10 11 4M20 4v17h-5l3-7q-5-4-5-10M4 14h3m10 0h3",
 "vista":"M2 4h20v16H2zM3 17l6-7 5 6 3-4 4 5M17 8a1.5 1.5 0 1 0 .01 0",
 "steps":"M2 20h5v-5h5v-5h5V5h5M3 12l9-9M6 3h6v6",
 "window":"M3 3h18v17H3zM12 3v17M3 14h18M7 10l2-3m7 3 2-3",
 "sofa":"M5 12V6q0-3 3-3h8q3 0 3 3v6M7 14h10v-2a2.5 2.5 0 0 1 5 0v6H2v-6a2.5 2.5 0 0 1 5 0zM5 18v3m14-3v3",
 "brush":"M4 3h16v8H4zM7 3v4m10-4v4M4 11v3h6v6a2 2 0 0 0 4 0v-6h6v-3",
 "light":"M9 17c0-4-4-4-4-8a7 7 0 1 1 14 0c0 4-4 4-4 8H9zm1 4h4m-2-5v-5",
 "power":"M14 2L4 14h7l-1 8 10-12h-7z",
 "back":"M10 5l-7 7 7 7M3 12h18",
 "expand":"M9 3H3v6m12-6h6v6M3 15v6h6m6 0h6v-6M8 12h8m-4-4v8",
 "orbit":"M4 7V3M4 7h4M4 7a9 9 0 1 1-1 8M12 8a4 4 0 1 0 .01 0",
 "tasks":"M8 5H4v16h16V5h-4M8 3h8v4H8zM8 13l3 3 5-6",
 "hide":"M2 7l10 10 10-10M7 5l5 5 5-5",
 "show":"M2 17L12 7l10 10M7 19l5-5 5 5",
 "device":"M3 6h8m4 0h6M3 17h3m5 0h10M11 3h4v6h-4zM6 14h5v6H6z",
 "coin":"M12 3a9 9 0 1 0 .01 0M12 8l4 4-4 4-4-4z"
}
static var textures={}
static func glyph(id):
	if not textures.has(id):
		var img=Image.new()
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24"><path d="%s" stroke="white" fill="none" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>'%ART[id]
		img.load_svg_from_string(svg)
		img.generate_mipmaps()
		textures[id]=ImageTexture.create_from_image(img)
	return textures[id]

static func surface(fill,r=15,edge="ffffff00",shadow=0):
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color(fill)
	skin.set_corner_radius_all(r)
	skin.set_border_width_all(1)
	skin.border_color=Color(edge)
	skin.shadow_color=Color("04151445")
	skin.shadow_size=shadow
	skin.shadow_offset=Vector2(0,3)
	return skin

static func icon(parent,key,title,cb,pos,wide=42.,high=42.,captioned=false,accent=false):
	var b=Button.new()
	parent.add_child(b)
	b.size=Vector2(wide,high)
	b.position=pos
	b.tooltip_text=title
	b.accessibility_name=title
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(cb)
	var tex=TextureRect.new()
	b.add_child(tex)
	tex.texture=glyph(key)
	tex.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	tex.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var w=25 if captioned else 23
	tex.size=Vector2.ONE*w
	tex.position=Vector2(roundf((wide-w)*.5),9 if captioned else roundf((high-w)*.5))
	tex.modulate=Color("113935" if accent else ("a7efd5" if captioned else "f5fff7"))
	b.add_theme_stylebox_override("normal",surface("a1edd4f0" if accent else ("d7fff51d" if captioned else "113c39cc" if wide<=42 else "00000000"),13 if captioned else 21,"96d0ba99" if wide<=42 else "ffffff00"))
	b.add_theme_stylebox_override("hover",surface("dbffd7ea" if accent else "1a7268f5",13 if captioned else 21,"beffebde",3))
	b.add_theme_stylebox_override("pressed",surface("8bd0b1" if accent else "357a68e0",13 if captioned else 21))
	if captioned:
		var l=words(b,title,0,34,wide,26,13,"f6f6df")
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	return b

static func words(parent,value,x,y,w,h,px,tint):
	var lab=Label.new()
	parent.add_child(lab)
	lab.text=value
	lab.position=Vector2(x,y)
	lab.size=Vector2(w,h)
	lab.clip_text=true
	lab.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	lab.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lab.add_theme_color_override("font_color",Color(tint))
	lab.add_theme_font_size_override("font_size",px)
	return lab

var shop
var room
var bar=Panel.new()
var badge=Panel.new()
var menu=Panel.new()
var shield=Control.new()
var stash=Control.new()
var closed=false
var heading
var detail
var hint
var summary
var tab
var toggle_button
var ticker=0.
var tween:Tween
var sources={}
var marks=[]
var context=-1
var cells=Control.new()

func prepare(owner_shop):
	shop=owner_shop
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(stash)
	stash.hide()
	for p in [badge,bar,menu]:
		add_child(p)
		p.add_theme_stylebox_override("panel",StyleBoxEmpty.new() if p==bar else surface("103332ad" if p==badge else "0a2c2bd8",23,"c2ffe360",4))
	badge.position=Vector2(18,15)
	badge.size=Vector2(305 if room else 354,46)
	heading=words(badge,"",45,0,badge.size.x-55,46,15,"fff9df")
	heading.add_theme_constant_override("outline_size",3)
	heading.add_theme_color_override("font_outline_color",Color("0c242596"))
	hint=words(self,"",21,65,530,22,13,"ffffff")
	hint.add_theme_constant_override("outline_size",4)
	hint.add_theme_color_override("font_outline_color",Color("0d2c29c7"))
	summary=words(menu,"",25,17,280,35,23,"f8ffe7")
	detail=words(menu,"",25,53,336,24,14,"aee4d4")
	menu.draw.connect(draw_current)
	icon(menu,"close","关闭",dismiss,Vector2(335,16),37,37)
	menu.add_child(cells)
	menu.hide()
	add_child(shield)
	shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shield.mouse_filter=Control.MOUSE_FILTER_STOP
	shield.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			dismiss()
			shield.accept_event())
	shield.hide()
	menu.move_to_front()
	resized.connect(place)

func draw_current():
	# Small shoal above the ripple divider.
	for mark in [Vector3(216,31,12),Vector3(246,20,8),Vector3(266,39,6)]:
		var c=Vector2(mark.x,mark.y)
		var s=mark.z
		var pigment=Color("ffd095" if s>9 else "86cbb9")
		var body=PackedVector2Array()
		for j in 24:
			var a=j*TAU/24.
			body.append(c+Vector2(s*cos(a),s*sin(a)*.53).rotated(.16))
		menu.draw_colored_polygon(body,pigment)
		menu.draw_colored_polygon(PackedVector2Array([c+s*Vector2(.7,.1),c+s*Vector2(1.48,-.32),c+s*Vector2(1.32,.73)]),pigment)
		menu.draw_circle(c-Vector2(.55,.14)*s,s*.115,Color("103431"))
	for i in 3:
		var points=PackedVector2Array()
		for j in 87:
			points.append(Vector2(20.+j*4.,86.+i*2.3+3.*sin(j*.104+.4*i)))
		menu.draw_polyline(points,Color("76dbbc").lerp(Color.TRANSPARENT,.55+.12*i),1.,true)

func retire(widgets):
	for w in widgets:
		if w: w.reparent(stash,false)

func place():
	var available=maxf(1.,size.x-badge.size.x-50.)
	bar.scale=Vector2.ONE*minf(1.,available/maxf(1.,bar.size.x))
	bar.position=Vector2(size.x-bar.size.x*bar.scale.x-18,15)
	menu.scale=Vector2.ONE*minf(1.,maxf(1.,size.y-32.)/maxf(1.,menu.size.y))
	menu.position=Vector2(size.x-menu.size.x*menu.scale.x-18,15)

func dismiss():
	reset_exit()
	bar.show()
	if tween: tween.kill()
	menu.hide()
	shield.hide()

func expand():
	if menu.visible:
		dismiss()
		return
	if closed: fold()
	refresh_status()
	shield.show()
	bar.hide()
	menu.show()
	place()
	menu.modulate.a=0.
	var to=menu.position.x
	menu.position.x+=36
	tween=create_tween().set_parallel()
	tween.tween_property(menu,"position:x",to,.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(menu,"modulate:a",1.,.12)

func fold():
	closed=not closed
	dismiss()
	refresh_status()
	update_fold()

func update_fold():
	for b in bar.get_children(): b.visible=not closed
	badge.visible=not closed
	hint.visible=not closed
	toggle_button.show()
	toggle_button.get_child(0).texture=glyph("show" if closed else "hide")
	toggle_button.tooltip_text="展开工具栏" if closed else "收起工具栏"
	toggle_button.position.x=5 if closed else bar.get_meta("fold_x")
	bar.size=Vector2(48 if closed else toggle_button.position.x+45,46)
	place()

func invoke(cb):
	dismiss()
	if cb is BaseButton:
		if cb.visible and not cb.disabled: cb.pressed.emit()
	else: cb.call()

# Widen actions in place so the shortcut indices and their callbacks stay stable.
func caption_actions(titles):
	var x=5
	for i in bar.get_child_count():
		var b=bar.get_child(i)
		b.position.x=x
		if titles.has(i):
			var w=clampi(44+16*titles[i].length(),86,144)
			b.size.x=w
			b.add_theme_stylebox_override("normal",surface("175750ef",19,"99dfc5bf",2))
			var title=words(b,titles[i],34,0,w-41,40,15,"fff9e3")
			title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			x+=w+6
		else: x+=42
	bar.set_meta("fold_x",toggle_button.position.x)
	update_fold()

var exit_button
var alert_button
var confirm_until=0

func request_exit():
	var now=Time.get_ticks_msec()
	if confirm_until<=now:
		confirm_until=now+5000
		exit_button.text="再点一次确认保存并退出"
		var token=confirm_until
		get_tree().create_timer(5.).timeout.connect(func():
			if token==confirm_until: reset_exit())
		return
	reset_exit()
	if not shop.diary.save():
		exit_button.text="日记未能保存，请重试"
		return
	var ok=false
	if room:
		shop.state.playtime=room.sky_time.playtime
		shop.state.saved_at=shop.now()
		ok=shop.write_state(shop.state)
	else:
		ok=shop.save_game()
	if ok: get_tree().quit()
	else: exit_button.text="保存失败，游戏未退出，请重试"

func reset_exit():
	confirm_until=0
	if is_instance_valid(exit_button): exit_button.text="保存进度并退出游戏"

func rebuild(groups,quick,left):
	for container in [bar,cells]:
		for n in container.get_children():
			container.remove_child(n)
			n.queue_free()
	if tab:
		badge.remove_child(tab)
		tab.queue_free()
	tab=icon(badge,"tank",left[0],invoke.bind(left[1]),Vector2(1,2),badge.size.x-2,42)
	tab.get_child(0).position.x=14
	tab.move_to_front()
	var pos=5
	marks.clear()
	sources.clear()
	for item in quick:
		var b=icon(bar,item[0],item[1],invoke.bind(item[2]),Vector2(pos,3),40,40)
		if item[2] is BaseButton: sources[b]=item[2]
		if item[0] in ["mail","tasks","water"] and item[1]!="批量管理": marks.append([item[0],b])
		pos+=42
	icon(bar,"menu","全部功能",expand,Vector2(pos,4),39,38,false,true)
	toggle_button=icon(bar,"hide","收起工具栏",fold,Vector2(pos+42,3),39,40)
	bar.set_meta("fold_x",pos+42)
	update_fold()
	var y=97
	for group in groups:
		words(cells,group[0],24,y,330,23,13,"91cab9")
		y+=28
		for i in range(1,group.size()):
			var item=group[i]
			var p=Vector2(19+89*((i-1)%4),y+68*floori((i-1)/4.))
			var b=icon(cells,item[0],item[1],invoke.bind(item[2]),p,84,63,true)
			if item[2] is BaseButton: sources[b]=item[2]
			if room and item[0]=="fish" and item[1]=="%d cm"%shop.gear.LENGTH[room.focus]:
				b.add_theme_stylebox_override("normal",surface("296056",12,"a1e1bd"))
			if item[0] in ["mail","tasks","water"] and item[1]!="批量管理": marks.append([item[0],b])
		y+=68*ceili((group.size()-1)/4.)+6
	alert_button=shop.btn(shop.put(cells,Button.new(),20,y+4,137,44),"养鱼消息",func():
		dismiss()
		if room: room.nav.go("alerts")
		else: shop.alerts.open_log())
	alert_button.focus_mode=Control.FOCUS_NONE
	exit_button=shop.btn(shop.put(cells,Button.new(),165,y+4,204,44),"保存进度并退出游戏",request_exit,true)
	exit_button.focus_mode=Control.FOCUS_NONE
	reset_exit()
	menu.size=Vector2(389,y+62)
	place()
	refresh_status()

func refresh_status():
	if is_instance_valid(alert_button):
		var count=int(shop.state.care_unread)
		alert_button.text="养鱼消息"+(" · %d"%count if count else "")
	for b in sources:
		if sources[b]==shop.upgrade_pool:
			b.tooltip_text=shop.upgrade_pool.text
			if b.get_child_count()>1 and shop.nursery:
				b.get_child(1).text="扩容 %d 金"%shop.family.expansion_price() if shop.family.expansion_price()>0 else "已满级"
		var disabled=sources[b].disabled or not sources[b].visible
		if b.disabled!=disabled:
			b.disabled=disabled
			b.modulate.a=.38 if disabled else 1.
			if disabled: b.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	for pair in marks:
		var key=pair[0]
		var btn=pair[1]
		if key=="water":
			btn.tooltip_text=shop.action.text
			if btn.get_child_count()>1: btn.get_child(1).text=shop.action.text
			continue
		var hot=shop.guide.button.visible if key=="tasks" else shop.journal.gift_count()>0
		if hot and btn.get_child_count()<(3 if btn.size.y>45 else 2):
			var dot=Panel.new()
			btn.add_child(dot)
			dot.size=Vector2(8,8)
			dot.position=Vector2(btn.size.x*.65,7)
			dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
			dot.add_theme_stylebox_override("panel",surface("ffc661",4))
		if btn.get_child_count()>=(3 if btn.size.y>45 else 2): btn.get_child(-1).visible=hot
	var s=shop.state
	if room:
		var n=shop.state.order.find(room.focus)+1
		heading.text="#%d   %s cm    ·    "%[n,shop.gear.SIZE[room.focus]]+tr("环绕" if room.orbit else "行走")
		hint.text=room.error if room.error else ("Tab 释放光标    ·    按住 Alt 临时操作" if room.following else ("右键环绕    ·    滚轮缩放" if room.orbit else "右键转向    ·    Tab 锁定视角"))
		tab.tooltip_text=room.label.text
		summary.text="水族之家"
		detail.text=room.climate.tab.text+"    ·    "+room.meter.tab.text.get_slice("·",1)
	else:
		var c=shop.day_clock
		var count="%d / %d"%[shop.previews.size(),shop.CAP]
		heading.text="#%d  %d cm ▾    Lv.%d   %d 金    %02d:%02d"%[s.order.find(int(s.tier))+1,shop.gear.LENGTH[int(s.tier)],shop.level(),s.coins,c.hour,c.minute]
		hint.text=c.status if not shop.viewing else ""
		tab.tooltip_text=tr("切换鱼缸")+"  ·  "+count
		summary.text="草缸手册"
		detail.text="Lv.%d    %d / 50 XP     ·     %d 金币     ·    主缸 %s"%[shop.level(),int(s.xp)%50,s.coins,count]
		if shop.viewing:
			detail.text=shop.hud.text
			heading.text=shop.hud.text
			tab.tooltip_text="回主缸"

func _input(e):
	if not is_visible_in_tree() or not menu.visible: return
	if e.is_action_pressed("ui_cancel") or (e is InputEventKey and e.pressed and e.keycode==KEY_TAB):
		dismiss()
		get_viewport().set_input_as_handled()
