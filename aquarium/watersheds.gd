extends RefCounted
# Survey keys are permanent save identifiers. Habitat waypoints and scenery
# are fictional. Never infer a population from the colour of the water.
const SITES={
	"lantau":["香港 · 大地塘河","山径清溪",62,"Rhinogobius duospilus","石桥下的碎砾滩，留心石缘的小跳。","榕影坡 溪鸟湾 青瓦埠 拱桥潭 朝雾洲 石级滩 白沙尾","d9a052","4bac97"],
	"lotus":["广东海丰 · 莲花山溪流","莲峰流岚",63,"Rhinogobius zhoui","竹林下的明暗交界，找白鳍边和红斑。","烟霞岭 石门关 苔石涧 莲峰潭 竹叶洲 雾杉坡 云脚滩","c06b48","299984"],
	"gengfang":["宜兰 · 梗枋溪","海风入溪",64,"Stiphodon atropurpureus","日光照亮的浅滩上，有蓝绿色的鱼影。","青岭 乱石坡 银砂湾 海风滩 白浪石 草丘 咸风口","368caa","57caca"],
	"biak":["苏拉威西 · 卢武克比亚克河","椰影琉璃",65,"Stiphodon semoni","椰影斑驳的砾床，沿浅水缓流寻虹彩。","泉眼 林隙湾 皂荚岸 椰风汀 蓝池 双棕坡 金沙洲","209989","28cfc2"],
	"huong":["越南中部 · 香江水系","稻谷金溪",66,"Sewellia lineolata","沿着急流找宽阔石面，俯视更容易辨认网纹。","梯田湾 茶山脚 石笋潭 金稻汀 风车洲 水牛滩 月牙湾","be8b25","729e75"],
	"sadong":["砂拉越 · 沙东河水系 Kuhas 溪","雨林星屑",67,"Gastromyzon scitulus","板根下的深色岩床，留意奶白星点和蓝尾。","绿穹 天窗潭 藤桥湾 板根滩 蕨坡 石阶潭 雨影峡","48876f","319079"],
	"morona":["秘鲁洛雷托 · 莫罗纳河","琥珀静汊",68,"Otocinclus macrospilus","弯曲的岸边有成片倒木，小精灵在背流处结伴。","沉木港 沼林渡 浮叶湾 倒木汊 沙舌洲 树根岛 金镜湖","b97542","b38b4a"]
}

static func cards(shop):
	for key in SITES:
		var d=SITES[key]
		var card=Panel.new()
		card.custom_minimum_size=Vector2(426,252)
		shop.grid.add_child(card)
		card.add_theme_stylebox_override("panel",shop.style("f1f7ee",d[6],17))
		shop.caption(shop.put(card,Label.new(),10,9,406,32),"%02d   ·   %s"%[d[2]-58,d[1]],22,d[6])
		shop.caption(shop.put(card,Label.new(),8,42,410,29),d[0],16)
		shop.caption(shop.put(card,Label.new(),6,76,414,30),shop.STOCK[d[2]][0]+"   ·   "+d[3],16,"236759")
		shop.caption(shop.put(card,Label.new(),6,106,414,75),d[4]+"\nQ 下潜 · 6 采样筒 · 右键跟稳，左键满环松开",15)
		shop.btn(shop.put(card,Button.new(),63,188,300,46),"前往"+d[1],shop.depart.bind(key),true)

static func populate(r):
	var id=SITES[r.route][2]
	var rng=RandomNumberGenerator.new()
	rng.seed=int(r.data.seed)
	# Stable slots, paired small shoals in the floodplain and separate perches in riffles.
	for station in 23:
		await r.fish_batch()
		var z0=10. if station==12 else -151.+station*13.65
		for j in (5 if id==68 else 3):
			var slot=station*5+j
			var z=z0+rng.randf_range(-1.,1.)+j*.57
			var flank=([-.45,-.17,.33][j%3] if id!=68 else -.39+.044*j)+rng.randf_range(-.053,.053)
			if station%2==0: flank=-flank
			var e=r.Logbook.specimen(r.data,slot,id)
			var f=r.add_wild(e,z,slot)
			var x=r.world.bend(z)+r.world.width(z)*flank
			var p=Vector3(x,r.world.ground(x,z)+(.138 if id==68 else .042),z)
			f.home=p
			f.hide_to=p
			f.model.position=p
			f.model.heading=rng.randf_range(-2.9,2.9)
	r.say(SITES[r.route][1]+"  ·  "+r.shop.STOCK[id][0]+"    Q 下潜  /  6 采样筒  /  M 河道图",6.)
