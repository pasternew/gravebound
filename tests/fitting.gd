extends "res://tests/pack.gd"

var room

func joy(button: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		root.push_input(event,true)

func test_empty() -> void:
	await press("inventory")
	await ticks(3)
	click(panel.FIT.get_center())
	expect(room.visible and paused,"open from backpack")
	click(room.APPLY.get_center())
	expect(hero.outfit(0)=="","cannot apply to empty slot")
	for i in 10:
		click(room._category(i).get_center())
		expect(room.slot==i and room.ids.size()>=3,"category "+str(i))
		expect(room.direction==(6 if i in [2,8] else 2),"initial angle "+str(i))
		for j in 3:
			click(room._option(j).get_center())
			expect(room.candidate()==room.ids[j] and DB.ITEMS[room.candidate()].slot==i,"variant %d/%d"%[i,j])
			await ticks(1)
	await snap("fitting_empty")
	click(room.BACK.get_center())
	expect(not room.visible and panel.visible,"back to inventory")
	click(panel.rects[bag.cells.find("hood")].get_center())
	joy(JOY_BUTTON_LEFT_SHOULDER)
	joy(JOY_BUTTON_DPAD_DOWN)
	joy(JOY_BUTTON_RIGHT_SHOULDER)
	joy(JOY_BUTTON_DPAD_RIGHT)
	joy(JOY_BUTTON_RIGHT_STICK)
	expect(room.visible and room.slot==1 and room.direction==3 and room.choice==1 and room.pose==1,"controller navigation")
	joy(JOY_BUTTON_B)
	expect(not room.visible and panel.visible,"controller back")

func test_selection() -> void:
	for id in ["cloak","mail","boots","gloves","mask","ring","sabre","longbow","mantle","crown","quiver"]:
		expect(bag.add(id),"add "+id)
	for id in ["hood","pants","linen","pack","mail","cloak","gloves","mask","ring","sabre","longbow","boots"]:
		expect(bag.activate(bag.cells.find(id)),"equip "+id)
	await ticks(12)
	await snap("fitting_worn")
	click(panel.rects[bag.cells.find("crown")].get_center())
	await snap("fitting_tooltip")
	await type_key(KEY_V)
	expect(room.visible and room.candidate()=="crown" and room.slot==0,"open selected item")
	await snap("fitting_compare")
	var previous: Array = bag.cells.duplicate()
	var mana: int = stats.max_mana
	click(room.APPLY.get_center())
	expect(hero.outfit(0)=="crown" and hero.view.appearance[0]=="crown","apply crown")
	expect(stats.max_mana==mana and bag.cells==previous,"cosmetics preserve stats and items")
	click(room._option(room.ids.find("helm")).get_center())
	click(room.APPLY.get_center())
	expect(hero.outfit(0)=="crown","unowned variant locked")
	await snap("fitting_locked")
	await type_key(KEY_R)
	expect(hero.outfit(0)=="hood","reset crown")
	click(room._option(room.ids.find("crown")).get_center())
	await type_key(KEY_ENTER)
	expect(hero.outfit(0)=="crown","keyboard apply")
	await type_key(KEY_V)
	await ticks(4)
	await snap("fitting_applied")
	click(panel.rects[bag.BAG].get_center())
	await snap("fitting_effects")

func test_animation() -> void:
	click(panel.FIT.get_center())
	click(room._category(8).get_center())
	click(room._option(room.ids.find("quiver")).get_center())
	click(room.PLAY.get_center())
	var now: float = room.tick
	await ticks(16)
	expect(not room.playing and room.tick==now and paused,"freeze preview")
	for i in 8:
		expect(room.pose==i,"action "+str(i))
		click(room.PREV_FRAME.get_center())
		expect(room.tick==room.LENGTHS[i]-1,"previous frame "+str(i))
		click(room.NEXT_FRAME.get_center())
		expect(room.tick==0,"next frame "+str(i))
		for j in 8:
			expect(room.direction==(6+j)%8,"heading %d/%d"%[i,j])
			await ticks(1)
			click(room.NEXT_DIRECTION.get_center())
		click(room.NEXT_POSE.get_center())
	await type_key(KEY_D)
	await type_key(KEY_PERIOD)
	await snap("fitting_back")
	await type_key(KEY_D)
	await type_key(KEY_D)
	await type_key(KEY_D)
	await type_key(KEY_Q)
	for i in 5:
		click(room.NEXT_FRAME.get_center())
	await snap("fitting_attack")
	await type_key(KEY_SPACE)
	await ticks(12)
	expect(room.playing and room.tick>1,"preview while game paused")
	click(room.APPLY.get_center())
	click(room.RESET.get_center())
	expect(hero.outfit(8)=="pack","restore base backpack")
	await press("inventory")
	await ticks(6)
	expect(not paused and not panel.visible and hero.combat.phase==0,"close without attack")
	world.travel(false,true)
	await ticks(4)
	await press("inventory")
	await ticks(3)
	click(panel.FIT.get_center())
	click(room.RESET.get_center())
	expect(room.visible and hero.outfit(0)=="crown" and not world.arena.safe,"reset locked outside haven")

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	bag = hero.bag
	panel = scene.pack
	room = panel.fitting
	isolate_combat()
	scene.play()
	await ticks(92)
	await test_empty()
	await test_selection()
	await test_animation()
	world.arena.sound.silence()
	OS.delay_msec(130)
	print("Fitting: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
