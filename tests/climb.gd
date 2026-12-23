extends "res://tests/journey.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	fighter = hero.combat
	encounter = world.run
	isolate_combat()
	scene.play()
	await ticks(55)
	var mode := int(OS.get_cmdline_user_args()[0])
	var d = encounter.delve
	var data = world.chronicle.data
	encounter.rng.seed = 919
	fighter.rng.seed = 249
	hero.draft.rng.seed = 18
	encounter.loot.rng.seed = 831
	hero.gain_xp(500000)
	wear_starter()
	for attribute in [3,0,1,2]:
		expect(hero.career.allocate(attribute,60),"allocate")
	expect(world.friend.recruit(5,0),"companion")
	d.requested = mode
	data.rules = 32 if mode==1 else 0
	world.navigate(10)
	await ticks(40)
	expect(d.mode==mode and encounter.zone==0,"entered")
	await press("ranged")
	await press("auto_aim")
	var exit_tower := false
	var doubled := false
	var guardian := false
	var last_depth := 0
	for i in 18000:
		if scene.choices.visible:
			await tap_key(KEY_1)
			continue
		if encounter.stage in [encounter.Stage.WON,encounter.Stage.LOST] or world.arena.safe:
			break
		doubled = doubled or d.second
		if d.depth!=last_depth:
			last_depth = d.depth
			print("Room ",d.depth," zone ",encounter.zone," hp ",stats.health," time ",encounter.elapsed)
		guardian = guardian or d.sentinel!=null
		if encounter.stage in [encounter.Stage.WAVE,encounter.Stage.BOSS] and encounter.frontier.zone!=encounter.zone:
			expect(false,"regional mechanics follow the room")
			break
		if i%4==0:
			for key in ["swap_ranged","special","roll","interact"]:
				Input.action_release(key)
			if d.camp:
				exit_tower = mode==2 and d.depth>=6
				var target: Vector2 = d.EXIT if exit_tower else (d.PASS if d.passage else d.NEXT)
				var delta: Vector2 = encounter.START+target-hero.position
				move_to(delta)
				if delta.length()<22 and encounter.delay<=0:
					Input.action_press("interact")
			else:
				pilot()
				var rules = encounter.frontier
				var offset: Vector2 = encounter.START+rules.marker-hero.position
				if encounter.stage in [encounter.Stage.WAVE,encounter.Stage.BOSS]:
					if rules.zone==0 and not rules.silenced:
						move_to(offset)
						Input.action_press("interact")
					elif (rules.zone==2 and rules.chill>3) or (rules.zone==4 and offset.length()>rules.radius*0.7):
						move_to(offset)
		await ticks(1)
	print("Run ",mode," time ",encounter.elapsed," hp ",stats.health," depth ",d.depth," kills ",encounter.kills," stage ",encounter.stage," camp ",d.camp," pos ",hero.position-encounter.START)
	expect(data.mastery>0 and data.kills>0 and world.friend.points[5]>0,"kill credit")
	expect(guardian==(mode!=3),"seal guardian")
	if mode==2:
		expect(exit_tower and world.arena.safe and data.depth==6 and data.seals>=2,"tower")
	else:
		expect(encounter.stage==encounter.Stage.WON,"win")
		if mode==1:
			expect(doubled and d.secret and d.depth==6 and data.vaults==1,"secret and double boss")
		else:
			expect(data.trials==1 and data.best in range(1,151),"timed")
		await ticks(40)
		await press("interact")
		await ticks(35)
		expect(world.arena.safe,"home")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Climb ",mode," ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
