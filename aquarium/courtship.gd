extends Node2D

var shop
var male
var female
var stage := "rest"
var timer := 0.0
var cooldown := 1.8
var duration := 1.5
var direction := 1.0
var flee := false
var spark := false
var first := true
var hearts := []
var rng := RandomNumberGenerator.new()

func _ready():
	shop=get_parent()
	process_priority=-1
	rng.randomize()

func release_pair():
	for f in [male,female]:
		if is_instance_valid(f):
			f.courting=false
			f.lean=0
			if not f.servicing: f.choose_goal()
	male=null
	female=null
	stage="rest"
	cooldown=rng.randf_range(8,15)
	hearts.clear()
	queue_redraw()

func begin():
	for i in shop.state.owned.size():
		if not shop.previews.has(i): continue
		var f=shop.previews[i]
		if f.female and female==null: female=f
		elif not f.female and male==null: male=f
	if male==null or female==null:
		release_pair()
		return
	direction=1.0 if female.position.x<0 else -1.0
	flee=rng.randf()<.45
	spark=first or rng.randf()<.65
	first=false
	duration=rng.randf_range(1,2)
	stage="chase"
	timer=0
	male.courting=true
	female.courting=true

func steer(f,angle,dt):
	var turn=clampf(angle_difference(f.heading,angle),-5.5*dt,5.5*dt)
	f.heading+=turn
	f.steering=lerpf(f.steering,turn/maxf(.001,dt*5.5),1-exp(-9*dt))

func advance(dt):
	timer+=dt
	var facing=0.0 if direction>0 else PI
	steer(female,facing,dt)
	var dash=0.0
	if flee and stage=="chase":
		dash=smoothstep(.28,.55,timer)*(1-smoothstep(.8,1.55,timer))
	var pace=(.34+1.02*dash)*maxf(0,cos(female.heading-facing))
	pace*=smoothstep(0,.8,2.84-direction*female.position.x)
	female.speed=lerpf(female.speed,pace,1-exp(-5*dt))
	female.position.x=clampf(female.position.x+direction*female.speed*dt,-3.05,3.05)
	female.position.z=move_toward(female.position.z,-.18,.48*dt)
	female.position.y=move_toward(female.position.y,1.85,.26*dt)
	female.pitch=lerpf(female.pitch,.018*sin(timer*3),dt*5)
	var scale_factor=male.scale.x/.75
	var target=female.position+Vector3(-direction*.34,-.235,.36)*scale_factor
	target=target.clamp(Vector3(-3.08,.82,-.58),Vector3(3.08,2.88,.58))
	var diff=target-male.position
	var dist=diff.length()
	if stage=="chase":
		var bearing=atan2(-diff.z,diff.x)
		var aim=lerp_angle(facing,bearing,smoothstep(.13,.65,dist))
		steer(male,aim,dt)
		var peak=1.72 if timer<3.8 else 2.05
		var desired=minf(peak,dist*3.2+female.speed)*maxf(.14,cos(aim-male.heading))
		male.speed=lerpf(male.speed,desired,1-exp(-5*dt))
		male.position=male.position.move_toward(target,male.speed*dt)
		male.pitch=lerpf(male.pitch,clampf(diff.y*.5,-.25,.25),5*dt)
		if dist<.07 and timer>1.55 and absf(angle_difference(male.heading,facing))<.12:
			stage="display"
			timer=0
		elif timer>9: release_pair()
	else:
		steer(male,facing,dt)
		var weight=smoothstep(0,.27,timer)*(1-smoothstep(duration-.32,duration,timer))
		male.lean=direction*weight
		male.pitch=lerpf(male.pitch,.24*weight,dt*10)
		male.speed=lerpf(male.speed,female.speed,dt*7)
		male.position=male.position.move_toward(target,dt*.86)
		if spark and timer>.31:
			spark=false
			burst()
		if timer>=duration: release_pair()

func burst():
	var center=get_viewport().get_camera_3d().unproject_position((male.global_position+female.global_position)*.5)
	for j in 7:
		var vx=(j-3)*31.0
		hearts.append([center,Vector2(vx,-rng.randf_range(180,244)+absf(vx)*.52),-j*.025,rng.randf_range(.40,.69)])

func _draw():
	for h in hearts:
		var t=h[2]
		if t<0: continue
		var p=h[0]+h[1]*t+Vector2(0,134*t*t)
		var size=h[3]*smoothstep(0,.07,t)
		if size<.01: continue
		var alpha=1-smoothstep(.28,.78,t)
		var points=PackedVector2Array()
		for i in 40:
			var a=i*TAU/40
			points.append(p+size*Vector2(16*pow(sin(a),3),-13*cos(a)+5*cos(2*a)+2*cos(3*a)+cos(4*a)))
		draw_colored_polygon(points,Color(1,.09,.22,alpha))
		draw_circle(p+Vector2(-7,-6)*size,2.6*size,Color(1,.85,.81,alpha))

func _process(delta):
	var dt=minf(delta,.05)
	var enabled=shop.page<0 and not shop.viewing and not shop.garden.editing and shop.elapsed<0 and shop.state.due>shop.now()
	if not enabled:
		if stage!="rest": release_pair()
		return
	if stage=="rest":
		cooldown-=dt
		if cooldown<=0: begin()
		return
	if not is_instance_valid(male) or not is_instance_valid(female) or male.servicing or female.servicing:
		release_pair()
		return
	advance(dt)
	if not hearts.is_empty():
		for h in hearts: h[2]+=dt
		hearts=hearts.filter(func(h):return h[2]<.78)
		queue_redraw()
