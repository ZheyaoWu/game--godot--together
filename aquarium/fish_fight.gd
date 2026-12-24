extends RefCounted

# Energy cost, burst interval, duration, speed and preferred swimming depth.
const STYLE={
	16:[.22,.76,.30,1.26,.31],
	28:[.245,.91,.36,1.04,.43],
	29:[.19,.85,.43,1.40,.24],
	30:[.114,1.46,.79,2.48,.36],
	31:[.157,1.29,.48,1.31,.14],
	32:[.145,1.11,.42,1.52,.18]
}
var stamina=1.
var species
var style
var side=1.
var burst_in=.27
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
	style=STYLE[species]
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
	h.tension+=dt*((.195-.031*h.level if h.holding else -.35)+load_force)
	if stamina<=0.: h.tension=move_toward(h.tension,.41,dt*.56)
	var strain=clampf(h.tension,0.,1.)
	if strain<=0. or strain>=1.:
		h.miss("松线脱钩了，记得及时收线" if strain<=0. else "拉力过大，冲刺时松开左键卸力")
		h.holding=false
		return p
	var engaged=smoothstep(.04,.28,strain)
	stamina=maxf(0.,stamina-dt*style[0]*(.38+.51*engaged+.49*surge+.46*maxf(0.,counter)*surge))
	var sprint=(away*.57+right*side*.82).normalized()
	if bottom and rock!=null:
		var seek=rock-p
		seek.y=0.
		sprint=sprint.lerp(seek.normalized(),.72).normalized()
	var desired=sprint*style[3]*surge+right*(control*1.04*engaged*force+.19*sin(h.timer*5.)*force)
	desired+=world.current(p)*.21*force
	if safe and delta.length()<1.3:
		velocity=Vector3.ZERO
	elif h.holding:
		desired-=away*(1.45+.23*h.level-.92*force)*smoothstep(.81,1.42,delta.length())
	else: desired+=away*.23*force
	velocity=velocity.lerp(desired,1.-exp(-dt*10.))
	var q=p+velocity*dt
	q.z=clampf(q.z,-70.,70.)
	var bed=world.ground(q.x,q.z)
	for b in world.rocks:
		if absf(b[0].z-q.z)>b[1]: continue
		var d=Vector2(q.x-b[0].x,q.z-b[0].z).length()
		if d<b[1]: bed=maxf(bed,b[0].y+.73*sqrt(b[1]*b[1]-d*d))
	if bed>-.22:
		q=p
		velocity=Vector3.ZERO
		side*=-1.
		burst=0.
		bed=world.ground(p.x,p.z)
	var depth=bed+style[4] if bottom else -style[4]+.095*sin(4.*h.timer)
	depth=lerpf(-.16,depth,force)
	if jump>=0.:
		var t=jump-.2
		depth=maxf(depth,2.55*t-4.905*t*t-.06)
	roll=.75*sin(jump*38.) if airborne else 0.
	q.y=move_toward(p.y,maxf(bed+.06,depth),dt*(4. if jump>=0. else 1.46))
	if jump>=0. and (q.y>=-.076)!=(p.y>=-.076): splash_at(r,q)
	distance=q.distance_to(r.cam.position)
	safe=stamina<=0. and jump<0. and distance<=2. and absf(q.y+.16)<.04
	label="下钻" if bottom and running else "冲刺" if running else "游移"
	if airborne: label="洗鳃 · 压竿"
	elif stamina<=0.: label="可抄网" if safe else "已疲惫 · 靠近"
	elif running: label+=("向右" if side>0. else "向左")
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
