extends "res://tests/character.gd"

const Enemy = preload("res://run/enemy.gd")
const Strike = preload("res://combat/strike.gd")
const K = Enemy.Kind
const S = Enemy.State
var director: Node
var arena: Node
var hero_start: Vector2
var current: Node

func enter() -> void:
	world.travel(true)
	world.travel(false,true)
	director.delay = 500
	director.hud.hide() # Synthetic encounters do not use the wave countdown.
	director.rng.seed = 612
	hero.combat.rng.seed = 348
	await ticks(3)

func solo(kind: int, distance: float, elite := false) -> void:
	await enter()
	current = director.spawn(kind,hero_start+Vector2(distance,0),elite)
	expect(current.state==S.RISE and current.box.collision_layer==0,"telegraphed spawn")
	await ticks(34)
	expect(current.state==S.SEEK and current.box.collision_layer==16,"target enabled on rise")

func wait_state(wanted: int, limit := 200) -> void:
	for i in limit:
		if current.state==wanted:
			return
		await ticks(1)
	expect(false,"missing state "+str([current.kind,wanted,current.state]))

func incoming() -> void:
	arena.shoot(hero.position-Vector2(45,0),Strike.new(current,Vector2.RIGHT,200,0),8,260,90,0)
	await ticks(19)

func patterns() -> void:
	for phase in 3:
		await enter()
		director.wave = 4
		director._next_wave()
		current = director.boss
		await ticks(70)
		current.phase = phase
		current.mark = hero_start
		current.move = Enemy.Move.SALVO
		current._execute()
		var count := 0
		for bolt in arena.pool:
			if bolt.visible:
				count += 1
		expect(count==5+2*phase,"fan size")
		arena.clear()
		current.move = Enemy.Move.GRAVES
		current._execute()
		expect(director.hazards.size()==3+phase*2,"grave chain length")
		current.move = Enemy.Move.CALL
		current._execute()
		await ticks(33)
		expect(arena.units.size()==3+phase,"summons join combat")
		var minion: Node = arena.units.back()
		var before: int = hero.level*100+hero.xp
		minion.box.receive(Strike.new(hero,Vector2.RIGHT,300,0))
		expect(minion.summoned and minion.state==S.FALL and hero.level*100+hero.xp==before,"no summon farming")

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	world = current_scene.world
	director = world.run
	arena = world.arena
	hero = world.player
	stats = hero.vitals
	hero_start = director.START
	isolate_combat()
	for action in ["move_up","move_left","move_down","move_right","pause","roll","interact","zoom_view","sprint"]:
		Input.action_release(action)
		InputMap.action_erase_events(action)
	current_scene.play()
	await ticks(92)
	await enter()
	for point in [director.bounds.position+Vector2(10,10),director.bounds.end-Vector2(10,10),hero_start]:
		hero.position = point
		var valid := true
		for i in 200:
			var spot: Vector2 = director._spawn_point()
			valid = valid and director.bounds.has_point(spot) and spot.distance_to(point)>=director.MIN_SPAWN
		expect(valid,"200 legal spawns at "+str(point))
	await solo(K.BONE,86)
	await wait_state(S.WIND)
	expect(current.position.x<hero_start.x+35 and stats.health==stats.max_health,"pursuit, no early hit")
	await snap("pursuit")
	await wait_state(S.ATTACK)
	expect(stats.health==stats.max_health-10,"slash")
	await solo(K.HOUND,97)
	await wait_state(S.WIND)
	await snap("charge")
	await wait_state(S.ATTACK)
	await ticks(23)
	expect(stats.health==stats.max_health-13,"one hit from dash")
	await solo(K.HOUND,97)
	await wait_state(S.WIND)
	reset_at(hero_start+Vector2(0,86))
	await ticks(66)
	expect(stats.health==stats.max_health,"dodge locked dash")
	await solo(K.WARDEN,45)
	await wait_state(S.WIND)
	await ticks(31)
	await snap("hammer")
	expect(stats.health==stats.max_health and current.duration>0.8,"slow windup")
	await wait_state(S.ATTACK)
	expect(stats.health==stats.max_health-21,"hammer damage")
	await solo(K.ARCHER,95)
	await wait_state(S.WIND)
	expect(current.position.x>hero_start.x+95,"archer retreats")
	await wait_state(S.ATTACK)
	await ticks(11)
	await snap("red_arrow")
	await ticks(23)
	expect(stats.health==stats.max_health-12,"hostile arrow")
	await solo(K.HEXER,135)
	await wait_state(S.ATTACK)
	expect(not director.hazards.is_empty() and stats.health==stats.max_health,"magic delayed")
	await snap("hex")
	await ticks(32)
	expect(stats.health==stats.max_health-15 and director.hazards.is_empty(),"hex damage")
	await solo(K.BONE,30,true)
	expect(current.vitals.health>60 and current.box.armor==3,"elite stats")
	await wait_state(S.ATTACK)
	expect(not director.hazards.is_empty() and stats.health<stats.max_health-10,"elite retaliation")
	await snap("crowned")
	await ticks(60)
	expect(stats.health<stats.max_health-24,"elite delayed detonation")
	var stale := Strike.new(current,Vector2.RIGHT,17,0)
	var old: Node = current
	current.box.receive(Strike.new(hero,Vector2.RIGHT,300,0))
	await ticks(40)
	expect(current.state==S.OUT and not arena.units.has(current) and director.elites==1,"pool returns dead")
	current = director.spawn(K.ARCHER,hero_start+Vector2(110,0))
	await ticks(34)
	expect(current==old and not current.elite and current.box.broken==0 and current.vitals.health==36,"slot reset")
	arena._impact(stale,&"parry",0,hero)
	expect(current.state==S.SEEK,"old projectile cannot stun a reused slot")
	await enter()
	director.rune(current,hero_start,52,0.3,14)
	await press("pause")
	await process_frame
	var frozen: float = director.elapsed
	await ticks(50)
	expect(frozen==director.elapsed and stats.health==stats.max_health,"pause holds cast and wave")
	await press("pause")
	await process_frame
	await ticks(22)
	expect(stats.health==stats.max_health-14,"resume cast")
	await enter()
	director.shock(current,hero_start-Vector2(91,0),0)
	await ticks(14)
	Input.action_press("move_left")
	await press("roll")
	Input.action_release("move_left")
	await ticks(40)
	expect(hero.position.x<hero_start.x-87 and stats.health==stats.max_health,"roll into oncoming ring")
	await enter()
	director.shock(current,hero_start-Vector2(90,0),0)
	await ticks(100)
	expect(stats.health==stats.max_health-21,"shock contacts once")
	for phase in 3:
		await enter()
		var radius := 150+phase*18
		director.shock(current,hero_start+Vector2(radius+1,0),phase)
		expect(director.hazards[0].radius==radius,"reduced ring radius")
		await ticks(100)
		expect(stats.health==stats.max_health,"safe beyond telegraph")
	await patterns()
	await enter()
	director.wave = 4
	director.hud.show()
	world.camera.zoom = Vector2.ONE*2
	director._next_wave()
	current = director.boss
	await ticks(71)
	expect(director.music.playing and current.state==S.SEEK and world.camera.zoom==Vector2.ONE,"boss intro and zoom")
	current.box.receive(Strike.new(hero,Vector2.RIGHT,340,0))
	await ticks(3)
	expect(current.phase==1 and current.state==S.SHIFT,"second phase")
	var hp: float = current.vitals.health
	current.box.receive(Strike.new(hero,Vector2.RIGHT,180,0))
	expect(current.vitals.health==hp,"phase protection")
	await ticks(73)
	current.box.receive(Strike.new(hero,Vector2.RIGHT,340,0))
	await ticks(3)
	expect(current.phase==2 and current.state==S.SHIFT,"third phase")
	await incoming()
	expect(director.stage==director.Stage.LOST and not director.music.playing,"lethal projectile and loss")
	await snap("defeat")
	await ticks(31)
	await press("interact")
	await ticks(38)
	expect(arena.safe and arena.units.size()==4 and hero.enabled and world.camera.focus==null,"restore after death")
	expect(stats.health==stats.max_health and director.stage==director.Stage.OFF,"respawn restores")
	world.camera.zoom = Vector2.ONE
	await enter()
	expect(director.kills==0 and director.wave==0 and director.hazards.is_empty() and director.attacks.is_empty(),"new session empty")
	director.difficulty = 1.15
	await enter()
	expect(director.health_scale>=1.15,"difficulty scaling")
	for i in director.LIMIT:
		var mob = director.spawn(i%5,director._spawn_point(),i%8==0)
		expect(mob!=null,"fill pool")
	expect(director.spawn(0,director._spawn_point())==null,"fixed pool bound")
	await ticks(45)
	expect(arena.units.size()==32 and director.high_water==32 and not director.cells.is_empty(),"crowd and spatial index")
	await snap("crowd")
	world.travel(true)
	expect(arena.units.size()==4 and arena.safe and director.cells.is_empty(),"crowd cleanup")
	arena.sound.silence()
	OS.delay_msec(130)
	print("Waves: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
