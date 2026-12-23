extends "res://tests/pack.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	bag = hero.bag
	var f = hero.combat
	var ids: Array = DB.Myths.IDS
	isolate_combat()
	scene.play()
	await ticks(55)
	for id in ids:
		expect(bag.add(id) and bag.rarity_at(bag.bag_index(id))==5,"grant "+id)
		expect(id not in world.run.loot.tiers[5],"excluded "+id)
	await press("inventory")
	await ticks(12)
	await snap("mythic_items")
	await press("inventory")
	await ticks(8)
	for i in 2:
		for j in 5:
			var id: String = ids[2+5*i+j]
			expect(bag.activate(bag.bag_index(id)),"wear "+id)
		var key := "solar_pulse" if i==0 else "night_pulse"
		expect(hero.bonus(key)==1 and hero.bonus("night_pulse" if i==0 else "solar_pulse")==0,"set")
		expect(bag.activate(bag.bag_index(ids[i])),"secret weapon")
		f.equip(DB.ITEMS[ids[i]].style)
		var snapshot: Dictionary = bag.snapshot()
		expect(bag.restore(snapshot) and hero.bonus(key)==1 and f.weapon.id==ids[i],"save and restore")
		world.travel(false)
		f.special = false
		f.combo = 3
		f.direction = Vector2.RIGHT
		f.forms.begin()
		if i==0:
			expect(f.forms.waves.size()==1 and f.forms.waves[0].hit.vamp>=12,"blood finisher")
		else:
			f.forms.tick(0.1)
			expect(f.forms.waves.size()==2,"two currents")
			if f.forms.waves.size()==2:
				var a = f.forms.waves[0]
				var b = f.forms.waves[1]
				var separation: float = a.pos.y-b.pos.y
				expect(absf(separation)>30 and is_equal_approx(a.pos.x,b.pos.x),"spread")
				f.forms.tick(0.47)
				expect(separation*(a.pos.y-b.pos.y)<0,"crossing currents")
		f.forms.clear()
		f.special = true
		f.direction = Vector2.RIGHT
		hero.vitals.mana = 1
		f.forms.begin()
		expect(f.forms.waves.size()==3,"mythic waves")
		if i==0:
			expect(f.forms.waves[0].mode=="crescent" and f.forms.waves[0].hit.status==&"bleed","blade")
		else:
			expect(hero.vitals.mana==9 and hero.spells.allies.size()==1,"night boon once")
		world.travel(true)
		hero.career.practice[f.weapon.kind] = hero.career.threshold(10)
		var slot: int = bag.slot_for(f.weapon.kind)
		bag.upgrades[slot].plus = 10
		bag.upgrades[slot].crafts = 10
		for path in 3:
			var bill: Dictionary = bag.cost(slot,5)
			for material in bill:
				bag.add(material,bill[material])
			expect(bag.craft(slot,5,path) and f.weapon.evolution==path,"branch "+str(path))
			world.travel(false)
			f.direction = Vector2.RIGHT
			f.special = true
			f.forms.begin()
			expect(f.forms.waves.size()==(3 if path==2 else 4),"single resonance")
			if path<2:
				expect(f.forms.waves[0].mode==["quake","orbit"][path],"branch attack")
			world.travel(true)
		expect(bag.activate(bag.cells.find(ids[2+5*i])) and hero.bonus(key)==0,"break set")
	world.arena.sound.silence()
	OS.delay_msec(150)
	print("Myths: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
