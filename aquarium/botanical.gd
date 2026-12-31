extends "res://sill.gd"
# Stable mesh keys in Sill.parts; the six tabletop species share their
# actual cached meshes with the tank, not miniature showroom replicas.
const FORMS=[0,1,2,4,5,6,7,8,9,10,11,12]
const FINISH=[0,2,1,2,1,3,1,0,3,1,0,2]
const SIZE=[1.21,1.18,1.08,1.13,1.17,1.17,1.92,1.88,1.88,1.12,1.09,1.16]

func build_plant(host,id,item):
	var index=id-29
	var form=FORMS[index]
	var pot=Node3D.new()
	host.add_child(pot)
	pot.scale=Vector3.ONE*SIZE[index]
	install(pot,"Planter",Vector3i(-1,FINISH[index],0))
	install(pot,"Leaves",Vector3i(form,-1,0))
	if id>=38:
		var height=item[4]
		pot.position.y=height-3.64
		var knot=Vector3.UP*(height-.35)
		host.round_part(host,0,height-.07,0,.21,.14,"745637")
		host.round_part(host,0,height-.24,0,.072,.29,"cd9d58")
		for i in 3:
			var angle=i*TAU/3.+.45
			var p=Vector3(sin(angle),0.,cos(angle))*.71*SIZE[index]
			var corner=p+Vector3.UP*(pot.position.y+.94*SIZE[index])
			host.beam(host,knot,corner,.036,"d4ae77")
			host.beam(host,corner,Vector3.UP*pot.position.y,.039,"c7985b")
	return pot

func blade(base,tip,wide,width,arch,tint,shape,twist=0.):
	var n=8 if shape==8 or shape==11 else 18
	var across=wide.normalized()
	var axis=(tip-base).normalized()
	for j in n+1:
		var v=float(j)/n
		var arc=maxf(0.,sin(PI*v))
		var dir=across.rotated(axis,twist*v)
		var origin=base.lerp(tip,v)+arch*arc
		var span=width*pow(arc,.49)
		if shape==7: span*=1.+.11*sin(v*9.)+.046*sin(v*26.)
		if shape==10: span=width*(.7+.3*arc)*(sqrt(1.-smoothstep(.72,1.,v)))
		if shape>=11: span*=1.68-1.35*v
		for col in 7:
			var u=(col-3)/3.
			var p=origin+dir*u*span
			p+=dir.cross(axis)*span*(.23*absf(u)-.49*u*u+.086*sin(14.*v)*u)
			if shape>=11: p.y+=width*.47*u*u*(1.-smoothstep(0.,.38,v))
			point(p,tint*(.68+.34*v+.07*absf(u)),Vector2(u,v),col,j,7)

func foliage(k):
	if k<7:
		super.foliage(k)
		return
	var number=[12,10,19,36,11,9][k-7]
	var green=Color(["267551","61963c","285d40","76a338","51806a","3c794f"][k-7]).srgb_to_linear()
	var trunk=Vector3.ZERO
	for i in number:
		var v=(i+.5)/number
		var a=i*2.4+rng.randf_range(-.14,.14)
		var out=Vector3(sin(a),0.,cos(a))
		var side=Vector3(cos(a),0.,-sin(a))
		var c=green*rng.randf_range(.61,1.38)
		var twist=rng.randf_range(-.74,.74)
		var up=Vector3.UP
		if k==7:
			var joint=up*(3.51-2.65*v)+out*(.17+.56*v)
			stalk(out*.19,joint,.041,c)
			blade(joint,joint+up*(2.02-1.85*v)+out*(.61+.49*v),side,.356,up*.32,c,k,twist)
		elif k==8:
			var root=out*.25
			var elbow=up*(2.91-1.85*v)+out*.39
			stalk(root,elbow,.035,c)
			var prev=elbow
			for j in 11:
				var t=(j+1.)/11.
				var mid=elbow+out*(.47+.99*v)*t+up*((2.46-2.73*v)*t+.48*sin(t*PI))
				stalk(prev,mid,.019,c)
				for d in [-1.,1.]:
					var wag=side*d*(1.-t*.63)+out*.43-up*(.38+.22*t)
					blade(mid,mid+wag,side*.4-out*d,.082,up*.152,c,k,twist)
				prev=mid
		elif k==9:
			var stem=Vector3(.21*sin(v*5.),.78+4.66*v,.113*sin(9.*v))
			stalk(trunk,stem,.063-.031*v,Color("92613e").srgb_to_linear())
			trunk=stem
			var joint=stem+out*.26+up*.16
			stalk(stem,joint,.032,Color("b55335").srgb_to_linear())
			blade(joint,joint+out*(1.16-.38*v)+up*(v-.67),side,.293,up*.32,c,k,twist)
			if i==number-1: blade(stem,stem+up*.45+out*.12,side,.076,out*.045,Color("be4431").srgb_to_linear(),k)
		elif k==10:
			blade(out*.08,out*(.41+1.24*v)+up*(1.27-3.82*v),side,.095,up*(.28+1.32*v)+out*.16,c,k,twist)
		else:
			var prev=out*.22
			var count=rng.randi_range(6,12)
			var spread=.17 if k==11 else .31
			for j in count:
				var t=(j+1.)/count
				var p=out*(.78+.24*t)+side*.12*sin(7.*t+a)+up*(.24-(3.78 if k==11 else 3.17)*pow(t,1.38)*(.62+.37*absf(sin(5.*a))))
				if j==0: p=out*.75+up*.22
				stalk(prev,p,.014,c*.82)
				var lean=side*(1. if j%2 else -1.)
				blade(p,p+lean*spread*1.28+out*.16-up*spread*1.58,side,spread,out*.068,c,k,twist)
				prev=p
