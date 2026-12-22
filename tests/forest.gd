extends "res://tests/journey.gd"

var route
var board
var actions := {}
var frames := {}
var cooldown := 0

func capture_once(tag: String) -> void:
	if not frames.has(tag):
		frames[tag] = true
		await snap("forest_"+tag)

func explore() -> void:
	for key in ["swap_ranged","special","roll","interact"]:
		Input.action_release(key)
	if not route.rest:
		if encounter.stage==encounter.Stage.WAVE:
			if encounter.total_active>=3:
				capture_once(route.nameplate)
			if encounter.wave==3:
				for enemy in encounter.field.units:
					if enemy.elite and enemy.state==enemy.State.WIND:
						capture_once("guard")
		elif encounter.stage==encounter.Stage.BOSS and encounter.boss.age>0.22:
			capture_once("elder"+str(encounter.boss.phase))
		pilot()
		return
	var destination: Vector2 = route.NORTH
	var tag := str(encounter.wave)+str(route.secret)+("thicket" if route.thicket and encounter.wave==1 else "")
	if not encounter.loot.opened:
		destination = Vector2.ZERO
		tag += "chest"
	elif encounter.wave==1 and not route.thicket and not route.used and route.event!=2:
		destination = route.SHRINE
		tag += "event"
	elif encounter.wave==1 and not route.thicket:
		destination = route.TRADE
		tag += "hunt"
	elif encounter.wave==2 and not route.bought:
		destination = route.TRADE
		tag += "trade"
	elif encounter.wave==2 and not route.secret:
		destination = route.passage
		tag += "secret"
	var way: Vector2 = encounter.START+destination-hero.position
	if way.length()>24:
		move_to(way)
	else:
		move_to(Vector2.ZERO)
		capture_once(tag)
		if cooldown<=0:
			Input.action_press("interact")
			cooldown = 3
			actions[tag] = true
	cooldown -= 1

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	world = current_scene.world
	hero = world.player
	stats = hero.vitals
	fighter = hero.combat
	encounter = world.run
	route = encounter.trail
	board = world.contracts
	var profile = current_scene.profile
	DirAccess.make_dir_recursive_absolute("res://captures")
	var prefix := "res://captures/woods_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
	profile.setup(world,prefix)
	isolate_combat()
	current_scene.play()
	await ticks(55)
	encounter.rng.seed = 919
	fighter.rng.seed = 249
	hero.draft.rng.seed = 18
	encounter.loot.rng.seed = 831
	wear_starter()
	for job in [board.Job.TIMBER,board.Job.SECRET,board.Job.ELDER,board.Job.SEAL,board.Job.ARCHERS,board.Job.FLAWLESS]:
		board.act(job)
	await snap("forest_home")
	await press("settlement")
	await ticks(4)
	await tap_key(KEY_UP)
	await snap("forest_map")
	await tap_key(KEY_ENTER)
	await ticks(36)
	expect(encounter.forest and encounter.stage==encounter.Stage.BREAK,"forest from map")
	await press("ranged")
	await press("auto_aim")
	var phase := 0
	for i in 14500:
		if current_scene.choices.visible:
			await tap_key(KEY_1)
			continue
		if encounter.stage in [encounter.Stage.WON,encounter.Stage.LOST]:
			break
		if i%4==0:
			explore()
		if encounter.boss:
			phase = maxi(phase,encounter.boss.phase)
		await ticks(1)
	move_to(Vector2.ZERO)
	Input.action_release("interact")
	print("Forest result ",encounter.stage," hp ",stats.health," time ",encounter.elapsed," actions ",actions," kills ",encounter.kills," phase ",phase)
	expect(encounter.stage==encounter.Stage.WON and phase==2,"three phases and victory")
	expect(route.thicket and route.bought and route.secret and (route.used or route.event==2),"hunt, merchant, cache and event")
	expect(hero.bag.total("hartmask")==1 and hero.bag.total("leather")>0 and hero.bag.total("wood")>=6,"forest loot")
	expect(board.ready_count()==3 and board.progress[0]==0 and board.progress[3]==0 and board.progress[7]==0,"forest contracts only")
	await ticks(38)
	await snap("forest_result")
	await press("interact")
	await ticks(45)
	expect(world.arena.safe and world.forest_cleared and not world.cleared,"home with correct victory")
	board.act(board.Job.ELDER)
	var bag: Dictionary = hero.bag.snapshot()
	await ticks(135)
	world.arena.sound.silence()
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	world = current_scene.world
	current_scene.profile.setup(world,prefix)
	expect(world.forest_cleared and not world.cleared and world.player.bag.snapshot()==bag and world.contracts.progress.get(10)==2,"forest profile restart")
	current_scene.profile.enabled = false
	for i in 2:
		DirAccess.remove_absolute(prefix+str(i)+".sav")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Forest: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
