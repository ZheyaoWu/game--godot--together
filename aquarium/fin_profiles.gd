extends RefCounted
# Dimensions in model units, indexed by fish_models.SHAPE, never by save slot.
# Section: forebody breadth / height, caudal waist, snout rise, cheek roundness.
# Eye: x, y, diameter. Sail: dorsal origin, base length, anal origin, base length.
# Tail: length, fork depth ratio (larger = shallower fork), beat frequency, glide duty.
const FORM={
	0: [Vector4(.58,.044,.009,.75),Vector3(.392,.023,.125),Vector4(.026,.193,-.111,.306),Vector4(.40,.51,1.08,.44)], # 红绿灯
	1: [Vector4(.54,.049,.007,.71),Vector3(.396,.025,.122),Vector4(.05,.21,-.094,.327),Vector4(.419,.48,.98,.52)], # 宝莲
	2: [Vector4(.63,.039,.014,.76),Vector3(.403,.019,.116),Vector4(.018,.183,-.13,.297),Vector4(.385,.49,1.17,.41)], # 绿莲
	3: [Vector4(.66,.042,.002,.86),Vector3(.408,.017,.112),Vector4(.023,.19,-.102,.32),Vector4(.47,.435,1.19,.35)], # 红鼻
	4: [Vector4(.58,.053,.016,.75),Vector3(.389,.023,.128),Vector4(.054,.206,-.078,.335),Vector4(.433,.51,1.02,.49)], # 黑莲
	5: [Vector4(.55,.046,.011,.65),Vector3(.384,.032,.14),Vector4(.043,.181,-.058,.345),Vector4(.37,.612,1.26,.36)], # 火焰
	6: [Vector4(.38,.067,.027,.68),Vector3(.376,.052,.134),Vector4(.131,.218,.076,.538),Vector4(.395,.57,.82,.62)], # 黑裙
	7: [Vector4(.47,.057,.01,.65),Vector3(.382,.034,.139),Vector4(.052,.212,-.029,.392),Vector4(.454,.495,.91,.52)], # 柠檬
	8: [Vector4(.52,.061,.017,.68),Vector3(.383,.032,.148),Vector4(.061,.204,-.098,.331),Vector4(.408,.47,.97,.48)], # 红眼
	9: [Vector4(.51,.058,.025,.73),Vector3(.399,.038,.115),Vector4(.056,.221,-.069,.398),Vector4(.449,.53,.87,.64)], # 刚果
	10:[Vector4(.46,.062,.021,.69),Vector3(.381,.045,.137),Vector4(.074,.207,-.036,.406),Vector4(.415,.55,.84,.6)], # 钻石
	11:[Vector4(.64,.044,.043,.83),Vector3(.399,.032,.12),Vector4(-.046,.173,-.004,.408),Vector4(.432,.45,1.14,.4)], # 玻璃血鳍
	12:[Vector4(.59,.048,.008,.78),Vector3(.391,.013,.122),Vector4(.036,.186,-.078,.338),Vector4(.406,.515,1.09,.42)], # 洛雷托
	13:[Vector4(.44,.061,.012,.68),Vector3(.384,.037,.135),Vector4(.092,.228,-.019,.406),Vector4(.394,.54,.95,.44)], # 红扯旗
	14:[Vector4(.64,.051,.018,.79),Vector3(.404,.032,.093),Vector4(.014,.225,-.201,.235),Vector4(.456,.414,1.14,.48)], # 宽鳍鱲
	15:[Vector4(1.02,.059,.006,.51),Vector3(.354,.079,.094),Vector4(.175,.216,-.126,.324),Vector4(.323,.94,.94,.31)], # 子陵
	16:[Vector4(.97,.054,.024,.64),Vector3(.326,.072,.091),Vector4(.162,.201,-.121,.306),Vector4(.309,.91,1.15,.27)], # 戴氏
	17:[Vector4(.68,.078,-.054,.72),Vector3(.394,.032,.069),Vector4(.136,.552,-.25,.167),Vector4(.392,.565,.73,.65)], # 鲤
	18:[Vector4(.71,.044,.061,.87),Vector3(.377,.033,.085),Vector4(-.103,.181,-.179,.341),Vector4(.472,.392,.99,.36)], # 翘嘴
	40:[Vector4(.56,.082,-.01,.66),Vector3(.406,.034,.088),Vector4(.114,.498,-.231,.167),Vector4(.38,.635,.75,.57)], # 鲫
	41:[Vector4(.67,.04,.035,.88),Vector3(.408,.029,.094),Vector4(-.039,.173,-.17,.297),Vector4(.443,.406,1.21,.34)], # 白条
	42:[Vector4(.43,.069,.001,.71),Vector3(.407,.031,.109),Vector4(.065,.295,-.113,.291),Vector4(.356,.548,1.05,.49)], # 中华鳑鲏
	43:[Vector4(.74,.042,.036,.78),Vector3(.404,.029,.089),Vector4(.031,.187,-.28,.13),Vector4(.369,.422,1.16,.38)], # 麦穗鱼
	44:[Vector4(.57,.045,.014,.74),Vector3(.393,.029,.125),Vector4(.035,.187,-.08,.349),Vector4(.425,.485,1.1,.43)], # 红尾旗灯
	45:[Vector4(.73,.061,-.049,.64),Vector3(.406,.022,.078),Vector4(.081,.228,-.259,.149),Vector4(.403,.469,.89,.56)] # 光唇鱼
}

static func width(k,x):
	var ratio=FORM[k][0].x
	return lerpf(.39,ratio,smoothstep(-.49,.21,x))

static func midline(k,x):
	var rise=FORM[k][0].z*smoothstep(.332,.546,x)
	if k in [17,40,45]: rise+=.023*exp(-pow((x-.133)*5.,2.))
	if k in [6,7,10,13,42]: rise-=.021*exp(-pow((x+.062)*4.2,2.))
	if k in [18,41]: rise-=.012*exp(-pow((x-.225)*7.,2.))
	return rise

# A shallow oval cup with a raised lip. Its forward rim is embedded in the belly.
static func disc_point(u,v,depth):
	var a=TAU*v
	return Vector3(.129+.119*u*cos(a),-depth*(.75+.38*u)+.006*cos(u*TAU)+.016*u*cos(a),.076*u*sin(a))
