extends "res://tests/pack.gd"

var trail

func open_camp(wave: int) -> void:
	director.wave = wave
	director.stage = director.Stage.BREAK
	trail.camp()
	await ticks(3)

func use_at(point: Vector2) -> void:
	reset_at(director.START+point)
	await ticks(2)
	await press("interact")
	await ticks(4)

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	bag = hero.bag
	director = world.run
	trail = director.trail
	loot = director.loot
	isolate_combat()
	scene.play()
	await ticks(60)
	Input.action_press("move_right")
	for i in 160:
		if hero.position.x>=world.FOREST_GATE.x-4:
			break
		await ticks(1)
	Input.action_release("move_right")
	await ticks(5)
	await press("move_up")
	await ticks(4)
	expect(world.sign.nearby,"sign in range")
	await snap("forest_sign")
	await press("interact")
	await ticks(43)
	expect(director.forest and world.discovered==["haven","forest"],"physical entry")
	var probe = director.spawn(director.K.HOUND,hero.position+Vector2(100,0),false)
	var old_rng: int = loot.rng.state
	loot.rng.seed = 285
	var gear := {}
	var original_count: int = loot.ground.size()
	for i in 500:
		loot.drop(probe)
	for i in range(original_count,loot.ground.size()):
		var id: String = loot.ground[i].id
		if DB.ITEMS[id].slot>=0:
			gear[id] = true
	expect(gear.size()==DB.FOREST_WEAR.size() and gear.keys().all(func(id): return id in DB.FOREST_WEAR),"exclusive woodland clothing")
	loot.ground.resize(original_count)
	loot.rng.state = old_rng
	probe.release()
	var events := {}
	var rooms := {}
	for seed_value in 40:
		director.rng.seed = seed_value
		trail.begin()
		events[trail.event] = true
		trail._prepare(2)
		rooms[trail.room] = true
		var previous: int = trail.room
		var traps: Array = trail.traps.duplicate()
		trail._prepare(3)
		expect(trail.room!=previous and traps!=trail.traps and trail.deck.back()==director.K.WARDEN,"generated layout, variant and guard")
	expect(rooms.size()==4 and events.size()==3,"all rooms and events")
	stats.invulnerable = 0
	var hp: float = stats.health
	director.stage = director.Stage.WAVE
	director.wave = 3
	var spike: Vector2 = trail.traps[0]
	reset_at(director.START+spike)
	trail.tick(3.1)
	expect(stats.health==hp,"trap windup")
	trail.tick(0.21)
	expect(stats.health==hp-14,"spikes hit")
	stats.invulnerable = 1
	trail.tick(3.4)
	expect(stats.health==hp-14,"invulnerability respected")
	trail._prepare(1)
	director.wave = 1
	trail.event = 2
	stats.invulnerable = 0
	trail.tick(2.0)
	expect(trail.meteor!=Vector2.ZERO,"meteor marked")
	reset_at(director.START)
	trail.tick(1.0)
	expect(stats.health==hp-14,"meteor dodged")
	trail.tick(2.0)
	trail.tick(1.0)
	expect(stats.health==hp-24,"meteor damage")
	var dust: int = bag.total("dust")
	await open_camp(1)
	expect(bag.total("dust")==dust+4,"meteor reward")
	await use_at(Vector2.ZERO)
	expect(loot.opened and not bag.unsecured,"secure chest")
	bag.collect("wood",5)
	director.lose()
	expect(bag.total("wood")==2 and bag.total("dust")==dust+4,"only new materials at risk")
	world.travel(true)
	hero.enabled = true
	world.travel(false,true,true)
	trail.event = 1
	await open_camp(1)
	var gold: int = bag.gold
	var leather: int = bag.total("leather")
	await use_at(trail.SHRINE)
	await use_at(trail.SHRINE)
	expect(bag.gold==gold+25 and bag.total("leather")==leather+4,"caravan once")
	var supply: int = bag.total("leather")
	await use_at(trail.SOUTH)
	await ticks(36)
	expect(world.arena.safe and bag.total("leather")==supply and not bag.unsecured and not world.forest_cleared,"early extraction")
	world.travel(false,true,true)
	await open_camp(1)
	await use_at(trail.NORTH)
	expect(not trail.rest and not trail.thicket and trail.traps.size()>=3,"skip optional hunt")
	await open_camp(2)
	bag.gold = 11
	var elixirs: int = bag.total("elixir")
	await use_at(trail.TRADE)
	expect(bag.gold==11 and not trail.bought and bag.total("elixir")==elixirs,"no free purchase")
	bag.add("gold",1)
	await use_at(trail.TRADE)
	await use_at(trail.TRADE)
	expect(bag.gold==0 and trail.bought and bag.total("elixir")==elixirs+1,"single trade")
	await use_at(trail.NORTH)
	expect(not trail.secret and trail.deck.back()==director.K.WARDEN,"secret optional")
	world.travel(true)
	world.travel(false,true)
	expect(not director.forest and not trail.visible and world.terrain.modulate==Color.WHITE,"reset at cemetery")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Forest routes: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
