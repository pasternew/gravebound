extends "res://tests/market.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	bag = hero.bag
	town = world.town
	isolate_combat()
	scene.play()
	await ticks(55)
	expect(DB.ITEMS.hide.slot==3 and DB.ITEMS.leather.slot==-2,"legacy hide remains armor")
	bag.add("gold",5000)
	for id in ["soul","ore","bone"]:
		bag.add(id,100)
	var old := bundle()
	town.act(3,2,find_row(3,2,DB.FOREST[0]))
	expect(bundle()==old,"forest materials required")
	for id in ["wood","leather"]:
		bag.collect(id,17)
	bag.settle(true)
	expect(bag.total("wood")==8 and bag.total("leather")==8,"forest materials follow death loss")
	bag.add("wood",8)
	bag.add("leather",1)
	for tier in 3:
		if tier>0:
			town.act(3,3,0)
		var id: String = DB.FOREST[tier]
		var row := find_row(3,2,id)
		expect(row>=0 and find_row(3,2,DB.FOREST[tier+1])<0,"tier or boss gate")
		town.act(3,2,row)
		expect(bag.total(id)==1 and bag.activate(bag.bag_index(id)),"craft and equip "+id)
		var w: Resource = hero.combat.loadout[tier]
		var base = bag.Arsenal.make(w.kind)
		expect(w.id==id and w.damage>base.damage,"weapon power")
		match tier:
			0: expect(w.windup<base.windup,"faster swings")
			1: expect(w.penetration>base.penetration and w.reach>base.reach,"piercing thorns")
			2: expect(w.cooldown<base.cooldown and w.vamp>base.vamp,"vampiric oak")
	expect(bag.total("leather")==0 and bag.total("wood")==0,"exact resource bill")
	var trophy: String = DB.FOREST[-1]
	expect(bag.add(trophy) and bag.activate(bag.bag_index(trophy)),"wear trophy")
	expect(hero.view.appearance[7]==trophy and hero.view.kit[7]==4,"fourth mask in layered wardrobe")
	expect(hero.bonus("retaliate")==9 and hero.bonus("regen")==2 and hero.bonus("earth")==16,"forest passives")
	var original: Dictionary = bag.snapshot()
	expect(bag.restore(original) and bag.snapshot()==original,"forest gear round trip")
	await press("inventory")
	await ticks(3)
	await snap("forest_gear")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Forest gear: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
