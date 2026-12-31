extends RefCounted
# Index order follows watersheds.SITES. Channels share the same signed bank
# coordinate for ground, water, current, fish homes and chart sampling.
const MEANDER=[.146,.17,.081,.126,.119,.158,.071]
const SPAN=[4.9,4.3,6.6,5.2,5.8,4.7,8.2]
const FLOW=[.94,1.23,.87,1.08,1.31,1.14,.29]
const GRADE=[.48,.98,.21,.27,.36,.61,.065]
const HAZE=[.012,.026,.009,.011,.014,.021,.014]

static func dress(w,k):
	for section in range(-7,7):
		for side in [-1.,1.]:
			for j in 38:
				var z=section*24.+j*.63
				var cx=w.bend(z)
				var span=w.width(z)
				var bank=cx+side*span
				if side<0 and absf(z-16.)<1.7: continue
				var x=cx+side*span*w.rand(.64,1.08)
				if j%2==0:
					w.stone(x,z,w.rand(.12,.68) if k!=6 else w.rand(.08,.22))
				for i in 10:
					var u=cx+side*span*w.rand(.08,1.02)
					var size=w.rand(.034,.093) if absf(u-cx)<span*.57 else w.rand(.062,.2)
					var hue=["758075","667671","d4bda2","98a8a0","a29275","535e54","926941"][k]
					w.piece("boulder",Vector3(u,w.ground(u,z)-size*.27,z),Vector3(size,size*.5,size*.76),Color(hue).darkened(w.rand(0.,.37)),Vector3(.2,u,.16))
				w.plants(bank+side*w.rand(-.25,.84),z,false)
				if j%4==0: w.plants(bank-side*w.rand(.7,1.54),z,true)
				if j%5==2:
					var inset=cx+side*span*w.rand(.29,.58)
					for leaf in 6:
						var pos=Vector3(inset+w.rand(-.23,.23),0,z+w.rand(-.2,.2))
						pos.y=w.ground(pos.x,pos.z)+.023
						w.piece("litter",pos,Vector3(.031,.024,.081),"97943c" if k==6 else "58884c",Vector3(.49,pos.x+leaf,.17))
				if j%6==0:
					var tx=bank+side*w.rand(1.5,6.9)
					if k not in [2,3,4] or j%18==0: w.tree_at(tx,z)
					if k in [1,5,0,6]: w.tree_at(tx+side*6.,z)
					var far_x=side*w.rand(44.,59.)
					var h=w.rand(5.,16.)+4.*cos(section)
					w.piece("boulder",Vector3(far_x,w.ground(far_x,z)-3.,z),Vector3(9.,h,11.),"558776" if k!=2 else "859fa5",Vector3(.2,z,.18))
				var p=Vector3(bank+side*.85,0,z)
				p.y=w.ground(p.x,z)
				match k:
					0:
						if j%8==0: w.stone(p.x,z,w.rand(.5,1.28))
					1:
						if j%8<4: bamboo(w,p)
						if j%6==4: w.piece("boulder",p+Vector3(side*3.,1.,0),Vector3(2.,w.rand(2.8,6.),2.9),"697263",Vector3(.04,z,.15))
					2:
						if j%9==0:
							w.piece("boulder",p+Vector3(side*3.,0,0),Vector3(2.,w.rand(1.2,4.),2.2),"c4b49b",Vector3(.1,z,.25))
						for i in 5:
							var tip=p+Vector3(w.rand(-.29,.29),w.rand(.64,1.4),w.rand(-.28,.28))
							w.limb(p,tip,.012,"928d46")
							w.piece("petal",tip,Vector3(.04,.19,.053),"fff1be",Vector3(.2,0,-.48))
					3:
						if j%13==5 or j==9 and side>0: palm(w,p,side)
					4:
						for i in 9:
							var u=bank+side*(1.8+i*1.16)
							var q=Vector3(u,w.ground(u,z),z)
							var size=.73+.14*sin(2.2*z+i)
							w.piece("tuft",q,Vector3(.78,size*1.57,.84),"899537",Vector3(0,z,.14*side))
							for l in 4:
								var a=u+w.rand(-.42,.42)
								var b=z+.14*l-.22
								var root=Vector3(a,w.understory.height(a,b)-.035,b)
								var turn=Vector3(.06,l*2.4+z,.13*side)
								var height=size+.091*cos(l+z*4.)
								w.piece("tuft",root,Vector3(.54,height*1.23,.61),"b5a83d" if l%2 else "97a134",turn)
								w.piece("rice",root,Vector3.ONE*height,"e9bc53" if i%3 else "d8b855",turn)
					5:
						if j%12==3: banyan(w,p,side)
					6:
						if j%13==0:
							var end=p+Vector3(-side*w.rand(2.6,4.8),-.19,1.5)
							w.limb(p,end,.22,"603d2a")
							for l in 4:
								var fork=p.lerp(end,.39+l*.19)
								w.limb(fork,fork+Vector3(-.37*side,w.rand(.23,.75),w.rand(-1.2,.4)),.069,"705039")
						if j%9<5:
							var pad=Vector3(bank-side*w.rand(1.,2.5),.037,z)
							w.piece("litter",pad,Vector3(.33,.012,.27),"619642",Vector3(0,z,0))
							if j%9==0:
								for l in 9:
									var a=TAU*l/9.
									w.piece("petal",pad+Vector3(.064*sin(a),.065,.064*cos(a)),Vector3(.04,.025,.086),"ffc1c9",Vector3(-.6,a,0))
								w.piece("petal",pad+Vector3.UP*.084,Vector3.ONE*.045,"ffb22e")
		w.flush()
	if k==0: bridge(w,2.)
	if k==4:
		for z in [-102.,6.,98.]: mill(w,z)
	w.flush()

static func bamboo(w,p):
	var top=p+Vector3(w.rand(-1.,1.),w.rand(3.,8.),.5)
	w.limb(p,top,.063,"64843a")
	for j in 8:
		var node=p.lerp(top,.13+j*.119)
		w.limb(node,node+Vector3.UP*.046,.079,"aeb554")
		if j<3: continue
		for i in 4:
			var a=i*1.4+j
			w.piece("petal",node+Vector3(.29*sin(a),.03,.29*cos(a)),Vector3(.091,.056,.44),"7ea538",Vector3(.3,a,0))

static func palm(w,p,side):
	var h=w.rand(4.,7.)
	var last=p
	for i in range(1,11):
		var t=i*.1
		var next=p+Vector3(-1.45*side*t*t,t*h,t*.54)
		w.limb(last,next,.177-.052*t,"876045")
		last=next
	w.trunks.append([p,.18])
	for j in 11:
		var a=j*2.4
		var dir=Vector3(sin(a),0,cos(a))
		var rise=w.rand(.33,1.)
		var prev=last
		for i in 13:
			var t=i/12.
			var q=last+dir*(2.75*t)+Vector3.UP*(3.9*t*(rise-t*.98))
			if i: w.limb(prev,q,.038*(1.-t*.78),"727d3e")
			prev=q
			for sign_v in [-1.,1.]:
				var l=(1.-t*.84)*.91
				w.piece("blade",q,Vector3(.111*l,l,l),"749943" if j%2 else "477745",Vector3(-1.13-t*.45,a+PI+sign_v*.97,0))

static func banyan(w,p,side):
	var top=p+Vector3(side,7.,.64)
	w.limb(p,top,.53,"553e2e")
	w.trunks.append([p,.54])
	w.piece("leaf",top,Vector3(4.,2.5,3.9),"326b47")
	for i in 7:
		var toe=p+Vector3(1.98*cos(i),0,1.89*sin(i))
		toe.y=w.ground(toe.x,toe.z)-.29
		var knee=toe.lerp(p,.47)+Vector3.UP*.42
		w.limb(toe,knee,.161,"614131")
		w.limb(knee,p.lerp(top,.30),.239,"684732")
		for j in 4:
			var root=toe.lerp(p,.34+.16*j)
			root.y=w.ground(root.x,root.z)-.22
			w.limb(root,knee.lerp(p.lerp(top,.30),.21*j),.15+.057*j,"593928")
	var branch=top+Vector3(-side*5.,-.67,0)
	w.limb(top,branch,.22,"493a30")
	for i in 3:
		var last=top
		for j in range(1,15):
			var t=j/14.
			var point=top.lerp(branch,t)+Vector3(0,-(1.5+i)*sin(PI*t),.3*sin(t*9.+i))
			w.limb(last,point,.037,"486329")
			w.piece("petal",point,Vector3(.12,.2,.069),"75ae44",Vector3(.24,j,.31))
			last=point

static func bridge(w,z):
	var c=w.bend(z)
	var span=w.width(z)+1.4
	for i in range(-24,25):
		var u=i/24.
		var p=Vector3(c+span*u,.35+1.73*(1.-u*u),z)
		var rot=Vector3(0,0,atan(-3.46*u/span))
		w.piece("timber",p,Vector3(span*.049,.54,1.81),"857566" if i%3 else "a2917b",rot)
		for side in [-.86,.86]:
			var rail=p+Vector3(0,.86,side)
			w.piece("timber",rail,Vector3(span*.05,.091,.095),"814626",rot)
			if i%4==0:
				w.limb(rail-Vector3.UP*.68,rail+Vector3.UP*.16,.078,"683e29")
				w.piece("boulder",rail+Vector3.UP*.16,Vector3.ONE*.11,"e8af62")

static func mill(w,z):
	var hub=Vector3(w.bend(z)+w.width(z)*.88,1.71,z)
	w.trunks.append([hub,.58])
	for side in [-.42,.42]:
		var center=hub+Vector3.RIGHT*side
		w.limb(center-Vector3.UP*2.64,center,.14,"573423")
		for j in 28:
			var a=j*TAU/28.
			var rim=center+Vector3(0,cos(a),sin(a))*2.
			if j%2==0: w.limb(center,rim,.055,"874824")
			w.piece("timber",rim,Vector3(.11,.12,.46),"633524",Vector3(a,0,0))
			if side>0: w.piece("timber",rim-Vector3.RIGHT*.42,Vector3(.88,.33,.082),"ad6935",Vector3(a+.22,0,0))
	w.limb(hub-Vector3.RIGHT*.76,hub+Vector3.RIGHT*2.,.23,"65452c")
