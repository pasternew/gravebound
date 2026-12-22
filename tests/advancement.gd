extends "res://tests/character.gd"

const Profile = preload("res://progression/profile.gd")
const Boons = preload("res://progression/boons.gd")
const Strike = preload("res://combat/strike.gd")
var career
var skills
var cards

func start() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	career = hero.career
	skills = hero.tree
	cards = hero.draft
	isolate_combat()
	scene.play()
	await ticks(6)
	expect(not scene.profile.enabled,"tests never load the real save")

func levels() -> void:
	expect(hero.level==1 and hero.xp==0 and career.points()==0 and skills.available()==0,"new hero")
	expect(not career.allocate(0) and not skills.learn(0),"no free points")
	hero.gain_xp(-1)
	hero.gain_xp(0)
	for id in 4:
		career.train(id)
		career.train(id)
	expect(hero.level==2 and hero.xp==0 and career.training==15,"one reward per training enemy")
	expect(not skills.restore([0,1,2]),"overspending on import")
	expect(not career.study(1),"early spell upgrade")
	for i in career.GOALS[0]-1:
		career.contract(0)
	expect(hero.xp==0 and career.jobs[0]==11,"contract progress")
	career.contract(0)
	expect(hero.xp==45 and career.completed[0]==1 and career.jobs[0]==0,"contract payment")
	check_orbs()
	var previous := 100
	for level in range(2,100):
		var needed: int = career.required(level)
		expect(needed>previous,"XP curve %d"%level)
		previous = needed
		hero.gain_xp(needed-hero.xp-1)
		expect(hero.level==level and hero.xp==needed-1,"before level %d"%level)
		hero.gain_xp(1)
		expect(hero.level==level+1 and hero.xp==0 and stats.max_health==100+level*5,"threshold %d"%level)
		expect(career.points()==3*level and skills.available()==2*level,"points %d"%level)
	hero.gain_xp(10000000)
	expect(hero.level==100 and hero.xp==0 and cards.level==1,"level cap separate from draft")
	expect(not career.allocate(-1) and not career.allocate(6) and not career.allocate(0,-1) and not career.allocate(1,61),"bad allocation")
	for i in 6:
		expect(career.allocate(i,6),"attribute %d"%i)
	var bonuses := {"physical":12,"push":6,"haste":6,"crit":2,"magic":12,"luck":6,"radius":12}
	for key in bonuses:
		expect(hero.bonus(key)==bonuses[key],"attribute bonus "+key)
	expect(stats.max_health==619 and stats.max_mana==118 and stats.max_stamina==118 and stats.stamina_per_second==38 and hero.hurtbox.armor==1,"attributes applied")
	expect(career.points()==261,"attribute spending")
	world.travel(false)
	career.reset()
	expect(career.points()==261 and not career.equip_spell(18,1),"cannot respec attributes or change spells in combat")
	world.travel(true)
	career.reset()
	expect(career.points()==297 and hero.hurtbox.armor==0 and stats.max_health==595 and stats.max_mana==100,"attribute reset")
	expect(not career.study(18),"insufficient gold")
	hero.bag.add("gold",400)
	for r in range(1,5):
		var price: int = hero.bag.gold
		expect(career.study(18) and hero.bag.gold==price-r*40 and career.ranks[18]==r+1,"spell rank %d"%r)
	expect(hero.bag.gold==0 and not career.study(18),"spell cap")
	expect(career.equip_spell(18,1) and career.equip_spell(18,2) and career.loadout==[0,12,18,30],"move spell between slots")
	for i in 30:
		expect(hero.mastery(i)==1,"initial mastery %d"%i)
		for j in career.threshold(2):
			career.train_weapon(i)
		expect(hero.mastery(i)==2,"mastery %d"%i)
	for rank in range(3,101):
		while career.practice[22]<career.threshold(rank)-1:
			career.train_weapon(22)
		expect(hero.mastery(22)==rank-1,"before mastery %d"%rank)
		career.train_weapon(22)
		expect(hero.mastery(22)==rank,"mastery threshold %d"%rank)
	career.train_weapon(22)
	expect(career.practice[22]==career.threshold(100) and hero.mastery(21)==2,"mastery cap independent")

func check_orbs() -> void:
	var before: Dictionary = career.snapshot()
	var earned: int = hero.xp+5*7
	var run_model: Node = world.run
	expect(skills.learn(148) and hero.bonus("experience")==4,"orb XP passive")
	world.travel(false,true)
	for i in 6:
		var foe: Node = run_model.spawn(run_model.K.BONE,hero.position+Vector2.RIGHT*35,false,i==5)
		foe.tick(1.0,run_model.bounds)
		expect(foe.box.receive(Strike.new(hero,Vector2.RIGHT,200,0)),"kill %d"%i)
		expect(not foe.box.receive(Strike.new(hero,Vector2.RIGHT,200,0)),"no reward for dead enemy")
	expect(hero.xp==earned and career.jobs[0]==5 and run_model.orbs.size()==5 and cards.xp==0,"summons and corpses give no rewards")
	run_model._gather(1.0)
	run_model._gather(1.0)
	expect(cards.level==2 and cards.xp==9 and cards.pending==1 and run_model.orbs.is_empty(),"fractional bonus carried over five orbs, no recollection")
	expect(hero.xp==earned and cards.pick(0),"orb XP separate from hero")
	run_model.lose()
	expect(cards.level==1 and cards.xp==0 and cards.ranks.is_empty() and hero.xp==earned and skills.learned.has(148),"defeat clears only temporary build")
	world.travel(true)
	hero.enabled = true
	expect(career.restore(before),"restore fixture")

func check_tree() -> void:
	expect(skills.NODES.size()==216 and skills.SCHOOLS.size()==6,"six schools")
	var titles := {}
	var initial: Dictionary = career.bonuses.duplicate()
	for school in 6:
		var first := 36*school
		var base := {}
		var spent := 0
		for i in range(first+6,first+36):
			expect(not skills.learn(i),"locked node %d"%i)
		for i in range(first,first+36):
			var row: Array = skills.NODES[i]
			expect(not titles.has(row[0]) and row[1].size()>0,"unique skill "+row[0])
			titles[row[0]] = true
			expect(skills.learn(i) and not skills.learn(i),"learn once %d"%i)
			spent += skills.price(i)
			expect(skills.available()==198-spent,"skill budget %d"%i)
			for key in row[1]:
				expect(Boons.LABELS.has(key) and Boons.ICONS.has(key) and row[1][key]>0,"displayable bonus "+key)
				base[key] = base.get(key,0)+row[1][key]
			var expected := base.duplicate()
			for k in range(first+30,i+1):
				var scale: Array = skills.NODES[k][2]
				var count := floori(float(base[scale[0]])/scale[1])
				var target: String = scale[2]
				expected[target] = expected.get(target,0)+count*scale[3]
			expect(expected==skills.bonuses(),"non-recursive passives %d"%i)
			for key in expected:
				expect(career.bonuses[key]==expected[key]+initial.get(key,0),"live stat %d %s"%[i,key])
		var saved: Array = skills.export_data()
		skills.reset()
		expect(skills.available()==198 and initial==career.bonuses,"no bonus after reset")
		saved.reverse()
		expect(skills.restore(saved) and skills.spent()==60,"order-independent school restore")
		skills.reset()
	for school in 6:
		expect(skills.learn(school*36),"hybrid entry")
	var hybrid: Array = skills.export_data()
	for wrong in [[-1],[216],[0,0],[6],[0.2],["4"],[12,18],range(216)]:
		expect(not skills.restore(wrong) and skills.export_data()==hybrid,"invalid skill save")
	expect(hero.bonus("melee")==4 and hero.bonus("ranged")==4 and hero.bonus("summon")==7 and stats.max_health==603 and stats.max_mana==108 and hero.bonus("crit")==2,"hybrid live")

func check_draft() -> void:
	var permanent: Dictionary = career.bonuses.duplicate()
	cards.rng.seed = 4289
	expect(cards.CARDS.size()==108 and cards.level==1 and not cards.pick(0),"draft initial")
	cards.gain(-1)
	cards.gain(cards.required()-1)
	expect(cards.pending==0 and cards.xp==16,"before temporary threshold")
	cards.gain(1)
	expect(cards.pending==1 and cards.offers.size()==3 and not cards.pick(3),"three choices")
	for i in 2:
		var old: Array = cards.offers.duplicate()
		expect(cards.reroll() and cards.offers.all(func(id): return not old.has(id)),"limited reroll")
	expect(not cards.reroll(),"reroll cap")
	for i in 3:
		var removed: int = cards.offers[1]
		expect(cards.ban(1) and cards.excluded.has(removed) and not cards.offers.has(removed),"ban")
	expect(not cards.ban(0) and cards.pick(1) and not cards.pick(1),"ban cap, single pick")
	cards.gain(2000)
	for i in 10:
		expect(cards.offers.all(func(id): return not cards.excluded.has(id)) and cards.pick(0),"bans persist")
	cards.reset()
	expect(cards.bans==3 and cards.rerolls==2 and cards.excluded.size()==0 and career.bonuses==permanent,"new run clears bonuses")
	# Saturate every rank using the normal random draft to verify all cards, bonds and evolution triggers.
	var capacity: int = cards.CARDS.size()*3
	cards.gain(10000000)
	expect(cards.pending==capacity and cards.xp==0,"queued choices cannot exceed remaining ranks")
	var expected := {}
	var active := {}
	var ranks := {}
	var titles := {}
	var pairs := 0
	var rarity := {}
	for i in capacity:
		expect(not cards.offers.is_empty() and cards.offers.size()<=3,"nonempty offer")
		if cards.offers.is_empty():
			break
		for option in cards.offers:
			expect(cards.offers.count(option)==1 and cards.rank(option)<3,"eligible distinct choices")
		var id: int = cards.offers[0]
		var row: Array = cards.CARDS[id]
		var sibling: int = ranks.get(id^1,0)
		if not ranks.has(id):
			expect(not titles.has(row[0]),"unique card "+row[0])
			titles[row[0]] = true
			rarity[row[1]] = true
			if sibling>0:
				pairs += 1
				for key in cards.bond(id):
					expected[key] = expected.get(key,0)+cards.bond(id)[key]
		ranks[id] = ranks.get(id,0)+1
		if id<100 and sibling>0 and sibling+ranks[id]>=3:
			active[Boons.ELEMENTS[id/10]] = true
		for key in row[2]:
			expect(Boons.LABELS.has(key) and Boons.ICONS.has(key) and row[2][key]>0,"displayable card bonus")
			expected[key] = expected.get(key,0)+row[2][key]
		expect(cards.pick(0) and cards.rank(id)==ranks[id] and cards.pending==capacity-i-1,"rank and pending %d"%id)
		expect(cards.bonuses()==expected,"bonuses including bonds %d"%id)
		for element in Boons.ELEMENTS:
			expect(cards.evolved(element)==active.has(element),"evolution "+element)
		for key in row[2]:
			expect(career.bonuses[key]==expected[key]+permanent.get(key,0),"card in live build "+key)
	cards.gain(100)
	expect(cards.pending==0 and cards.xp==0 and not cards.pick(0),"maxed cards stop draft")
	expect(pairs==54 and titles.size()==108 and rarity.size()==5 and active.size()==10,"all cards, rarities, pairs, evolutions")
	cards.reset()
	expect(hero.level==100 and hero.mastery(22)==100 and career.bonuses==permanent,"permanent progress survives")

func persistence() -> void:
	var prefix := "res://captures/advancement_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute("res://captures")
	var save := Profile.new()
	save.setup(world,prefix)
	expect(save.enabled and save.sequence==0,"fresh slots")
	expect(career.allocate(3,10) and hero.combat.select_class(22),"build before save")
	expect(hero.bag.activate(0),"equip hood")
	var saved: Dictionary = career.snapshot()
	var build: Dictionary = career.bonuses.duplicate()
	for mutation in [{"skills":[0,0]},{"level":101},{"level":1},{"attributes":[-1,0,0,0,0,0]},{"xp":2},{"ranks":[99]},{"loadout":[1,1,1,1]},{"practice":PackedInt32Array([-1])}]:
		var broken := saved.merged(mutation,true)
		expect(not career.valid(broken) and not career.restore(broken) and career.snapshot()==saved,"reject invalid career data")
	world.run.loot.dry = 2
	world.travel(false,true)
	hero.bag.collect("bone",5)
	cards.gain(cards.required())
	expect(cards.pick(0),"active temporary bonus before save")
	expect(save.dirty,"save marked by changes")
	save.tick(2.1)
	expect(save.sequence==1 and not save.dirty,"first autosave")
	expect(hero.bag.total("bone")==5 and cards.level==2,"no live penalty")
	world.run.lose()
	world.travel(true)
	expect(hero.bag.total("bone")==2,"penalty once")
	expect(career.allocate(1,3) and save.save() and save.sequence==2,"second slot")
	var latest: Dictionary = career.snapshot()
	expect(latest.attributes[1]==3 and saved.attributes[1]==0,"independent snapshots")
	skills.learned.append(0)
	expect(not save.save() and save.sequence==2,"invalid skill data cannot replace fallback slot")
	skills.learned.pop_back()
	world.arena.sound.silence()
	await start()
	var loaded := Profile.new()
	loaded.setup(world,prefix)
	expect(loaded.sequence==2 and career.snapshot()==latest and hero.bag.total("bone")==2,"load most recent slot after restart")
	expect(hero.combat.weapon.kind==22 and hero.bag.cells[30]=="hood" and world.run.loot.dry==2,"equipment and loot state")
	expect(world.arena.safe and cards.level==1 and cards.ranks.is_empty(),"no carryover of run buffs")
	for i in 2:
		var path := prefix+str(i)+".sav"
		var file := FileAccess.open(path,FileAccess.WRITE)
		if not file:
			expect(false,"open test slot")
			return
		file.store_string("damaged slot")
		file.close()
		var fallback := Profile.new()
		fallback.setup(world,prefix)
		if i==0:
			expect(fallback.sequence==1 and fallback.enabled and not fallback.warning.is_empty(),"fallback after corrupt latest slot")
			expect(career.snapshot()==saved and career.bonuses==build and hero.bag.total("bone")==2,"mid-run snapshot applies loss once and strips temporary buffs")
		else:
			expect(not fallback.enabled and not fallback.save() and not fallback.warning.is_empty(),"never overwrite two corrupt slots")
	for i in 2:
		DirAccess.remove_absolute(prefix+str(i)+".sav")

func run() -> void:
	await start()
	levels()
	check_tree()
	check_draft()
	await persistence()
	world.arena.sound.silence()
	OS.delay_msec(120)
	print("Advancement: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
