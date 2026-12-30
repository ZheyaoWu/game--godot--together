extends "res://pond_bar.gd"
var speaker=AudioStreamPlayer.new()
var sounds=[]
var lens
var photo

func setup(host,camera_lens,camera_photo):
	prepare(host)
	lens=camera_lens
	photo=camera_photo
	sounds=[swish(false),swish(true)]
	add_child(speaker)
	speaker.volume_db=-11.
	retire([shop.hud,shop.icons,shop.journal.heart,shop.journal.inbox,shop.feeding.open,shop.diary.entry,shop.room_button,shop.storage.net_button,shop.day_clock,shop.creek_button,shop.settings_button,shop.garden.open,shop.garden.care,shop.guide.button,lens.enter,photo.enter,shop.storage.quick,shop.med.walk,shop.med.overview])
	# During a water change the original control displays live progress.
	setup_page()

func fold():
	super.fold()
	speaker.stream=sounds[int(closed)]
	speaker.play()
	if closed:
		shop.tank_list.hide()
		shop.guide.opened=false
		shop.guide.update()

func setup_page():
	context=2 if shop.nursery else (1 if shop.viewing else 0)
	var settings=["gear","设置",shop.settings_button]
	var store=["bag","商店",shop.show_page.bind(0)]
	var warehouse=["box","仓库",shop.show_page.bind(2)]
	var brood=["fry","育苗区",shop.nursery_btn]
	var health=["health","检疫池",shop.switcher]
	var breed=["heart","繁殖",shop.journal.heart]
	if context:
		var home=["back","回主缸",shop.nursery_btn if shop.nursery else shop.switcher]
		var walk=["home","走进育苗室" if shop.nursery else "走进检疫室",shop.med.walk]
		var grow=["expand","扩容",shop.upgrade_pool]
		var manage=["tasks","批量管理",shop.storage.quick]
		var mode=breed if shop.nursery else ["eye","切换全景",shop.med.overview]
		var other=health if shop.nursery else brood
		rebuild([["鱼房",home,walk,manage,grow],["管理",other,mode,warehouse,store]], [home,walk,mode,manage,grow,other,warehouse,store],["回主缸",home[2]])
		return
	var tasks=["tasks","新手任务",shop.guide.button]
	var mail=["mail","生涯邮箱",shop.journal.inbox]
	var feed=["feed","喂食",shop.feeding.open]
	var care=["water",shop.action.text,shop.fill]
	var plant=["plant","水草造景",shop.garden.open]
	var hall=["home","鱼缸房间",shop.room_button]
	var trip=["map","寻鱼之旅",shop.creek_button]
	var tank=["切换鱼缸",shop.open_picker]
	var camera=["camera","水下相机",photo.enter]
	var fast=[hall,feed,care,plant,camera,trip,store,mail]
	if shop.guide.button.visible: fast.append(tasks)
	var groups=[
		["日常养护",feed,care,plant,["trim","打理水草",shop.garden.care],breed,brood,health,["net","捞鱼",shop.storage.net_button]],
		["观赏与探索",hall,trip,camera,["eye","沉浸观察",lens.enter],["tank","切换鱼缸",shop.open_picker],["book","水族日记",shop.diary.entry],tasks,mail],
		["收藏与配置",store,warehouse,["device","设备",shop.show_page.bind(3)],["plant","缸边盆栽",shop.open_sill],settings]]
	rebuild(groups,fast,tank)

func _process(dt):
	if not shop: return
	visible=shop.page<0 and shop.hud.visible and shop.icons.visible and shop.feeding.selected<0 and not shop.storage.shade.visible and not shop.walking and not shop.journal.shade.visible and not shop.diary.shade.visible and not shop.garden.shade.visible and not shop.feeding.death_layer.visible and shop.elapsed<0
	if shop.action.visible and shop.elapsed<0: shop.action.hide()
	if not visible:
		if menu.visible: dismiss()
		return
	if context!=(2 if shop.nursery else (1 if shop.viewing else 0)):
		closed=false
		dismiss()
		setup_page()
	ticker-=dt
	if ticker<=0.:
		refresh_status()
		ticker=.2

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
