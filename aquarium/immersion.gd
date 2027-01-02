extends Node3D
const Art=preload("res://field_models.gd")
var velocity=Vector3.ZERO
var rise=0.
var exhale=AudioStreamPlayer.new()
var pop=AudioStreamPlayer.new()
var drops=[]
var next=0.
var splash_at=0.
var recoil=Vector3.ZERO
var time=0.

static func clip(path):
	if ResourceLoader.exists(path): return load(path)
	return AudioStreamWAV.load_from_file(path)

func _ready():
	add_child(exhale)
	add_child(pop)
	exhale.stream=clip("res://regulator.wav")
	pop.stream=clip("res://surface_pop.wav")
	exhale.volume_db=-16.
	pop.volume_db=-19.

func step(r,base,v,dt):
	time+=dt
	var depth=-r.footing(base)
	var wet=.63*smoothstep(.01,.58,depth)+.37*smoothstep(.58,1.48,depth)
	var speed=lerpf(4.8 if r.fast else 2.15,2.82 if r.fast else 1.29,wet)
	if r.world.submerged: speed=(2.23 if r.fast else 1.37)*(1.+.1*r.dive.wear[2])
	var rate=3.45 if r.world.submerged else lerpf(27. if v.is_zero_approx() else 23. if velocity.dot(v)<0. else 15. if r.fast else 18.,5.1,wet)
	var stroke=1.+.071*sin(time*5.4) if r.world.submerged else 1.
	var target=v*speed*stroke
	var drift=(velocity-target)*(1.-exp(-rate*dt))
	velocity-=drift
	recoil*=exp(-dt*5.)
	return (target+recoil)*dt+drift/rate

func bubble(r):
	var pos=r.cam.position-r.cam.basis.z*.39+r.cam.basis.x*randf_range(.06,.17)-Vector3.UP*.115
	var radius=randf_range(.008,.029)
	var b=Art.oval(self,pos,Vector3(1.,.83,1.)*radius,"9de7fc",.48)
	b.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	b.material_override.albedo_color.a=.36
	b.material_override.roughness=.1
	Art.oval(b,Vector3(-.16,.28,.31),Vector3(.32,.13,.14),"f2ffff")
	drops.append([b,randf_range(.49,.88),randf()*TAU])

func tick(r,dt):
	if r.world.submerged and r.dive.air>0. and not r.dive.return_up:
		if not exhale.playing:
			exhale.pitch_scale=1.+clampf(r.dive.effort*.12,0.,.24)
			exhale.play()
		var cycle=exhale.get_playback_position()
		if cycle>=2.88 and cycle<3.98 and time>=next:
			bubble(r)
			next=time+.041
	elif exhale.playing: exhale.stop()
	for entry in drops.duplicate():
		var b=entry[0]
		b.position+=(Vector3(.068*sin(time*8.+entry[2]),entry[1],.031)+r.world.current(b.position)*.46)*dt
		if b.position.y<0.: continue
		if time>splash_at:
			preload("res://lid.gd").splash(self,Vector3(b.position.x,.012,b.position.z),.26)
			splash_at=time+.36
			if not pop.playing:
				pop.volume_db=-22.-minf(22.,r.cam.position.distance_to(b.position)*4.)
				pop.play()
		drops.erase(entry)
		b.queue_free()
