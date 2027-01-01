extends "res://tests/character.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	isolate_combat()
	scene.play()
	await ticks(92)
	world.travel(false,true)
	var director: Node = world.run
	var loot: Node = director.loot
	director.delay = 500
	director.hud.hide()
	await ticks(3)
	director.set_physics_process(false)
	var origin: Vector2 = director.START
	reset_at(origin+Vector2(-42,0))
	var old_fx: bool = director.field.effects.reduced
	director.field.effects.reduced = false
	loot.rng.seed = 123
	loot.place_chest()
	loot.tick(0.01)
	expect(loot.near,"chest distance")
	await snap("loot_closed")
	director.forest = true
	loot.queue_redraw()
	await snap("loot_ivy")
	director.forest = false
	loot.open()
	var state: int = loot.rng.state
	var gold: int = hero.bag.gold
	var count: int = loot.ground.size()
	expect(count==4,"fresh chest")
	loot.tick(0.06)
	await snap("loot_latch")
	var frozen: float = loot.time
	paused = true
	director.set_physics_process(true)
	await ticks(5)
	expect(loot.time==frozen and loot.ground[0].age==0.06,"locked clock")
	director.set_physics_process(false)
	paused = false
	loot.tick(0.09)
	await snap("loot_fan")
	loot.tick(0.089)
	expect(loot.ground.size()==count and hero.bag.gold==gold,"no early collection")
	var point: Vector2 = loot.ground[0].pos
	loot.tick(0.02)
	expect(loot.ground[0].pos.is_equal_approx(point.move_toward(hero.position,6.0)),"flight speed")
	loot.tick(0.04)
	await snap("loot_flight")
	loot.tick(0.14)
	loot.tick(0.01)
	expect(not loot.glints.is_empty() and loot.ground.is_empty(),"feedback after collection")
	expect(loot.rng.state==state and hero.bag.gold==gold+20,"cosmetic RNG isolation and gold")
	await snap("loot_glints")
	loot.tick(0.3)
	expect(loot.glints.is_empty(),"feedback expires")
	loot.chest = Vector2.ZERO
	for i in 6:
		loot.scatter(loot.tiers[i][0],origin)
		loot.ground.back().pos = origin+Vector2(-130+36*i,-78)
	for i in 3:
		loot.scatter("gold",origin,[1,3,12][i])
		loot.ground.back().pos = origin+Vector2(96+22*i,-78)
	loot.tick(0.4)
	await snap("loot_ranks")
	director.field.effects.reduced = true
	loot.ground[0].pos = hero.position
	loot.tick(0.01)
	expect(loot.ground.size()==8 and loot.glints.is_empty(),"F8 grants without spark")
	loot.reset()
	expect(not loot.chest and not loot.ground and not loot.glints,"reset")
	director.field.effects.reduced = old_fx
	world.travel(true)
	world.arena.sound.silence()
	OS.delay_msec(140)
	print("Loot art: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
