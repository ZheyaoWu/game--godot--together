extends Node3D
var tail: Node3D
var fins: Array[Node3D] = []
var time := 0.0
func _ready():
	tail = get_node('Tail')
	fins.assign([get_node('LeftFin'),get_node('RightFin')])
	rng.randomize()
	choose_goal()

var rng := RandomNumberGenerator.new()
var goal := Vector3.ZERO
var heading := 0.0
var speed := 0.0
var phase := 0.0
var pause := 0.0
var effort := 0.0
var stroke := 0.0
var pitch := 0.0

func choose_goal():
	var side := 1 if cos(heading) >= 0 else -1
	if rng.randf() < .24 or abs(position.x + side*.95) > 3.05:
		side *= -1
	goal = Vector3(clampf(position.x + side*rng.randf_range(.85,2.45),-3,3),
		clampf(position.y+rng.randf_range(-.45,.48),.87,2.83),rng.randf_range(-.55,.55))
	stroke = 0

func _process(delta):
	var dt := minf(delta,.05)
	time += dt
	var offset := goal-position
	var distance := offset.length()
	if pause <= 0 and distance < .23:
		pause = rng.randf_range(.32,1.48)
	var turn := 0.0
	var thrust := 0.0
	var tilt := 0.0
	if pause > 0:
		pause -= dt
		if pause <= 0:
			choose_goal()
	else:
		var angle := angle_difference(heading,atan2(-offset.z,offset.x))
		turn = clampf(angle*6,-5.6,5.6)
		heading += turn*dt
		stroke = fmod(stroke+dt,.84)
		var drive := 1.0-smoothstep(.23,.54,stroke)
		thrust = drive*maxf(0,cos(angle))*smoothstep(.16,.6,distance)
		tilt = clampf(offset.y*.46,-.18,.18)
		position.y = move_toward(position.y,goal.y,dt*.39)
	speed = lerpf(speed,thrust*1.68,1-exp(-dt*(8 if thrust>.4 or absf(turn)>2 else 3.3)))
	position += Vector3(cos(heading),0,-sin(heading))*speed*dt
	position = position.clamp(Vector3(-3.1,.8,-.67),Vector3(3.1,2.9,.67))
	pitch = lerpf(pitch,tilt,1-exp(-5*dt))
	effort = lerpf(effort,maxf(thrust,absf(turn)/6),1-exp(-10*dt))
	phase += dt*lerpf(8,28,effort)
	# 头部稳定，尾柄先于扇尾摆动
	var bend := (.009+.076*effort)*sin(phase)
	rotation.y = heading+bend
	rotation.z = pitch+.012*sin(time*3)
	tail.rotation.y = (.058+.39*effort)*sin(phase-1.1)-turn*.085
	tail.rotation.z = .028*sin(phase*.5)
	for i in 2:
		fins[i].rotation.y = (1-2*i)*(.55+.38*sin(time*22+i*.25))

