extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://captures")
	var sound := preload("res://combat/sound.gd").new()
	var pcm := PackedByteArray()
	for cue in sound.CUES:
		var wave := sound.synth(cue)
		pcm.append_array(wave.data)
		pcm.resize(pcm.size()+4800)
	var preview := AudioStreamWAV.new()
	preview.format = AudioStreamWAV.FORMAT_16_BITS
	preview.mix_rate = sound.RATE
	preview.data = pcm
	var result := preview.save_to_wav("res://captures/cues.wav")
	assert(result==OK)
	var music := preload("res://run/dirge.gd").compose()
	assert(music.loop_mode==AudioStreamWAV.LOOP_FORWARD)
	assert(music.loop_begin==0 and music.loop_end*2==music.data.size())
	assert(is_equal_approx(music.get_length(),12.8))
	result = music.save_to_wav("res://captures/dirge.wav")
	assert(result==OK)
	sound.free()
	print("PASS audio")
	quit()
