extends RefCounted
const DRAGONS=[35,36,37,38,39,40,41,42,43]
const BROOD=[37,39,40,41,43]
const CARDS=[
	"Channa pyrophthalmus · 冰火\n眼下橙斑，钢蓝唇，短距突进",
	"Channa bipuli · 蓝月光原型\n眼后细点，蓝帆白边，警戒范围大",
	"Channa barca · 巴卡\n低位伏守，橙胸鳍带斑，侧身看青金鳞",
	"Channa pleurophthalma · 七彩海象\n金环眼斑，偏爱开阔水域，偶尔同行",
	"Channa stewartii · 鬼王原型（巴卡二型）\n体侧点列，蓝尾浅缘，近域守点"
]
const TITLES=["焰冠","霜弦","鎏金碧玺","日环","星罗"]
static func traits(e):
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(str(int(e.id))+"|"+str(e.get("uid","preview")))
	var rare=e.get("elite",false)
	return {
		"sail":rng.randf_range(1.08 if rare else .88,1.16),
		"fan":rng.randf_range(1.1 if rare else .92,1.18),
		"density":rng.randf_range(.91 if rare else .56,.99),
		"order":rng.randf_range(.90 if rare else .44,.98),
		"pattern":rng.randf_range(1.,87.),
		"patch":rng.randf_range(.22,.8) if rare or rng.randf()<.09 else 0.
	}

const KEYS=["sail","fan","density","order","metal"]
const NAMES=["帆比","尾幅","点密","匀度","金属光"]
const LOW=[.79,.82,.36,.27,.28]
const HIGH=[1.31,1.27,1.,1.,1.]

static func complete(e):
	var seed_traits=traits(e)
	if not e.has("plumage"): e.plumage=seed_traits
	var v=e.plumage
	v.merge(seed_traits)
	v.merge({"metal":(.82 if e.get("elite",false) else .44)+fmod(v.pattern,.17 if e.get("elite",false) else .45),"mutation":""})

# Each attribute segregates separately. Variation is measured in units of
# the species range so a small tail gain is as attainable as a colour gain.
static func offspring(a,b,rng):
	var v={"pattern":rng.randf_range(1.,87.),"patch":0.,"mutation":""}
	for i in KEYS.size():
		var k=KEYS[i]
		var span=HIGH[i]-LOW[i]
		var inherited=lerpf(a[k],b[k],rng.randf_range(.16,.84))
		v[k]=clampf(inherited+rng.randfn(0.,span*.067),LOW[i],HIGH[i])
	var donor=a if rng.randf()<.5 else b
	if donor.patch>0. and rng.randf()<.36: v.patch=donor.patch
	if rng.randf()<.025:
		var i=rng.randi_range(0,5)
		if i==5:
			v.patch=rng.randf_range(.18,.8)
			v.mutation="异帆"
		else:
			v[KEYS[i]]=minf(HIGH[i],v[KEYS[i]]+.21*(HIGH[i]-LOW[i]))
			v.mutation=["高帆","阔尾","繁星","齐纹","镜鳞"][i]
	return v

static func values(e,spec):
	var v=e.plumage
	var height=spec[4]*v.sail*(.87 if e.female else 1.)
	return ["%.2f"%(height/(2.*spec[1])),"%.2f"%(spec[3]*v.fan/spec[1]),"%d%%"%roundi(v.density*100),"%d%%"%roundi(v.order*100),"%d%%"%roundi(v.metal*100)]

static func label(e,spec):
	return "帆 %s   尾 %s   点密 %s   匀度 %s   金属光 %s"%values(e,spec)
