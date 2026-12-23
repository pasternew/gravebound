extends "res://tests/pack.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	isolate_combat()
	scene.play()
	await ticks(55)
	var ally = world.friend
	var menu = preload("res://ui/companions.gd").new()
	scene.get_node("Intro").add_child(menu)
	menu.setup(world)
	expect(ally.active== -1 and not ally.recruit(20,0),"inactive")
	for i in 20:
		expect(ally.recruit(i,0) and not ally.recruit(i,2),"new ally")
		for kill in 18:
			ally.on_kill()
		expect(ally.level(i)==3 and ally.recruit(i,1+i%2),"level and branch")
		world.travel(false,true)
		expect(not ally.recruit(0,0),"haven only")
		var foe = world.run.spawn(0,hero.position+Vector2(60,0))
		foe.tick(1.0,world.run.bounds)
		var hp: float = foe.vitals.health
		ally._attack(foe)
		expect(foe.vitals.health<hp,"hit "+str(i))
		world.travel(true)
	var data: Dictionary = ally.snapshot()
	expect(ally.restore({}) and ally.active== -1 and ally.restore(data) and ally.snapshot()==data,"round trip")
	data.paths[0] = 4
	expect(not ally.restore(data),"invalid path")
	menu.open()
	await ticks(10)
	await snap("companions")
	for area in [menu.tile(0),menu.path_box(1),menu.APPLY]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = true
		event.position = area.get_center()
		menu.handle(event)
	expect(ally.active==0 and ally.paths[0]==2,"panel applies selection and defense")
	menu.hide()
	world.travel(false,true)
	world.run._next_wave()
	world.run.delay = 30
	var target = world.run.spawn(0,hero.position+Vector2(70,0))
	await ticks(75)
	expect(target.vitals.health<target.vitals.max_health and ally.cooldown>0.15,"automatic attack")
	expect(hero.hurtbox.conditions.barrier>0,"shield on contact")
	world.travel(true)
	expect(ally.recruit(-1,0) and not ally.visible,"dismiss")
	world.arena.sound.silence()
	OS.delay_msec(140)
	print("Companions: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
