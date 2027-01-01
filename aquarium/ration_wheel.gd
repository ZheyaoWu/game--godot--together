extends Node3D

const PRICE=95
var tray=Node3D.new()
var led

func build(g):
	var t=g.tank
	t.add_child(self)
	position=Vector3(-3.85,4.67,-1.46)
	t.box(self,Vector3(0,-.67,0),Vector3(.41,.087,.58),"2d3435")
	g.rod(self,Vector3(0,-.35,0),.091,.65,"394248",.48)
	g.rod(self,Vector3.ZERO,.709,.094,"24292b",.31)
	g.rod(self,Vector3.UP*.058,.692,.053,"b59a71",.43)
	g.rod(self,Vector3.UP*.16,.447,.22,"18262d",.42)
	g.rod(self,Vector3.UP*.275,.365,.043,"626d71",.56)
	g.rod(self,Vector3.UP*.302,.29,.018,"24282f",.28)
	for r in [.287,.365,.697]:
		var band=TorusMesh.new()
		band.inner_radius=r-.009
		band.outer_radius=r+.009
		band.rings=72
		g.part(self,band,Vector3.UP*(.081 if r>.4 else .294),"a3b1b0",.67)
	add_child(tray)
	for j in 28:
		var a=j*TAU/28.
		var axis=Vector3(sin(a),0,cos(a))
		var fin=t.box(tray,axis*.567+Vector3.UP*.156,Vector3(.018,.144,.246),"eedbb5")
		fin.rotation.y=a
		var rim=t.box(tray,axis.rotated(Vector3.UP,PI/28.)*.686+Vector3.UP*.138,Vector3(.156,.104,.018),"dbc2a2")
		rim.rotation.y=a+PI/28.
		if j%3!=0:
			var pellet=g.ball(tray,axis.rotated(Vector3.UP,PI/28.)*.56+Vector3.UP*.118,.045,["bc8044","7c3e20","b04d21"][j%3])
			pellet.scale.z=1.32
			pellet.scale.y=.83
			pellet.rotation.y=a+j*2.37
		var tick=t.box(self,axis*.326+Vector3.UP*.303,Vector3(.011,.015,.06 if j%7==0 else .026),"ffedc6")
		tick.rotation.y=a
	g.text(self,Vector3(0,.32,0),"D A I L Y",.081,"eadcc7").rotation.x=-PI*.5
	led=g.ball(self,Vector3(.0,.32,.141),.028,"bb865e")
	# Short chute directs one compartment inward over the water.
	t.box(self,Vector3(0,-.117,.608),Vector3(.19,.25,.19),"363f41")
	hide()

func refresh(s,show_model):
	visible=s.has("daily_feed") and show_model
	if not visible: return
	led.material_override.albedo_color=Color("70f9aa" if s.daily_feed else "9b6c42")
	if not tray.has_meta("ready"):
		tray.rotation.y=float(s.get("feed_slot",0))*TAU/28.
		tray.set_meta("ready",true)

func advance():
	var anim=create_tween()
	anim.tween_property(tray,"rotation:y",tray.rotation.y+TAU/28.,.64).set_trans(Tween.TRANS_SINE)

func card(gear):
	var s=gear.shop.state
	var text="只在主缸观看时 · 每天 08:00 后\n未投喂才按鱼数投放溪谷日粮"
	var b=gear.offer("分格自动喂食器",text,PRICE,"",toggle.bind(gear))
	if s.has("daily_feed"): b.text="暂停自动喂食" if s.daily_feed else "开启自动喂食"

func toggle(gear):
	var s=gear.shop.state
	var old=s.duplicate(true)
	if s.has("daily_feed"):
		s.daily_feed=not s.daily_feed
	else:
		if s.coins<PRICE:
			gear.shop.notice.text="金币不足"
			return
		s.coins-=PRICE
		s.daily_feed=false
	gear.refresh_cards(old)
