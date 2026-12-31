extends RefCounted
# One indexed shell per model shared across traffic. The longitudinal axis is +X.
const PAINT=.04
const BLACK=.09
const GLASS=.19
const METAL=.32
const DARK="14191c"
const TRIM="949da1"
const HUB=.146
const R=.182
var st=SurfaceTool.new()
var enamel
var roof
var aft
var front
var boot
var wheel_uv=Vector2(0.,-1.)

func dye(hex,kind):
	var color=Color(hex).srgb_to_linear()
	color.a=kind
	st.set_color(color)
	st.set_uv(wheel_uv)

func face(a,b,c,d,normal):
	st.set_normal(normal)
	for v in [a,b,c,a,c,d]:st.add_vertex(v)

func box(p,size,hex,kind=BLACK,b=Basis.IDENTITY):
	dye(hex,kind)
	for j in 3:
		var u=b[(j+1)%3]*size[(j+1)%3]*.5
		var v=b[(j+2)%3]*size[(j+2)%3]*.5
		for side in [-1.,1.]:
			var n=b[j]*side
			var o=p+n*size[j]*.5
			face(o-u-v,o+u-v,o+u+v,o-u+v,n)

func edge(a,b,w,hex,kind=BLACK):
	box((a+b)*.5,Vector3(w,a.distance_to(b)+w*.24,w),hex,kind,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

# Average tangents on a regular patch, keeping creases between adjoining panels.
func skin(grid,axis,hex,kind):
	dye(hex,kind)
	var last=[]
	for i in grid.size():
		var row=grid[i]
		var now=[]
		for j in row.size():
			var dx=grid[mini(i+1,grid.size()-1)][j]-grid[maxi(0,i-1)][j]
			var dy=row[mini(j+1,row.size()-1)]-row[maxi(j-1,0)]
			var normal=dx.cross(dy).normalized()
			if normal.dot(axis)<0.:normal=-normal
			if normal.length_squared()<.5:normal=axis
			now.append([row[j],normal])
			if i*j>0:
				for pair in [last[j-1],last[j],now[j],last[j-1],now[j],now[j-1]]:
					st.set_normal(pair[1])
					st.add_vertex(pair[0])
		last=now

func width(x):
	return .451+.018*exp(-pow((absf(x)-.73)/.23,2))-.072*smoothstep(.92,1.132,absf(x))

func belt(x):
	return .482-.071*smoothstep(.51,1.18,x)+.015*sin(x*3.6+.34)-.043*smoothstep(.92,1.17,-x)

const SECTIONS=[-.962,-.9,-.79,-.6,-.37,0.,.37,.6,.79,.9,.962]
func deck(x,f):
	var hump=.03*(1.-f*f)+.011*exp(-pow((absf(f)-.77)*17.,2))
	return Vector3(x,belt(x)+hump,width(x)*f)

func body():
	var stations=[-1.12,-1.107,-1.065,-1.0,-.938]
	for cx in [-.709,.709]:
		if cx>0.:stations.append_array([-.42,-.25,-.08,.12,.32,.439])
		for i in 17:stations.append(cx-.208*cos(i*PI/16.))
	stations.append_array([.938,1.,1.065,1.107,1.12])
	var panel=[]
	for x in stations:
		var row=[]
		for f in SECTIONS:row.append(deck(x,f))
		panel.append(row)
	skin(panel,Vector3.UP,enamel,PAINT)
	box(Vector3(0,.102,0),Vector3(2.08,.075,.716),DARK)
	var seams={}
	for s in [-1.,1.]:
		var side=Vector3.BACK*s
		var rows=[]
		var liner=[]
		for x in stations:
			var dx=absf(absf(x)-.709)
			var arch=dx<=.2081
			var lower=HUB+sqrt(maxf(0.,.208*.208-dx*dx)) if arch else .108
			var upper=belt(x)
			var w=width(x)
			var row=[]
			for pair in [[0.,-.021],[.083,-.002],[.31,.003],[.58,-.009],[.81,.004],[.92,.001],[1.,-.017]]:
				var flare=.016*exp(-pow((absf(x)-.709)*5.,2))*pow(1.-pair[0],2)
				row.append(Vector3(x,lerpf(lower,upper,pair[0]),s*(w+pair[1]+flare)))
			row[-1]=deck(x,.962*s)
			rows.append(row)
			liner.append([row[0],Vector3(x,lower-.008,s*.332),Vector3(x,.096,s*.325)])
		seams[s]=rows
		skin(rows,side,enamel,PAINT)
		skin(liner,side,DARK,BLACK)
		edge(Vector3(-.48,.114,s*.448),Vector3(.48,.114,s*.448),.024,DARK)
		for x in [-.484,-.12,.463]:
			var prev
			for j in 7:
				var u=j/6.
				var p=Vector3(x+.032*sin(PI*u),lerpf(.134,belt(x)-.02,u),s*(width(x)+.004))
				if j>0:edge(prev,p,.0031,DARK)
				prev=p
		for x in [-.37,-.015]:
			box(Vector3(x,.414,s*(width(x)+.008)),Vector3(.106,.017,.018),TRIM,METAL)
		for cx in [-.709,.709]:wheel(cx,s)
		# A stalk, a rounded painted cap and dark mirror glass.
		edge(Vector3(.398,.498,.386*s),Vector3(.38,.529,.506*s),.028,DARK)
		var shell=[]
		for i in 7:
			var t=i/6.
			var band=[]
			for j in 10:
				var a=TAU*j/9.
				band.append(Vector3(.346+t*.083,.55+.035*cos(a)*sqrt(1.-t*t*.98),s*(.507+.06*sin(a)*sqrt(1.-t*t*.98))))
			shell.append(band)
		skin(shell,Vector3.RIGHT,enamel,PAINT)
		box(Vector3(.344,.55,s*.507),Vector3(.009,.052,.094),"506068",METAL)
	for s in [-1.,1.]:
		var nose=[]
		for f in SECTIONS:
			var u=f/.962
			var span=width(1.12)*u
			var y=belt(s*1.12)+.031*(1.-u*u)
			var x=s*(1.12+.027*(1.-u*u))
			nose.append([Vector3(x*.959,.098,span*.93),Vector3(x,.162,span),Vector3(x,.246,span),Vector3(x*.997,y-.064,span),deck(s*1.12,f)])
		for end in [-1,0]:
			var rim=seams[-1. if end==0 else 1.][-1 if s>0. else 0]
			var lip=nose[end]
			skin([rim,[lip[0],lip[1],lip[2],lip[2].lerp(lip[3],.54),lip[3],lip[3].lerp(lip[4],.63),lip[4]]],Vector3.RIGHT*s,enamel,PAINT)
		skin(nose,Vector3.RIGHT*s,enamel,PAINT)
		box(Vector3(1.13*s,.164,0),Vector3(.039,.083,.635),DARK)
		box(Vector3(1.12*s,.115,0),Vector3(.052,.022,.72),"414746",METAL)
		for side in [-1.,1.]:
			var lamp="f5f8ff" if s>0. else "bc1714"
			var y=.333 if s>0. else .378
			var a=Vector3(s*1.141,y,side*.196)
			var b=Vector3(s*1.121,y+.022,side*.382)
			var c=Vector3(s*1.003,y+.049,side*.439)
			for pair in [[a,b],[b,c]]:
				edge(pair[0],pair[1],.051,"1b2227")
				var offset=Vector3(.021*s,.017,.014*side)
				edge(pair[0]+offset,pair[1]+offset,.015,lamp,.6)
			for i in 3:
				box(Vector3(s*1.151,y-.003+i*.003,side*(.227+i*.044)),Vector3(.022,.026,.025),lamp,.56)
	box(Vector3(1.146,.291,0),Vector3(.024,.112,.38),"0a1015")
	for j in 6:box(Vector3(1.16,.246+j*.018,0),Vector3(.007,.004,.354),TRIM,METAL)
	for s in [-1.,1.]:
		box(Vector3(1.163*s,.245,0),Vector3(.009,.055,.184),"a4acae",METAL)
		for j in 6:box(Vector3(1.169*s,.245,.021*(j-2.5)),Vector3(.003,.026,.009),"343b40")

func cabin(k):
	var rows=[]
	for i in 13:
		var u=i/12.
		var x=lerpf(aft,front,u)
		var row=[]
		for j in 13:
			var f=j/6.-1.
			row.append(Vector3(x,roof+.042*sin(PI*u)+.021*(1.-f*f),f*(.333+.018*sin(PI*u))))
		rows.append(row)
	skin(rows,Vector3.UP,enamel,PAINT)
	for end in [-1.,1.]:
		var glass=[]
		var top=front if end>0 else aft
		var foot=.674 if end>0 else boot
		for i in 8:
			var u=i/7.
			var row=[]
			for j in 13:
				var f=j/6.-1.
				var x=lerpf(foot,top,u)+end*(.041*(1.-u)*(1.-f*f)+.014*sin(PI*u))
				var y=lerpf(belt(foot)+.014,roof,u)+.021*(1.-f*f)
				row.append(Vector3(x,y,f*lerpf(.418,.333,u)))
			glass.append(row)
		skin(glass,Vector3.UP,"172e38",GLASS)
		for i in [0,7]:
			for j in 12:edge(glass[i][j],glass[i][j+1],.014,DARK)
	for s in [-1.,1.]:
		var pane=[]
		for i in 13:
			var u=i/12.
			var row=[]
			var a=lerpf(boot,.674,u)
			var b=lerpf(aft,front,u)
			for j in 7:
				var t=j/6.
				var z=lerpf(.418,.333+.018*sin(PI*u),t)+.012*sin(PI*t)
				row.append(Vector3(lerpf(a,b,t),lerpf(belt(a)-.005,roof+.042*sin(PI*u),t),z*s))
			pane.append(row)
		skin(pane,Vector3.BACK*s,"203642",GLASS)
		for i in [0,5,12]:
			for j in 6:
				edge(pane[i][j],pane[i][j+1],.05 if i==0 else .032,DARK if i==5 else enamel,BLACK if i==5 else PAINT)
		for j in [0,6]:
			for i in 12:
				edge(pane[i][j],pane[i+1][j],.023,DARK)
				edge(pane[i][j]+Vector3.BACK*s*.013,pane[i+1][j]+Vector3.BACK*s*.013,.009,TRIM,METAL)
	if k==3:
		box(Vector3(-.086,roof+.071,0),Vector3(.146,.036,.297),DARK)
		box(Vector3(-.086,roof+.105,0),Vector3(.112,.041,.26),"ffce72",.49)

func wheel(x,s):
	var center=Vector3(x,HUB,s*.421)
	var prev
	for i in 25:
		var a=TAU*i/24.
		var d=Vector3(cos(a),sin(a),0)
		var curr=[]
		for pair in [[.001,.035],[.079,.035],[.103,.046],[.12,.058],[.137,.06],[.164,.056],[R,.037],[R,-.044],[.16,-.064]]:
			curr.append(center+d*pair[0]+Vector3.BACK*s*pair[1])
		if i:
			for j in 8:
				dye(["363836","171c1e","adb7bc","242423","16181a","1c1d1f","131617","1e2021"][j],METAL if j==2 else BLACK)
				var n=Vector3.BACK*s if j<5 else (d+Vector3.BACK*s*(.65 if j==5 else 0.)).normalized()
				face(prev[j],prev[j+1],curr[j+1],curr[j],n)
		prev=curr
	wheel_uv=Vector2(x,HUB)
	for i in 10:
		var angle=TAU*i/10.
		var dir=Vector3(cos(angle),sin(angle),0)
		var p=center+Vector3.BACK*s*.055
		edge(p+dir*.016,p+dir.rotated(Vector3.BACK,.107)*.116,.014,"c7cace",METAL)
	box(center+Vector3.BACK*s*.059,Vector3(.045,.045,.017),"767d81",METAL)
	wheel_uv=Vector2(0.,-1.)

func build(k):
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	enamel=["d2d2ca","792329","24515c","c99950","394450"][k]
	roof=[.682,.641,.77,.694,.739][k]
	aft=[-.441,-.421,-.79,-.484,-.61][k]
	front=[.247,.184,.31,.24,.264][k]
	boot=[-.879,-.951,-1.019,-.823,-.97][k]
	body()
	cabin(k)
	st.index()
	return st.commit()
