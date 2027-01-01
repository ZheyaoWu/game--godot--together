extends RefCounted

# Facing the court, local depth increases towards the interior, z runs along the facade.
var shell
var wall
var LIME
var WOOD
var OAK
var FRAME
var COPPER

func part(kind,x,y,z,w,h,d,tint,tilt=Vector3.ZERO):
	shell.fitting(kind,Vector3(wall+x,y,z),Vector3(w,h,d),tint,tilt)

func glazing(x,a,b,sill,head,count,open_panel):
	var mid=(a+b)*.5
	var y=(head+sill)*.5
	var pitch=(b-a)/count
	for side in [-1.,1.]:
		part(6,x,y,mid+side*(b-a)*.5,.57,head-sill+.53,.31,OAK)
		var edge=y+side*(head-sill)*.5
		part(6,x,edge,mid,.7,.26,b-a,WOOD)
		part(4,x-.28,edge-side*.13,mid,.084,.067,b-a,COPPER)
	for i in count:
		var z=a+(i+.5)*pitch
		var slide=i==open_panel
		# The casement slides parallel to the wall, behind the adjacent fixed pane.
		if slide: z+=pitch*.73
		var track=x+(.18 if slide else -.026)
		part(8,track,y,z,.039,head-sill-.18,pitch-.08,"82c6ce")
		for s in [-1.,1.]:
			part(4,track,y,z+s*(pitch-.08)*.5,.14,head-sill,.08,FRAME)
		if slide:
			part(4,track-.11,sill+5.6,z-pitch*.5+.19,.12,1.17,.09,COPPER)
		else:
			part(4,track,head-2.18,z,.13,.103,pitch,FRAME)

func border(x,y,a,b):
	for level in [.12,4.43]:
		part(4,x,y+level,(a+b)*.5,.14,.114,b-a,COPPER)
	var n=ceili((b-a)/6.2)
	for j in n:
		var d=(b-a)/n
		part(8,x,y+2.24,a+d*(j+.5),.066,4.18,d-.07,"8cc7c8")
	for j in n+1: part(4,x,y+2.28,lerpf(a,b,float(j)/n),.124,4.43,.124,FRAME)

func planter(x,y,a,b):
	var length=b-a
	part(7,x,y+.61,(a+b)*.5,1.53,1.22,length,"d6bf9d")
	part(6,x,y+1.23,(a+b)*.5,1.59,.12,length+.07,OAK)
	var leaves=preload("res://copse.gd").new()
	for i in ceili(length*2.6):
		var t=i*2.4
		var p=Vector3(wall+x+.41*cos(t),y+1.48+.24*sin(i*.73),a+.26+i*.375)
		leaves.cluster(p,Vector3(1.8,1.95,2.18),Color(["426d45","7c924d","45604a"][i%3]),4)
		if i%3: continue
		for j in 3+i%6:
			var q=p+Vector3(-.98+.12*sin(j),-.29*j,.2*cos(j*2.))
			leaves.cluster(q,Vector3(.83,.96,1.18),Color("6b914b"),5)
			if j%2: shell.piece(q+Vector3.LEFT*.25,Vector3(.22,.19,.21),"ffaf98",Vector3.ZERO,true)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://sprigs.gdshader")
	leaves.bake(shell,mat)

func build(host,x,start,end,top,bay,main):
	shell=host
	wall=x
	var style=host.style
	LIME=["f3e4cb","fff4de","d6d9c6","ccad89","e2cdae","d4b492","ece7da"][style]
	WOOD=["ad7046","b38867","966846","714532","935f41","ae7247","375144"][style]
	OAK=["65422e","825638","493c30","382926","432d25","362926","222b28"][style]
	FRAME=["324549","547069","283a37","28272c","25333a","293545","213834"][style]
	COPPER=["cc975a","c79454","a38859","e5b864","c89359","ce9844","c5a264"][style]
	var length=end-start
	var mid=(start+end)*.5
	var center=(bay.x+bay.y)*.5
	var span=bay.y-bay.x
	glazing(-.05,bay.x,bay.y,host.SILL,host.HEAD,maxi(3,roundi(span/5.4)),1 if main else 0)
	# A deep reveal, low window seat and slim external sun hood.
	part(7,-.34,host.SILL-.21,center,1.64,.38,span+1.38,LIME)
	part(6,.85,host.SILL-.14,center,1.8,.23,span+.19,WOOD)
	part(7,-1.08,host.HEAD+.36,center,2.97,.48,span+1.92,LIME)
	part(6,-1.23,host.HEAD+.053,center,2.68,.17,span+1.99,OAK)
	for i in (5 if main else 9):
		var z=bay.y+.73-i*.42
		part(6,-.83,4.72,z,1.16,13.5,.17,WOOD,Vector3(0,-.45,0))
	if not main:
		planter(-1.17,-3.56,bay.x+2.,bay.y-1.)
		for i in 3:
			var z=bay.y+3.+i*4.63
			part(7,-.59,4.9,z,1.26,19.97,1.49,"d7bd97")
			part(6,-1.22,4.9,z,.16,19.86,.27,WOOD)
		host.lantern(x-.5,bay.y+5.3)
	# A horizontal shadow gap marks the slab. The two wings have different setbacks.
	var lip=[-6.6,-8.4,-7.7,-9.2,-10.3,-8.,-9.][style] if main else [-3.65,-5.6,-6.8,-4.2,-5.3,-4.2,-5.8][style]
	if main:
		# The actual mezzanine now sits inside the envelope.
		part(6,lip*.5,top-.48,mid,-lip+.24,.34,length+.36,OAK)
		part(7,lip*.5,top+.13,mid,-lip+.53,.88,length+.58,LIME)
		part(4,lip-.31,top+.54,mid,.17,.14,length+.68,COPPER)
		part(7,-.92,15.73,mid,1.83,1.62,length+.18,LIME)
		part(6,-1.24,14.81,mid,1.31,.22,length+.22,WOOD)
		for j in ceili(length/6.):
			part(6,-.51,(top+16.6)*.5,start+2.+j*6.,.81,top-16.6,.29,OAK)
		return
	var deck=top+.74
	part(6,lip*.5,top-.53,mid,-lip+.2,.26,length+.45,OAK)
	part(7,lip*.5,top+.04,mid,-lip+.71,1.03,length+.66,LIME)
	part(4,lip-.31,top+.56,mid,.16,.093,length+.75,COPPER)
	part(6,12.+lip*.5,deck-.14,mid,24.-lip,.28,length+.29,WOOD)
	var a=start+1.22
	var b=end-1.64
	var upper=deck+([17.,18.3,19.9,16.8,18.,17.,18.][style] if main else [15.,16.,17.,15.3,16.,15.,16.][style])
	var depth=17.6 if main else 13.31
	var front=[1.44,2.8,.55,2.3,1.7,2.8,2.2][style] if main else 4.36
	var head=upper-1.01
	var inner_a=a+(.4 if main else 7.8)
	var inner_b=b-(8.8 if main else .9)
	var center_y=(upper+deck)*.5
	var center_z=(inner_a+inner_b)*.5
	part(5,front+depth,center_y,center_z,.51,upper-deck,inner_b-inner_a,"b69b79")
	for edge in [inner_a,inner_b]:
		part(7,front+depth*.5,center_y,edge,depth+.17,upper-deck,.57,LIME)
	part(7,front,upper-.48,center_z,.63,1.1,inner_b-inner_a,LIME)
	glazing(front,inner_a,inner_b,deck+.14,head,ceili((inner_b-inner_a)/5.9),2)
	# Slender curtains, book niche and a daybed behind the open glazing.
	for z in [inner_a+1.,inner_b-1.,center_z+1.8]:
		for j in 9:
			part(5,front+1.14+.11*cos(j*2.8),center_y-.53,z+(j-4)*.218,.23,upper-deck-1.21,.237,"f5ebd5")
	part(6,front+4.,deck+.8,center_z,4.,1.41,9.,OAK)
	part(5,front+4.,deck+1.97,center_z,4.2,.95,9.36,"e1bd92")
	part(5,front+5.7,deck+3.,center_z,.95,2.42,9.38,"637f72")
	for z in [center_z-4.,center_z+4.]:
		part(4,front+2.44,upper-2.34,z,.06,4.68,.06,FRAME)
		part(2,front+2.44,upper-4.51,z,1.31,.86,1.31,"ffcd8b")
	border(lip+.27,deck,start+.3,end-.36)
	for z in [start+.3,end-.36]:
		part(8,(lip+front)*.5,deck+2.2,z,front-lip,4.3,.05,"a6dad8")
		part(4,(lip+front)*.5,deck+4.43,z,front-lip,.12,.15,COPPER)
	var corner=b-3.6 if main else a+3.4
	planter(lip+.93,deck,corner-3.67,corner+3.67)
	# Open pergola beside the projecting roof.
	for side in [-1.,1.]:
		part(6,lip+1.8,center_y,corner+side*3.56,.39,upper-deck,.4,OAK)
	part(6,lip+1.8,upper-.17,corner,.54,.58,8.17,WOOD)
	for i in 12:
		part(6,lip+8.,upper+.28,corner+(i-5.5)*.72,16.32,.41,.22,WOOD)
	if main:
		for i in 7:
			part(6,front-.75,center_y,inner_a+.7+i*.61,1.19,upper-deck,.21,WOOD,Vector3(0,.26,0))
	# Shallow folded standing-seam roof with a lined soffit and continuous drip edge.
	var edge_z=center_z
	var width=inner_b-inner_a+4.2
	var eave=lip-1.34
	var run=front+depth+2.1-eave
	var tilt=[-.089,-.026,-.148,0.,-.053,0.,-.026][style]*(1. if main else .57)
	var roof_mid=upper+.36-tilt*run*.5
	var angle=Vector3(0,0,tilt)
	part(6,eave+run*.5,roof_mid-.28,edge_z,run,.4,width,WOOD,angle)
	part(4,eave+run*.5,roof_mid+.08,edge_z,run+.32,.39,width+.33,FRAME,angle)
	part(6,eave,upper+.22-tilt*run,edge_z,.29,.76,width+.34,FRAME)
	terrace_bays(style,lip,deck,upper,inner_a,inner_b,upper-.02-tilt*(run-2.42))
	for i in ceili(width/.97):
		part(4,eave+run*.5,roof_mid+.33,edge_z-width*.5+i*.97,run,.122,.079,"657675",angle)
	for i in ceili(width/1.38):
		part(6,(front+eave)*.5,upper-.21-tilt*(run-(front-eave)*.5),edge_z-width*.5+i*1.38,front-eave,.25,.142,OAK,angle)
	if main and style!=3:
		part(7,front+9.,upper+1.,inner_b-5.,3.31,6.7,4.62,"dbbf9c")
		part(4,front+9.,upper+4.41,inner_b-5.,3.53,.29,4.85,FRAME)
		part(4,front+9.,upper+5.1,inner_b-5.,3.71,.16,5.11,FRAME)

func terrace_bays(style,lip,deck,upper,a,b,soffit):
	var x=lip+1.08
	var h=soffit-deck
	var mid=(a+b)*.5
	var span=b-a
	match style:
		1,6:
			# Each elliptical arch springs from a stone pier with a brass collar.
			var count=maxi(2,roundi(span/12.))
			var pitch=span/count
			var rise=pitch*.29
			for i in count+1:
				var z=a+pitch*i
				part(7,x,deck+h*.5,z,.78,h,.65,LIME)
				part(7,x,deck+.6,z,1.08,1.21,.94,LIME)
				part(6,x,soffit-rise,z,.88,.16,.91,COPPER)
				if i==count: break
				var last=Vector2(z,soffit-rise)
				for j in range(1,21):
					var t=PI*j/20.
					var tip=Vector2(z+.5*pitch*(1.-cos(t)),soffit-rise+sin(t)*(rise-.44))
					var p=(last+tip)*.5
					part(7,x,p.y,p.x,.76,.63,tip.distance_to(last)+.09,LIME,Vector3(-(tip-last).angle(),0,0))
					last=tip
			part(7,x,soffit-.16,mid,.91,.48,span+.98,LIME)
		2,5:
			# Timber fins shade alternate bays, leaving the centre open.
			for end in [a,b-4.8]:
				for i in 6:
					part(6,x,deck+h*.5,end+i*.96,2.2,h,.22,WOOD,Vector3(0,.37,0))
			part(6,x,soffit-.27,mid,1.11,.61,span+2.,OAK)
			planter(lip+1.12,deck,a+.68,a+6.82)
			for j in ceili(span/1.23):
				part(6,x-.89,soffit-.12,a+j*1.23,4.12,.29,.17,WOOD,Vector3(0,0,-.148))
		3,4:
			part(6,x-1.14,upper-.24,mid,4.47,.99,span+5.2,FRAME)
			part(2,x-3.38,upper-.54,mid,.065,.087,span+4.91,"ffcb84")
			for side in [-1.,1.]:
				part(6,x,deck+h*.5,mid+side*span*.5,2.63,h,.74,FRAME)
			for j in 21:
				part(6,x,deck+1.3+j*.71,b-3.94,.67,.29,7.82,WOOD,Vector3(0,0,-.28))
			for z in [b-7.73,b-4.26]:
				part(6,x,deck+h*.5,z,.35,h,.24,FRAME)
