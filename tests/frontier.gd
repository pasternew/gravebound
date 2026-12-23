extends "res://tests/saving.gd"

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://captures")
	var profile = await boot_profile()
	scene.play()
	await ticks(6)
	var active = world.run
	var rules = active.frontier
	var menu = scene.town_panel
	var levels := [10,20,35,50,75]
	for zone in 5:
		var title: String = world.Regions.IDS[zone]
		while hero.level<levels[zone]:
			hero.gain_xp(hero.career.required(hero.level))
		await press("settlement")
		await ticks(10)
		click(menu.EXPEDITIONS.get_center())
		click(menu.row_rect(zone).get_center())
		await ticks(3)
		await snap(title+"_preview")
		click(Vector2(452,301))
		await ticks(42)
		expect(active.zone==zone and title in world.discovered,"arrival "+title)
		active.delay = 0
		await ticks(12)
		expect(active.stage==active.Stage.WAVE,"first wave")
		match zone:
			0:
				rules.clock = 9
				var births: int = active.births
				await ticks(2)
				expect(active.births==births+2,"bell summons")
				hero.position = active.START+rules.marker
				await press("interact")
				expect(rules.silenced and hero.hurtbox.conditions.barrier>=18,"bell shield")
			1:
				rules.souls.append({"pos":Vector2.ZERO,"life":3.0})
				rules.souls.append({"pos":Vector2(45,34),"life":0.001})
				var births: int = active.births
				await ticks(2)
				expect(rules.souls.is_empty() and active.births==births+1,"soul collection and resurrection")
			2:
				rules.chill = 8.0
				await ticks(2)
				expect(hero.hurtbox.conditions.has("freeze"),"exposure")
				hero.position = active.START+rules.marker
				await ticks(10)
				expect(rules.chill<3.0,"warmth")
			3:
				hero.position = active.START+Vector2(0,150)
				rules.direction = 1
				rules.vents.assign([150.0])
				rules.clock = 3.2
				var hp: float = hero.vitals.health
				await ticks(3)
				expect(hero.vitals.health==hp-15,"single vent hit")
			4:
				hero.position = active.START+Vector2(-270,0)
				var hp: float = hero.vitals.health
				await ticks(3)
				expect(hero.vitals.health<hp,"void damage")
		for unit in active.pool:
			unit.release()
		active.field.clear()
		active.wave = world.Regions.DECKS[zone].size()
		hero.position = active.START
		hero.hurtbox.conditions.clear()
		active._next_wave()
		active.boss.position = active.START+Vector2(110,40)
		await ticks(72)
		expect(active.stage==active.Stage.BOSS and active.boss.zone==zone,"boss")
		if zone==2:
			expect(rules.fences.size()==2,"walls")
		await snap(title+"_boss")
		active.lose()
		await ticks(32)
		await press("interact")
		await ticks(36)
		expect(world.arena.safe and not rules.visible and rules.fences.is_empty() and title not in world.victories,"loss and cleanup")
		world.conquer(zone)
		world.conquer(zone)
		expect(world.victories.size()==zone+1,"one record per victory")
	expect(profile.save(true),"write")
	profile.detach()
	profile = await boot_profile()
	expect(world.victories==world.Regions.IDS and world.discovered.size()==6,"restore five territories")
	profile.detach()
	for file in ["0.sav","1.sav","-manual.sav"]:
		if FileAccess.file_exists(prefix+file):
			DirAccess.remove_absolute(prefix+file)
	world.arena.sound.silence()
	OS.delay_msec(150)
	print("Frontier: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
