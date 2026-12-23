extends "res://tests/saving.gd"

func run() -> void:
	DirAccess.make_dir_recursive_absolute("res://captures")
	var p = await boot_profile()
	scene.play()
	await ticks(55)
	var active = world.run
	var d = active.delve
	var book = world.chronicle
	var data = book.data
	var hall = scene.hall
	await press("settlement")
	await ticks(10)
	await snap("hall_entry")
	click(scene.town_panel.HALL.get_center())
	await ticks(8)
	expect(hall.visible and paused,"hall")
	click(hall.row_rect(0).get_center())
	click(hall.GO.get_center())
	expect(hall.visible and hall.mode==2 and hall.note!="","tower gate")
	hero.gain_xp(500000)
	expect(hero.level==100,"max level")
	data.seals = 12
	expect(not book.buy(0) and not book.buy(1) and data.seals==12,"locked relics")
	data.trials = 1
	data.depth = 5
	data.wins = 1
	data.mastery = 2900
	for i in [2,3,4,5,1]:
		click(hall.tab_rect(i).get_center())
		await ticks(12)
		expect(scene.companions.visible if i==1 else hall.tab==i,"tab "+str(i))
		await snap("hall_"+str(i))
		if i==2:
			click(hall.MORE.get_center())
			expect(hall.cursor==6,"second page")
			click(hall.MORE.get_center())
			expect(hall.cursor==0,"wrap partial page")
			click(hall.GO.get_center())
			expect(data.seals==14 and not book.claim(0),"medal once")
		if i==3:
			click(hall.GO.get_center())
			expect(data.seals==2 and not book.buy(0) and DB.Myths.IDS[0] in data.relics,"purchase")
	click(scene.companions.tile(1).get_center())
	click(scene.companions.APPLY.get_center())
	expect(world.friend.active==1 and hall.visible,"recruit")
	for i in 5:
		expect(data.rank==i,"rank")
		click(hall.row_rect(2).get_center())
	click(hall.row_rect(5).get_center())
	await ticks(12)
	await snap("hall")
	click(hall.GO.get_center())
	await ticks(190)
	expect(d.mode==1 and d.depth==1 and d.rules==4 and hero.vitals.healing_factor==0.5,"launch")
	expect(d.reward>1.19 and d.reward<1.21 and d.scaled(10)==12,"reward scaling")
	active.spawned = active.planned
	for unit in active.pool:
		if unit.state!=unit.State.OUT:
			unit.release()
	await ticks(10)
	expect(d.camp,"rest")
	d.passage = true
	d.queue_redraw()
	await ticks(4)
	await snap("delve_camp")
	bag.add("gold",100)
	var gold: int = bag.gold
	reset_at(active.START+d.TRADE)
	active.delay = 0
	await press("interact")
	await press("interact")
	expect(d.bought and bag.gold==gold-24,"trade once")
	reset_at(active.START+d.CACHE)
	await press("interact")
	expect(d.found,"cache")
	reset_at(active.START+d.EXIT)
	await press("interact")
	await ticks(50)
	expect(world.arena.safe and hero.vitals.healing_factor==1,"safe exit")
	data.rank = 4
	data.rules = 63
	d.requested = 3
	world.navigate(10)
	await ticks(200)
	expect(d.mode==3 and d.extra==6 and d.reward>6.87 and active.health_scale>9,"abyss")
	active.elapsed = 151
	await ticks(35)
	expect(active.stage==active.Stage.LOST and data.losses==1 and data.trials==1,"timeout")
	await snap("delve_timeout")
	await press("interact")
	await ticks(50)
	expect(world.arena.safe and p.save(),"save")
	var snapshot = data.duplicate(true)
	p = await boot_profile()
	expect(world.chronicle.data==snapshot and world.friend.active==1 and hero.level==100,"reload")
	expect(not world.chronicle.claim(0) and hero.bag.total(DB.Myths.IDS[0])==1,"no duplication")
	expect(not world.chronicle.valid({"rank":5}) and not world.chronicle.valid({"rules":64}),"invalid state")
	p.enabled = false
	for name in ["0.sav","1.sav","-manual.sav"]:
		if FileAccess.file_exists(prefix+name):
			DirAccess.remove_absolute(prefix+name)
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Endgame ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
