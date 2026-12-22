extends "res://tests/pack.gd"

const Profile = preload("res://progression/profile.gd")
var town

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	bag = hero.bag
	isolate_combat()
	scene.play()
	await ticks(55)
	town = world.town
	var fresh: Dictionary = bag.snapshot()
	test_stores()
	expect(bag.restore(fresh),"reset")
	test_storage()
	world.travel(false)
	var before := bundle()
	for n in 6:
		for mode in 4:
			expect(town.rows(n,mode).is_empty(),"restricted rows")
			town.act(n,mode,0)
	expect(bundle()==before,"no transactions in training")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Market: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func bundle() -> Array:
	return [bag.snapshot(),town.snapshot()]

func find_row(npc: int,mode: int,id: String,plus := 0) -> int:
	var rows: Array = town.rows(npc,mode)
	for i in rows.size():
		if rows[i].id==id and rows[i].mods.get("plus",0)==plus:
			return i
	return -1

func test_stores() -> void:
	var fresh := bundle()
	for n in 5:
		for mode in [0,2,3]:
			expect(town.rows(n,mode)[0].action=="","locked without gold")
			town.act(n,mode,0)
	expect(bundle()==fresh,"no free actions")
	for key in ["ore","relic","soul","bone","dust","shard","gold","leather","wood"]:
		bag.add(key,200000)
	var baseline: Dictionary = bag.snapshot()
	for n in 5:
		expect(bag.restore(baseline),"supply")
		var previous := 0
		for tier in range(1,4):
			expect(town.levels[n]==tier,"building level")
			expect(town.rows(n,0).size()>previous,"more stock")
			previous = town.rows(n,0).size()
			expect(town.rows(n,2).size()==tier*(2 if n==3 else 1),"new recipe")
			for mode in [0,2,3]:
				var options: Array = town.rows(n,mode)
				for i in options.size():
					var row: Dictionary = options[i]
					for key in ["progress","reward","action","title","category","description","reason"]:
						expect(row[key].length()<=(100 if key=="description" else 32),"row width "+row[key])
					if mode==3 and tier==3:
						var before := bundle()
						town.act(n,mode,i)
						expect(bundle()==before,"max building")
						continue
					expect(row.action!="","available")
					var stock := {}
					for key in row.bill:
						stock[key] = bag.total(key)
					var count: int = bag.total(row.id)
					town.act(n,mode,i)
					for key in row.bill:
						expect(bag.total(key)==stock[key]-row.bill[key],"exact price "+key)
					if mode!=3:
						expect(bag.total(row.id)==count+1,"received")
						var index := find_row(n,1,row.id)
						var offer: Dictionary = town.rows(n,1)[index]
						expect(offer.confirm and offer.price<row.bill.gold,"no resale exploit")
						var coins: int = bag.gold
						town.act(n,1,index)
						expect(bag.gold==coins+offer.price and bag.total(row.id)==count,"sale")
	expect(town.restore(town.snapshot()),"all levels valid")

func test_storage() -> void:
	bag.upgrades[0].plus = 8
	bag.upgrades[0].crafts = 9
	bag.upgrades[0].enchant = 2
	var first: Dictionary = bag.upgrades[0].duplicate()
	bag.add("hood")
	bag.add("hood")
	var count: int = town.rows(5,1).size()
	expect(count==11,"identical gear grouped")
	town.act(5,1,find_row(5,1,"hood"))
	expect(bag.upgrades[0]==first and bag.total("hood")==2,"transfer specific copy")
	town.act(5,1,find_row(5,1,"hood",8))
	expect(town.vault[1].mods==first and bag.total("hood")==1,"save exact upgrades")
	town.act(5,1,find_row(5,1,"heal"))
	expect(bag.total("heal")==0,"deposit stack")
	bag.add("heal",5)
	town.act(5,1,find_row(5,1,"heal"))
	expect(town.vault.size()==3 and town.vault[2].qty==7,"merge consumables")
	var save: Dictionary = town.snapshot()
	var path := "res://captures/market_%d_"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute("res://captures")
	var profile := Profile.new()
	profile.setup(world,path)
	var original := bundle()
	expect(profile.save(),"write profile")
	town.act(5,0,1)
	var checkpoint: Dictionary = profile.read_slot(path+"1.sav")
	expect(profile.restore(checkpoint) and bundle()==original,"profile includes vault, gear, upgrades and shop levels")
	checkpoint.erase("town")
	expect(profile.restore(checkpoint) and town.vault.is_empty() and town.levels==[1,1,1,1,1],"old profile")
	expect(DirAccess.remove_absolute(path+"1.sav")==OK,"clean test file")
	town.restore(save)
	var bad := save.duplicate(true)
	bad.vault[0].qty = 2
	expect(not town.restore(bad) and town.snapshot()==save,"reject gear duplication")
	bad = save.duplicate(true)
	bad.vault[1].mods.plus = 33
	expect(not town.valid(bad),"reject forged gear")
	expect(town.restore({}) and town.vault.is_empty() and town.levels==[1,1,1,1,1],"legacy")
	expect(town.restore(save),"restore town")
	fill_bag("crown")
	bag.add("gold",5000)
	var full := bundle()
	town.act(5,0,2)
	town.act(2,0,find_row(2,0,"heal"))
	expect(bundle()==full,"reject full bag without loss")
	town.act(5,0,1)
	expect(bag.upgrades[0]==first and bag.total("hood")==2,"withdraw to full stack")
	town.act(5,0,0)
	expect(bag.total("hood")==3,"all copies")
	town.act(5,1,find_row(5,1,"blue"))
	town.act(5,0,0)
	expect(bag.total("heal")==7 and bag.valid(bag.snapshot()),"retrieve stack")
	var end := bundle()
	town.act(5,0,-1)
	town.act(5,0,100)
	expect(bundle()==end,"stale index")
