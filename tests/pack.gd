extends "res://tests/character.gd"

const DB = preload("res://items/catalog.gd")
var bag
var panel
var director
var loot

func mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event,true)

func drag(a: int,b: int) -> void:
	mouse(panel.rects[a].get_center(),true)
	var motion := InputEventMouseMotion.new()
	motion.position = panel.rects[b].get_center()
	root.push_input(motion,true)
	mouse(motion.position,false)

func click(at: Vector2) -> void:
	mouse(at,true)
	mouse(at,false)

func type_key(code: Key, character := 0) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = character
		event.pressed = down
		Input.parse_input_event(event)
		await ticks(2)

func test_menu() -> void:
	await ticks(55)
	expect(paused and scene.title.visible and not scene.started,"main menu")
	await snap("title")
	var options_panel = scene.preferences
	click(scene.title.area(1).get_center())
	expect(options_panel.visible and options_panel.tab==1,"controls")
	await ticks(10)
	await snap("bindings")
	await press("pause")
	click(scene.title.area(2).get_center())
	expect(options_panel.visible and options_panel.tab==0,"settings")
	await ticks(10)
	await snap("options")
	click(Vector2(370,options_panel.row_rect(0).get_center().y))
	expect(options_panel.volume==9 and AudioServer.get_bus_volume_db(0)<0,"game volume")
	click(Vector2(520,options_panel.row_rect(0).get_center().y))
	click(options_panel.row_rect(6).get_center())
	expect(world.arena.effects.reduced,"less motion")
	click(options_panel.row_rect(6).get_center())
	click(options_panel.EXIT.get_center())
	click(scene.title.area(3).get_center())
	expect(scene.title.page==3,"exit confirmation")
	click(scene.title.area(0).get_center())
	scene.play()
	await ticks(5)
	expect(not paused and scene.started and hero.enabled,"play")
	await press("chat")
	await ticks(4)
	var journal = scene.journal
	expect(journal.visible and paused and journal.editor.has_focus(),"text focus")
	for line in ["Привет, Страж!","/stats","/loot","/help"]:
		journal.editor.text = line
		await press("chat")
		await ticks(2)
	expect(journal.history.size()==4 and journal.lines.size()>=7 and journal.editor.text.is_empty(),"commands")
	await snap("chat")
	await type_key(KEY_T,"е".unicode_at(0))
	await type_key(KEY_ENTER)
	await type_key(KEY_W,"ц".unicode_at(0))
	await type_key(KEY_ENTER)
	expect(journal.history.slice(-2)==["е","ц"] and journal.editor.has_focus(),"Cyrillic and continuous typing")
	await type_key(KEY_UP)
	expect(journal.editor.text=="ц","history recall")
	await press("pause")
	await ticks(5)
	expect(not paused and not journal.visible and not hero.combat.auto,"close chat")
	await press("pause")
	await ticks(3)
	click(scene.title.area(2).get_center())
	if video:
		var previous := root.mode
		click(options_panel.row_rect(3).get_center())
		await ticks(10)
		expect(root.mode==Window.MODE_FULLSCREEN,"fullscreen on")
		click(options_panel.row_rect(3).get_center())
		await ticks(10)
		expect(root.mode==previous,"window restored")
	await press("pause")
	await ticks(3)
	await press("pause")
	await ticks(5)

func check_catalog() -> void:
	expect(DB.ITEMS.size()>=45,"database")
	var icons := {}
	var silhouettes := {}
	var slots := PackedInt32Array()
	slots.resize(10)
	var atlas := DB.ATLAS.get_image()
	expect(atlas!=null and not atlas.is_empty(),"imported icon atlas")
	if not atlas:
		return
	for key in DB.ITEMS:
		var item = DB.ITEMS[key]
		expect(item.id==key and not icons.has(item.icon),"identity "+key)
		icons[item.icon] = true
		if item.icon>=1000:
			expect(DB.region(key) in range(1,8) or key in DB.Myths.IDS,"regional asset "+key)
			continue
		var rect := Rect2i(item.icon%8*32,item.icon/8*32,32,32)
		expect(Rect2i(Vector2i.ZERO,atlas.get_size()).encloses(rect),"atlas tile "+key)
		if item.slot>=0 and item.slot<10:
			slots[item.slot] += 1
			expect((key in loot.tiers[item.rarity])==(key not in DB.FOREST and key not in DB.FOREST_WEAR),"loot table "+key)
			var tile := atlas.get_region(rect)
			var shape := PackedByteArray()
			for y in 32:
				for x in 32:
					shape.append(int(tile.get_pixel(x,y).a>0))
			expect(tile.get_used_rect().get_area()>100 and not silhouettes.has(hash(shape)),"distinct silhouette "+key)
			silhouettes[hash(shape)] = true
	for i in 10:
		expect(slots[i]>=3,"at least three garments in slot "+str(i))

func fill_bag(except_id: String) -> void:
	for id in DB.ITEMS:
		if bag.empty()<0:
			break
		if id!=except_id and DB.ITEMS[id].slot>=0 and bag.bag_index(id)<0:
			bag.add(id)
	expect(bag.empty()<0,"filled with distinct gear")

func test_gear() -> void:
	check_catalog()
	await press("inventory")
	await ticks(4)
	expect(paused and panel.visible,"tab")
	await snap("backpack")
	var button := InputEventJoypadButton.new()
	button.pressed = true
	button.button_index = JOY_BUTTON_DPAD_RIGHT
	root.push_input(button,true)
	expect(panel.selected==panel.order[1],"inventory controller navigation")
	drag(0,33)
	expect(bag.cells[0]=="hood" and bag.cells[33]=="","reject incompatible slot")
	drag(0,30)
	expect(bag.cells[30]=="hood" and stats.max_mana==112,"drag to equip")
	drag(1,2)
	expect(bag.cells[2]=="linen" and bag.cells[1]=="pants","swap")
	drag(6,42)
	expect(bag.cells[42]=="blue" and bag.cells[43]=="heal","reassign shortcuts")
	for id in ["cloak","mail","boots","gloves","mask","ring","sabre","longbow","wand","helm","amulet","crown","mantle","tunic","shard","bone","dust"]:
		expect(bag.add(id),"add "+id)
	for id in ["pants","linen","pack","mail","cloak","gloves","mask","ring","sabre","longbow","boots"]:
		drag(bag.cells.find(id),30+DB.ITEMS[id].slot)
	expect(stats.max_health==132 and stats.max_stamina==122 and hero.hurtbox.armor==2,"gear defense")
	expect(bag.bonus("speed")==14 and bag.bonus("crit")==9 and bag.bonus("radius")==36,"stacking")
	expect(hero.combat.weapon.damage==30 and hero.combat.KIT[0].damage==24,"weapon instance")
	hero.combat.equip(1)
	expect(hero.combat.weapon.reach==455 and hero.combat.weapon.critical>0.28,"bow")
	var arrow = hero.combat._strike(Vector2.RIGHT)
	expect(arrow.damage>=33 and world.sentries[0].box.scale_damage(arrow)>=39,"ranged scaling")
	expect(bag.activate(bag.cells.find("wand")) and hero.combat.weapon.style==2 and hero.combat.weapon.damage==39,"swap staff")
	expect(bag.activate(41) and hero.combat.weapon.damage==31,"unequip staff")
	drag(bag.cells.find("longbow"),41)
	for i in 12:
		expect(bag.cells[30+i]!="","occupied slot "+str(i))
	var idx: int = bag.cells.find("crown")
	click(panel.rects[idx].get_center())
	await snap("loadout")
	expect(bag.activate(idx) and bag.bonus("drain")==2 and stats.max_mana==128,"mythic power")
	var base: int = bag.total("dust")
	panel.selected = bag.cells.find("hood")
	panel.dismantle()
	expect(bag.total("dust")==base,"confirmation")
	panel.dismantle()
	expect(bag.total("dust")==base+1 and not bag.total("hood"),"salvage")
	drag(43,1)
	expect(not bag.cells[43] and bag.total("heal")==2,"shortcut removal")
	drag(bag.cells.find("heal"),43)
	await press("inventory")
	await ticks(5)
	expect(not paused and not panel.visible,"tab resumes")
	stats.health = 42
	await press("quick_1")
	expect(stats.health==77 and bag.total("heal")==1,"number key consumes")
	stats.mana = 1
	expect(not bag.use("blue"),"cooldown")
	await ticks(115)
	expect(bag.use("blue") and stats.mana>50,"mana potion")
	await ticks(115)
	stats.stamina = 10
	expect(bag.use("green") and stats.stamina==75,"stamina potion")
	await ticks(115)
	expect(bag.use("elixir") and stats.health==stats.max_health and stats.health==132,"elixir capped by gear")
	await ticks(115)
	stats.health = stats.max_health
	expect(not bag.use("heal") and bag.total("heal")==1,"no waste")

func test_loot() -> void:
	for i in 6:
		expect(loot.tier(loot.ODDS[i]-1)==i and not loot.tiers[i].is_empty(),"odds "+str(i))
	loot.rng.seed = 123
	director.rng.seed = 129
	world.travel(false,true)
	director.delay = 500
	director.hud.hide()
	stats.health = 50
	var mon = director.spawn(director.K.BONE,hero.position+Vector2(133,0),true)
	await ticks(34)
	director.defeated(mon)
	expect(stats.health==52 and loot.ground.size()>=2,"elite loot and crown")
	mon.release()
	loot.place_chest()
	reset_at(director.START+Vector2(-38,6))
	await ticks(3)
	await snap("chest")
	await press("inventory")
	var frozen: float = director.elapsed
	drag(0,3)
	await ticks(12)
	expect(paused and frozen==director.elapsed and hero.combat.phase==0,"drag freezes combat")
	await press("inventory")
	await ticks(4)
	expect(hero.combat.phase==0 and not paused,"no attack on resume")
	await press("interact")
	await ticks(2)
	expect(loot.opened and loot.ground.size()>=6,"open chest")
	var dropped: int = loot.ground.size()
	await press("interact")
	expect(dropped==loot.ground.size(),"once only")
	await snap("treasure")
	await ticks(48)
	expect(bag.gold>=20 and bag.total("heal")==2,"pickup")
	var saved: int = bag.total("bone")
	bag.collect("bone",4)
	bag.settle(false)
	bag.collect("bone",5)
	bag.settle(true)
	expect(bag.total("bone")==saved+6,"death protects checkpoint")
	fill_bag("crown")
	var count: int = bag.total("crown")
	bag.collect("crown",1)
	expect(bag.reserve.has("crown"),"overflow")
	for i in bag.BAG:
		if bag.is_gear(i) and bag.stack_size(i)==1:
			bag.salvage(i)
			break
	bag.retrieve()
	expect(bag.total("crown")==count+1 and not bag.reserve.has("crown"),"retrieve")
	loot.dry = 2
	loot.rare = false
	loot.ground.clear()
	var king = director.spawn(director.K.KING,hero.position+Vector2(151,0))
	loot.drop(king)
	expect(DB.ITEMS[loot.trophy].rarity>=3 and loot.ground.any(func(drop): return drop.id==loot.trophy),"pity")
	var before: int = bag.gold
	loot.victory()
	expect(bag.gold==before+65 and loot.ground.is_empty() and loot.dry==0,"victory collection")
	world.travel(true)
	expect(bag.gold>0 and bag.cells[30]=="crown" and loot.chest==Vector2.ZERO,"home")

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	bag = hero.bag
	panel = scene.pack
	director = world.run
	loot = director.loot
	isolate_combat()
	await test_menu()
	await test_gear()
	await test_loot()
	world.arena.sound.silence()
	OS.delay_msec(130)
	print("Inventory: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
