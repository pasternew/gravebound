extends "res://tests/pack.gd"

const Profile = preload("res://progression/profile.gd")
var prefix := "res://captures/save_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]

func damage(path: String) -> void:
	var file := FileAccess.open(prefix+path,FileAccess.WRITE)
	file.store_string("interrupted")
	file.close()

func boot_profile():
	if world and is_instance_valid(world):
		world.arena.sound.silence()
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	bag = hero.bag
	isolate_combat()
	scene.profile.setup(world,prefix)
	await ticks(55)
	return scene.profile

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://captures")
	var p = await boot_profile()
	expect(p.enabled and p.sequence==0,"empty start")
	scene.play()
	await ticks(4)
	world.navigate(5)
	await ticks(6)
	var point := hero.position
	expect(p.sequence==1 and p.last_position==point,"autosave on movement alone")
	await press("pause")
	await ticks(3)
	var title = scene.title
	await snap("save_pause")
	click(title.area(3).get_center())
	expect(title.page==4 and paused,"manual menu")
	click(title.area(0).get_center())
	expect(title.saved and p.sequence==2 and p.manual_at>0,"manual saved")
	await snap("save_success")
	var manual: Dictionary = p.read_slot(prefix+"-manual.sav")
	expect(manual.position==point and manual.serial==2,"permanent snapshot")
	bag.add("gold",500)
	world.travel(false)
	world.travel(true)
	expect(p.save() and p.save(),"overwrite both auto generations")
	expect(p.read_slot(prefix+"-manual.sav")==manual,"manual unchanged")
	p = await boot_profile()
	expect(p.sequence==4 and "training" in world.discovered and bag.gold==manual.bag.gold+500,"newest wins")
	title = scene.title
	click(title.area(3).get_center())
	expect(title.page==5 and not scene.started,"rollback confirmation")
	await snap("save_restore")
	click(title.area(0).get_center())
	expect(bag.gold==manual.bag.gold+500 and title.page==0,"cancel")
	var blocked := prefix+"1.sav.tmp"
	expect(DirAccess.make_dir_absolute(blocked)==OK,"simulate unavailable temp file")
	expect(not p.load_manual() and p.sequence==4 and bag.gold==manual.bag.gold+500,"failed rollback keeps live hero")
	expect(DirAccess.remove_absolute(blocked)==OK,"release temp file")
	click(title.area(3).get_center())
	click(title.area(1).get_center())
	await ticks(4)
	expect(scene.started and hero.position==point and bag.gold==manual.bag.gold and world.discovered==["haven"],"explicit rollback")
	p = await boot_profile()
	expect(p.sequence==5 and hero.position==point and world.camera.follow_point==point,"rollback persists")
	var legacy := manual.duplicate(true)
	for key in ["position","areas","cleared","forest_cleared","saved_at"]:
		legacy.erase(key)
	expect(p.restore(legacy) and hero.position==world.HAVEN and not world.cleared,"legacy defaults")
	expect(not world.forest_cleared and not p.restore(legacy.merged({"forest_cleared":true},true)),"forest clear requires discovery")
	for areas in [[],["unknown","haven"],["haven","haven"],12]:
		expect(not p.restore(manual.merged({"areas":areas},true)),"reject invalid territory list")
	for pos in [Vector2.ZERO,Vector2.INF,world.destination(0)-Vector2(0,8)]:
		expect(p.restore(manual.merged({"position":pos},true)) and hero.position==world.HAVEN,"unsafe position fallback")
	scene.play()
	await ticks(4)
	world.travel(false,true)
	bag.collect("bone",6)
	world.run.loot.place_chest()
	world.run.loot.near = true
	world.run.loot.open()
	var serial: int = p.sequence
	await ticks(3)
	expect(p.sequence>serial and not bag.unsecured,"chest forces checkpoint")
	bag.collect("bone",5)
	await press("pause")
	await ticks(3)
	scene.title.choose(3)
	await snap("save_field")
	scene.title.choose(0)
	expect(bag.total("bone")==11 and p.manual_at>0,"live inventory unaffected")
	p = await boot_profile()
	expect(world.arena.safe and bag.total("bone")==8 and "necropolis" in world.discovered,"penalty once")
	world.travel(false)
	world.travel(true)
	world.travel(false,true)
	world.run.loot.victory()
	world.travel(true)
	expect(p.save(),"victory")
	p = await boot_profile()
	expect(world.cleared and world.discovered.size()==3 and bag.total("bone")==8,"territories and checkpoint persist")
	scene.play()
	await ticks(4)
	await press("settlement")
	await ticks(3)
	await snap("save_areas")
	damage("0.sav")
	damage("1.sav")
	damage("1.sav.tmp")
	p = await boot_profile()
	expect(p.enabled and p.warning.contains("ручная") and bag.total("bone")==8 and not world.cleared,"two bad slots, manual survives")
	await snap("save_recovered")
	expect(p.save() and p.save(),"repair both slots")
	var latest: String = str(p.sequence%2)+".sav"
	var preserved := FileAccess.get_file_as_bytes(prefix+latest)
	p.root = prefix+"absent/warden"
	bag.add("gold",1)
	expect(not p.save() and p.dirty and not p.warning.is_empty(),"write failure")
	p.root = prefix
	expect(FileAccess.get_file_as_bytes(prefix+latest)==preserved,"good file intact")
	var future := manual.merged({"version":Profile.VERSION+1},true)
	var data := var_to_bytes(future)
	var f := FileAccess.open(prefix+latest,FileAccess.WRITE)
	f.store_line(Profile.MAGIC+" "+Marshalls.raw_to_base64(data).sha256_text())
	f.store_buffer(data)
	f.close()
	p.enabled = false
	p = await boot_profile()
	expect(not p.enabled and p.incompatible and not p.save(),"newer profile protected")
	for name in ["0.sav","1.sav","-manual.sav"]:
		damage(name)
	p = await boot_profile()
	expect(not p.enabled and not p.save(true),"no valid copies")
	for name in ["0.sav","1.sav","-manual.sav","1.sav.tmp"]:
		if FileAccess.file_exists(prefix+name):
			DirAccess.remove_absolute(prefix+name)
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Saving: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
