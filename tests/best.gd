extends "res://tests/pack.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	bag = hero.bag
	panel = scene.pack
	isolate_combat()
	scene.play()
	await ticks(60)
	await press("inventory")
	expect(panel.visible,"inventory")
	var fresh: Dictionary = bag.snapshot()
	var potions: Array = bag.cells.slice(bag.QUICK)
	click(panel.BEST.get_center())
	await ticks(2)
	for id in ["hood","linen","pants","shoes","pack","blade"]:
		expect(bag.cells[bag.BAG+DB.ITEMS[id].slot]==id,"starter "+id)
	expect(bag.bonus("speed")>=15 and bag.bonus("haste")>=10,"active sets")
	expect(bag.equip_best()==0,"stable choice")
	expect(bag.add("crown") and bag.add("longbow") and bag.add("sabre"),"new gear")
	expect(bag.add("sabre"),"second copy")
	var strong: Dictionary = bag.copies.sabre[0]
	strong.plus = 20
	strong.crafts = 20
	var prefs: Node = scene.preferences
	prefs.selected = prefs.COMMANDS.keys().find("menu_G")
	prefs._capture(KEY_U)
	await type_key(KEY_G)
	expect(bag.cells[bag.BAG]=="hood","old shortcut removed")
	await type_key(KEY_U)
	expect(bag.cells[bag.BAG]=="crown","hotkey replaces hood")
	expect(bag.cells[bag.BAG+10]=="sabre" and bag.upgrades[bag.BAG+10].plus==20,"hidden upgraded copy")
	expect(bag.total("sabre")==2 and bag.total("blade")==1 and bag.total("hood")==1,"conservation")
	expect(bag.cells[bag.BAG+11]=="longbow" and hero.combat.loadout[1].id=="longbow","secondary")
	expect(bag.cells.slice(bag.QUICK)==potions and bag.total("heal")==2,"preserve shortcuts and supplies")
	expect(bag.valid(bag.snapshot()) and bag.equip_best()==0,"valid stable outfit")
	await snap("best_outfit")
	expect(bag.restore(fresh),"restore")
	bag.equip_best()
	for i in 2:
		bag.add("crown")
	for id in DB.ITEMS:
		if bag.empty()<0:
			break
		if DB.ITEMS[id].slot==-2:
			bag.add(id)
	expect(bag.empty()<0,"full bag")
	bag.equip_best()
	expect(bag.cells[bag.BAG]=="hood" and bag.total("crown")==2,"no room to split")
	expect(bag.valid(bag.snapshot()),"full bag remains valid")
	world.arena.sound.silence()
	OS.delay_msec(140)
	print("Best outfit: ",checks," checks, ",failures," failures")
	quit(int(failures>0))
