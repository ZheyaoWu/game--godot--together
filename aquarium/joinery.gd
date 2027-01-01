extends Node3D

const Soft=preload("res://upholstery.gd")
var print_id=0
var foliage
var rpm=7.
var heads=[]
var rotor
var metal=false
var finish_index=0
var flecks
func part(parent,x,y,z,w,h,d,c):
	var m=MeshInstance3D.new()
	m.mesh=BoxMesh.new()
	m.mesh.size=Vector3(w,h,d)
	parent.add_child(m)
	m.position=Vector3(x,y,z)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(c)
	mat.roughness=.43 if metal else .72
	mat.metallic=.47 if metal else .03
	m.material_override=mat
	if c in ["8c5034","966044","ba7644","814431","c5874f","d4975e","a5683c","593727","563927","382b29","82593c","392924","57392f"]:
		var grain=ShaderMaterial.new()
		grain.shader=preload("res://wood.gdshader")
		grain.set_shader_parameter("honey",Color(c))
		m.material_override=grain
	if flecks: m.material_override.next_pass=flecks
	return m

func round_part(parent,x,y,z,r,h,c,top=-1.):
	var m=part(parent,x,y,z,1,1,1,c)
	m.mesh=CylinderMesh.new()
	m.mesh.radial_segments=56
	m.mesh.top_radius=top if top>=0 else r
	m.mesh.bottom_radius=r
	m.mesh.height=h
	return m

func beam(parent,p,q,t,c):
	var m=part(parent,0,0,0,t,t,p.distance_to(q),c)
	m.position=(p+q)*.5
	m.basis=Basis.looking_at(q-p,Vector3.BACK if absf((p-q).normalized().z)<.9 else Vector3.UP)
	return m

func glow(m):
	m.set_meta('bulb',true)
	m.material_override.emission_enabled=true
	m.material_override.emission=Color("ffdf95")
	m.material_override.emission_energy_multiplier=1.45

func build(i,v,shadows=null):
	flecks=shadows
	var n=self
	var w=v[2]
	var d=v[3]
	var h=v[4]
	var a=v[6]
	var b=v[7]
	if i>=51:
		preload("res://house_collection.gd").new().build(self,i,finish_index)
		return
	if i>=44:
		preload("res://collection.gd").new().build(self,i,a,b)
		return
	if i==41: scale.y=1.28
	if i>=41:
		parlor(i,a,b)
		return
	if i>=29:
		foliage=preload("res://botanical.gd").new().build_plant(self,i,v)
		return
	if i>=26:
		part(self,0,h*.5,0,w-.24,h-.36,d-.24,b)
		for y in [.24,h-.13]: part(self,0,y,0,w,.26,d,a)
		var panels=roundi(w/2.8)
		var unit=w/panels
		for j in panels:
			var x=(j+.5)*unit-w*.5
			part(self,x,h*.5,d*.5-.075,unit-.06,h-.86,.14,a)
			part(self,x,h-.68,d*.5,unit*.72,.058,.048,b)
			for side in [-1,1]:
				part(self,x+side*(unit*.5-.15),h*.5,d*.5,.063,h-1.14,.043,b)
				round_part(self,x+side*unit*.28,h-.67,d*.5+.06,.056,.24,"dea859")
		return
	if i>=23:
		preload("res://pots.gd").new().plant(self,i,a,b)
		return
	if i>=8:
		detail(i,w,h,d,a,b)
		return
	if i==4:
		scale.y=1.16
		for x in [-3.46,3.46]:
			for z in [-1.53,1.53]:
				round_part(n,x,.81,z,.17,1.62,"885130",.23)
				round_part(n,x,.12,z,.18,.19,"c28d54")
		Soft.soften(part(n,0,1.34,0,7.53,.59,3.8,a),.16,true)
		Soft.soften(part(n,0,2.74,-1.58,w,2.62,.75,a),.31,true)
		part(n,0,1.69,0,7.64,.15,3.91,"c28d54")
		for side in [-1,1]:
			Soft.soften(part(n,side*3.6,2.,0,.8,1.9,d,a),.28,true)
			Soft.soften(part(n,side*1.61,2.2,.35,3.16,.54,3.17,"8aac8a"),.21,true)
			Soft.soften(part(n,side*2.4,3.,-.68,1.26,1.26,.55,b),.25,true).rotation.z=-side*.21
		return
	for x in [-1,1]:
		for z in [-1,1]:
			part(n,x*(w*.5-.33),h*.5,z*(d*.5-.33),.35,h,.35,b)
	Soft.soften(part(n,0,h-.16,0,w,.32,d,a),.068)
	if i in [0,3]:
		part(n,0,h-.53,0,w-.55,.45,d-.45,b)
		for side in [-1.,1.]:
			var face=side*(d*.5-.18)
			Soft.soften(part(n,0,h-.59,face,w-1.46,.48,.105,a),.034)
			part(n,0,h-.58,face+side*.083,w*.18,.061,.075,"dbac6c")
			for x in [-1.,1.]:
				part(n,x*(w*.5-.33),.25,side*(d*.5-.33),.365,.33,.365,"bf965c")
		part(n,0,.82,-d*.5+.33,w-.5,.23,.23,b)
	elif i in [1,2]:
		part(n,0,h*.5,0,w-.2,h-.76,d-.31,a)
		for side in [-1,1]:
			part(n,side*w*.245,h*.5,d*.5-.13,w*.48,h-.92,.16,b)
			part(n,side*w*.245,h*.5,d*.5-.05,w*.48-.13,h-1.1,.06,a)
			for j in 9:
				part(n,side*(.52+j*(w*.5-.9)/9.),h*.5,d*.5-.01,.042,h-1.45,.02,b if i==1 else "396664")
			part(n,side*.31,h*.52,d*.5,.1,.84,.11,b)
	else:
		part(n,0,h*.5,-.91,w,h,.17,a)
		for side in [-1,1]: part(n,side*2.41,h*.5,0,.18,h,d,a)
		for row in 4:
			var y=.44+row*1.87
			part(n,0,y,0,w,.15,d,b)
			for j in 11:
				var bh=1.+.13*((row+j*3)%5)
				part(n,-2.+j*.39,y+.08+bh*.5,.13,.345,bh,1.18,["517981","c77448","e5c781","865b49","93a66c"][(j+row)%5])
				part(n,-2.+j*.39,y+.41,.73,.31,.044,.022,b)

func detail(i,w,h,d,a,b):
	var brass="dda755"
	if i==8:
		part(self,0,h*.5,-d*.5+.09,w,h,.18,"593727")
		for side in [-1,1]:
			part(self,side*(w*.5-.19),h*.5,0,.27,h,d,a)
			part(self,side*(w*.5-.19),h*.5,d*.5,.06,h-.3,.04,b)
		for y in [.18,h-.19]:
			part(self,0,y,0,w,.36,d+.08,a)
			part(self,0,y+.11,0,w,.05,d+.11,brass)
		for j in 7:
			var y=.52+j*2.
			part(self,0,y,0,w-.42,.16,d,a)
			for k in 14:
				var size_y=1.02+.145*((k*7+j*3)%6)
				var x=(k-6.5)*.395
				var c=["486764","e6ab69","934c3e","e8d6b7","637385","bc7442","446d80","86975b"][(k*5+j*j)%8]
				part(self,x,y+.08+size_y*.5,.18,.36,size_y,1.49,c)
				for f in [.22,.86]:
					part(self,x,y+.08+size_y*f,.94,.34,.051,.035,brass)
	elif i==9:
		part(self,0,h*.5,0,w-.14,h-.3,d-.19,a)
		for y in [.21,h-.17]:
			part(self,0,y,0,w,.34,d,b)
		for j in 3:
			var x=(j-1)*(w-.24)/3.
			part(self,x,h*.5,d*.5-.06,2.99,h-.86,.12,"784e35")
			part(self,x,h*.5,d*.5+.02,2.88,h-.98,.06,a)
			for l in 12:
				part(self,x+(l-5.5)*.21,h*.5,d*.5+.06,.078,h-1.53,.06,b)
			part(self,x,h-.95,d*.5+.14,.84,.105,.19,brass)
		for side in [-1,1]:
			for l in 8: part(self,side*(w*.5-.05),h-1.-l*.17,0,.043,.083,2.6,"492e2b")
	elif i in [10,11]:
		metal=i==10
		for side in [-1,1]:
			var x=side*(w*.5-.2)
			for z in [-1,1]:
				var p=z*(d*.5-.2)
				part(self,x,h*.5,p,.38,h,.38,a)
				if metal:
					part(self,x,h*.5,p+z*.193,.067,h,.02,b)
					part(self,x+side*.193,h*.5,p,.02,h,.067,b)
				round_part(self,x,.1,p,.24,.2,"29373b")
			beam(self,Vector3(x,.8,side*2.),Vector3(x,5.6,-side*2.),.12,b)
			beam(self,Vector3(x,5.6,-side*2.),Vector3(x,10.4,side*2.),.12,b)
			beam(self,Vector3(-side*4.4,1.,-d*.5+.11),Vector3(side*4.4,10.55,-d*.5+.11),.12,b)

		for y in [1.,5.9,10.8]:
			part(self,0,y-.25,0,w-.43,.38,d-.13,a)
			part(self,0,y-.04,0,w-.8,.08,d-.58,"345055" if metal else "593727")
			part(self,0,y-.26,d*.5-.05,w-.8,.054,.03,b)
			for s in [-1,1]:
				var x=s*(w*.5-.2)
				part(self,x,y-.23,d*.5,.55,.59,.035,b)
				for dz in [-.14,.14]:
					round_part(self,x,y-.23+dz,d*.5+.04,.068,.05,"ebdabc").rotation.x=PI*.5
	elif i in [12,13,14]:
		round_part(self,0,h-.09,0,.55,.18,b)
		if i==12:
			for s in [-1,1]: beam(self,Vector3(0,h-.12,0),Vector3(s*2.,1.2,0),.065,b)
			Soft.soften(part(self,0,1.03,0,w,.31,.55,a),.069)
			for s in [-1.,1.]:
				round_part(self,s*2.,1.21,0,.15,.12,brass)
			for x in [-2.,0.,2.]:
				round_part(self,x,.79,0,.146,.29,brass)
				round_part(self,x,.71,0,.167,.074,"42362e")
				round_part(self,x,.51,0,.735,.37,b,.212)
				round_part(self,x,.326,0,.746,.05,brass)
				var diffuser=part(self,x,.314,0,1,1,1,"ffe4a1")
				diffuser.mesh=SphereMesh.new()
				diffuser.mesh.radius=.587
				diffuser.mesh.height=.489
				glow(diffuser)
		elif i==13:
			round_part(self,0,h*.66,0,.09,h*.66,b)
			round_part(self,0,.57,0,.69,.68,a)
			round_part(self,0,.49,0,.71,.09,brass)
			rotor=Node3D.new()
			add_child(rotor)
			for j in 5:
				var blade=Node3D.new()
				rotor.add_child(blade)
				blade.rotation.y=j*TAU/5.
				part(blade,1.,.66,0,1.4,.14,.28,brass)
				part(blade,2.94,.69,0,3.62,.12,.81,a).rotation.x=.17
				part(blade,4.56,.69,0,.13,.14,.81,b).rotation.x=.17
			glow(round_part(self,0,.19,0,.51,.22,"fff5da",.66))
		else:
			part(self,0,h-.13,0,w,.22,.36,b)
			for j in [-1,0,1]:
				var mount=Node3D.new()
				add_child(mount)
				round_part(self,j*1.56,1.16,0,.12,.65,brass)
				mount.position=Vector3(j*1.56,.86,0)
				heads.append(mount)
				mount.rotation.z=.31*j
				var spot=SpotLight3D.new()
				mount.add_child(spot)
				spot.position.y=-.57
				spot.rotation.x=-PI*.5
				spot.spot_range=23.
				spot.spot_angle=25.
				spot.spot_angle_attenuation=1.5
				spot.light_energy=8.
				round_part(mount,0,0,0,.42,1.,a)
				round_part(mount,0,-.41,0,.43,.07,brass)
				glow(round_part(mount,0,-.52,0,.37,.05,"ffdfad"))
			return
		var lamp=OmniLight3D.new()
		add_child(lamp)
		lamp.position.y=-.5
		lamp.light_color=Color("ffd999")
		lamp.omni_range=13.
		lamp.light_energy=2.7
	elif i==15:
		for side in [-1,0,1]:
			var wing=Node3D.new()
			add_child(wing)
			wing.position=Vector3(side*3.08,0,abs(side)*.54-.32)
			wing.rotation.y=-side*.35
			for sign_x in [-1,1]:
				part(wing,sign_x*1.52,h*.5,0,.17,h,.25,a)
				for y in [1.6,h-1.6]: part(wing,sign_x*1.52,y,0,.19,.33,.28,brass)
			for y in [.7,1.38,h-1.,h-.18]:
				part(wing,0,y,0,3.1,.16,.23,a)
			for k in 9:
				part(wing,(k-4)*.32,h-.58,0,.07,.8,.14,b)
			panel(wing,Vector3(0,h*.5+.19,0),2.9,h-2.43,side+1)
	elif i==16:
		part(self,0,h*.5,-.074,w,h,.372,a)
		part(self,0,h*.5,.12,w-.18,h-.18,.07,b)
		part(self,0,h*.5,.17,w-.35,h-.35,.04,"f3e1bb")
		panel(self,Vector3(0,h*.5,.21),w-.69,h-.69,3+print_id)
	elif i==17:
		part(self,0,h*.5,-.033,w,h,d-.064,a)
		part(self,0,h*.62,d*.5-.06,w-.09,h*.72,.12,"f2f0df")
		part(self,0,.41,d*.5-.04,w-.5,.56,.08,"273d49")
		for y in [.3,.52]: part(self,0,y,d*.5,w-.61,.07,.19,b).rotation.x=.38
		for k in 8: part(self,-2.1+k*.6,h-.25,d*.5+.02,.33,.046,.03,b)
		display(Vector3(w*.35,h*.56,d*.5+.04))
	elif i==18:
		round_part(self,0,.2,0,1.39,.4,b)
		round_part(self,0,h*.5,0,1.23,h-.32,a,1.13)
		round_part(self,0,h-.19,0,1.17,.25,b)
		part(self,0,h*.68,1.06,1.39,4.83,.31,"234555")
		for j in 22: part(self,0,h*.68-2.18+j*.2,1.24,1.26,.072,.16,b).rotation.x=.31
		display(Vector3(0,h*.34,1.24))

func display(p):
	part(self,p.x,p.y,p.z,.96,.54,.08,"203842")
	var label=Label3D.new()
	add_child(label)
	label.position=p+Vector3(0,0,.051)
	label.text="24°"
	label.font_size=48
	label.pixel_size=.007
	label.modulate=Color("91fff7")
	label.outline_size=0

func panel(parent,p,w,h,design):
	var fabric=part(parent,p.x,p.y,p.z,w,h,.041,"ffefbd")
	var art=ShaderMaterial.new()
	art.shader=preload("res://brocade.gdshader")
	art.set_shader_parameter("panel_index",float(design))
	art.set_shader_parameter("canvas_size",Vector2(w,h))
	fabric.material_override=art

func _process(dt):
	if rotor: rotor.rotate_y(rpm*TAU/60.*dt)

func contact(x,z,w,d,circular=false):
	var patch=MeshInstance3D.new()
	add_child(patch)
	patch.mesh=PlaneMesh.new()
	patch.mesh.size=Vector2(w+2.1,d+2.1)
	patch.position=Vector3(x,.012,z)
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader=ShaderMaterial.new()
	shader.shader=preload("res://contact.gdshader")
	shader.set_shader_parameter("half_extent",Vector2(w,d)*.5)
	shader.set_shader_parameter("circular",circular)
	patch.material_override=shader

func parlor(i,a,b):
	if i==41:
		contact(0,0,10.5,4.54)
		Soft.soften(part(self,0,.42,0,10.6,.66,4.55,b),.19)
		for j in 3:
			var x=3.76*(j-1)
			Soft.soften(part(self,x,1.23,0,3.74,1.45,5.16,a),.51,true)
			Soft.soften(part(self,x,1.94,.38,3.7,.58,4.41,"f5e5cb"),.219,true)
			Soft.soften(part(self,x,2.97,-1.88,3.69,2.37,1.17,a),.49,true).rotation.x=-.146+.022*(j%2)
		for side in [-1.,1.]:
			Soft.soften(part(self,5.16*side,2.27,.17,1.,1.61,4.24,a),.46,true)
			var cushion=Soft.soften(part(self,side*3.62,3.09,-.6,1.88,1.77,.79,"788176" if side>0 else "ac785e"),.36,true,true)
			cushion.rotation=Vector3(-.29,side*-.2,side*.14)
		Soft.blanket(part(self,0,0,0,1,1,1,"aa9580"))
	elif i==42:
		for j in 2:
			var x=-1.36+j*3.14
			var z=-.07+j*.52
			var r=1.83-j*.47
			var h=2.56-j*.68
			contact(x,z,r*1.36,r*1.36,true)
			round_part(self,x,.12,z,r*.67,.168,b)
			round_part(self,x,h*.5,z,r*.59,h-.16,"392924",r*.37)
			for k in 30:
				var u=Vector3(cos(k*TAU/30),0,sin(k*TAU/30))*r
				beam(self,Vector3(x,.21,z)+u*.59,Vector3(x,h-.13,z)+u*.37,.061,"82593c")
			round_part(self,x,h-.14,z,r*.973,.058,b)
			var slab=round_part(self,x,h,z,r,.218,a if not j else "d7bc95")
			var stone=ShaderMaterial.new()
			stone.shader=preload("res://marble.gdshader")
			stone.set_shader_parameter("pale",j==1)
			slab.material_override=stone
		round_part(self,-1.36,2.69,0,.77,.043,b)
		round_part(self,-1.36,2.74,0,.52,.05,"eae0cf",.55)
		round_part(self,-1.36,2.97,0,.24,.41,"f6ead6",.34)
		round_part(self,-1.36,3.178,0,.307,.006,"56301e")
		var handle=part(self,-.996,3.,0,1,1,1,"eddcc9")
		handle.mesh=TorusMesh.new()
		handle.mesh.inner_radius=.107
		handle.mesh.outer_radius=.16
		handle.rotation.x=PI*.5
		for k in 2:
			var spine=-.26+k*.35
			for j in 3:
				var c=["576459","b87344"][k] if j!=1 else "ebdec7"
				part(self,1.79,2.02+k*.179+j*.071,.51,1.28,.12 if j==1 else .026,1.63,c).rotation.y=spine
	elif i==43:
		contact(0,0,6.02,2.51)
		Soft.soften(part(self,0,5.4,-1.12,6.18,10.8,.31,a),.07)
		for side in [-1.,1.]:
			part(self,2.98*side,5.4,0,.23,10.8,2.51,a)
			part(self,1.41*side,1.35,.96,2.78,2.47,.32,"382b29")
			part(self,side*.22,1.5,1.156,.069,.68,.12,b)
			var pane=part(self,1.41*side,6.66,1.18,2.79,7.78,.047,"75929229")
			pane.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part(self,.048*side,6.66,1.214,.068,7.81,.081,b)
		for j in 4:
			var y=2.63+j*2.68
			part(self,0,y,0,5.89,.18,2.56,a)
			if j==3: break
			glow(part(self,0,y+2.54,-.54,5.63,.049,.15,"ffdda8"))
			for k in 6:
				var h=1.09+.57*absf(sin(k*3.9+j))
				var book=part(self,(1 if j%2 else -1)*(.63+k*.33),y+.1+h*.5,0,.295,h,.95,["d6b594","6b746c","f6ddbb","88573b"][(j+k)%4])
				for band in [.21,.33]: part(self,book.position.x,y+band,.49,.255,.041,.035,b)
			var x=-1.26 if j%2 else 1.26
			var vase=part(self,x,y+.74,0,1.,1.,1.,["c2ab8e","79948c","d3b995"][j])
			vase.mesh=SphereMesh.new()
			vase.mesh.radius=.626
			vase.mesh.height=1.29
			vase.material_override.roughness=.24
			round_part(self,x,y+.157,0,.33,.114,"9b856c",.36)
			round_part(self,x,y+1.431,0,.267,.32,"c6ae91",.184)
			round_part(self,x,y+1.604,0,.21,.038,b)
			round_part(self,x,y+1.624,0,.164,.008,"291d17")
			var led=OmniLight3D.new()
			add_child(led)
			led.position=Vector3(0,y+2.04,.49)
			led.light_color=Color("ffbd75")
			led.light_energy=1.18
			led.omni_range=3.42
