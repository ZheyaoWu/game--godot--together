extends RefCounted

static func at(parent,p,radius,quiet=false):
	var effect=Node3D.new()
	parent.add_child(effect)
	effect.position=p
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("c8fbff55" if quiet else "c8fbff9a")
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness=.1
	var tween=effect.create_tween().set_parallel()
	for i in (2 if quiet else 8):
		var m=MeshInstance3D.new()
		effect.add_child(m)
		m.material_override=mat
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i<2:
			m.mesh=TorusMesh.new()
			m.mesh.inner_radius=.953
			m.mesh.outer_radius=1.
			m.scale=Vector3.ONE*.005
			tween.tween_property(m,"scale",Vector3(1,.16,1)*radius,.78).set_delay(.15*i).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			m.mesh=SphereMesh.new()
			m.scale=Vector3(.039,.082,.039)*radius
			var dir=Vector3(sin(i*2.4),0,cos(i*2.4))
			tween.tween_method(func(t): m.position=radius*(dir*.5*t+Vector3.UP*(1.2+.23*sin(i))*t*(1.-t)),0.,1.,.29+.025*i)
			tween.tween_property(m,"scale",Vector3.ZERO,.15).set_delay(.21)
	tween.tween_property(mat,"albedo_color:a",0.,.57).set_delay(.35)
	tween.chain().tween_callback(effect.queue_free)
