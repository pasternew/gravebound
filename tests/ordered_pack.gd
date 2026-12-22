extends "res://tests/pack.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	bag = hero.bag
	panel = scene.pack
	isolate_combat()
	scene.play()
	await ticks(65)
	var legacy: Dictionary = bag.snapshot()
	legacy.erase("copies")
	for i in [10,11]:
		legacy.cells[i] = "hood"
		legacy.mods[i] = bag.Forge.blank()
		legacy.mods[i].plus = i-8
		legacy.mods[i].crafts = i-8
	legacy.reserve.assign(["hood","crown","pack"])
	expect(bag.restore(legacy),"old profile")
	expect(bag.total("hood")==4 and bag.stack_size(0)==3 and bag.upgrades[0].plus==3,"migrate strongest")
	for id in ["ring","amulet","mantle","sabre","mail","wand","tunic","gloves","mask","boots","bone","ore","shard","dust","soul","relic"]:
		expect(bag.add(id),"add "+id)
	await press("inventory")
	await ticks(3)
	click(panel.FETCH.get_center())
	expect(bag.reserve.is_empty() and bag.stack_size(0)==4,"retrieve all")
	expect(bag.cells[panel.order[0]]=="crown","mythic first")
	for i in range(1,bag.BAG):
		expect(panel._priority(panel.order[i-1])>=panel._priority(panel.order[i]),"descending")
	for i in range(26,30):
		expect(DB.ITEMS[bag.cells[panel.order[i]]].slot==-1,"potions at bottom")
	click(panel.rects[0].get_center())
	await snap("ordered_pack")
	click(panel.NEXT.get_center())
	await snap("ordered_copies")
	expect(bag.upgrades[0].plus==2,"second copy")
	await type_key(KEY_B)
	expect(panel.smith.slot==0 and bag.upgrades[0].plus==2,"forge exact copy")
	click(panel.smith.BACK.get_center())
	click(panel.USE.get_center())
	expect(bag.upgrades[30].plus==2 and bag.stack_size(0)==3,"equip one")
	var before: Dictionary = bag.snapshot()
	expect(bag.restore(before) and bag.snapshot()==before,"keep copies and equipped")
	var profile = preload("res://progression/profile.gd").new()
	var path := "res://captures/stacks_%d_"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute("res://captures")
	profile.setup(world,path)
	expect(profile.save(),"save stack")
	bag.salvage(0)
	expect(profile.restore(profile.read_slot(path+"1.sav")) and bag.snapshot()==before,"reload copies from file")
	expect(DirAccess.remove_absolute(path+"1.sav")==OK,"remove test save")
	var bad := before.duplicate(true)
	bad.copies.hood[0].plus = 99
	expect(not bag.restore(bad) and bag.snapshot()==before,"reject broken stack")
	fill_bag("hood")
	expect(bag.activate(30) and bag.stack_size(0)==4 and bag.empty()<0,"unequip into full bag")
	expect(bag.add("hood") and bag.stack_size(0)==5,"pickup into full bag")
	var dust: int = bag.total("dust")
	click(panel.rects[0].get_center())
	click(panel.PREVIOUS.get_center())
	expect(bag.upgrades[0].plus==0,"wrap to weakest")
	click(panel.BREAK.get_center())
	click(panel.BREAK.get_center())
	expect(bag.total("dust")==dust+1 and bag.total("hood")==4 and bag.upgrades[0].plus==3,"one salvage")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Ordered pack: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
