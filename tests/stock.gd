extends "res://tests/pack.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	bag = hero.bag
	loot = world.run.loot
	scene.play()
	await ticks(55)
	var fresh: Dictionary = bag.snapshot()
	var names := {}
	var counts := [[0,0,0],[0,0,0]]
	for zone in 5:
		counts.append([0,0,0])
	for id in DB.ITEMS:
		var item: Resource = DB.ITEMS[id]
		if item.icon<1000 or id in DB.Myths.IDS:
			continue
		var r := DB.region(id)-1
		expect(not names.has(item.title),"unique "+id)
		names[item.title] = true
		expect(bag.restore(fresh) and bag.add(id),"grant "+id)
		var slot: int = bag.bag_index(id)
		if item.slot<0:
			counts[r][2] += 1
			var recipe := DB.Stock.refine(item.icon)
			var before: int = bag.total(recipe[0])
			expect(bag.activate(slot) and bag.total(id)==0 and bag.total(recipe[0])==before+recipe[1],"convert "+id)
			expect(not bag.activate(slot),"cannot process twice "+id)
			continue
		var table: Array = loot.woodland if r==0 else loot.tiers
		if r>=2:
			table = loot.frontier[r-2]
		expect(id in table[item.rarity] or (r>=2 and id==DB.Stock.TROPHIES[r-2]),"available "+id)
		expect(bag.activate(slot) and bag.valid(bag.snapshot()),"equip "+id)
		slot = bag.BAG+item.slot
		if item.style>=0:
			counts[r][0] += 1
			var w: Resource = hero.combat.loadout[item.style]
			expect(w.id==id and w.kind==(item.icon-2000)%30 and w.element==DB.Stock.HOUSES[(item.icon-2000)/30][1],"kind and affinity "+id)
			expect(bag.restore(bag.snapshot()) and hero.combat.loadout[item.style].id==id,"reload "+id)
		else:
			counts[r][1] += 1
			bag.upgrades[slot].plus = 10
			bag.upgrades[slot].crafts = 10
			var base := DB.Regalia.base(id)
			expect(bag.Forge.AWAKEN.has(base) and bag.bonuses_at(slot).size()>=2,"awakening "+id)
	expect(counts.slice(0,2)==[[150,150,22],[150,150,22]],"old regional catalogues")
	for zone in 5:
		expect(counts[zone+2]==[60,60,2],"zone catalogue "+str(zone))
		world.run.zone = zone
		var title: String = DB.Stock.TROPHIES[zone]
		loot.rng.seed = 97+zone
		for i in 200:
			var prize: String = loot.equipment(i%6,2)
			expect(DB.region(prize)==zone+3 and prize!=title,"isolated draw "+prize)
		var king = world.run.spawn(world.run.K.KING,world.run.START)
		loot.drop(king)
		king.release()
		expect(loot.trophy==title and loot.ground[0].id==title and loot.ground[1].id=="z%d_heart"%zone,"boss guarantee")
		loot.ground.clear()
	world.run.zone = -1
	loot.trophy = ""
	bag.restore(fresh)
	for id in ["f_arm_0_00","f_arm_1_10","g_arm_5_21","g_arm_9_29","f_raw_08","g_raw_12","g_7_helm","f_2_cloak","f_1_gloves"]:
		expect(bag.add(id),"preview "+id)
	await press("inventory")
	await ticks(14)
	await snap("stock")
	scene.pack.selected = bag.bag_index("g_raw_12")
	scene.pack.queue_redraw()
	await ticks(3)
	await snap("refine")
	await press("inventory")
	await ticks(8)
	bag.restore(fresh)
	for zone in 5:
		var prefix := DB.Stock.prefix(10+2*zone)
		bag.add(DB.Stock.TROPHIES[zone])
		bag.add(prefix+"heart")
		bag.add(prefix+str(10+zone*2)+"_helm")
	await press("inventory")
	await ticks(12)
	await snap("new_trophies")
	for zone in 5:
		click(scene.pack.REGION.get_center())
		expect(scene.pack.region==zone+3 and bag.cells[scene.pack.selected]==DB.Stock.TROPHIES[zone],"filter "+str(zone))
	await ticks(3)
	await snap("abyss_drop")
	world.arena.sound.silence()
	print("Regional stock: ",counts," ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
