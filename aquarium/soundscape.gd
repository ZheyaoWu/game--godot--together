extends Node

var current=-1
var music
var tap
var release
var coins

# A running editor can retain an older imported stream after an in-place
# update. Exported builds may only have the remapped resource.
static func recording(path):
	if FileAccess.file_exists(path):
		var raw=AudioStreamOggVorbis.load_from_file(path)
		if raw: return raw
	return load(path) if ResourceLoader.exists(path) else null

func voice(file,volume,repeat=false):
	var path="res://"+file+".ogg"
	var stream=recording(path)
	if not stream: return null
	stream.loop=repeat
	var player=AudioStreamPlayer.new()
	player.stream=stream
	if repeat and AudioServer.get_bus_index("Music")>=0: player.bus="Music"
	player.set_meta("track",file)
	player.volume_db=volume
	add_child(player)
	return player

func _ready():
	tap=voice("tap",-18)
	release=voice("tap",-28)
	if release: release.pitch_scale=1.44
	coins=voice("coins",-15)
	get_tree().node_added.connect(watch)
	for b in get_tree().root.find_children("*","BaseButton",true,false): watch(b)
	if not get_parent().get_parent().has_meta("staged"): change(int(get_parent().state.vista))

func watch(b):
	if b is BaseButton and not b.has_meta("press_feedback"):
		b.set_meta("press_feedback",true)
		b.button_down.connect(feedback.bind(b,true))
		b.button_up.connect(feedback.bind(b,false))

func feedback(b,down):
	var player=tap if down else release
	if player:
		player.pitch_scale=randf_range(.94,1.038) if down else randf_range(1.24,1.38)
		player.play()
	if not b.is_inside_tree(): return
	if b.has_meta("press_tween"): b.get_meta("press_tween").kill()
	b.pivot_offset=b.size*.5+Vector2(0,22)
	var tween=b.create_tween()
	b.set_meta("press_tween",tween)
	tween.tween_property(b,"scale",Vector2(.966,.92) if down else Vector2.ONE,.065 if down else .17).set_trans(Tween.TRANS_QUAD if down else Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func purchase():
	if coins: coins.play()

func change(id):
	current=id
	if music:
		if music.has_meta("rise"): music.get_meta("rise").kill()
		var fade=music.create_tween()
		fade.tween_property(music,"volume_linear",0.,2.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		fade.tween_callback(music.queue_free)
	music=voice("view"+str(id),-48,true)
	if music:
		music.play()
		var rise=music.create_tween()
		music.set_meta("rise",rise)
		rise.tween_property(music,"volume_linear",db_to_linear(-10.5),2.52).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _process(_delta):
	var id=int(get_parent().state.vista)
	if id!=current: change(id)
