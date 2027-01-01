extends CharacterBody2D

const Stats = preload("res://components/vitals.gd")
const Hurtbox = preload("res://combat/hurtbox.gd")
const Strike = preload("res://combat/strike.gd")
const Dynasty = preload("res://run/dynasty.gd")
var champion := -1
var successor := -1
const SHEET := preload("res://art/horde.png")
const GROVE := preload("res://art/grove.png")
enum Kind { BONE, HOUND, WARDEN, ARCHER, HEXER, KING }
enum State { RISE, SEEK, WIND, ATTACK, REST, STUN, SHIFT, FALL, OUT }
enum Move { CUT, CHARGE, SMASH, SHOT, HEX, RING, SALVO, GRAVES, CALL, ROOTS, THORNS, BLOOM, SIGIL, FAN }
const Broods = preload("res://run/broods.gd")
const Lords = preload("res://run/lords.gd")
const WarningArt = preload("res://run/telegraph.gd")
const SHOT_REACH := 510
const CHARGE_SPEED := 350.0
const CHARGE_TIME := 0.37
const CHARGE_HIT := 26.0
var warning_layer := Node2D.new()
var zone := -1
var attack_plan := {}
var aspect := preload("res://run/aspect.gd").new()
var crest := -1
var epithet := ""
var pigment := Color.WHITE
const WOODLAND := [
	[Move.ROOTS,Move.THORNS,Move.BLOOM,Move.CALL],
	[Move.BLOOM,Move.CALL,Move.ROOTS,Move.THORNS],
	[Move.THORNS,Move.ROOTS,Move.BLOOM,Move.THORNS,Move.CALL]
]
const GROVE_HP := [37,31,104,42,50,960]
const HEALTH := [34,26,88,36,43,850]
const ARMOR := [1,0,6,1,1,5]
const SPEED := [43,74,30,46,38,38]
const REACH := [31,115,55,223,208,210]
const DELAY := [0.42,0.54,0.89,0.74,0.75,0.85,0.79,0.72,0.95,0.84,0.9,1.0,0.53,0.77]
const COOLDOWN := [0.86,1.46,1.52,1.87,2.1,1.05]
const HEIGHT := [38,30,50,40,44,86]
const CRIMSON := Color("ff534a")
const GOLD := Color("ffe071")
const CYAN := Color("75fce7")
const PATTERNS := [
	[Move.SALVO,Move.RING,Move.CALL,Move.GRAVES],
	[Move.CALL,Move.GRAVES,Move.RING,Move.SALVO],
	[Move.RING,Move.SALVO,Move.GRAVES,Move.CALL,Move.SALVO]
]
var vitals := Stats.new()
var box: Hurtbox
var sprite := Sprite2D.new()
var director: Node
var field: Node
var kind := 0
var state := State.OUT
var move := 0
var elite := false
var summoned := false
var phase := 0
var pattern := 0
var age := 0.0
var duration := 0.0
var elapsed := 0.0
var cooldown := 0.0
var flash := 0.0
var turn := 1
var aim := Vector2.RIGHT
var mark := Vector2.ZERO
var step := Vector2.ZERO
var steer := Vector2.ZERO
var generation := 0
var charge_hit := false
var index := 0
var radius := 9.0
var walk_progress := 0.0
var accumulated := 0.0
var overlay_state := -1
var overlay_hp := -1.0
var overlay_effects := false
var forest := false

func setup(owner_run: Node, slot: int) -> void:
	director = owner_run
	field = director.field
	index = slot
	collision_layer = 0
	collision_mask = 0
	vitals.hit_grace = 0
	add_child(vitals)
	box = field.attach(self,false)
	field.units.erase(self)
	box.collision_layer = 0
	vitals.damaged.connect(_damaged)
	vitals.died.connect(_die)
	sprite.texture = SHEET
	sprite.hframes = 24
	sprite.vframes = 12
	sprite.offset = Vector2(0,-32)
	add_child(sprite)
	add_child(aspect)
	# Draw locked targets below every body, regardless of actor Y sorting.
	warning_layer.z_index = -1
	warning_layer.draw.connect(_draw_warning)
	add_child(warning_layer)
	warning_layer.hide()
	hide()

func activate(which: int, point: Vector2, empowered: bool, minion: bool, variant := -1) -> void:
	accumulated = 0.0
	overlay_state = -1
	kind = which
	forest = director.forest
	zone = director.zone
	attack_plan = {}
	champion = Dynasty.champion(forest,zone,kind,variant) if empowered and kind!=Kind.KING and not minion else -1
	successor = Dynasty.successor(Dynasty.region(forest,zone),director.world.chronicle.data.beasts) if kind==Kind.KING else -1
	aspect.visible = zone>=0 or (kind!=Kind.KING and variant>=0 and not minion)
	sprite.visible = not (zone>=0 and (kind==Kind.KING or (zone==1 and minion)))
	sprite.vframes = 12
	sprite.offset = Vector2(0,-32)
	sprite.texture = GROVE if forest else SHEET
	if champion>=0 or successor>=0:
		aspect.visible = false
		sprite.visible = true
		sprite.texture = Dynasty.MAJOR if successor>=0 else Dynasty.MINI[champion/10]
		sprite.vframes = 26 if successor>=0 else 20
		sprite.offset.y = -40 if successor>=0 else -32
	position = point
	generation += 1
	set_meta("incarnation",generation)
	elite = empowered
	summoned = minion
	crest = variant if not minion and kind!=Kind.KING else -1
	epithet = Broods.title(forest,kind,crest,elite) if crest>=0 else ""
	pigment = Color.WHITE.lerp(Color(Broods.TINT[int(forest)][crest]),0.42) if crest>=0 else Color.WHITE
	if zone>=0:
		epithet = Lords.boss_name(zone) if kind==Kind.KING else Lords.KIN[zone][kind]
		if elite:
			epithet += " "+Broods.ORDER[0][maxi(0,crest)]
		pigment = Lords.GLOW[zone].lerp(pigment,0.43)
	if successor>=0:
		epithet = Dynasty.TITLES[successor]
		pigment = Color.WHITE
	elif champion>=0:
		epithet = Dynasty.NAMES[champion]
		if crest>=0:
			var seals := ["Шипы","Ива","Корни","Лоза","Крапива"] if forest else ["Пепел","Туман","Цепи","Склеп","Плач"]
			epithet += " · "+seals[crest%5]
		pigment = Color.WHITE.lerp(pigment,0.18)
	radius = [9,10,13,9,10,24][kind]
	if elite:
		radius += 2
	box.get_child(0).shape.radius = radius
	box.armor = ARMOR[kind]+(2 if elite else 0)
	if director.delve.rules&1:
		box.armor += 5
	box.impulse = Vector2.ZERO
	box.broken = 0
	box.conditions.clear()
	box.conditions.boss = kind==Kind.KING
	box.collision_layer = 0
	var health: int = GROVE_HP[kind] if forest else HEALTH[kind]
	var mini_boss := forest and kind==Kind.WARDEN and elite
	vitals.max_health = roundf(health*director.health_scale*(2.5 if mini_boss else (1.85 if elite else 1.0)))
	if crest>=0:
		vitals.max_health = roundf(vitals.max_health*Broods.LIFE[crest])
		if elite:
			vitals.max_health = maxf(vitals.max_health,roundf(128*director.health_scale))
			box.conditions.boss = true
	if zone>=0 and not minion:
		vitals.max_health = ceilf(vitals.max_health*(1.18+0.05*zone if kind==Kind.KING else 1.4+0.1*zone))
	vitals.health = vitals.max_health
	vitals.invulnerable = 0
	turn = 1 if index%2==0 else -1
	phase = 0
	pattern = 0
	elapsed = 0
	walk_progress = 0
	cooldown = 0.32
	flash = 0
	step = Vector2.ZERO
	steer = Vector2.ZERO
	aim = position.direction_to(field.hero.position)
	sprite.flip_h = aim.x<0
	sprite.scale = Vector2.ONE
	modulate = Color.WHITE
	show()
	_enter(State.RISE,1.05 if kind==Kind.KING else 0.51)
	_render()

func release() -> void:
	field.units.erase(self)
	box.collision_layer = 0
	vitals.health = 0
	state = State.OUT
	warning_layer.hide()
	hide()

func _enter(next: int, length := 0.0) -> void:
	if next==State.WIND or state==State.WIND:
		warning_layer.visible = next==State.WIND
	state = next
	age = 0
	duration = length

func _damaged(_amount: float) -> void:
	flash = 0.115

func _die() -> void:
	box.collision_layer = 0
	field.units.erase(self)
	_enter(State.FALL,1.2 if kind==Kind.KING else 0.42)
	director.defeated(self)

func stun(seconds: float) -> void:
	if state in [State.OUT,State.FALL,State.RISE,State.SHIFT]:
		return
	if not box.conditions.apply("stun",seconds):
		return
	_enter(State.STUN,minf(seconds,0.42 if kind==Kind.KING else 1.4))
	cooldown = 0.22

func tick(dt: float, visible_area: Rect2) -> void:
	elapsed += dt
	age += dt
	flash = maxf(0,flash-dt)
	if state==State.FALL:
		if age>=duration:
			release()
			return
		if kind==Kind.KING and int(age*10)!=int((age-dt)*10):
			field.effects.burst(position+Vector2(randf_range(-24,24),randf_range(-48,0)),GOLD,12)
		_render()
		return
	if state==State.RISE:
		if age>=duration:
			box.collision_layer = field.HOSTILE
			field.units.append(self)
			_enter(State.SEEK)
		_render()
		return
	if vitals.invulnerable>0 or vitals.mana<vitals.max_mana or vitals.stamina<vitals.max_stamina or vitals.exhausted or vitals.rest_delay>0:
		vitals.tick(dt)
	var affected := not box.conditions.effects.is_empty()
	if affected or box.conditions.control_lock>0:
		box.conditions.tick(dt,box)
	if state==State.FALL:
		return
	if affected and state!=State.SHIFT:
		if box.conditions.has("freeze") or box.conditions.has("fear") or (state!=State.STUN and box.conditions.has("stun")):
			age -= dt
			if box.conditions.has("fear"):
				var room: Rect2 = director.bounds.grow(-radius)
				position = (position+field.hero.position.direction_to(position)*65*dt).clamp(room.position,room.end)
			_render()
			return
		if box.conditions.has("silence") and kind in [Kind.HEXER,Kind.KING] and state==State.WIND:
			_enter(State.REST,0.35)
	cooldown = maxf(0,cooldown-dt)
	var delta: Vector2 = field.hero.position-position
	var dist := delta.length()
	var face := delta.normalized() if dist>0.1 else Vector2.RIGHT
	if elite and crest>=0 and phase==0 and vitals.health<=vitals.max_health*0.5:
		phase = 1
		pattern = 0
		cooldown = 0
		_enter(State.SHIFT,0.48)
		field.effects.wave(position,40,GOLD)
	elif kind==Kind.KING and state!=State.SHIFT and phase<2 and vitals.health/vitals.max_health<=[0.66,0.33][phase]:
		phase += 1
		pattern = 0
		_enter(State.SHIFT,1.1)
		vitals.invulnerable = duration
		director.enrage(phase)
	var velocity_now := Vector2.ZERO
	match state:
		State.SEEK:
			var reach: float = REACH[kind] if _next_move()==kind else 215
			var siege = director.omens
			if summoned and siege.kind==siege.Kind.SIEGE and siege.targets.get(self)==generation and dist>36:
				velocity_now = position.direction_to(siege.marker)*SPEED[kind]*0.79
				sprite.flip_h = velocity_now.x<0
			elif cooldown<=0 and (dist<=reach or kind==Kind.KING):
				_prepare(face)
			else:
				if (director.frame+index)%3==0 or age<0.03:
					step = _pursue(face,dist)
				velocity_now = step
				sprite.flip_h = face.x<0
		State.WIND:
			if age>=duration:
				_execute()
		State.ATTACK:
			if move==Move.CHARGE:
				velocity_now = aim*CHARGE_SPEED
				if not charge_hit and dist<CHARGE_HIT:
					_harm(13,145,aim)
					charge_hit = true
			if age>=duration:
				_enter(State.REST,0.23)
		State.STUN,State.REST,State.SHIFT:
			if age>=duration:
				_enter(State.SEEK)
	var mass := 0.08 if kind==Kind.KING else (0.46 if kind==Kind.WARDEN or elite else 1.0)
	if affected:
		velocity_now *= box.conditions.pace()
	if box.broken>0 or not box.impulse.is_zero_approx():
		velocity_now += box.take_motion(dt)*mass
	if state==State.SEEK:
		velocity_now += steer*mass
		if dist<radius+10:
			velocity_now -= face*48
	var old := position
	var limits: Rect2 = director.bounds.grow(-radius)
	if not velocity_now.is_zero_approx():
		position = (position+velocity_now*dt).clamp(limits.position,limits.end)
	walk_progress += old.distance_to(position)
	if visible_area.has_point(position) or state==State.WIND or index%10==director.frame%10:
		_render()

func _pursue(face: Vector2, distance: float) -> Vector2:
	var speed: float = SPEED[kind]*(1.18 if elite else 1.0)*(1.0+phase*0.17)
	if director.delve.rules&8:
		speed *= 1.28
	var advance := 1.0
	var strafe := 0.0
	match kind:
		Kind.ARCHER,Kind.HEXER:
			advance = clampf((distance-152)/39,-1.0,1.0)
			strafe = 0.54*turn
		Kind.HOUND:
			strafe = turn*(0.48 if distance>75 else 0.83)
			advance = 0.0 if distance<55 else 1.0
		Kind.KING:
			advance = clampf((distance-86)/35,-0.5,1.0)
			strafe = sin(elapsed)*0.46
		_:
			advance = 1.0 if distance>REACH[kind]*0.64 else 0.0
	if forest and kind==Kind.ARCHER:
		strafe = 1.1*turn
		speed *= 1.3
	if crest>=0:
		var course := Broods.course(crest,elapsed,distance)
		advance *= course.x
		strafe += course.y*turn
		speed *= Broods.PACE[crest]
	if zone>=0:
		var motion := Lords.movement(zone,elapsed,distance)
		advance *= motion.x
		strafe += motion.y*turn
	return (face*advance+face.orthogonal()*strafe).limit_length()*speed

func _next_move() -> int:
	if crest<0:
		return kind
	if zone>=0:
		return Move.SIGIL if pattern%2==1 or (pattern==0 and elite) else kind
	if elite:
		match pattern%3:
			0: return Move.FAN if phase else Move.SIGIL
			1: return Move.SIGIL if phase else kind
			2: return kind if phase else Move.FAN
	return Move.SIGIL if pattern%3==1 else kind

func _prepare(face: Vector2) -> void:
	aim = face
	mark = field.hero.position
	sprite.flip_h = face.x<0
	move = _next_move()
	if crest>=0:
		pattern += 1
	if kind==Kind.KING:
		var cycle: Array = WOODLAND[phase] if forest else PATTERNS[phase]
		if zone>=0:
			cycle = Lords.CYCLE[phase]
			move = Move.SIGIL
			attack_plan = Lords.plan(self,cycle[pattern%cycle.size()])
		else:
			move = cycle[pattern%cycle.size()]
		pattern += 1
	elif zone>=0 and move==Move.SIGIL:
		attack_plan = Lords.plan(self,0)
	charge_hit = false
	_enter(State.WIND,DELAY[move]*(1.0-0.09*phase))
	if zone>=0 and kind==Kind.KING:
		duration = 0.96-0.10*phase
	if elite or kind==Kind.KING or kind==Kind.WARDEN:
		field.sound.play(&"warning",0.58+phase*0.14)

func _execute() -> void:
	if kind==Kind.KING:
		var key: int = move if zone<0 else 14+zone*3+Lords.CYCLE[phase][(pattern-1)%Lords.CYCLE[phase].size()]
		director.attacks[key] = director.attacks.get(key,0)+1
	_enter(State.ATTACK,CHARGE_TIME if move==Move.CHARGE else 0.28)
	cooldown = COOLDOWN[kind]*(0.85 if elite else 1.0)*(1.0-0.12*phase)
	if zone>=0 and kind!=Kind.KING:
		cooldown *= 0.86
	var delta: Vector2 = field.hero.position-position
	match move:
		Move.SIGIL:
			if zone>=0:
				Lords.cast(self,attack_plan)
			else:
				Broods.cast(self)
			field.sound.play(&"staff",0.9)
		Move.FAN:
			for i in range(-1-phase,2+phase):
				_shoot(aim.rotated(i*_spread()),8,155+crest*8)
			field.sound.play(&"bow",0.69)
		Move.CUT:
			if delta.length()<=40 and aim.dot(delta.normalized())>0.12:
				_harm(10,84,aim)
			field.sound.play(&"sword",1.3)
		Move.CHARGE:
			if forest:
				for n in 3:
					director.rune(self,position+aim*(n*40),17,0.68+n*0.14,7,&"bleed")
			field.sound.play(&"sword",0.78)
		Move.SMASH:
			var center := position+aim*28
			if center.distance_to(field.hero.position)<46:
				_harm(21,190,aim)
			field.effects.wave(center,46,CRIMSON)
			if forest:
				_roots(5 if elite else 3)
				if elite:
					box.conditions.apply("shield",1.3,18)
			field.sound.play(&"break",0.72)
		Move.SHOT:
			if forest:
				for side in [-1,0,1]:
					_shoot(aim.rotated(side*0.21),9,204)
				turn *= -1
			else:
				_shoot(aim,12,240)
			field.sound.play(&"bow",0.8)
		Move.HEX:
			if forest:
				director.rune(self,mark,36,0.63,12,&"poison")
				for ally in field.units:
					if ally!=self and ally.position.distance_squared_to(position)<10404:
						ally.vitals.heal(8)
						field.effects.bolt(position,ally.position,CYAN)
			else:
				director.rune(self,mark,38,0.46,15,&"curse")
			field.sound.play(&"staff",0.68)
		Move.ROOTS:
			_roots(5+phase)
			field.sound.play(&"break",0.65)
		Move.THORNS:
			for i in 10+2*phase:
				_shoot(aim.rotated(TAU*i/(10+2*phase)),12,144+phase*18)
			field.sound.play(&"bow",0.6)
		Move.BLOOM:
			# Six buds close inward in sequence. The gap rotates each phase.
			for i in range(1,7):
				var bud := mark+aim.rotated(i*TAU/7+phase)*76
				director.rune(self,bud,32,0.59+0.07*i,14,&"poison")
			director.rune(self,mark,50,1.31,20,&"poison")
			field.sound.play(&"staff",0.74)
		Move.RING:
			director.shock(self,position,phase)
			field.sound.play(&"break",0.6)
		Move.SALVO:
			var count := 2+phase
			for i in range(-count,count+1):
				_shoot(aim.rotated(i*0.21),13,164+phase*25)
			field.sound.play(&"staff",0.52)
		Move.GRAVES:
			for i in range(-1-phase,2+phase):
				director.rune(self,mark+aim.orthogonal()*i*54,36,0.64+absf(i)*0.13,18)
			field.sound.play(&"staff",0.82)
		Move.CALL:
			director.summon(phase)
	if elite and not forest:
		director.rune(self,position,57,0.82,14)

func _spread() -> float:
	return (0.32 if forest else 0.18)+crest*0.045

func _roots(count: int) -> void:
	for n in count:
		var at := position+aim*(30+n*44)
		director.rune(self,at,28,0.41+n*0.14,16,&"slow")

func _harm(damage: int, push: float, direction: Vector2) -> void:
	var hit := Strike.new(self,direction,damage*_power(),push)
	if zone>=0 and kind==Kind.BONE:
		hit.status = Lords.HEX[zone]
	elif forest and kind==Kind.BONE:
		hit.status = &"poison"
	field.hero.hurtbox.receive(hit)

func _power() -> float:
	return (1.35 if elite else 1.0)*(1.2+zone*0.12 if zone>=0 else 1.0)

func _shoot(d: Vector2, damage: int, speed: float) -> void:
	var hit := Strike.new(self,d,damage*_power(),85)
	if zone>=0:
		hit.status = Lords.HEX[zone]
	elif move==Move.FAN:
		hit.status = Broods.STATUS[int(forest)][crest]
	elif forest:
		hit.status = &"bleed" if kind==Kind.KING else &"poison"
	field.shoot(position,hit,field.PLAYER,speed,SHOT_REACH,3 if kind==Kind.ARCHER else 0)

func _render() -> void:
	var t := clampf(age/maxf(0.01,duration),0,1)
	var row := 0
	var frame_id := int(elapsed*7)%8
	var tint := Color.WHITE
	match state:
		State.SEEK:
			if step.length_squared()>10:
				row = 1
				frame_id = int(walk_progress/3)%8
		State.WIND:
			row = 2
			tint = Color(1.0+0.32*t,1.0-0.18*t,1.0-0.24*t)
		State.ATTACK: row = 3
		State.FALL:
			row = 4
			tint = Color(1.55,0.65,0.45,1.0-t)
		State.RISE:
			row = 5
			tint = Color(0.75,1,1,t)
		State.STUN: tint = Color("9edbff")
		State.SHIFT: tint = Color(1.7,1.0+sin(age*12)*0.33,0.6)
	if row>=2:
		frame_id = mini(7,int(t*8))
	var body := successor if successor>=0 else (champion%10 if champion>=0 else kind)
	sprite.frame = body*48+row*8+frame_id
	if flash>0 and not field.effects.reduced:
		tint = Color(2.4,1.75,1.4,tint.a)
	sprite.modulate = tint*pigment
	if aspect.visible:
		aspect.modulate = tint
		if kind==Kind.KING or summoned or (director.frame+index)%3==0 or overlay_state!=state:
			aspect.queue_redraw()
	var marked: bool = not box.conditions.effects.is_empty()
	var animated := marked or state in [State.RISE,State.SHIFT,State.STUN,State.WIND]
	if state!=overlay_state or vitals.health!=overlay_hp or marked!=overlay_effects or (animated and (director.frame+index)%2==0):
		queue_redraw()
		if state==State.WIND:
			warning_layer.queue_redraw()
		overlay_state = state
		overlay_hp = vitals.health
		overlay_effects = marked

func _draw() -> void:
	if state==State.OUT:
		return
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.35))
	draw_circle(Vector2.ZERO,radius*1.35,Color("08071b94"))
	draw_set_transform(Vector2.ZERO)
	if state==State.FALL:
		return
	var t := clampf(age/maxf(0.01,duration),0,1)
	if state==State.RISE or state==State.SHIFT:
		WarningArt.arrival(self,Vector2.ZERO,radius+8+7*(1-t),t,CYAN if state==State.RISE else GOLD)
		return
	var y := -bar_height()
	box.conditions.paint(self,int(y)-17)
	if crest>=0:
		Broods.insignia(self,y)
	if kind!=Kind.KING and (elite or vitals.health<vitals.max_health):
		draw_rect(Rect2(-14,y-3,28,5),Color("120e20"))
		draw_rect(Rect2(-13,y-2,round(26*vitals.health/vitals.max_health),3),GOLD if elite else CRIMSON)
	if elite:
		draw_colored_polygon([Vector2(-6,y-11),Vector2(-3,y-8),Vector2(0,y-13),Vector2(3,y-8),Vector2(6,y-11),Vector2(4,y-5),Vector2(-4,y-5)],GOLD)
	if state==State.STUN:
		for i in 3:
			draw_circle(Vector2(cos(age*8+i*2)*9,y-4+sin(age*8+i*2)*3),1.6,CYAN)

func bar_height() -> int:
	if champion>=0:
		return 66
	if forest:
		return [43,36,52,48,46,85][kind]+(18 if elite and kind==Kind.WARDEN else (6 if elite else 0))
	return HEIGHT[kind]+(5 if elite else 0)

func _draw_warning() -> void:
	if state!=State.WIND:
		return
	var t := clampf(age/maxf(0.01,duration),0,1)
	var simple: bool = field.effects.reduced or field.units.size()>100
	var target := mark-position
	match move:
		Move.SIGIL:
			if zone>=0:
				Lords.preview(self,warning_layer,attack_plan,t,simple)
			else:
				var shape := Broods.footprints(self)
				for offset in shape.offsets:
					WarningArt.preview(warning_layer,target+offset,shape.radius)
		Move.FAN:
			for i in range(-1-phase,2+phase):
				WarningArt.ray(warning_layer,aim.rotated(i*_spread()),t,SHOT_REACH,simple)
		Move.CUT:
			WarningArt.slash(warning_layer,aim,t)
		Move.CHARGE:
			WarningArt.charge(warning_layer,t,charge_path(),CHARGE_HIT)
			if forest and not simple:
				for i in 3:
					WarningArt.preview(warning_layer,aim*(40*i),17)
		Move.SMASH:
			WarningArt.rune(warning_layer,aim*28,46,t,simple)
			if forest:
				_preview_roots(5 if elite else 3)
		Move.SHOT,Move.SALVO:
			var count := (2+phase) if move==Move.SALVO else (1 if forest else 0)
			for i in range(-count,count+1):
				WarningArt.ray(warning_layer,aim.rotated(i*0.21),t,SHOT_REACH,simple)
		Move.HEX:
			WarningArt.preview(warning_layer,target,36 if forest else 38)
		Move.GRAVES:
			for i in range(-1-phase,2+phase):
				WarningArt.preview(warning_layer,target+aim.orthogonal()*i*54,36)
		Move.RING:
			WarningArt.timer(warning_layer,Vector2.ZERO,director.ring_radius(phase),t)
		Move.CALL:
			WarningArt.arrival(warning_layer,Vector2.ZERO,40,t,CYAN)
		Move.ROOTS:
			_preview_roots(5+phase)
		Move.THORNS:
			for i in 10+2*phase:
				WarningArt.ray(warning_layer,aim.rotated(TAU*i/(10+2*phase)),t,SHOT_REACH,simple)
		Move.BLOOM:
			for i in range(1,7):
				WarningArt.preview(warning_layer,target+aim.rotated(i*TAU/7+phase)*76,32)
			WarningArt.preview(warning_layer,target,50)

func _preview_roots(count: int) -> void:
	for n in count:
		WarningArt.preview(warning_layer,aim*(30+n*44),28)

# Project the same clamped movement as tick(), including a slide along the wall.
# Only the portion of a speed modifier still active after wind-up affects the path.
func charge_path() -> PackedVector2Array:
	var room: Rect2 = director.bounds.grow(-radius)
	var wait := maxf(0,duration-age)
	var haste := _overlap("haste",wait)
	var slow := _overlap("slow",wait)
	var both := minf(haste,slow)
	var time_left := CHARGE_TIME-maxf(haste,slow)+(haste-both)*1.32+(slow-both)*0.58+both*1.32*0.58
	var travel := aim*CHARGE_SPEED*time_left
	var end := (position+travel).clamp(room.position,room.end)-position
	var path := PackedVector2Array([Vector2.ZERO])
	var fraction := 1.0
	for axis in 2:
		if absf(travel[axis])>0.001:
			fraction = minf(fraction,end[axis]/travel[axis])
	var bend := travel*fraction
	if bend.length_squared()>1 and bend.distance_squared_to(end)>1:
		path.append(bend)
	if end.length_squared()>1:
		path.append(end)
	return path

func _overlap(key: String, wait: float) -> float:
	if not box.conditions.has(key):
		return 0
	return clampf(box.conditions.effects[key].time-wait,0,CHARGE_TIME)
