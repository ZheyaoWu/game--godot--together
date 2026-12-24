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
	"七彩雷龙":[15.,.117,.13,.158,.085,.06,0.],
	"月鳢":[28.,.143,.16,.17,.096,.067,0.],
	"黄金眼镜蛇雷龙":[44.,.134,.18,.19,.121,.085,0.],
	"乌鳢":[62.,.126,.19,.15,.067,.054,0.],
	"冰火雷龙":[15.,.134,.16,.178,.119,.076,0.],
	"蓝月光雷龙":[20.,.128,.16,.183,.11,.076,0.],
	"巴卡雷龙":[61.,.144,.19,.225,.176,.108,0.],
	"七彩海象雷龙":[43.,.152,.14,.174,.083,.065,0.],
	"鬼王雷龙":[25.,.13,.16,.214,.139,.089,0.]
}
static func make(kind):
	if kind in SHAPE:
		var f=preload("res://dragon.gd").new() if SHAPE.keys().find(kind)>=19 else preload("res://tetra.gd").new()
		f.spec=SHAPE[kind]
		f.kind=SHAPE.keys().find(kind)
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
