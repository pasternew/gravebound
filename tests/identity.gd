extends "res://tests/pack.gd"

var prefix := "res://captures/identity_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]

func boot_slot() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	bag = hero.bag
	panel = scene.pack
	scene.roster.setup(scene,prefix)
	await ticks(60)

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://captures")
	await boot_slot()
	click(scene.title.area(0).get_center())
	var maker = scene.heroes
	await ticks(12)
	expect(maker.visible and maker.creating and maker.editor.has_focus(),"new hero")
	maker.editor.text = "123"
	click(maker.CREATE.get_center())
	expect(not scene.started and maker.note!="","invalid name")
	maker.editor.text = "Искра"
	maker.editor.text_changed.emit(maker.editor.text)
	click(Vector2(418,128))
	click(Vector2(418,172))
	click(Vector2(500,210))
	await ticks(12)
	await snap("creator")
	click(maker.CREATE.get_center())
	await ticks(15)
	expect(scene.started and hero.hero_name=="Искра" and not paused,"create")
	expect(hero.view.dye==1 and hero.view.eyes==1,"palette")
	expect(hero.combat.loadout[2].kind==23 and bag.cells[bag.BAG]=="hood","starter")
	expect(not scene.roster.create(0,"Второй",0,0,0,false),"no overwrite during game")
	await snap("new_haven")
	bag.add("ashblade",1)
	bag.add("crown",1)
	await press("inventory")
	await ticks(12)
	var old: Dictionary = bag.snapshot().duplicate(true)
	var a: int = bag.bag_index("ashblade")
	var b: int = bag.bag_index("crown")
	click(panel.REGION.get_center())
	expect(panel.region==1 and panel.rects[a].has_area() and not panel.rects[b].has_area(),"only forest")
	await snap("forest_bag")
	click(panel.REGION.get_center())
	expect(panel.region==2 and panel.selected==b and not panel.rects[a].has_area(),"only graveyard")
	click(panel.REGION.get_center())
	expect(panel.region==0 and bag.snapshot()==old,"filter preserves gear")
	click(panel.REGION.get_center())
	click(panel.USE.get_center())
	expect(bag.cells[bag.BAG+10]=="ashblade" and bag.total("crown")==1,"equip filtered weapon")
	await press("pause")
	await ticks(10)
	await press("settlement")
	await ticks(12)
	await snap("haven_routes")
	await press("pause")
	await ticks(10)
	expect(scene.profile.save(),"write hero")
	scene.profile.detach()
	await boot_slot()
	expect(hero.hero_name=="Искра" and bag.cells[bag.BAG+10]=="ashblade" and hero.view.dye==1,"reload")
	expect(not scene.roster.create(0,"Второй",0,0,0,false),"no overwrite")
	click(scene.title.area(3).get_center())
	maker = scene.heroes
	await ticks(12)
	await snap("roster")
	click(maker.card(1).get_center())
	maker.editor.text = "Ворон"
	click(maker.OUTFIT.get_center())
	click(maker.CREATE.get_center())
	await ticks(10)
	expect(scene.started and hero.hero_name=="Ворон" and bag.total("ashblade")==0 and not bag.cells[bag.BAG],"independent second slot")
	scene.profile.detach()
	await boot_slot()
	expect(scene.roster.switch_to(0) and hero.hero_name=="Искра","restore first")
	expect(scene.roster.switch_to(1) and hero.hero_name=="Ворон","restore second")
	for role in range(2,6):
		var roster = scene.roster
		roster.prefix = prefix+str(role)+"_"
		expect(roster.create(2,"Страж",role,5,3,true),"create "+roster.ROLES[role])
		expect(hero.combat.weapon.kind==roster.WEAPONS[role] and hero.career.loadout==roster.SPELLS[role],"kit "+roster.ROLES[role])
		scene.profile.detach()
		DirAccess.remove_absolute(roster.prefix+roster.PATHS[2]+"1.sav")
	scene.profile.detach()
	for suffix in scene.roster.PATHS:
		for file in ["0.sav","1.sav","-manual.sav"]:
			if FileAccess.file_exists(prefix+suffix+file):
				DirAccess.remove_absolute(prefix+suffix+file)
	print("Identity: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
