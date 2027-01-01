extends CanvasLayer

var shop
var shade=ColorRect.new()
var entry=Button.new()
var selector=OptionButton.new()
var breed=OptionButton.new()
var scope=OptionButton.new()
var nickname=LineEdit.new()
var history=RichTextLabel.new()
var paper=Panel.new()
var note=TextEdit.new()
var photo=TextureRect.new()
var status=Label.new()
var heading=Label.new()
var picker=Panel.new()
var portrait
var key="tank"
var index=0
var picture=""
var dirty=false
var delay=0.
var album=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("草缸相册")
var scraps="user://scraps"
var flip:Tween

func panel(parent,x,y,w,h,c,b):
	var p=shop.put(parent,Panel.new(),x,y,w,h)
	p.add_theme_stylebox_override("panel",shop.style(c,b,12))
	return p

func button(parent,x,y,w,text,cb):
	return shop.btn(shop.put(parent,Button.new(),x,y,w,40),text,cb)

func _ready():
	shop=get_parent()
	layer=shop.layer+4
	shop.state.merge({"journals":{}})
	shop.btn(shop.put(shop,entry,566,90,132,46),"水族日记",open)
	shop.put(self,shade,0,0,1152,648)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color=Color("0b201ecd")
	shade.hide()
	var cover=panel(shade,0,0,998,584,"885138","ce9861")
	cover.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	var left=panel(cover,13,12,484,558,"fcf3db","dec597")
	panel(cover,500,12,484,558,"e2cba4","dec597")
	shop.put(cover,paper,500,12,484,558)
	paper.add_theme_stylebox_override("panel",shop.style("fff9e9","dec597"))
	shop.put(left,breed,25,15,211,38)
	shop.put(left,scope,246,15,211,38)
	breed.add_item("全部品种")
	for fish in shop.STOCK: breed.add_item(fish[0])
	for text in ["全部小鱼","仅在养（含育苗）","仅主缸"]: scope.add_item(text)
	for menu in [breed,scope]:
		shop.paint(menu,false)
		menu.item_selected.connect(filter_changed)
	shop.put(left,selector,25,61,432,44)
	shop.paint(selector,false)
	selector.item_selected.connect(switch)
	shop.put(left,nickname,26,118,245,42)
	for mode in ["normal","focus"]: nickname.add_theme_stylebox_override(mode,shop.style("fff9ea","d7b989"))
	for mode in ["font_color","font_placeholder_color","caret_color"]: nickname.add_theme_color_override(mode,Color("436551"))
	nickname.max_length=8
	nickname.placeholder_text="给小鱼起个名字"
	nickname.text_changed.connect(func(_v): changed())
	shop.put(left,history,30,148,424,347)
	history.add_theme_color_override("default_color",Color("435741"))
	history.add_theme_constant_override("line_separation",6)
	shop.put(left,status,10,504,160,38)
	button(left,170,501,122,"钓获纪录",records)
	button(left,300,501,155,"保存并合上",close)
	for j in 8:
		var ring=panel(cover,474,55+j*66,49,12,"ebbc75","916040")
		ring.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shop.put(paper,heading,12,10,460,42)
	panel(paper,42,59,400,218,"e4ebde","efe1c3")
	shop.caption(shop.put(paper,Label.new(),50,126,384,60),"从草缸相册挑一张照片",17,"708570")
	shop.put(paper,photo,49,65,386,206)
	photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var tape=panel(paper,191,50,103,19,"efb681","efb681")
	tape.rotation=-.04
	tape.modulate.a=.8
	button(paper,44,285,190,"贴照片",gallery)
	button(paper,248,285,190,"揭下照片",attach.bind(""))
	shop.put(paper,note,30,336,424,150)
	note.placeholder_text="今天，水草间发生了什么？"
	note.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	note.add_theme_color_override("font_color",Color("394d45"))
	note.add_theme_color_override("font_placeholder_color",Color("917557"))
	note.add_theme_color_override("caret_color",Color("366950"))
	for style in ["normal","focus"]: note.add_theme_stylebox_override(style,shop.style("fff5de","e7d5b1"))
	note.text_changed.connect(changed)
	button(paper,30,501,122,"上一页",turn.bind(-1))
	button(paper,180,501,122,"下一页",turn.bind(1))
	button(paper,330,501,122,"添一页",turn.bind(0))
	shop.put(cover,picker,90,37,818,510)
	picker.add_theme_stylebox_override("panel",shop.style("fff7db","987353"))
	picker.hide()

func _process(dt):
	entry.visible=shop.journal.inbox.visible and not shade.visible
	if dirty and shade.visible:
		delay-=dt
		if delay<=0: save()

func _input(event):
	if shade.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(full_photo): full_photo.free()
		elif is_instance_valid(ledger): ledger.free()
		elif picker.visible: clear_picker()
		else: close()

func stamp(t):
	return Time.get_datetime_string_from_unix_time(int(t)+Time.get_time_zone_from_system().bias*60,true).left(16)

func pages():
	return shop.state.journals.get(key,[])

func changed():
	dirty=true
	delay=1.2
	shop.caption(status,"正在书写…",16)

func save():
	if not dirty: return true
	if key!="tank" and shop.state.book[key].get("sold",false):
		dirty=false
		return true
	var s=shop.state
	var old=s.duplicate(true)
	if key!="tank":
		var n=nickname.text.strip_edges()
		var a=s.book[key]
		if n=="": a.erase("nickname")
		else: a.nickname=n
	s.journals.merge({key:[]})
	var list=pages()
	if index==list.size(): list.append({"date":stamp(shop.now())})
	list[index].text=note.text
	list[index].photo=picture
	if not shop.family.persist(old):
		delay=4.
		shop.caption(status,"保存失败，请重试",16,"b6422b")
		return false
	dirty=false
	if key!="tank": directory()
	shop.caption(status,"已保存",16)
	return true

func close():
	if not save(): return
	shade.hide()
	photo.texture=null
	clear_picker()

func title(id):
	return shop.family.label(id)+("   ·   "+shop.STOCK[int(shop.state.book[id].id)][0] if shop.state.book[id].has("nickname") else "")

func sort_key(id):
	var s=shop.state
	var n=s.book[id].get("nickname","").strip_edges().to_upper()
	if n!="":
		var letters=""
		for c in n:
			var offset=c.unicode_at(0)-0x4e00
			letters+=preload("res://initials.gd").LETTERS[offset] if offset>=0 and offset<20992 else c
		return "0"+letters+" "+n
	for p in s.journals.get(id,[]):
		if p.get("text","").strip_edges()!="" or p.get("photo","")!="": return "1"
	return "2"

func directory():
	selector.clear()
	var current={}
	for e in shop.state.owned:
		if scope.selected!=2 or (e.inside and not e.uid in shop.state.suite): current[e.uid]=true
	if scope.selected!=2:
		for e in shop.state.fry+shop.state.batch_fish+shop.state.get("holding",[])+shop.state.outdoor+shop.state.lotus_pool+shop.state.river.owned: current[e.uid]=true
		for tank in shop.state.racks.values():
			for e in tank.owned+tank.get("fry",[]): current[e.uid]=true
	var ranks={}
	for id in shop.state.book:
		if shop.state.book[id].get("sold",false): continue
		if scope.selected>0 and not current.has(id): continue
		if breed.selected>0 and int(shop.state.book[id].id)!=breed.selected-1: continue
		ranks[id]=sort_key(id)
	var order=ranks.keys()
	order.sort_custom(func(a,b):return int(a)<int(b) if ranks[a]==ranks[b] else ranks[a]<ranks[b])
	selector.add_item("全缸手账   /   匹配 %d 条鱼"%order.size())
	selector.set_item_metadata(0,"tank")
	for id in order:
		selector.add_item(title(id))
		selector.set_item_metadata(selector.item_count-1,id)
	selector.select(order.find(key)+1)

func open():
	shade.show()
	directory()
	switch(0)

func filter_changed(_i):
	if not save(): return
	directory()
	switch(1 if selector.item_count>1 else 0)

func switch(i):
	var next=selector.get_item_metadata(i)
	if not save():
		directory()
		return
	key=next
	for j in selector.item_count:
		if selector.get_item_metadata(j)==key: selector.select(j)
	index=maxi(0,pages().size()-1)
	nickname.visible=key!="tank"
	if portrait: portrait.queue_free()
	var s=shop.state
	for e in s.fry: shop.family.growth(e)
	var lines=[]
	history.position.y=185 if nickname.visible else 120
	history.size.y=495-history.position.y
	if key=="tank":
		lines=["缸边小记     /     "+stamp(shop.now()).left(10),"","主缸 %d 条    检疫 %d 条    育苗 %d 条"%[shop.previews.size(),shop.quarantine_count(),s.fry.size()],"","上方可按品种和在养状态筛选。","起名的鱼按首字母排在前面，接着是写过","随笔或贴过照片的小鱼。","这本全缸手账留给你，记下第一次造景、","鱼群的变化，还有那些想留住的瞬间。","","用相机拍照，再点右页的「贴照片」。","换页或合上时会自动保存。"]
	else:
		var a=s.book[key]
		nickname.text=a.get("nickname","")
		portrait=preload("res://portrait.gd").new()
		portrait.palette=shop.family.palette(a)
		portrait.female=a.female
		shop.put(nickname.get_parent(),portrait,277,105,175,76)
		lines=["第 %d 代    ·    %s    ·    %s    ·    %s"%[a.gen,a.origin,a.get("fin",""),a.get("nature","")],preload("res://measure.gd").label(a),"成长足迹"]
		if int(a.id)==28: lines.append("商品名 · 红尾金线灯")
		if a.has("first_seen"): lines.append("初遇  "+a.first_seen)
		if a.has("arrived"): lines.append(stamp(a.arrived)+"   来到家里")
		if not a.has("born_at"): lines.append("出生时间未知")
		if not a.has("adult_at") and s.owned.any(func(e):return e.uid==key): lines.append("已成年   ·   成年日期未知")
		for item in [["born_at","出生"],["sub_at","长成亚成鱼"],["adult_at","成年"]]:
			if a.has(item[0]) and a[item[0]]<=shop.now(): lines.append(stamp(a[item[0]])+"   "+item[1])
		if a.dad!="": lines.append("双亲    "+shop.family.label(a.dad)+" × "+shop.family.label(a.mom))
		lines.append("\n常一起玩的伙伴   /   追逐次数")
		var counts=a.get("playmates",{})
		var ids=counts.keys()
		ids.sort_custom(func(x,y): return counts[x]>counts[y])
		for id in ids.slice(0,5): lines.append(shop.family.label(id)+"    %d 次"%counts[id])
		if not ids: lines.append("暂无记录")
		lines.append("\n配对与后代")
		for pair in a.get("pairings",[]): lines.append(stamp(pair[0])+"   与 "+shop.family.label(pair[1])+" 配对")
		for id in s.book:
			var child=s.book[id]
			if key in [child.dad,child.mom]:
				lines.append("与 "+shop.family.label(child.dad if key==child.mom else child.mom)+" 的孩子    "+shop.family.label(id))
		if lines.back()=="\n配对与后代": lines.append("暂无记录")
	history.text="\n".join(lines)
	history.scroll_to_line(0)
	render()

func render():
	var p=pages()[index] if index<pages().size() else {}
	note.text=p.get("text","")
	note.clear_undo_history()
	picture=p.get("photo","")
	photo.texture=texture(picture,850)
	shop.caption(heading,"第 %d / %d 页      ·      %s"%[index+1,maxi(index+1,pages().size()),p.get("date",stamp(shop.now()))],18,"825839")
	shop.caption(status,"照片文件缺失" if picture!="" and not photo.texture else "水族日记   ·   随笔",16)
	dirty=false

func turn(direction):
	if not save(): return
	var dest=pages().size() if direction==0 else index+direction
	if dest<0 or dest>pages().size() or dest==index or (direction==1 and dest==pages().size()):
		shop.caption(status,"已是第一页" if direction<0 else "已到末页，写下内容可添页",16)
		return
	index=dest
	render()
	if flip: flip.kill()
	paper.scale.x=.06
	flip=create_tween()
	flip.tween_property(paper,"scale:x",1.,.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func texture(path,width):
	if path=="" or not FileAccess.file_exists(path): return null
	var img=Image.load_from_file(path)
	if not img or img.is_empty(): return null
	if img.get_width()>width: img.resize(width,maxi(1,roundi(float(width)*img.get_height()/img.get_width())))
	return ImageTexture.create_from_image(img)

func clear_picker():
	picker.hide()
	for n in picker.get_children(): n.queue_free()

func gallery(offset=0):
	clear_picker()
	picker.show()
	var files=[]
	if DirAccess.dir_exists_absolute(album):
		for file in DirAccess.get_files_at(album):
			if file.get_extension().to_lower() in ["png","jpg","jpeg"]: files.append(file)
	files.reverse()
	shop.caption(shop.put(picker,Label.new(),25,14,768,52),"草缸相册   /   %d 张"%files.size() if files else "相册还空着，先用游戏里的相机拍一张吧")
	for j in mini(6,files.size()-offset):
		var path=album.path_join(files[offset+j])
		var b=button(picker,23+(j%3)*260,76+floori(j/3.)*177,250,"",attach.bind(path))
		b.size.y=165
		b.expand_icon=true
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.icon=texture(path,300)
		b.tooltip_text=files[offset+j]
	if offset>0: button(picker,30,447,145,"上一组",gallery.bind(offset-6))
	if files.size()>offset+6: button(picker,640,447,145,"下一组",gallery.bind(offset+6))
	button(picker,335,447,145,"返回",clear_picker)

func attach(path):
	clear_picker()
	if path!="":
		var dest=ProjectSettings.globalize_path(scraps)
		var copy=dest.path_join(FileAccess.get_sha256(path)+"."+path.get_extension())
		if not FileAccess.file_exists(copy):
			if DirAccess.make_dir_recursive_absolute(dest)!=OK or DirAccess.copy_absolute(path,copy)!=OK:
				shop.caption(status,"照片复制失败",16)
				return
		path=scraps.path_join(copy.get_file())
	picture=path
	photo.texture=texture(path,850)
	changed()
	save()

var ledger
func records():
	if not save(): return
	ledger=panel(shade,0,0,1000,586,"fff7df","c39760")
	ledger.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	shop.caption(shop.put(ledger,Label.new(),22,20,228,50),"寻鱼之旅   /   钓获纪录",20)
	button(ledger,841,25,130,"返回日记",ledger.queue_free)
	var menu=shop.put(ledger,OptionButton.new(),337,24,326,44)
	shop.paint(menu,false)
	for id in shop.state.records:
		menu.add_item(shop.STOCK[int(id)][0])
		menu.set_item_metadata(menu.item_count-1,id)
	if menu.item_count==0:
		menu.hide()
		shop.caption(shop.put(ledger,Label.new(),60,190,880,146),"用鱼竿钓到第一条鱼后，这里会收录双手留影。\n每个品种分别记录最长和最重的钓获。",22)
	else:
		menu.item_selected.connect(func(i): show_best(menu.get_item_metadata(i)))
		show_best(menu.get_item_metadata(0))

func show_best(id):
	for node in ledger.get_children():
		if node.has_meta("card"): node.queue_free()
	for i in 2:
		var page=shop.state.records[id][["cm","grams"][i]]
		var card=panel(ledger,24+i*482,97,470,458,"f4e6c8","dfca9c")
		card.set_meta("card",true)
		shop.caption(shop.put(card,Label.new(),8,8,454,54),["最长","最重"][i]+"   ·   "+preload("res://measure.gd").label(page),22)
		var frame=shop.put(card,TextureRect.new(),11,68,448,252)
		frame.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		frame.texture=texture(page.photo,896)
		if frame.texture:
			frame.mouse_filter=Control.MOUSE_FILTER_STOP
			frame.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
			frame.tooltip_text="点击查看大图"
			frame.gui_input.connect(func(ev):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT: enlarge(page.photo))
		else: shop.caption(shop.put(frame,Label.new(),0,0,448,252),"照片暂不可用")
		shop.caption(shop.put(card,Label.new(),6,330,458,110),page.date+"\n"+page.text,16)

var full_photo
func enlarge(path):
	full_photo=shop.put(ledger,TextureRect.new(),0,12,1000,562)
	full_photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	full_photo.texture=texture(path,1280)
	full_photo.mouse_filter=Control.MOUSE_FILTER_STOP
	button(full_photo,864,14,120,"返回",full_photo.queue_free)
