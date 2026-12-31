extends Node

# Seven independently edited contacts per material, mono PCM16, 24 kHz.
# Decode at setup, never seek or allocate streams on a heel strike.
const FLOORS=["oak","deck","rug","rock","grass","wade"]
const TAKES=7
const BYTES=24000
static var bank=[]
var voices=[]
var cursor=0
var rng=RandomNumberGenerator.new()
var bags={}
var previous={}

func _ready():
	rng.randomize()
	if bank.is_empty():
		var file=preload("res://immersion.gd").clip("res://footfalls.wav")
		if not file or file.format!=AudioStreamWAV.FORMAT_16_BITS or file.stereo:
			push_warning("Footstep PCM bank unavailable")
			return
		var data=file.data
		if data.size()!=FLOORS.size()*TAKES*BYTES: return
		for i in FLOORS.size()*TAKES:
			var sample=AudioStreamWAV.new()
			sample.format=AudioStreamWAV.FORMAT_16_BITS
			sample.mix_rate=file.mix_rate
			sample.data=data.slice(i*BYTES,(i+1)*BYTES)
			bank.append(sample)
		# Keep the original soles, add the short hollow response of a timber tread.
		# Derive these once, leaving the shared deck recordings intact.
		for i in TAKES: bank.append(timber(bank[TAKES+i],i))
	for i in 4:
		var player=AudioStreamPlayer.new()
		add_child(player)
		if AudioServer.get_bus_index("Footsteps")>=0: player.bus="Footsteps"
		voices.append(player)

func timber(base,take):
	var pcm=base.data
	var sound=PackedByteArray()
	sound.resize(pcm.size())
	var rate=base.mix_rate
	var omega=TAU*(117.+take*3.4)/rate
	var decay=exp(-1./(.073*rate))
	var a=2.*decay*cos(omega)
	var b=decay*decay
	var prev=0.
	var last=0.
	var low=0.
	for i in range(0,pcm.size(),2):
		var value=float(pcm.decode_s16(i))
		low+=.167*(value-low)
		var ring=a*last-b*prev+(value-low)*.00024
		prev=last
		last=ring
		var body=.62*value+.24*low+ring
		if i>=1120: body+=pcm.decode_s16(i-1120)*.116
		if i>=1920: body-=pcm.decode_s16(i-1920)*.066
		sound.encode_s16(i,clampi(roundi(body*minf(1.,(pcm.size()-i)/420.)),-32764,32764))
	var clip=AudioStreamWAV.new()
	clip.format=base.format
	clip.mix_rate=rate
	clip.data=sound
	return clip

func pick(surface):
	if not bags.has(surface) or bags[surface].is_empty():
		var ids=range(TAKES)
		for i in range(TAKES-1,0,-1):
			var k=rng.randi_range(0,i)
			var tmp=ids[k]
			ids[k]=ids[i]
			ids[i]=tmp
		if ids[-1]==previous.get(surface,-1): ids.reverse()
		bags[surface]=ids
	var result=bags[surface].pop_back()
	previous[surface]=result
	return result

func contact(surface,pace,crouch,side,impact):
	if voices.is_empty(): return
	var index=FLOORS.size() if surface=="stairs" else maxi(0,FLOORS.find(surface))
	var player=voices[cursor]
	cursor=(cursor+1)%voices.size()
	player.stream=bank[index*TAKES+pick(surface)]
	var run=smoothstep(1.25,2.72,pace)
	var slow=1.-smoothstep(.12,1.,pace)
	var gain=-17.+run*3.-maxf(slow*4.,crouch*6.)+impact*5.
	gain+=[0.,-.6,-4.5,-1.1,-3.,-2.,.7][index]
	player.volume_db=gain+rng.randf_range(-1.25,1.05)
	player.pitch_scale=.97+.066*run-.042*impact+.013*side+rng.randf_range(-.044,.044)
	player.play()
