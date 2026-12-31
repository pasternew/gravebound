extends Node2D
# Attack-specific geometry and projectiles. Each pulse owns one Strike per
# contact surface, shared across physics ticks until the next impact frame.
const A = preload("res://combat/arsenal.gd")
const Embers = preload("res://combat/embers.gd")
const K = A.Type
const Strike = preload("res://combat/strike.gd")
const SHEET := preload("res://art/arsenal.png")
var f: Node
var waves: Array[Dictionary] = []
var index := 0
var count := 1
var sounds := {}
var voice := AudioStreamPlayer.new()

func setup(owner_fighter: Node) -> void:
	f = owner_fighter
	z_index = 3
	for kind in 30:
		if not A.BASE.has(kind):
			sounds[kind] = synth(kind)
	voice.max_polyphony = 6
	voice.volume_db = -11
	add_child(voice)

func clear() -> void:
	waves.clear()
	voice.stop()
	queue_redraw()

func begin() -> void:
	index = 0
	count = 1
	if f.special:
		resonance()
	match f.weapon.kind:
		K.TWIN: count = 4 if f.special else 2
		K.RAPIER,K.FIST,K.PISTOL: count = 3 if f.special else 1
		K.CLAW,K.SHOTGUN,K.POLEAXE: count = 2 if f.special else 1
	fire()

# Trigger once on the paid release, never once per pellet or active tick.
func resonance() -> void:
	var d: Vector2 = f.direction
	var origin: Vector2 = f.hero.global_position
	if f.hero.bonus("solar_pulse")>0:
		var flame = f._strike(d)
		flame.damage *= 0.62
		flame.element = &"fire"
		flame.targets = 20
		seal(flame,origin,98,Color("ff993d"))
	if f.hero.bonus("night_pulse")>0:
		f.hero.spells.summon(origin,1)
		f.stats.mana = minf(f.stats.max_mana,f.stats.mana+8)
		f.stats.changed.emit()
	match f.weapon.evolution:
		0:
			var crack = f._strike(d)
			crack.damage *= 0.48
			crack.targets = 8
			crack.sunder = 3
			add_wave(crack,"quake",154,0.44,21)
		1:
			var cyclone = f._strike(d)
			cyclone.damage *= 0.55
			cyclone.targets = 10
			add_wave(cyclone,"orbit",65,0.81,15)
		2:
			var bite = f._strike(d)
			bite.damage *= 0.50
			bite.element = &"blood"
			bite.vamp += 18
			bite.targets = 6
			seal(bite,origin,78,Color("fa3766"))

func tick_active() -> void:
	var next := mini(count-1,int(f.elapsed*count/f.active_time()))
	if next>index:
		index = next
		fire()
	elif f.packet and f.packet.remaining():
		contact(f.packet,false)

func fire() -> void:
	var w = f.weapon
	var alt: bool = f.special
	var aim: Vector2 = f.direction
	var start: Vector2 = f.hero.global_position
	play_sound(w.kind)
	f.packet = null
	if not alt and w.id==&"dusk_edge" and f.combo==3:
		var finisher = f._strike(aim)
		finisher.damage *= 0.6
		finisher.vamp += 12
		finisher.targets = 4
		add_wave(finisher,"crescent",145,0.42,14)
	if not alt and w.id==&"tide_heart":
		for side in [-1,1]:
			var tide = f._strike(aim)
			tide.damage *= 0.61
			tide.status = &"slow"
			tide.targets = 4
			add_wave(tide,"tide",w.reach*1.35,0.88,12)
			waves.back().side = side
		return
	if alt and w.id==&"dusk_edge":
		for i in [-1,0,1]:
			var blade = f._strike(aim.rotated(i*0.39))
			blade.damage *= 0.5
			blade.status = &"bleed"
			blade.targets = 6
			add_wave(blade,"crescent",166,0.48,15)
	if alt and w.id==&"tide_heart":
		var well = f._strike(aim)
		well.targets = 20
		well.damage *= 0.7
		well.push = -350
		well.status = &"slow"
		seal(well,start,153,Color("68e0ff"))
	match w.kind:
		K.BOW:
			fan(5 if alt else 1,0.15,0.72 if alt else 1.0)
		K.CROSSBOW:
			var bolt = f._strike(aim)
			if alt:
				bolt.sunder = 4
				bolt.targets = 20
				bolt.pierce = 1.0
				bolt.status = &"weak"
				f.field.effects.wave(start,24,Color("ffe76e"))
			launch(bolt,1.65 if alt else 1.0)
		K.PISTOL:
			var bullet = f._strike(aim)
			if alt:
				bullet.damage *= 0.83
			launch(bullet)
		K.SHOTGUN:
			fan(7 if alt else 5,0.118,0.58 if alt else 0.92)
			f.hero.hurtbox.impulse -= aim*(123 if alt else 60)
		K.RIFLE:
			var shot = f._strike(aim)
			if alt or f.charge>=0.6:
				guarantee_crit(shot)
			if alt:
				shot.targets = 8
				shot.pierce = 1.0
				shot.status = &"silence"
				shot.duration = 2.0
			launch(shot,1.45 if alt else 1.0)
		K.STAFF:
			var energy = f._strike(aim)
			if alt:
				energy.targets = 32
				seal(energy,start,104,Color("62ffdc"))
			else:
				launch(energy)
		K.WAND:
			if alt:
				for j in [-1,0,1]:
					var spark = f._strike(aim.rotated(j*0.27))
					spark.element = &"lightning"
					spark.damage *= 0.7
					launch(spark)
			else:
				var spark = f._strike(aim)
				if f.combo==3:
					spark.element = &"lightning"
				launch(spark)
		K.BOOK:
			if alt:
				f.hero.spells.summon(start,2)
				var spell = f._strike(aim)
				spell.status = &"fear"
				spell.duration = 1.2
				spell.targets = 12
				seal(spell,start,121,Color("c68eff"))
			else:
				launch(f._strike(aim))
		K.ORB:
			for i in (3 if alt else 1):
				var spark = f._strike(aim.rotated(i*TAU/3))
				spark.damage *= 0.66 if alt else 1.0
				add_wave(spark,"orbit",w.reach,1.35 if alt else 0.96,12)
		K.KNIFE:
			if alt:
				fan(12,PI/6,0.91)
			else:
				for signum in [-1,1]:
					var knife = f._strike(aim)
					knife.damage *= 0.95
					launch(knife,1.0,start+aim.orthogonal()*signum*5)
		K.BOOMERANG:
			for j in range(-1,2) if alt else [0]:
				var disc = f._strike(aim.rotated(j*0.44))
				add_wave(disc,"return",w.reach,w.reach/w.speed*2,11)
		_:
			f.packet = f._strike(aim)
			contact(f.packet,true)
	if f.master_move:
		f.field.effects.burst(start,Color(A.HUES[w.kind]),8)

func fan(n: int, step: float, scale_by: float) -> void:
	for i in n:
		var shot = f._strike(f.direction.rotated((i-floori(n/2.0))*step))
		shot.damage *= scale_by
		launch(shot)

func launch(hit, speed := 1.0, point := Vector2.INF) -> void:
	var start: Vector2 = f.hero.global_position if point==Vector2.INF else point
	f.field.shoot(start,hit,f.field.HOSTILE,f.weapon.speed*speed*(1.0+f.charge*0.45),f.weapon.reach,2 if f.weapon.style==2 else 1)

func guarantee_crit(hit) -> void:
	if not hit.critical:
		hit.critical = true
		hit.damage *= f.critical_factor()

func seal(hit, center: Vector2, radius: float, tint: Color) -> void:
	hit.radial = true
	hit.center = center
	f.field.hitbox.sweep(hit,f.field.HOSTILE,center,radius,PI)
	f.field.effects.wave(center,radius,tint,hit.element)
	f.field.effects.burst(center,tint,7)

func contact(hit, initial: bool) -> void:
	var kind: int = f.weapon.kind
	var alt: bool = f.special
	var origin: Vector2 = f.hero.global_position
	var d: Vector2 = f.direction
	var radius: float = f.weapon.reach*(1.35 if alt else (1.18 if hit.heavy else 1.0))
	var arc := 1.19
	var hue := Color(A.HUES[kind])
	# One-time mutations only. Keep the same Strike for lingering active frames.
	if initial:
		match kind:
			K.RAPIER,K.TWIN,K.FIST,K.POLEAXE,K.CLAW:
				if alt:
					hit.damage *= 0.62 if count>2 else 0.78
			K.DAGGER:
				if alt:
					guarantee_crit(hit)
					hit.status = &"poison"
				else:
					var nearest = f.nearest()
					if nearest and nearest.vitals.health<=nearest.vitals.max_health*0.5:
						guarantee_crit(hit)
			K.AXE:
				hit.sunder = 4.0 if alt else 1.5
				if alt:
					hit.pierce = 1
					hit.status = &"weak"
			K.MACE:
				if hit.heavy:
					hit.status = &"stun"
					hit.duration = 0.63
			K.HAMMER:
				var tremor = f._strike(d)
				tremor.damage *= 0.52
				tremor.targets = 16
				tremor.element = &"earth"
				add_wave(tremor,"quake",163 if alt else 114,0.47,22)
			K.HALBERD:
				if alt:
					hit.push = -235
			K.SCYTHE:
				if alt:
					hit.vamp += 16
					hit.status = &"bleed"
			K.WHIP:
				if alt:
					hit.status = &"burn"
			K.CHAIN:
				if alt:
					add_wave(f._strike(d),"orbit",radius,1.1,14)
			K.SHIELD:
				if alt:
					hit.push = 440
					f.hero.hurtbox.conditions.apply("shield",2.0,25)
			K.RUNE:
				var rune = f._strike(d)
				rune.element = &"arcane" if rune.element==&"physical" else rune.element
				rune.damage *= 0.47
				rune.pierce = 1
				if alt:
					rune.status = &"weak"
					seal(rune,origin,102,hue)
				else:
					f.field.shoot(origin,rune,f.field.HOSTILE,f.weapon.speed,145,2)
			K.KATANA:
				if alt:
					hit.status = &"bleed"
					hit.duration = 4.5
		if kind==K.CLAW and (f.combo==3 or alt):
			hit.status = &"bleed"
		if kind==K.FIST and alt and index==2:
			hit.push = 350
		if kind==K.SPEAR and alt:
			hit.pierce = 1
			hit.targets = 12
			hit.push *= 2
	match kind:
		K.SWORD:
			arc = PI if alt else 1.19
		K.GREAT,K.WHIP:
			var offset := 0.44 if kind==K.GREAT else 0.72
			var center := origin+d*radius*offset
			if not f.field.hitbox.clear_path(origin,center):
				return
			var area := radius*(0.62 if kind==K.GREAT else 0.42)
			if initial:
				seal(hit,center,area,hue)
			else:
				f.field.hitbox.sweep(hit,f.field.HOSTILE,center,area,PI)
			return
		K.DAGGER,K.FIST,K.SHIELD:
			arc = 0.84
		K.RAPIER,K.SPEAR:
			arc = 0.34 if kind==K.RAPIER else 0.42
			if kind==K.SPEAR and initial:
				var nearest = f.nearest()
				if nearest and origin.distance_to(nearest.global_position)>radius*0.68:
					hit.damage *= 1.48
		K.AXE,K.POLEAXE:
			arc = (1.55 if alt else 0.95) if kind==K.AXE else (PI if alt else 2.25)
		K.MACE:
			arc = PI if alt else 1.03
		K.HAMMER:
			arc = 0.86
		K.HALBERD,K.SCYTHE,K.TWIN,K.KATANA:
			arc = PI if alt else (1.95 if kind in [K.HALBERD,K.SCYTHE] else 1.28)
		K.CHAIN:
			arc = PI
		K.CLAW:
			arc = 1.45
	if initial and arc==PI:
		f.field.effects.wave(origin,radius,hue)
	var before: int = hit.struck.size()
	f.field.hitbox.sweep(hit,f.field.HOSTILE,origin,radius,arc)
	if kind==K.FIST and before==0 and not hit.struck.is_empty() and not alt:
		f.stats.stamina = minf(f.stats.max_stamina,f.stats.stamina+3)
		f.stats.changed.emit()

func add_wave(hit, mode: String, reach: float, life: float, radius: float) -> void:
	var point: Vector2 = f.hero.global_position
	waves.append({"mode":mode,"start":point,"pos":point,"dir":hit.direction,"reach":reach,"hit":hit,"life":life,"age":0.0,"back":false,"radius":radius})
	queue_redraw()

func tick(dt: float) -> void:
	if waves.is_empty():
		return
	var hero: Vector2 = f.hero.global_position
	for i in range(waves.size()-1,-1,-1):
		var w := waves[i]
		var hit = w.hit
		w.age += dt
		var t: float = minf(1.0,w.age/w.life)
		var prev: Vector2 = w.pos
		match w.mode:
			"tide":
				w.pos = w.start+w.dir*w.reach*t+w.dir.orthogonal()*sin(TAU*t)*w.side*36
			"orbit":
				w.pos = hero+w.dir.rotated(t*TAU*1.25)*w.reach*minf(1,t*5)
				if not f.field.hitbox.clear_path(hero,w.pos):
					if t>=1:
						waves.remove_at(i)
					continue
			"return":
				if t>=0.5 and not w.back:
					w.back = true
					hit.struck.clear()
					hit.direction = -w.dir
				w.pos = hero.lerp(w.start+w.dir*w.reach,2*(1-t)) if w.back else w.start+w.dir*w.reach*2*t
			"quake","crescent":
				w.pos = w.start+w.dir*w.reach*t
		if w.mode!="orbit" and not f.field.hitbox.clear_path(prev,w.pos):
			waves.remove_at(i)
			continue
		if hit.remaining():
			f.field.hitbox.sweep(hit,f.field.HOSTILE,w.pos,w.radius,PI)
		if t>=1:
			waves.remove_at(i)
	queue_redraw()

func _draw() -> void:
	for w in waves:
		var p: Vector2 = (w.pos-Vector2(0,14)).round()
		var tint := Color(A.HUES[w.hit.weapon_kind])
		var frame := 0 if f.field.effects.reduced else int(w.age*18)%8
		match w.mode:
			"tide":
				Embers.draw(self,p,&"wind",frame)
				Embers.draw(self,p,&"arcane",7-frame,0,0.72)
			"crescent":
				var a: float = w.dir.angle()
				draw_arc(p-w.dir*12,18,a-1.42,a+1.42,12,Color("ff3069"),5)
				draw_arc(p-w.dir*12,20,a-1.15,a+1.15,10,Color("ffefd9"),2)
			"return":
				draw_set_transform(p,w.age*17)
				draw_texture_rect_region(SHEET,Rect2(-16,-32,64,64),Rect2(4*64,4*64,64,64))
				draw_set_transform(Vector2.ZERO)
			"quake":
				var side: Vector2 = w.dir.orthogonal()
				for i in [-1,0,1]:
					var point: Vector2 = w.pos+side*i*w.radius*0.58-w.dir*abs(i)*6
					Embers.draw(self,point,&"earth",8+(frame+2*abs(i))%8,w.dir.angle())
			"orbit":
				if w.hit.weapon_kind==K.CHAIN:
					var hand: Vector2 = f.hero.global_position+f.hero.view.grip()
					var chain := p-hand
					var count_links := maxi(1,ceili(chain.length()/6))
					for i in count_links:
						var link := hand+chain*(float(i)/count_links)
						draw_line(link,link+chain.normalized()*4,tint,1+i%2)
					draw_texture_rect_region(SHEET,Rect2(p-Vector2(6,6),Vector2(12,12)),Rect2(179,159,12,12))
				else:
					Embers.draw(self,p,w.hit.element,frame)

func play_sound(kind: int) -> void:
	if A.BASE.has(kind):
		f.field.sound.play(f.weapon.cue,0.82 if f.heavy else 1.0+f.combo*0.035)
		return
	if not sounds.has(kind):
		sounds[kind] = synth(kind)
	voice.stream = sounds[kind]
	voice.pitch_scale = 0.84 if f.heavy else 1.0+index*0.06
	voice.play()

func synth(kind: int) -> AudioStreamWAV:
	const RATE := 22050
	const NOTES := [440,137,694,881,622,1046,164,185,122,91,352,247,233,966,155,116,738,103,400,221,186,87,127,392,786,174,523,692,352,554]
	var pcm := PackedByteArray()
	var n := int(RATE*(0.22+minf(0.35,A.DATA[kind][3]*0.64)))
	pcm.resize(n*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 72+kind
	var noise := 0.0
	for i in n:
		var t := float(i)/RATE
		var u: float = t*TAU*NOTES[kind]
		noise = 0.35*noise+0.65*rng.randf_range(-1,1)
		var sample := 0.0
		match kind:
			K.RIFLE,K.PISTOL,K.SHOTGUN:
				sample = noise*exp(-16*t)+0.87*sin(u*(1-t*2.7))*exp(-12*t)
			K.BOOK,K.ORB,K.WAND,K.RUNE:
				sample = 0.44*sin(u+sin(t*60)*1.6)+0.23*sin(u*1.5)+0.12*sin(u*3.1)
			K.MACE,K.HAMMER,K.FIST,K.SHIELD,K.AXE:
				sample = 0.66*sin(u*(1-t))+noise*1.5*exp(-32*t)+0.22*sin(4.5*u)
			K.CHAIN,K.BOOMERANG,K.WHIP:
				sample = (0.36*sin(1.05*u)+noise)*(0.65+0.35*sin(t*121))
			_:
				sample = noise*1.1+0.26*sin(u*(1-t*1.6))+0.18*sin(u*1.3)
		var env := exp(-4.3*float(i)/n)*minf(1,i*0.018)*minf(1,(n-i)*0.004)
		pcm.encode_s16(i*2,roundi(clampf(sample*env,-1,1)*28600))
	var audio := AudioStreamWAV.new()
	audio.mix_rate = RATE
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.data = pcm
	return audio
