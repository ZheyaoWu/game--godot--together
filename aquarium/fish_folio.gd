extends Node3D

# A separate study light and camera, with no link to the livestock simulation.
const NOTES=[
	"橙色岛斑之间，蓝绿色碎光沿体侧浮现。","银色前身与深色后身相接，尾扇转为朱红。",
	"观察银色体侧的楔形暗斑，再看黄绿色鳍膜上的细点。","蓝紫色鳞光沿尾柄渐深，半月尾边缘透出烟紫色。",
	"暖红从肩部向后铺开，鳍缘透出浅玫瑰色。","蓝色覆盖头肩与后身，转身时背部泛起青光。",
	"暖白鳞片和冷色反光随角度交替出现。","金色细线在体侧绕成小环，背鳍与尾鳍上的纹路更细。",
	"黑色不规则斑块将尾扇分成大小不同的色区。","浅色体侧透出腹部暖色，薄鳍上的细鳍条格外清晰。",
	"橙红从吻部延续至尾鳍，腹部略浅。","银身带深蓝楔斑，背鳍和尾扇均有细密的黑点。",
	"深色短带斜穿金黄体侧，向尾扇散开。","浅粉色过渡至银白腹部，鳍缘透光。",
	"后半身的深墨色向尾扇延伸，前身保留银光。","头肩泛金绿，后半身的曲纹延伸到尾柄。"]
var page=3
var fish
var view=SubViewport.new()
var clock=0.
var title=Label.new()
var description=Label.new()
var stocks
var female=false
var camera=Camera3D.new()

func caption(label,point,font_size,tint):
	view.add_child(label)
	label.position=point
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color(tint))

var first_job
func prepare(room):
	stocks=[]
	for i in NOTES.size(): stocks.append(room.shop.family.palette({"id":i}))
	fish=specimen()
	first_job=preload("res://scene_work.gd").start(room,fish.build_fish)

func install(room):
	await first_job.finish()
	fish.model_built=true
	position=Vector3(room.suite.right-11.35,27.75,room.back_z()-1.05)
	rotation.y=PI
	view.size=Vector2i(1280,720)
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_2X
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(view)
	view.add_child(camera)
	camera.fov=34.
	camera.position=Vector3(-.268,-.043,2.91)
	var env=Environment.new()
	camera.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("10232a")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d0efff")
	env.ambient_light_energy=.61
	var key=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-48,-22,0)
	key.light_energy=1.48
	view.add_child(key)
	var frame=room.block(Vector3.ZERO,Vector3(19.58,11.34,.52),"a37c49")
	frame.reparent(self,false)
	frame.position=Vector3(0,0,-.3)
	var display=MeshInstance3D.new()
	display.mesh=QuadMesh.new()
	display.mesh.size=Vector2(19.2,10.8)
	var material=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture=view.get_texture()
	display.material_override=material
	add_child(display)
	caption(title,Vector2(46,28),35,"f2dcab")
	caption(description,Vector2(46,647),26,"d9e7db")
	var hint=Label.new()
	caption(hint,Vector2(862,34),23,"b5cdcb")
	hint.text="双击左半侧换雌雄   ·   右半侧翻页"
	mount_fish()
	view.render_target_update_mode=SubViewport.UPDATE_ONCE

func show_fish():
	if fish:
		view.remove_child(fish)
		fish.queue_free()
	fish=specimen()
	mount_fish()

func specimen():
	var model=preload("res://guppy.gd").new()
	model.palette=stocks[page].duplicate()
	model.female=female
	return model

func mount_fish():
	view.add_child(fish)
	fish.set_process(false)
	fish.courting=true
	fish.scale=Vector3.ONE
	fish.position=Vector3(-.09 if female else 0.,0.,0.)
	title.text="孔雀鱼   /   %02d     %s   %s"%[page+1,stocks[page][0],"雌" if female else "雄"]
	description.text="同系雌鱼的腹线更深，尾鳍较小，体侧色斑更淡。" if female else NOTES[page]

func turn(origin,ray):
	var pt=Plane(global_basis.z,global_position).intersects_ray(origin,ray)
	if pt==null: return false
	var local=to_local(pt)
	if absf(local.x)>9.6 or absf(local.y)>5.4 or origin.distance_to(pt)>28.: return false
	if local.x<0.: female=not female
	else: page=(page+1)%NOTES.size()
	show_fish()
	return true

func tick(dt,near):
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if near else SubViewport.UPDATE_DISABLED
	if not near: return
	clock+=dt
	fish.heading=.41*sin(clock*.91)
	fish.position.y=.019*sin(clock*1.51)
	fish._process(dt)
