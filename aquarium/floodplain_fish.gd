extends "res://tetra.gd"
# The two species share the cyprinid fin rig without carp barbels.
func attach(st,part,parent):
	super.attach(st,part,parent)
	skins.back().shader=preload("res://floodplain.gdshader")
	skins.back().set_shader_parameter("deep_body",kind==40)
	skins.back().set_shader_parameter("section",part)
	skins.back().set_shader_parameter("base",Color(palette[4]))

func swim(dt):
	if bay>=0 or servicing:
		super.swim(dt)
		return
	age+=dt
	if age>5. or position.distance_to(goal)<.35: choose_goal()
	goal.y=minf(ceiling-.51,1.04+.24*sin(time+phase*.013) if kind==40 else 2.61+.19*sin(time))
	school_dir=(goal-position).normalized()
	if kind==41:
		for peer in get_parent().get_children():
			if peer!=self and peer.get_script()==get_script() and peer.kind==kind and position.distance_to(peer.position)<2.:
				school_dir=(school_dir+peer.basis.x.normalized()*.36).normalized()
	if not bypass.is_zero_approx(): school_dir=bypass.normalized()
	var diff=angle_difference(heading,atan2(-school_dir.z,school_dir.x))
	steering=lerpf(steering,clampf(diff*1.4,-1.,1.),1.-exp(-10.*dt))
	heading+=steering*(3. if kind==40 else 4.5)*dt
	pitch=lerpf(pitch,clampf(school_dir.y,-.46,.46),1.-exp(-dt*4.))
	var thrust=.4+.12*sin(2.*time) if kind==40 else .73+.38*sin(time*5.)
	speed=lerpf(speed,thrust*stride*comfort_speed*maxf(.16,cos(diff)),1.-exp(-dt*5.))
	position+=Vector3(cos(heading),pitch,-sin(heading))*speed*dt
