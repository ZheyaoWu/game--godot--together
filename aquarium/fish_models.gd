extends RefCounted
# Adult display length (cm), half-depth, widest point, fork height, dorsal, anal, shoaling response
const SHAPE={
	"红绿灯":[2.,.184,.04,.225,.16,.104,.78],
	"宝莲灯":[4.,.203,.07,.234,.175,.11,.81],
	"绿莲灯":[2.5,.151,.015,.205,.133,.09,.77],
	"红鼻剪刀":[5.,.164,.055,.222,.136,.102,.97],
	"黑莲灯":[4.,.196,.025,.221,.153,.126,.73],
	"火焰灯":[2.3,.213,.09,.201,.177,.105,.66],
	"黑裙鱼":[6.,.335,.104,.266,.213,.242,.56],
	"柠檬灯":[4.5,.255,.048,.255,.185,.158,.65],
	"红眼灯":[6.5,.219,.047,.234,.145,.112,.69],
	"刚果灯":[8.,.246,.015,.258,.243,.162,.74],
	"钻石灯":[5.5,.274,.064,.23,.226,.154,.58],
	"玻璃血鳍":[5.,.157,.038,.241,.129,.103,.84],
	"洛雷托灯":[3.,.195,.076,.212,.162,.109,.84],
	"红扯旗":[4.5,.278,.092,.244,.253,.164,.68],
	"宽鳍鱲":[11.,.167,.063,.274,.189,.198,.88],
	"子陵吻虾虎鱼":[6.5,.132,.248,.145,.142,.093,.07],
	"戴氏吻虾虎鱼":[5.,.144,.229,.151,.174,.088,.05],
	"黄河鲤":[18.,.224,.089,.245,.141,.098,.36],
	"翘嘴鲌":[21.,.143,.028,.212,.134,.11,.54],
	"七彩雷龙":[15.,.098,.13,.147,.103,.07,0.],
	"月鳢":[28.,.106,.16,.15,.102,.073,0.],
	"黄金眼镜蛇雷龙":[44.,.099,.18,.17,.132,.098,0.],
	"乌鳢":[62.,.094,.19,.135,.069,.055,0.],
	"冰火雷龙":[15.,.10,.16,.152,.126,.08,0.],
	"蓝月光雷龙":[20.,.096,.16,.158,.116,.078,0.],
	"巴卡雷龙":[61.,.098,.19,.2,.188,.125,0.],
	"七彩海象雷龙":[43.,.117,.14,.156,.086,.07,0.],
	"鬼王雷龙":[25.,.096,.16,.171,.145,.095,0.],
	"银燕神仙":[12.,.438,.07,.267,.47,.43,.34],
	"金头神仙":[12.,.438,.07,.267,.47,.43,.34],
	"墨燕神仙":[12.,.438,.07,.267,.47,.43,.34],
	"大理石神仙":[12.,.438,.07,.267,.47,.43,.34],
	"蓝神仙":[12.,.438,.07,.267,.47,.43,.34],
	"埃及神仙":[17.,.52,.05,.31,.64,.58,.34],
	"黑格尔七彩":[15.,.528,.01,.212,.13,.13,.62],
	"红松石七彩":[15.,.528,.01,.212,.13,.13,.62],
	"蓝钻七彩":[15.,.528,.01,.212,.13,.13,.62],
	"鸽子红七彩":[15.,.528,.01,.212,.13,.13,.62],
	"红盖七彩":[15.,.528,.01,.212,.13,.13,.62],
	"豹点七彩":[15.,.528,.01,.212,.13,.13,.62],
	"鲫鱼":[19.,.266,.08,.24,.146,.11,.36],
	"白条":[13.,.133,.01,.206,.16,.11,.78],
	"中华鳑鲏":[5.5,.265,.055,.235,.189,.147,.72],
	"麦穗鱼":[7.5,.135,.042,.194,.13,.071,.62],
	"红尾旗灯":[4.2,.182,.052,.232,.16,.123,.81],
	"光唇鱼":[13.,.176,.055,.231,.142,.084,.52],
	"双斑吻虾虎鱼":[5,0.136,.22,0.142,.14,.082,0.05],
	"周氏吻虾虎鱼":[4.6,0.124,.22,0.13,.14,.082,0.05],
	"紫身枝牙虾虎鱼":[5,0.103,.22,0.126,.14,.082,0.05],
	"西蒙氏枝牙虾虎鱼":[5,0.098,.22,0.119,.14,.082,0.05],
	"线纹平鳍鳅":[6,0.093,.22,0.15,.14,.082,0.05],
	"星点腹吸鳅":[5,0.083,.22,0.133,.14,.082,0.05],
	"大斑小精灵":[4.6,0.123,.22,0.143,.14,.082,0.45]
}
static func make(kind):
	if kind in SHAPE:
		var key=SHAPE.keys().find(kind)
		var f=preload("res://riffle.gd").new() if key in [15,16] or key>=46 else preload("res://floodplain_fish.gd").new() if key>=40 else preload("res://cichlid.gd").new() if key>=28 else preload("res://dragon.gd").new() if key>=19 else preload("res://tetra.gd").new()
		f.spec=SHAPE[kind]
		f.kind=key
		return f
	return preload("res://guppy.gd").new()

static func cm(kind,female=false):
	if kind=="刚果灯" and female: return 6.
	if kind in SHAPE: return SHAPE[kind][0]
	return 5. if female else 4.

static func span(f):
	var kind=f.palette[0]
	var length=1.6 if kind in SHAPE else (1.41 if f.female else 1.69)
	# A straight pose from mouth to the actual caudal mesh, including long tails.
	if f.tail.get_child_count()>0 and f.tail.get_child(0) is MeshInstance3D:
		var tip=f.tail.get_child(0).get_aabb().position.x
		length=(.559 if kind in SHAPE else .53)-f.tail.position.x-tip
	return length

static func size_for(f,width_cm):
	var physical=f.palette[9] if f.palette.size()>9 else 0.
	if physical<=0.: physical=cm(f.palette[0],f.female)*(1.14 if f.palette.size()>8 and f.palette[8] else 1.)
	return Vector3.ONE*8.36*minf(physical,width_cm*.32)/(width_cm*span(f))

static func title(kind):
	if kind=="洛雷托灯": return "洛雷托灯（红尾金线灯）"
	return kind if kind in SHAPE else kind+"孔雀鱼"

static func light_skin(fish,key,strength,tint=Color.WHITE,distant=false):
	for skin in fish.skins:
		skin.set_shader_parameter("key_light",key)
		skin.set_shader_parameter("key_rgb",Vector3(tint.r,tint.g,tint.b))
		skin.set_shader_parameter("distant_key",distant)
		skin.set_shader_parameter("radiance",strength)

static func saved_glow(state):
	var photo=state.get("photo",[])
	return clampf(photo[6]*.01,0.,2.5) if photo.size()>6 else .85
