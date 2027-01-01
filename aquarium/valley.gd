extends RefCounted

const Hills=preload("res://hillside.gd")

static func build(view,half):
	if view.forest:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for row in 107:
			var z=(row-53)*(3.+.16*absf(row-53))
			for col in 107:
				var x=(col-53)*(3.+.16*absf(col-53))
				var k=row*107+col
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x,Hills.level(x,z,true),z))
				if row>0 and col>0:
					for q in [k-108,k-1,k,k,k-107,k-108]: st.add_index(q)
		view.shape(view,st.commit(),Vector3.ZERO,Vector3.ONE,view.recess(view.material(preload("res://forest_floor.gdshader"))))
	var grove=preload("res://copse.gd").new()
	var rng=RandomNumberGenerator.new()
	rng.seed=88231
	var deck_l=-half-87.
	var deck_r=-half
	var west=deck_l if not view.terrace else -15.
	var east=half+270. if not view.terrace else 15.
	var grass=[]
	var petals=[]
	# A sunlit glade alongside the deck, bowed crowns at the perimeter and
	# broken ridges in the distance. All positions are in window-local space.
	for i in (346 if view.forest else 233):
		var x=rng.randf_range(-301.,350.)
		var z=rng.randf_range(-243. if view.forest else -80.,299.)
		if i<36:
			x=west+rng.randf_range(-42.,66.)
			z=rng.randf_range(52.,144.)
		if z< -5. and z> -91. and absf(x)<92.: continue
		if x>west-17. and x<east+18. and z> -42. and z<125.:
			if not (x<deck_r-21. and z>55.): continue
		if not view.forest and z< -35. and x> -95. and x<80.: continue
		var p=Vector3(x,Hills.level(x,z,view.forest)-.65,z)
		var height=rng.randf_range(14.,40.) if view.meadow else rng.randf_range(21.,62.)
		if z<125. and z> -42.: height=minf(35.,height)
		if i%6==1: height*=.49
		grove.plant(p,height,true,true)
		if i<36: grove.plant(p+Vector3(3.,-.37,2.),height*.16,false,true)
	if view.forest:
		# Stagger the far canopy so there is no straight skyline or central gap.
		for tier in 4:
			for j in 23:
				var angle=-1.24+2.48*(j+rng.randf())/23.
				var r=89.+tier*24.+rng.randf_range(-6.,6.)
				var x=sin(angle)*r
				var z=-cos(angle)*r-14.
				if z> -43.: continue
				var h=rng.randf_range(28.,68.) if j%3 else rng.randf_range(12.,29.)
				grove.plant(Vector3(x,Hills.level(x,z,true)-.63,z),h,true,true)
	for i in (1900 if view.quiet else 5100):
		var x=rng.randf_range(west-45.,deck_r+5.)
		var z=rng.randf_range(32.6,94.)
		if i%3==0:
			x=rng.randf_range(west-57.,west-.2)
			z=rng.randf_range(-46.,44.)
		var root=Vector3(x,Hills.level(x,z,view.forest)-.07,z)
		var h=rng.randf_range(.67,2.)*(.81+.23*sin(x*.29+z*.35))
		var hue=Color("426430").lerp(Color("b8ad53"),rng.randf()*.79)
		var pose=Basis(Vector3.UP,TAU*rng.randf())
		view.piece(grass,root,Vector3(1.6,h,1.6),hue.srgb_to_linear(),pose)
		if i%6==1 and sin(x*.32-z*.22)>.21:
			view.piece(petals,root+Vector3.UP*h*.68,Vector3.ONE*.48,Color("ffd15e" if i%4==1 else "fff3d5").srgb_to_linear(),pose)
	# Low tussocks along the window line, outside the house and terrace.
	for i in (2500 if view.quiet else 6800):
		var x=rng.randf_range(-89.,161.)
		var z=rng.randf_range(-40.,-9.7)
		if view.terrace or (x>deck_l and x<deck_r and z> -25.): continue
		if not view.forest and absf(x-Hills.trail(-z))<3.4: continue
		var cluster=.5+.27*sin(.61*x+.27*z)+.21*cos(.32*x-.57*z)
		var y=Hills.level(x,z,view.forest)
		var hue=Color("294e25" if view.forest else "586e27").lerp(Color("a6ab49"),rng.randf()*.68)
		var pose=Basis(Vector3.UP,TAU*rng.randf())
		view.piece(grass,Vector3(x,y-.085,z),Vector3(1.6,.36+1.36*cluster,1.6),hue.srgb_to_linear(),pose)
	var green=view.material(preload("res://landscape.gdshader"))
	green.set_shader_parameter("meadow",true)
	view.batch(Hills.spray(7),green,grass)
	view.batch(Hills.spray(5,true),green,petals)
	var leaves=view.material(preload("res://landscape.gdshader"))
	leaves.set_shader_parameter("grove",true)
	grove.bake(view,leaves,true)
