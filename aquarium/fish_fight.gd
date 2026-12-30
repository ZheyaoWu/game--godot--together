extends RefCounted

# Energy cost, burst interval, duration, speed and preferred swimming depth.
const STYLE={
	56:[.102,2.24,.87,2.35,1.12],57:[.166,1.36,.4,3.1,.22],
	38:[.062,3.35,1.12,5.8,.83],
	33:[.048,5.1,1.45,5.5,1.9],34:[.055,4.2,1.24,6.4,.37],
	16:[.22,.76,.30,1.26,.31],
	28:[.245,.91,.36,1.04,.43],
	29:[.19,.85,.43,1.40,.24],
	30:[.114,1.46,.79,2.48,.36],
	31:[.157,1.29,.48,1.31,.14],
	32:[.145,1.11,.42,1.52,.18]
}
var big=false
var elite=false
var capacity=0.
var line_out=0.
var payout=0.
var run_dir=1.
var stamina=1.
var reel=0.
var pumping=0.
var clean=false
var warning=0.
var species
var style
var side=1.
var burst_in=1.6
var burst=0.
var runs=0
var jump=-1.
var velocity=Vector3.ZERO
var steering=0.
var label="中鱼"
var distance=0.
var safe=false
var rock
var roll=0.

func _init(f):
	species=int(f.e.id)
	big=species in [33,34,38]
	elite=f.e.get("elite",false)
	style=STYLE.get(species,STYLE[30]).duplicate()
	if elite:
		style[0]*=.7
		style[3]*=1.22
		style[1]*=.90
	side=1. if randf()<.5 else -1.

func steer(dx):
	steering=clampf(steering+dx*.009,-1.,1.)

func step(h,dt):
	var r=h.r
	var p=h.hook.position
	var delta=p-r.cam.position
	delta.y=0.
	var away=delta.normalized() if delta.length()>.05 else h.forward
	var right=away.cross(Vector3.UP)
	var bottom=species in [31,32]
	var world=r.world
	steering*=exp(-dt*2.6)
	var control=clampf(steering-r.cam.basis.z.dot(right)*1.8,-1.,1.)
	var lift=clampf(-r.cam.basis.z.y+.25,-.5,.9)
	burst_in-=dt
	if burst_in<=0. and stamina>0.:
		runs+=1
		burst_in=style[1]*randf_range(.87,1.22)
		burst=style[2]
		if runs>1 and randf()<.8: side*=-1.
		if big:
			if runs==1:
				run_dir=-1. if p.z>0. else 1.
				burst=4.28 if species==33 else 3.86
				burst_in=burst+2.85
			elif absf(p.z)>41. or randf()<.48: run_dir=-signf(p.z)
			if species==34 and not world.submerged and runs>1: jump=0.
		if bottom:
			rock=world.refuge(p,r.cam.position,true)
			if rock!=null: side=signf((rock-p).dot(right))
		elif species==30 and not world.submerged and p.y>-.8 and (runs==2 or (runs>3 and randf()<.31)):
			jump=0.
	burst=maxf(0.,burst-dt)
	if jump>=0.:
		jump+=dt
		if jump>.88: jump=-1.
	var airborne=jump>=.2 and jump<=.72
	var force=(.28+.72*stamina)*smoothstep(0.,.11,stamina)
	var surge=smoothstep(0.,.16,burst)*force
	var counter=-control*side
	var running=surge>.1
	# Lateral pressure steers the fish, holding hard in a run increases tension.
	var load_force=(.33+.15*lift-.12*counter)*surge
	if airborne: load_force+=.19+.24*lift
	if capacity==0.:
		capacity=22.+2.*h.level
		line_out=p.distance_to(r.cam.position)
	reel=lerpf(reel,1. if h.holding else 0.,1.-exp(-dt*14.))
	var brake=h.drag*.01
	var balance=1.-smoothstep(.115,.256,absf(h.tension-.51))
	clean=balance>.7 and stamina>0.
	warning=1.-smoothstep(.06,.48,burst_in) if stamina>0. and not running else 0.
	pumping=lerpf(pumping,clampf(counter,0.,1.)*balance,1.-exp(-dt*8.))
	load_force+=.09*warning+.032*maxf(0.,payout)
	if running: load_force-=.1*pumping
	if big:
		var target=.06+.26*brake+surge*(.33+.68*brake)+.28*reel+.076*warning-.079*pumping+.14*lift-.08*counter*surge
		if airborne: target+=.18
		if not running and not h.holding: target=-.10
		h.tension=move_toward(h.tension,target,dt*(.36 if target>h.tension else .22))
	else:
		h.tension+=dt*.58*(lerpf(-.35,.195-.031*h.level,reel)+load_force*(.52+brake))
	if stamina<=0.: h.tension=move_toward(h.tension,.41,dt*.56)
	var strain=clampf(h.tension,0.,1.)
	if strain<=0. or strain>=1.:
		h.miss("松线脱钩了，记得及时收线" if strain<=0. else "拉力过大，冲刺时松开左键卸力")
		h.holding=false
		return p
	var engaged=smoothstep(.04,.28,strain)
	stamina=maxf(0.,stamina-dt*style[0]*(.26+.43*engaged+.39*surge+.43*balance*reel+.58*pumping*surge))
	var sprint=(away*.57+right*side*.82).normalized()
	if bottom and rock!=null:
		var seek=rock-p
		seek.y=0.
		sprint=sprint.lerp(seek.normalized(),.72).normalized()
	if big:
		var follow=world.bend(p.z+run_dir)-world.bend(p.z)
		sprint=Vector3(follow+clampf((world.bend(p.z)-p.x)*.054,-.33,.33),0.,run_dir).normalized()
		surge*=1.16-brake*.64
		if runs==1 and running: surge=maxf(surge,.93-.39*brake)
	var desired=sprint*style[3]*surge+right*(control*1.04*engaged*force+.19*sin(h.timer*5.)*force)
	desired+=world.current(p)*.21*force
	if stamina>0.:
		# Keep a fighting radius even as the rod pulls the fish in.
		var span=delta.length()
		var pressure=clampf((4.8-span)*.95,-.55,2.2)
		var pull=(.45+.32*brake if h.holding else 0.)*smoothstep(4.1,7.,span)
		desired+=away*(maxf(.38,pressure)-pull)
		desired+=right*side*(.42+.52*stamina)
		desired+=away*maxf(0.,pressure-desired.dot(away))
		if absf(p.z)>world.LIMIT-2.:
			desired.z-=signf(p.z)*maxf(0.,desired.z*signf(p.z)+.63)
		if span>capacity*.72: desired-=away*maxf(0.,desired.dot(away))*.86
	elif safe and delta.length()<1.3:
		velocity=Vector3.ZERO
	elif h.holding:
		desired-=away*((2.1+1.94*brake)*(.16 if running else 1.) if big else 1.45+.23*h.level-.92*force)*smoothstep(.81,1.42,delta.length())
	else: desired+=away*.23*force
	velocity=velocity.lerp(desired,1.-exp(-dt*10.))
	var q=p+velocity*dt
	q.z=clampf(q.z,-world.LIMIT,world.LIMIT)
	var bed=world.ground(q.x,q.z)
	for b in world.rocks:
		if absf(b[0].z-q.z)>b[1]: continue
		var d=Vector2(q.x-b[0].x,q.z-b[0].z).length()
		if d<b[1]: bed=maxf(bed,b[0].y+.73*sqrt(b[1]*b[1]-d*d))
	if bed>-.22:
		q=p
		velocity=Vector3.ZERO
		if stamina>0.:
			for sign_side in [side,-side]:
				var escape=(right*sign_side+away*.21).normalized()
				var test=p+escape*.36
				if world.ground(test.x,test.z)<-.32:
					velocity=escape*1.26
					q=p+velocity*dt
					break
		side*=-1.
		burst=0.
		bed=world.ground(p.x,p.z)
	var depth=bed+style[4] if bottom else -style[4]+.095*sin(4.*h.timer)
	if species==56: depth=maxf(bed+.17,-1.42)
	if species==33: depth=maxf(bed+.29,-2.8)
	depth=lerpf(-.16,depth,force)
	if jump>=0.:
		var t=jump-.2
		depth=maxf(depth,2.55*t-4.905*t*t-.06)
	roll=.75*sin(jump*38.) if airborne else 0.
	q.y=move_toward(p.y,maxf(bed+.06,depth),dt*(4. if jump>=0. else 1.46))
	if jump>=0. and (q.y>=-.076)!=(p.y>=-.076): splash_at(r,q)
	distance=q.distance_to(r.cam.position)
	var speed=(distance-line_out)/dt
	payout=lerpf(payout,speed,1.-exp(-dt*9.))
	line_out=distance
	if line_out>capacity:
		h.miss("线杯见底！下次沿岸按 Shift 追上鱼")
		return q
	safe=stamina<=0. and jump<0. and distance<=2. and absf(q.y+.16)<.04
	label="下钻" if bottom and running else "冲刺" if running else "游移"
	if warning>.45: label="蓄力摆尾"
	if big and running: label="高速出线" if payout>2. else "突进"
	if airborne: label="洗鳃 · 压竿"
	elif stamina<=0.: label="可抄网" if safe else "已疲惫 · 靠近"
	elif running and not big: label+=("向右" if side>0. else "向左")
	return q

func splash_at(r,p):
	var fx=Node3D.new()
	r.add_child(fx)
	fx.position=Vector3(p.x,.019,p.z)
	var art=preload("res://field_models.gd")
	var ripple=art.hoop(fx,Vector3.ZERO,.28,.009,"cefff9")
	ripple.scale=Vector3.ONE*.23
	var water=ripple.material_override
	water.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	water.render_priority=30
	var tween=fx.create_tween().set_parallel()
	tween.tween_property(ripple,"scale",Vector3(1.86,.25,1.86),.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(water,"albedo_color:a",0.,.58)
	for i in 12:
		var drop=art.oval(fx,Vector3.ZERO,Vector3(.019,.042,.019),"d8fffb")
		var drift=Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*randf_range(.36,.92)
		var speed=randf_range(1.,2.3)
		tween.tween_method(func(t):
			drop.position=drift*t+Vector3.UP*t*(speed-4.905*t)
		,0.,speed/4.905,speed/4.905)
		tween.tween_property(drop,"scale",Vector3.ONE*.001,speed/4.905)
	tween.chain().tween_callback(fx.queue_free)
