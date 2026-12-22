extends "res://tests/pack.gd"

const Forge = preload("res://items/tempering.gd")
const Arsenal = preload("res://combat/arsenal.gd")
const STOCK := ["ore","relic","soul","bone","dust","shard"]
var smith: Node
var fresh: Dictionary

func supply(units := 2000) -> void:
	bag.add("gold",units*100)
	for id in STOCK:
		bag.add(id,units)

func denied(slot: int, op: int, choice := 0) -> void:
	var before: Dictionary = bag.snapshot()
	expect(not bag.craft(slot,op,choice) and before==bag.snapshot(),"no charge on failure %d/%d/%d"%[slot,op,choice])

func purchase(slot: int, op: int, choice := 0) -> void:
	var bill: Dictionary = bag.cost(slot,op)
	var stock: Dictionary = bag.counts.duplicate()
	stock.gold = bag.gold
	expect(bill.size()>1 and bill.gold>0 and bag.craft(slot,op,choice),"buy %d/%d/%d"%[slot,op,choice])
	for id in stock:
		stock[id] -= bill.get(id,0)
		if stock[id]==0:
			stock.erase(id)
	var after: Dictionary = bag.counts.duplicate()
	after.gold = bag.gold
	expect(stock==after,"exact payment")

func overflow() -> void:
	var slot: int = bag.END
	denied(slot,0)
	bag.add("gold",100)
	denied(slot,0)
	fill_bag("ore")
	bag.collect("ore",4)
	bag.settle(false)
	expect(bag.total("ore")==4 and not bag.counts.has("ore"),"overflow without stack")
	expect(bag.craft(slot,0) and bag.total("ore")==3 and bag.gold==88,"spend overflow")
	expect(bag.activate(0) and bag.add("ore",1),"create carried stack")
	expect(bag.total("ore")==4 and bag.counts.ore==1,"aggregate carried and reserve")
	expect(bag.craft(slot,0) and bag.total("ore")==3,"spend from split stock")
	bag.retrieve()
	bag.retrieve()
	expect(bag.reserve.is_empty() and bag.counts.ore==3,"retrieve once")
	bag.collect("soul",5)
	bag.settle(true)
	expect(bag.total("soul")==2 and bag.valid(bag.snapshot()),"death penalty on overflow")
	expect(bag.restore(fresh),"restore after overflow")
	supply()
	world.travel(false,true)
	denied(slot,0)
	world.travel(true)
	denied(-1,0)
	denied(bag.upgrades.size(),0)
	denied(slot,-1)
	denied(slot,7)
	denied(slot,1,10)
	denied(slot,1,-1)
	denied(6,0)
	denied(slot,4)
	denied(slot,5)
	denied(0,4)
	denied(0,5)

func weapon() -> void:
	var slot: int = bag.END
	var previous := 0
	for n in range(1,21):
		var bill: Dictionary = bag.cost(slot,0)
		expect(bill.gold>previous,"rising weapon price")
		previous = bill.gold
		purchase(slot,0)
		var w: Resource = hero.combat.weapon
		expect(w.rank==n and w.kind==0,"forge updates held weapon")
		if n%5==0:
			expect(is_equal_approx(w.damage,24*[1.0,1.25,1.50,1.80,2.2][n/5]),"damage milestone %d"%n)
			expect(is_equal_approx(w.critical,0.22) and is_equal_approx(w.cooldown,1.188 if n>=10 else 1.35),"crit and cooldown")
			expect(is_equal_approx(w.penetration,0.15 if n>=15 else 0.0) and w.vamp==(3 if n>=20 else 0),"pierce and vampirism")
	denied(slot,0)
	denied(slot,5)
	for n in 10:
		purchase(slot,1,n)
		expect(hero.combat._strike(Vector2.RIGHT).element==Forge.STONES[n],"enchanted packets")
		denied(slot,1,n)
	for rune in 5:
		purchase(slot,4,rune)
		denied(slot,4,rune)
		var w: Resource = hero.combat.weapon
		var results := [is_equal_approx(w.penetration,0.35),is_equal_approx(w.multiplier,2.02),w.recovery<0.18,w.vamp==7,is_equal_approx(w.push,151.2)]
		expect(results[rune] and results.count(true)==1,"one active rune")
	for n in 5:
		purchase(slot,3)
		expect(hero.combat.weapon.rarity==n+1 and is_equal_approx(hero.combat.weapon.damage,(26+n*2)*2.2),"rarity increases base weapon damage")
	denied(slot,3)
	for n in 5:
		var old: String = bag.upgrades[slot].affix
		purchase(slot,2)
		expect(bag.upgrades[slot].affix!=old,"reforge replaces stat")
	var restored: Dictionary = bag.snapshot()
	var value: float = hero.combat.weapon.damage
	expect(bag.activate(5) and hero.combat.weapon.rank==0,"gear independent of class")
	purchase(40,0)
	expect(bag.activate(40) and hero.combat.weapon.damage==value and bag.upgrades[5].plus==1,"class returns after unequip")
	expect(bag.restore(restored) and hero.combat.weapon.damage==value and restored==bag.snapshot(),"data round trip")

func all_branches() -> void:
	for kind in 30:
		var slot: int = bag.END+kind
		expect(hero.combat.select_class(kind),"select "+str(kind))
		while bag.upgrades[slot].plus<10:
			purchase(slot,0)
		denied(slot,5)
		hero.career.practice[kind] = hero.career.threshold(10)
		var base: Resource = bag.weapon_at(slot)
		for path in 3:
			purchase(slot,5,path)
			denied(slot,5,path)
			var w: Resource = hero.combat.weapon
			expect(w.kind==kind and w.title.ends_with(Forge.BRANCHES[path]),"evolved title")
			match path:
				0: expect(w.push>base.push and w.penetration>=base.penetration,"rupture")
				1: expect(w.windup<base.windup and w.critical>base.critical and w.push==base.push,"whirlwind")
				2: expect(w.vamp==base.vamp+6 and w.multiplier>base.multiplier and w.critical==base.critical,"hunger")
	var saved: Dictionary = bag.snapshot()
	expect(bag.restore(saved) and bag.snapshot()==saved,"all classes persist")
	for kind in 30:
		expect(bag.make_class(kind).title.ends_with(Forge.BRANCHES[2]),"all paths retained")
	expect(Arsenal.BASE[0].damage==24 and Arsenal.BASE[0].rank==0,"base resource intact")

func armor() -> void:
	bag.restore(fresh)
	supply()
	bag.collect("hood",1)
	var other: int = bag.cells.rfind("hood")
	var affix: String = bag.upgrades[other].affix
	bag.cycle_copy(other,1)
	expect(affix!="" and bag.upgrades[0].affix=="","independent rolls")
	expect(bag.activate(0),"wear hood")
	var prev := 0
	for rank in range(1,11):
		var bill: Dictionary = bag.cost(30,0)
		expect(bill.gold>prev,"rising armor price")
		prev = bill.gold
		purchase(30,0)
		expect(hero.hurtbox.armor==rank/5 and stats.max_health==100+rank*2,"live temper")
	expect(hero.bonus("cost")==6,"awakening")
	denied(30,0)
	for i in 10:
		purchase(30,1,i)
		var key: String = Forge.WEAVE[i].keys()[0]
		expect(hero.bonus(key)==Forge.WEAVE[i][key]+{"armor":2,"hp":20}.get(key,0),"armor enchant "+key)
	var earned: Dictionary = hero.career.bonuses.duplicate()
	for n in 20:
		expect(bag.move(other,30) and bag.upgrades[30].affix==affix and hero.bonus("cost")==0,"replace duplicate")
		expect(bag.move(other,30) and hero.career.bonuses==earned and bag.total("hood")==2,"no stacking")
	expect(bag.salvage(other) and not bag.salvage(other) and bag.total("hood")==1,"salvage one")
	for group in Forge.SETS:
		bag.restore(fresh)
		supply()
		var items: Array = Forge.SETS[group]
		var slots := {}
		for id in items:
			var item = DB.ITEMS[id]
			expect(not slots.has(item.slot) and Forge.group_for(id)==group,"distinct slot in set "+id)
			slots[item.slot] = true
		expect(slots.size()==10,"complete set "+group)
		for n in 5:
			var id: String = items[n]
			if not bag.total(id):
				bag.add(id)
			var okay: bool = bag.activate(bag.cells.find(id))
			expect(okay and bag.sets.get(group,0)==n+1,"equip "+id)
			if n in [1,2,4]:
				var key: String = Forge.SET_EFFECTS[group][[1,2,4].find(n)].keys()[0]
				expect(hero.bonus(key)>=Forge.SET_EFFECTS[group][[1,2,4].find(n)][key],"set threshold "+key)
		var saved: Dictionary = bag.snapshot()
		expect(bag.restore(saved) and bag.sets[group]==5,"set reload")
		world.travel(false,true)
		var run_director: Node = world.run
		match group:
			"Странник":
				run_director.loot.place_chest()
				run_director.loot.near = true
				run_director.loot.open()
				expect(run_director.loot.ground.size()==5,"bonus chest drop")
			"Некромант":
				var foe: Node = run_director.spawn(run_director.K.BONE,hero.position+Vector2.RIGHT*60)
				foe.vitals.hurt(999)
				expect(hero.spells.allies.size()==4 and run_director.kills==1,"raise army on kill")
			"Берсерк":
				var power: int = hero.bonus("power")
				stats.hurt(10)
				expect(hero.bonus("power")==power+25,"fury activation after injury")
		world.travel(true)
		expect(bag.activate(bag.cells.find(items[4])) and bag.sets[group]==4,"break set")
		var last: String = Forge.SET_EFFECTS[group][2].keys()[0]
		expect(hero.bonus(last)==0,"passive removed")
	for id in Forge.AWAKEN:
		bag.restore(fresh)
		supply(100)
		if not bag.total(id):
			bag.add(id)
		var index: int = bag.cells.find(id)
		expect(bag.activate(index),"wear "+id)
		for key in DB.ITEMS[id].bonuses:
			expect(DB.LABELS.has(key) and hero.bonus(key)==DB.ITEMS[id].bonuses[key],"base stat "+key+" "+id)
		expect(bag.activate(bag.cells.find(id)),"remove "+id)
		index = bag.cells.find(id)
		for i in 10:
			purchase(index,0)
		var key: String = Forge.AWAKEN[id].keys()[0]
		var passive: int = Forge.AWAKEN[id][key]+DB.ITEMS[id].bonuses.get(key,0)
		expect(DB.LABELS.has(key) and bag.activate(index) and hero.bonus(key)==passive,"awaken "+id)
		var wearing: Dictionary = bag.snapshot()
		expect(bag.restore(wearing) and bag.snapshot()==wearing and hero.bonus(key)==passive,"retain passive "+id)
		expect(bag.activate(bag.cells.find(id)) and hero.bonus(key)==0,"detach "+id)

func auras() -> void:
	const Strike = preload("res://combat/strike.gd")
	for id in ["thunder","plague","frost"]:
		expect(bag.add(id) and bag.activate(bag.cells.find(id)),"wear passive "+id)
	var close: Node = world.sentries[0]
	var far: Node = world.sentries[1]
	var homes := [close.home,far.home]
	close.position = hero.position+Vector2(36,0)
	hero.pulse_aura()
	expect(close.box.conditions.effects.is_empty(),"no hostile aura in haven")
	world.travel(false)
	stats.invulnerable = 10
	close.home = hero.position+Vector2(36,0)
	far.home = hero.position+Vector2(90,0)
	close.restore()
	far.restore()
	await ticks(63)
	expect(close.box.conditions.has("poison") and close.box.conditions.has("slow"),"both auras after first pulse")
	expect(far.box.conditions.effects.is_empty(),"aura range")
	await ticks(60)
	expect(close.vitals.health<close.vitals.max_health and close.box.conditions.has("freeze"),"poison damage and frost stacking")
	expect(close.box.receive(Strike.new(hero,Vector2.RIGHT,12,0)) and far.vitals.health==far.vitals.max_health,"no discharge on ordinary hit")
	var crit := Strike.new(hero,Vector2.RIGHT,24,0)
	crit.critical = true
	expect(close.box.receive(crit) and far.vitals.health<far.vitals.max_health,"critical discharge")
	expect(not close.box.conditions.has("freeze"),"lightning shatters ice")
	expect(bag.restore(fresh),"detach aura gear")
	close.restore()
	far.restore()
	hero.pulse_aura()
	expect(close.box.conditions.effects.is_empty(),"no aura after unequip")
	crit = Strike.new(hero,Vector2.RIGHT,24,0)
	crit.critical = true
	expect(close.box.receive(crit) and far.vitals.health==far.vitals.max_health,"no discharge after unequip")
	close.home = homes[0]
	far.home = homes[1]
	world.travel(true)

func corruption() -> void:
	var baseline: Dictionary = bag.snapshot()
	for entry in [["plus",21],["path",0],["rune",5],["rise",6],["enchant",10],["roll",1],["affix","dummy"],["crafts",-1]]:
		var bad: Dictionary = baseline.duplicate(true)
		bad.mods[bag.END+1][entry[0]] = entry[1]
		expect(not bag.restore(bad) and bag.snapshot()==baseline,"reject "+entry[0])
	var invalid: Dictionary = baseline.duplicate(true)
	invalid.cells[bag.empty()] = "ore"
	expect(not bag.restore(invalid),"duplicate stack")
	invalid = baseline.duplicate(true)
	invalid.mods[bag.END].erase("affix")
	invalid.mods[bag.END].other = "bad"
	expect(not bag.restore(invalid),"reject missing modifier")
	invalid = baseline.duplicate(true)
	invalid.classes[1] = 0
	expect(not bag.restore(invalid),"reject wrong style")

func interface_test() -> void:
	bag.restore(fresh)
	supply(100)
	await press("inventory")
	await ticks(3)
	click(panel.rects[bag.cells.find("hood")].get_center())
	await type_key(KEY_B)
	expect(paused and smith.visible and smith.slot==0,"smith hotkey")
	click(smith.BUY.get_center())
	expect(bag.upgrades[0].plus==1,"mouse confirm")
	for i in 9:
		purchase(0,0)
	purchase(0,3)
	purchase(0,1,4)
	purchase(0,2)
	smith.show_item(bag,0)
	await snap("forge_armor")
	smith.show_item(bag,bag.END)
	for n in 15:
		purchase(bag.END,0)
	purchase(bag.END,4,0)
	purchase(bag.END,5,1)
	purchase(bag.END,1,3)
	purchase(bag.END,2)
	smith.queue_redraw()
	await snap("forge_weapon")
	click(smith.action(1).get_center())
	click(smith.RIGHT.get_center())
	expect(smith.choice==1 and smith.op==1,"choose element")
	await snap("forge_enchant")
	click(smith.BUY.get_center())
	expect(hero.combat.weapon.element==&"ice","applied via UI")
	click(smith.action(5).get_center())
	await snap("forge_branch")
	click(smith.BACK.get_center())
	expect(not smith.visible and panel.visible,"back")
	await press("inventory")
	await ticks(4)
	expect(not paused and not panel.visible,"resume")

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	bag = hero.bag
	bag.rng.seed = 701
	panel = scene.pack
	smith = panel.smith
	loot = world.run.loot
	fresh = bag.snapshot()
	isolate_combat()
	scene.play()
	await ticks(10)
	await auras()
	if "--catalog" in OS.get_cmdline_user_args():
		check_catalog()
		armor()
	else:
		overflow()
		weapon()
		all_branches()
		armor()
		corruption()
		await interface_test()
	world.arena.sound.silence()
	OS.delay_msec(130)
	print("Tempering: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
