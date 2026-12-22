extends Node

const CUES := [&"sword",&"bow",&"staff",&"hit",&"block",&"parry",&"critical",&"warning",&"break",&"gate",&"level",&"menu"]
const RATE := 24000
var streams := {}
var voices: Array[AudioStreamPlayer] = []
var cursor := 0
var played := {}
var menu := AudioStreamPlayer.new()

func _ready() -> void:
	for cue in CUES:
		streams[cue] = synth(cue)
	menu.stream = streams[&"menu"]
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	menu.volume_db = -14
	add_child(menu)
	for i in 12:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -9
		add_child(voice)
		voices.append(voice)

func play(cue: StringName, pitch := 1.0) -> void:
	if cue==&"menu":
		menu.pitch_scale = pitch
		menu.play()
		return
	var tick := Engine.get_physics_frames()
	if played.get(cue,-1)==tick:
		return
	played[cue] = tick
	var voice := voices[cursor]
	cursor = (cursor+1)%voices.size()
	voice.stream = streams[cue]
	voice.pitch_scale = pitch
	voice.play()

func silence() -> void:
	menu.stop()
	for voice in voices:
		voice.stop()
		voice.stream = null

func _exit_tree() -> void:
	silence()

func synth(cue: StringName) -> AudioStreamWAV:
	var duration := 0.32 if cue not in [&"gate",&"level",&"staff",&"parry"] else 0.62
	if cue==&"menu":
		duration = 0.11
	var bytes := PackedByteArray()
	bytes.resize(int(RATE*duration)*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 612
	var noise := 0.0
	for i in int(RATE*duration):
		var t := float(i)/RATE
		var u := t*TAU
		noise = noise*0.68+rng.randf_range(-0.45,0.45)
		var sample := 0.0
		match cue:
			&"menu": sample = 0.44*sin(u*698)+0.23*sin(u*1047)+noise*exp(-190*t)*0.55
			&"sword": sample = (noise*1.6+0.22*sin(u*(630-840*t)))*sin(PI*t/duration)*1.6
			&"bow":
				var string := 243*u+0.65*sin(26*u)*exp(-26*t)
				sample = noise*(0.6+exp(-55*t))+0.39*sin(string)+0.22*sin(2.03*string)+0.16*sin(4.12*string)
			&"staff":
				var shimmer := sin(833*u+1.6*sin(11*u))+0.53*sin(1246*u)+0.3*sin(1670*u)
				sample = 0.28*shimmer+0.28*sin(208*u)+noise*(0.8+0.6*sin(9*u))
			&"hit",&"critical": sample = noise*1.55*exp(-26*t)+0.8*sin(u*(128-284*t))*exp(-12*t)
			&"block",&"parry": sample = noise*exp(-58*t)+0.45*sin(922*u)+0.22*sin(1441*u)+0.12*sin(2169*u)
			&"warning": sample = 0.45*sin(u*(145+345*t))+0.23*sin(u*298)
			&"break": sample = noise*1.3+0.55*sin(u*(85-125*t))
			&"gate": sample = 0.35*sin(330*u)+0.32*sin(495*u)+0.28*sin(660*u)
			&"level": sample = 0.32*sin(523*u)+0.21*sin(784*u)+0.26*sin(1046*u)
		if cue == &"critical":
			sample += 0.28*sin(874*u)
		var envelope := minf(1,t*900)*exp(-4.2*t/duration)*minf(1,(duration-t)*80)
		bytes.encode_s16(i*2,roundi(clampf(sample*envelope,-1,1)*30000))
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	wave.data = bytes
	return wave
