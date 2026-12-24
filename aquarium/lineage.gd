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

static func label(e,spec):
	var v=e.plumage
	var height=spec[4]*v.sail*(.87 if e.female else 1.)*1.22*1.07
	var result="帆比 %.2f   尾幅 %.2f"%[height/(2.*spec[1]),spec[3]*.94*v.fan/spec[1]]
	if e.id==43: result+="   点密 %d%%   匀度 %d%%"%[roundi(v.density*100),roundi(v.order*100)]
	if v.patch>0.: result+="   异帆"
	return result
