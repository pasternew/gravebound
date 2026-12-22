extends "res://tests/pack.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	bag = hero.bag
	isolate_combat()
	scene.play()
	await ticks(55)
	var hud = scene.hud
	var pockets = scene.pockets
	var map = pockets.minimap
	expect(map.visible and map.bounds.position==world.village.ORIGIN,"settlement map")
	expect(map.project(hero.position).distance_to(Vector2(584,300))<6,"hero marker")
	for i in 10:
		expect(map.HOME.has_point(map.project(world.destination(i))),"map marker %d"%i)
	await snap("hud_haven")
	click(map.HOME.get_center())
	await ticks(3)
	expect(scene.town_panel.visible and scene.town_panel.station==scene.town_panel.MAP,"map shortcut")
	await press("pause")
	await ticks(5)
	scene.preferences.options[7] = 0
	await ticks(3)
	expect(not map.visible and pockets.shortcut_at(map.HOME.get_center())<0,"hidden map disables clicks")
	scene.preferences.options[7] = 1
	await ticks(10)
	hero.gain_xp(72)
	await ticks(4)
	expect(hud.shown_xp>0 and hud.shown_xp<0.72,"xp in motion")
	await ticks(24)
	expect(is_equal_approx(hud.shown_xp,0.72),"permanent xp")
	hero.gain_xp(28)
	await ticks(15)
	expect(hero.level==2 and hud.level_timer>0 and hud.shown_xp==0,"level celebration")
	await snap("hud_level")
	await ticks(65)
	expect(hud.level_timer==0,"level clears")
	world.travel(false)
	await ticks(10)
	expect(map.visible and map.bounds.size==Vector2(world.EXTENT),"training map")
	stats.hurt(35)
	await ticks(4)
	expect(hud.shown.x>hud.target.x,"smooth health")
	hero.bag.collect("hartmask",1)
	await ticks(12)
	expect(pockets.rank==4 and pockets.notice_icon==DB.ITEMS.hartmask.icon,"rare item notice")
	expect(hero.spells.cast(0),"spell")
	await ticks(16)
	expect(hero.spells.cooldowns[0]>0,"cooldown")
	await snap("hud_training")
	world.travel(false,true,true)
	world.run.delay = 2.4
	hero.draft.gain(9)
	world.run.spawn(0,world.run.START+Vector2(-173,0))
	world.run.spawn(2,world.run.START+Vector2(184,40),true)
	await ticks(60)
	expect(is_equal_approx(pockets.temporary_xp,9.0/17) and hud.shown_xp==0,"run and career separate")
	expect(map.bounds.position==world.run.ORIGIN and map.FIELD.has_point(map.project(hero.position)),"forest map")
	await snap("hud_forest")
	scene.preferences.keys["spell_0"] = KEY_H
	scene.preferences.keys["blade"] = KEY_B
	await ticks(6)
	expect(pockets._key("spell_0")=="H" and hud.last_display[-2]==KEY_B,"mapped keyboard labels")
	world.arena.effects.reduced = true
	hero.gain_xp(68)
	stats.hurt(25)
	await ticks(2)
	expect(hud.shown==hud.target and hud.shown_xp==hud._xp(),"reduced motion")
	world.travel(true)
	await ticks(10)
	expect(pockets.temporary_xp==0 and map.bounds.position==world.village.ORIGIN,"return home reset")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("HUD: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
