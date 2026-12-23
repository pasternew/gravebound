extends "res://tests/character.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	var director = world.run
	var event = director.omens
	hero.gain_xp(5000)
	world.travel(false,true,false,0)
	director.stage = director.Stage.WAVE
	director.wave = 1
	var old = world.terrain.texture
	scene.title.hide()
	scene.crest.hide()
	for i in 8:
		event.begin(i)
		expect(event.icon_point()!=Vector2.ZERO,"marker")
		hero.position = event.marker+Vector2.RIGHT*32
		event.tick(0.1)
		director.hud.queue_redraw()
		if i==2:
			await snap("omen_shop")
		var before: Dictionary = hero.bag.snapshot()
		if i==2:
			hero.bag.gold = 0
			event._activate()
			expect(not event.active,"merchant payment")
			hero.bag.gold = 15
		event._activate()
		if i==4:
			expect(old!=world.terrain.texture,"portal")
			event.tick(0.1)
			for enemy in event.targets:
				enemy.tick(0.7,director.bounds)
			director.hud.queue_redraw()
			await snap("omen_portal")
		if i==3:
			event.tick(0.1)
			expect(event.impacts.size()==3,"telegraph")
			await snap("omen_sky")
			event.elapsed = 12
			event.tick(0.1)
		elif i==7:
			for v in event.keys.duplicate():
				hero.position = v
				event.tick(0.1)
		else:
			for j in 3:
				for unit in event.targets:
					unit.release()
				event.tick(0.1)
		expect(not event.active and event.kind<0 and old==world.terrain.texture,"finished "+str(i))
		var reward: Dictionary = hero.bag.snapshot()
		expect(before!=reward,"paid "+str(i))
		event._activate()
		event.tick(1.0)
		expect(reward==hero.bag.snapshot(),"no duplicate reward")
	event.begin(7)
	event._activate()
	var stock: Dictionary = hero.bag.snapshot()
	event.tick(21)
	expect(stock==hero.bag.snapshot() and not event.active,"vault timed out")
	event.begin(4)
	event._activate()
	event.reset()
	expect(old==world.terrain.texture and not event.visible,"portal cancelled")
	event.begin(6)
	event._activate()
	var raider = event.targets.keys()[0]
	hero.position = director.START+Vector2(190,0)
	raider.position = director.START
	raider.tick(0.7,director.bounds)
	raider.tick(0.1,director.bounds)
	expect(raider.position.x<director.START.x,"siege targets the beacon")
	raider.position = event.marker
	for i in 3:
		event.tick(2.0)
	expect(not event.active and stock==hero.bag.snapshot(),"beacon destroyed without reward")
	world.arena.sound.silence()
	OS.delay_msec(150)
	print("Omens: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
