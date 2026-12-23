extends Node2D

const Enemy = preload("res://run/enemy.gd")
const Strike = preload("res://combat/strike.gd")
const K = Enemy.Kind
const ORIGIN := Vector2(2048,0)
const SIZE := Vector2(896,544)
const START := ORIGIN+Vector2(448,288)
const LIMIT := 32
const MIN_SPAWN := 154.0
const DECKS := [
	[0,0,1,0,0,1],
	[0,3,1,0,3,1,0,2],
	[4,0,1,3,0,1,2,0,4,0],
	[1,0,3,4,0,1,2,3,0,4,2,0,1,0]
]
enum Stage { OFF, BREAK, WAVE, BOSS, FINALE, WON, LOST }
var bounds := Rect2(ORIGIN+Vector2(96,114),Vector2(704,338))
var pool: Array[Enemy] = []
var field: Node
var world: Node
var hud: Node2D
var boss: CharacterBody2D
var stage := Stage.OFF
var wave := 0
var frame := 0
var elapsed := 0.0
var delay := 0.0
var spawned := 0
var planned := 0
var kills := 0
var elites := 0
var level_base := 1
var difficulty := 1.0
var health_scale := 1.0
var births := 0
var total_active := 0
var high_water := 0
var calls := 0
var attacks := {}
var hazards: Array[Dictionary] = []
var orbs: Array[Dictionary] = []
var xp_remainder := 0
var lich_kills := 0
var cells := {}
var dense_frame := -10
var rng := RandomNumberGenerator.new()
var brood_rng := RandomNumberGenerator.new()
var original_zoom := Vector2.ONE
var pending_win := false
var credited := {}
var music := AudioStreamPlayer.new()
var loot := preload("res://items/loot.gd").new()
var forest := false
const Regions = preload("res://world/regions.gd")
const Lords = preload("res://run/lords.gd")
var zone := -1
var frontier := preload("res://run/frontier.gd").new()
var delve := preload("res://run/delve.gd").new()
var omens := preload("res://run/omens.gd").new()
var trail := preload("res://run/trail.gd").new()

func setup(court: Node, overlay: Node) -> void:
	world = court
	field = world.arena
	z_index = -1
	hud = preload("res://run/report.gd").new()
	hud.run = self
	overlay.add_child(hud)
	add_child(music)
	music.volume_db = -14
	music.stream = preload("res://run/dirge.gd").compose()
	loot.run = self
	add_child(loot)
	add_child(trail)
	trail.run = self
	trail.hide()
	frontier.run = self
	frontier.position = START
	add_child(frontier)
	frontier.hide()
	delve.run = self
	delve.position = START
	add_child(delve)
	delve.hide()
	omens.run = self
	add_child(omens)
	omens.hide()
	for i in LIMIT:
		var enemy := Enemy.new()
		world.get_node("Actors").add_child(enemy)
		enemy.setup(self,i)
		pool.append(enemy)

func begin(in_forest := false, territory := -1) -> void:
	zone = territory
	forest = in_forest
	brood_rng.seed = rng.state
	credited.clear()
	world.contracts.wounded = false
	_clear_draft()
	loot.begin()
	stage = Stage.BREAK
	wave = 0
	frame = 0
	elapsed = 0
	kills = 0
	elites = 0
	births = 0
	total_active = 0
	high_water = 0
	calls = 0
	spawned = 0
	planned = 0
	attacks.clear()
	level_base = field.hero.level
	health_scale = difficulty*(1.0+minf(0.35,(level_base-1)*0.024))
	if zone>=0:
		health_scale *= [1.08,1.32,1.65,2.1,2.7][zone]
		frontier.begin()
	original_zoom = field.camera.zoom
	pending_win = false
	delay = 2.4
	if forest:
		trail.begin()
	delve.begin()
	if zone>=0 and not delve.mode:
		omens.begin()
	hud.show()
	hud.queue_redraw()

func finish() -> void:
	omens.reset()
	delve.reset()
	frontier.reset()
	zone = -1
	forest = false
	trail.hide()
	if stage==Stage.OFF:
		return
	loot.reset()
	_clear_draft()
	stage = Stage.OFF
	music.stop()
	field.camera.zoom = original_zoom
	for enemy in pool:
		enemy.release()
	cells.clear()
	boss = null
	hazards.clear()
	field.clear()
	hud.hide()
	queue_redraw()

func lose() -> void:
	if stage in [Stage.OFF,Stage.LOST,Stage.WON]:
		return
	stage = Stage.LOST
	world.chronicle.data.losses += 1
	field.hero.bag.settle(true)
	_end_screen()

func _end_screen() -> void:
	omens.reset()
	delve.hide()
	frontier.reset()
	_clear_draft()
	music.stop()
	field.clear()
	hazards.clear()
	field.hero.enabled = false
	field.hero.combat.reset()
	delay = 0.45
	hud.queue_redraw()
	queue_redraw()

func _physics_process(dt: float) -> void:
	if stage==Stage.OFF or world.travelling:
		return
	if stage in [Stage.WON,Stage.LOST]:
		delay -= dt
		if delay<=0 and Input.is_action_just_pressed("interact"):
			world._transfer(true)
		return
	if pending_win:
		pending_win = false
		stage = Stage.FINALE
		field.hero.spells.clear()
		loot.victory()
		world.chronicle.complete(self)
		omens.reset()
		delve.hide()
		if zone<0 and not delve.mode:
			world.contracts.victory()
		frontier.reset()
		world.checkpoint.emit()
		delay = 1.45
		field.clear()
		hazards.clear()
		field.hero.enabled = false
		for enemy in pool:
			if enemy!=boss and enemy.state!=Enemy.State.OUT:
				enemy.release()
		field.sound.play(&"break",0.48)
		queue_redraw()
	if field.freeze>0:
		return
	if stage!=Stage.FINALE:
		loot.tick(dt)
		_gather(dt)
	delay -= dt
	frame += 1
	if stage==Stage.FINALE:
		if boss.state!=Enemy.State.OUT:
			boss.tick(dt,bounds)
		if delay<=0:
			stage = Stage.WON
			field.sound.play(&"level")
			_end_screen()
		return
	elapsed += dt
	_count()
	var dense: bool = field.units.size()>100
	if dense:
		_crowd_spacing()
	elif frame%3==0:
		dense_frame = -10
		_separate()
	if forest:
		trail.tick(dt)
		if stage==Stage.LOST or world.travelling:
			return
	if delve.mode:
		delve.tick(dt)
		if stage==Stage.LOST or world.travelling:
			return
	elif zone>=0 and stage==Stage.WAVE:
		omens.tick(dt)
		if stage==Stage.LOST or world.travelling:
			return
	if zone>=0 and stage in [Stage.WAVE,Stage.BOSS]:
		frontier.tick(dt)
		if stage==Stage.LOST:
			return
	if stage==Stage.BREAK and delay<=0 and not delve.camp and not (forest and trail.rest):
		_next_wave()
	if stage==Stage.WAVE:
		if spawned<planned and delay<=0 and total_active<_cap():
			_deal()
		elif spawned>=planned and total_active==0:
			stage = Stage.BREAK
			delay = 3.4
			if delve.mode in [1,2]:
				delve.rest()
			else:
				heal_between()
			if zone>=0:
				frontier.rest()
			if forest:
				trail.camp()
	var visible_area := Rect2(field.camera.get_screen_center_position()-Vector2(370,270),Vector2(740,540))
	for enemy in pool:
		if enemy.state!=Enemy.State.OUT:
			# Integrate the elapsed time at 20 Hz for dense mobs. Keep charging
			# hounds, boss, and incapacitated actors on normal physics ticks.
			enemy.accumulated += dt
			if dense and (enemy.index+frame)%3 and enemy.kind!=K.KING:
				if enemy.state in [Enemy.State.SEEK,Enemy.State.WIND,Enemy.State.REST] or (enemy.state==Enemy.State.ATTACK and enemy.kind!=K.HOUND):
					continue
			var step: float = enemy.accumulated
			enemy.accumulated = 0.0
			enemy.tick(step,visible_area)
		if stage==Stage.LOST:
			return
	_tick_hazards(dt)
	if frame%3==0:
		hud.queue_redraw()

func heal_between() -> void:
	if wave==2 and not forest:
		loot.place_chest()
	field.clear()
	hazards.clear()
	queue_redraw()
	field.hero.vitals.heal(24 if wave<4 else 52)
	field.hero.vitals.mana = field.hero.vitals.max_mana
	field.hero.vitals.changed.emit()
	field.effects.wave(field.hero.position,35,field.MINT)
	field.sound.play(&"gate",1.3)

func _count() -> void:
	total_active = 0
	for enemy in pool:
		if enemy.state not in [Enemy.State.OUT,Enemy.State.FALL]:
			total_active += 1
	high_water = maxi(total_active,high_water)

func _cap() -> int:
	if zone>=0:
		return mini(LIMIT,10+zone*2+wave*2)
	return mini(LIMIT,4+wave*2+mini(3,field.hero.level/3))

func _next_wave() -> void:
	if not delve.second:
		wave += 1
	var shield: int = field.hero.bonus("barrier")
	if shield>0:
		field.hero.hurtbox.conditions.apply("shield",180,shield)
	spawned = 0
	delay = 0
	if delve.mode and not delve.prepare():
		return
	if delve.mode in [1,2]:
		_boss_wave()
	elif zone>=0 and wave<=Regions.DECKS[zone].size():
		stage = Stage.WAVE
		planned = Regions.DECKS[zone][wave-1].size()*2+zone
		frontier.wave_start()
		field.sound.play(&"warning",0.86+zone*0.06)
	elif forest and wave<=3:
		stage = Stage.WAVE
		planned = trail.deck.size()
		field.sound.play(&"warning",0.89)
	elif zone<0 and not forest and wave<=DECKS.size():
		stage = Stage.WAVE
		planned = DECKS[wave-1].size()+mini(3,field.hero.level/4)
		field.sound.play(&"warning",0.89)
	else:
		_boss_wave()

func _boss_wave() -> void:
	stage = Stage.BOSS
	planned = 1
	field.camera.zoom = Vector2.ONE
	boss = spawn(K.KING,_spawn_point(),false,false)
	if zone>=0:
		frontier.wave_start()
	field.camera.focus = boss
	music.pitch_scale = [0.93,0.72,0.87,1.12,0.65][zone] if zone>=0 else (0.83 if forest else 1.0)
	music.play()
	field.sound.play(&"gate",0.63)

func _deal() -> void:
	var deck: Array = delve.deck if delve.mode in [1,2] else (Regions.DECKS[zone][wave-1] if zone>=0 else (trail.deck if forest else DECKS[wave-1]))
	var elite := wave>=3 and (spawned==planned-1 or (wave==4 and spawned==3))
	if forest:
		elite = (wave>=2 or trail.thicket) and spawned==planned-1
	elif zone>=0:
		elite = (wave>=2 and spawned==planned-1) or (zone>=3 and wave>=3 and spawned==2) or (planned>=14 and spawned==planned/2)
	if delve.rules&2 and spawned==0:
		elite = true
	var point := _spawn_point()
	var kind: int = deck[spawned%deck.size()]
	# Preserve the guardian at the end of the underground route.
	if zone<0 and elite and not (forest and wave==3):
		kind = brood_rng.randi_range(0,4)
	var crest := brood_rng.randi_range(0,4 if elite else 9)
	var actor := spawn(kind,point,elite,false,crest)
	if not actor:
		return
	if delve.mode in [1,2] and delve.depth%2==0 and spawned==planned-1:
		delve.guard_room(actor)
	spawned += 1
	var pace := 1.0+minf(elapsed*0.004,0.42)+minf(field.hero.level*0.025,0.23)
	delay = (0.9 if wave<3 else 0.54)*(1.0+total_active*0.055)/(pace*difficulty)
	if zone>=0:
		delay *= 0.16 if spawned%3 else 0.92
	total_active += 1

func _spawn_point() -> Vector2:
	var best := START
	var score := -INF
	var inner := bounds.grow(-27)
	for i in 28:
		var a := rng.randf_range(0,TAU)
		var d := rng.randf_range(180,282)
		var point: Vector2 = field.hero.position+Vector2.from_angle(a)*d
		point = point.clamp(inner.position,inner.end)
		var distance: float = point.distance_to(field.hero.position)
		var gap := 64.0
		for actor in pool:
			if actor.state!=Enemy.State.OUT:
				gap = minf(gap,actor.position.distance_to(point))
		if distance>=MIN_SPAWN and gap>=43:
			return point
		var rank := minf(distance,MIN_SPAWN)+gap*0.5
		if distance>=MIN_SPAWN and rank>score:
			score = rank
			best = point
	if score==-INF:
		best = inner.position if field.hero.position.x>START.x else inner.end
	return best

func spawn(kind: int, point: Vector2, elite := false, minion := false, crest := -1) -> CharacterBody2D:
	for actor in pool:
		if actor.state==Enemy.State.OUT:
			actor.activate(kind,point,elite,minion,crest)
			births += 1
			return actor
	return null

# Refresh a bounded neighborhood at 20 Hz instead of comparing every pair every frame.
func _separate() -> void:
	cells.clear()
	for unit in field.units:
		var key := Vector2i(unit.position/40)
		if not cells.has(key):
			cells[key] = []
		cells[key].append(unit)
	for unit in field.units:
		var key := Vector2i(unit.position/40)
		var force := Vector2.ZERO
		for dx in range(-1,2):
			for dy in range(-1,2):
				var bin := key+Vector2i(dx,dy)
				if not cells.has(bin):
					continue
				for other in cells[bin]:
					if other==unit:
						continue
					var delta: Vector2 = unit.position-other.position
					var min_d: float = unit.radius+other.radius+4
					if delta.length_squared()<min_d*min_d:
						force += delta.normalized()*(min_d-delta.length())*5
		unit.steer = force.limit_length(75)

# Spread dense steering queries over six updates (10 Hz per actor). A packed
# cell samples a rotating subset instead of scanning the same crowd per actor.
func _crowd_spacing() -> void:
	if dense_frame>frame or frame-dense_frame>=3 or cells.is_empty():
		dense_frame = frame
		cells.clear()
		for unit in field.units:
			var key := Vector2i(unit.position/28)
			if not cells.has(key):
				cells[key] = []
			cells[key].append(unit)
	for idx in range(frame%6,field.units.size(),6):
		var unit: Enemy = field.units[idx]
		var at := unit.position
		var key := Vector2i(at/28)
		var force := Vector2.ZERO
		var base: float = unit.radius+4
		for dx in range(-1,2):
			for dy in range(-1,2):
				var bin := key+Vector2i(dx,dy)
				if not cells.has(bin):
					continue
				var near: Array = cells[bin]
				var offset := (idx+frame/6)%near.size()
				for k in mini(near.size(),2):
					var other: Enemy = near[(offset+k)%near.size()]
					if other==unit or other.state==Enemy.State.FALL:
						continue
					var delta := at-other.position
					var radius: float = base+other.radius
					var length_sq := delta.length_squared()
					if length_sq<radius*radius:
						force += delta*(radius/sqrt(maxf(0.01,length_sq))-1.0)*5
		unit.steer = force.limit_length(75)

func defeated(actor: CharacterBody2D) -> void:
	if stage not in [Stage.BREAK,Stage.WAVE,Stage.BOSS] or actor.state==Enemy.State.OUT:
		return
	if credited.get(actor.index,-1)==actor.generation:
		return
	credited[actor.index] = actor.generation
	if actor==delve.sentinel:
		delve.sentinel = null
	kills += 1
	if actor.elite:
		elites += 1
	if not actor.summoned:
		world.friend.on_kill()
		world.chronicle.killed(actor)
		if zone<0:
			world.contracts.kill(actor.kind,actor.elite)
		else:
			frontier.fallen(actor)
		if not (actor.kind==K.KING and delve.rules&32 and not delve.second):
			loot.drop(actor)
		if actor.kind!=K.KING:
			orbs.append({"pos":actor.position,"xp":12 if actor.elite else 5,"chase":false})
			var raised := int(field.hero.bonus("raise")>0)
			if field.hero.tree.Trait.LICH in field.hero.tree.learned:
				lich_kills = (lich_kills+1)%3
				raised += int(lich_kills==0)
			if raised>0:
				field.hero.spells.summon(actor.position,raised)
		field.hero.vitals.heal(field.hero.bonus("drain"))
		var xp := 90 if actor.kind==K.KING else (22 if actor.elite else 7)
		var earned := roundi(xp*[1.4,1.85,2.35,3.0,4.0][zone]) if zone>=0 else xp
		earned = roundi(earned*delve.reward)
		if field.hero.level>=100:
			var data: Dictionary = world.chronicle.data
			var old: int = data.mastery/2500
			data.mastery = mini(2147483647,data.mastery+earned)
			if data.mastery/2500>old:
				data.seals += 3
				field.hero.recalculate()
		else:
			field.hero.gain_xp(earned)
		if actor.kind==K.BONE and not forest and zone<0:
			field.hero.career.contract(0)
		if actor.elite:
			field.hero.career.contract(1)
		if actor.kind==K.KING and not forest and zone<0:
			field.hero.career.contract(2)
	if actor.kind==K.KING:
		if delve.boss_fell():
			return
		pending_win = true
		field.hero.vitals.invulnerable = 2
		field.effects.wave(actor.position,146,field.GOLD)
	elif actor.elite:
		field.sound.play(&"break",0.86)

func enrage(phase: int) -> void:
	field.sound.play(&"gate",0.49+phase*0.1)
	field.effects.wave(boss.position,97,field.GOLD)
	music.pitch_scale = 1.0+phase*0.08

func summon(phase: int) -> void:
	calls += 1
	for i in 2+phase:
		if field.units.size()>=8:
			return
		spawn(K.HOUND if i==3 else K.BONE,_spawn_point(),false,true)
	field.sound.play(&"gate",0.67)

func rune(source: Node, point: Vector2, radius: float, wait: float, damage: int, status := &"weak") -> void:
	hazards.append({"source":source,"generation":source.generation,"point":point,"radius":radius,"life":wait,"age":0.0,"damage":damage,"ring":false,"status":status})
	queue_redraw()

func ring_radius(phase: int) -> int:
	return 150+phase*18

func shock(source: Node, point: Vector2, phase: int) -> void:
	hazards.append({"source":source,"generation":source.generation,"point":point,"radius":ring_radius(phase),"life":1.55,"age":0.0,"damage":21,"ring":true,"spent":false})
	queue_redraw()

func _tick_hazards(dt: float) -> void:
	if hazards.is_empty():
		return
	for i in range(hazards.size()-1,-1,-1):
		var h := hazards[i]
		h.age += dt
		var fraction := minf(1,h.age/h.life)
		var delta: Vector2 = field.hero.position-h.point
		var contact: bool = delta.length()<=h.radius and fraction>=1
		if h.ring:
			contact = not h.spent and delta.length()<=h.radius and absf(delta.length()-fraction*h.radius)<=10
		if contact:
			h.spent = true
			var dir := delta.normalized() if delta else Vector2.DOWN
			var packet := Strike.new(h.source,dir,h.damage,150)
			packet.incarnation = h.generation
			if not h.ring:
				packet.status = h.status
				packet.duration = 2.8
			field.hero.hurtbox.receive(packet)
			if stage==Stage.LOST:
				return
		if fraction>=1:
			if not h.ring:
				field.effects.wave(h.point,h.radius,Enemy.CRIMSON)
				field.effects.burst(h.point,Enemy.CRIMSON,9)
			hazards.remove_at(i)
	queue_redraw()

func _clear_draft() -> void:
	orbs.clear()
	xp_remainder = 0
	lich_kills = 0
	field.hero.spells.clear()
	field.hero.draft.reset()
	queue_redraw()

func _gather(dt: float) -> void:
	if orbs.is_empty():
		return
	var hero: Node2D = field.hero
	var reach: float = 86+hero.bonus("radius")
	for i in range(orbs.size()-1,-1,-1):
		var orb := orbs[i]
		if stage==Stage.BREAK or hero.position.distance_to(orb.pos)<=reach:
			orb.chase = true
		if not orb.chase:
			continue
		orb.pos = orb.pos.move_toward(hero.position,dt*365)
		if hero.position.distance_to(orb.pos)<10:
			orbs.remove_at(i)
			var pending: int = hero.draft.pending
			var scaled: int = orb.xp*(100+hero.bonus("experience"))+xp_remainder
			hero.draft.gain(scaled/100)
			xp_remainder = scaled%100
			field.effects.burst(hero.position,Color("c097ff"),4)
			if pending!=hero.draft.pending:
				field.sound.play(&"level",1.24)
	queue_redraw()

func _draw() -> void:
	for orb in orbs:
		var p: Vector2 = orb.pos.round()+Vector2(0,-6+roundf(sin(elapsed*5+orb.pos.x)*2))
		var r := 5 if orb.xp>5 else 3
		draw_circle(p,r+5,Color("9758ff30"))
		draw_circle(p,r+2,Color("ab75ff60"))
		draw_colored_polygon([p+Vector2.UP*(r+2),p+Vector2.RIGHT*r,p+Vector2.DOWN*(r+2),p+Vector2.LEFT*r],Color("c696ff"))
		draw_line(p+Vector2.UP*r,p+Vector2.LEFT*(r-1),Color.WHITE,2)
	for h in hazards:
		var t: float = h.age/h.life
		var point: Vector2 = h.point
		var radius: float = h.radius
		if h.ring:
			draw_arc(point,radius,0,TAU,96,Color("ffb05470"))
			var r := maxf(2,radius*t)
			draw_arc(point,r,0,TAU,88,Color("f8443f62"),13)
			draw_arc(point,r,0,TAU,88,Color("ffb054"),3)
			for i in 20:
				var v := Vector2.from_angle(i*TAU/20)
				draw_line(point+v*r,point+v*(r+7),Color("ffeb99"),2)
		else:
			draw_circle(point,radius,Color("ee183242"))
			draw_arc(point,radius,0,TAU,36,Color("ff543b"),2)
			draw_arc(point,maxf(1,radius*(1-t)),0,TAU,36,Color("ffe284"),2)
			var star := PackedVector2Array()
			for i in 6:
				star.append(point+Vector2.from_angle(i*2*TAU/5+t)*radius)
			draw_polyline(star,Color("ef4154aa"),1)
