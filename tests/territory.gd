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
	var args := OS.get_cmdline_user_args()
	var zone := int(args[0]) if args else 0
	var tag := "territory_"+str(zone)
	encounter.rng.seed = 919
	fighter.rng.seed = 249
	hero.draft.rng.seed = 18
	encounter.loot.rng.seed = 831
	world.navigate(10+zone)
	expect(not world.travelling,"locked")
	while hero.level<world.Regions.LEVEL[zone]:
		hero.gain_xp(hero.career.required(hero.level))
	wear_starter()
	if zone>=3:
		for attribute in [3,0,1,2]:
			expect(hero.career.allocate(attribute,30),"late game build")
	await press("settlement")
	await ticks(9)
	await tap_key(KEY_RIGHT)
	for i in zone:
		await tap_key(KEY_DOWN)
	expect(scene.town_panel.mode==1 and scene.town_panel.selected==zone,"map")
	await snap(tag+"_map")
	await tap_key(KEY_ENTER)
	await ticks(36)
	expect(encounter.zone==zone and world.landscape.visible,"arrival")
	await press("ranged")
	await press("auto_aim")
	var seen := {}
	for i in 18500:
		if scene.choices.visible:
			await tap_key(KEY_1)
			continue
		if encounter.stage in [encounter.Stage.WON,encounter.Stage.LOST]:
			break
		if i%4==0:
			for key in ["swap_ranged","special","roll","interact"]:
				Input.action_release(key)
			pilot()
			var rules = encounter.frontier
			if encounter.stage in [encounter.Stage.WAVE,encounter.Stage.BOSS]:
				if zone==0 and not rules.silenced:
					move_to(rules.marker+encounter.START-hero.position)
					Input.action_press("interact")
				if zone==2 and rules.chill>3:
					move_to(rules.marker+encounter.START-hero.position)
				if zone==3 and rules.clock>2 and rules.clock<3.95:
					var pos: Vector2 = hero.position-encounter.START
					for vent in rules.vents:
						if absf(pos[rules.direction]-vent)<40:
							var step := Vector2.ZERO
							step[rules.direction] = -60 if vent>0 else 60
							move_to(step)
							break
				if zone==4 and hero.position.distance_to(encounter.START+rules.marker)>rules.radius*0.8:
					move_to(rules.marker+encounter.START-hero.position)
				if rules.age>2 and not seen.has(encounter.wave):
					seen[encounter.wave] = true
					await snap(tag+"_wave"+str(encounter.wave))
		await ticks(1)
	print("Territory ",zone," time ",encounter.elapsed," hp ",stats.health," wave ",encounter.wave," kills ",encounter.kills)
	expect(encounter.stage==encounter.Stage.WON and encounter.boss.phase==2,"win")
	expect(world.Regions.IDS[zone] in world.victories and not world.cleared and not world.forest_cleared,"victory flag")
	expect(hero.bag.total(encounter.loot.DB.Stock.TROPHIES[zone])==1,"unique trophy")
	await ticks(40)
	await snap(tag+"_result")
	await press("interact")
	await ticks(35)
	expect(world.arena.safe and encounter.zone== -1 and not world.landscape.visible,"home")
	world.arena.sound.silence()
	OS.delay_msec(150)
	print(tag," ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
