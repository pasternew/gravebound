extends RefCounted

# A loop of low fifths, descending bells and a pulsing bass drum.
static func compose() -> AudioStreamWAV:
	const RATE := 16000
	const STEP := 6400
	const ROOT := [73.42,73.42,55.0,65.41,73.42,87.31,82.41,55.0]
	const BELLS := [587.33,440.0,349.23,329.63,293.66,349.23,329.63,220.0]
	var pcm := PackedByteArray()
	pcm.resize(STEP*32*2)
	for i in STEP*32:
		var bar := int(i/(4*STEP))
		var t := float(i%(STEP*4))/RATE
		var beat := float(i%STEP)/RATE
		var env := minf(1,t*8)*minf(1,(1.6-t)*6)
		var note: float = ROOT[bar]*TAU*t
		var drone := (sin(note)+0.4*sin(note*1.5)+0.18*sin(note*2.01))*0.31*env
		var bell: float = sin(t*TAU*BELLS[bar])*0.22*exp(-t*3)*minf(1,t*240)
		var kick := sin(beat*TAU*(81-100*beat))*exp(-beat*16)*(0.42 if int(i/STEP)%2==0 else 0.15)
		pcm.encode_s16(i*2,roundi(clampf(drone+bell+kick,-1,1)*29800))
	var audio := AudioStreamWAV.new()
	audio.data = pcm
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = RATE
	audio.loop_mode = AudioStreamWAV.LOOP_FORWARD
	audio.loop_end = STEP*32
	return audio
