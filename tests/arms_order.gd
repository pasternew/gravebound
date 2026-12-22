extends "res://tests/character.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	isolate_combat()
	scene.play()
	await ticks(65)
	var panel = scene.growth
	var bag = hero.bag
	expect(bag.add("longbow") and bag.activate(bag.cells.find("longbow")),"equip bow")
	bag.upgrades[bag.END+25].rise = 4
	bag.upgrades[bag.END+28].plus = 20
	for kind in [14,19]:
		bag.upgrades[bag.END+kind].plus = 12
	hero.career.practice[19] = hero.career.threshold(14)
	hero.career.practice[23] = hero.career.threshold(100)
	panel.open()
	panel._switch(1)
	expect(panel.arm_order.slice(0,8)==[25,18,28,19,14,23,0,1],"rarity, temper, mastery, ID")
	expect(panel.arm_order[panel.focus]==hero.combat.weapon.kind,"initial focus")
	for kind in 30:
		expect(panel.arm_order.count(kind)==1,"one entry per class")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.double_click = true
	click.position = panel._slot(0).get_center()
	panel.handle(click)
	expect(hero.combat.weapon.kind==25,"mapped double click")
	await ticks(10)
	await snap("arsenal_sorted")
	for key in [KEY_RIGHT,KEY_ENTER]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.pressed = true
		panel.handle(event)
	expect(hero.combat.weapon.kind==18,"mapped keyboard selection")
	panel._switch(0)
	panel._switch(1)
	expect(panel.focus==1 and panel.arm_order.size()==30,"retain equipped weapon on reopen")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Arsenal order: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
