extends "res://tests/character.gd"

var encounter: Node
var fighter: Node
var visited := {}
var saved := {}
var path := [Vector2(212,0),Vector2(205,105),Vector2(-198,112),Vector2(-220,-104),Vector2(205,-109)]
var waypoint := 0
var action_names := ["move_up","move_down","move_left","move_right"]

func move_to(way: Vector2) -> void:
	var axes := [-way.y,way.y,-way.x,way.x]
	for i in 4:
		if axes[i]>8:
			Input.action_press(action_names[i])
		else:
			Input.action_release(action_names[i])

func pilot() -> void:
	var delta: Vector2 = encounter.START+path[waypoint]-hero.position
	if delta.length()<22:
		waypoint = 1+waypoint%4
	move_to(delta)
	if fighter.phase==0:
		var close := 0
		for enemy in encounter.field.units:
			if enemy.position.distance_to(hero.position)<76:
				close += 1
		var preferred := 2 if stats.mana>40 and close>=2 else 1
		if fighter.weapon.style!=preferred:
			Input.action_press("swap_ranged")
		if close>=2 and preferred==2 and fighter.cooldowns[2]<=0:
			Input.action_press("special")
		elif close==1 and preferred==1 and stats.stamina>55 and fighter.cooldowns[1]<=0:
			Input.action_press("special")
	for hazard in encounter.hazards:
		var dist: float = hero.position.distance_to(hazard.point)
		if hazard.ring and absf(hazard.age/hazard.life*hazard.radius-dist)<26 and stats.stamina>30:
			Input.action_press("roll")

func observe() -> void:
	var tag := ""
	for enemy in encounter.field.units:
		if not saved.has("wave_"+str(encounter.wave)) and encounter.field.units.size()>=4:
			tag = "wave_"+str(encounter.wave)
		if enemy.elite and not saved.has("elite") and enemy.state==enemy.State.WIND:
			tag = "elite"
		if enemy.kind==5:
			var phase_tag := "phase_"+str(enemy.phase+1)
			if enemy.state==enemy.State.WIND and enemy.age>0.42 and not saved.has(phase_tag):
				tag = phase_tag
			if enemy.state==enemy.State.WIND and enemy.move==enemy.Move.SALVO and enemy.age>0.4 and not saved.has("salvo"):
				tag = "salvo"
	for h in encounter.hazards:
		if h.ring and h.age>0.57 and not saved.has("shock"):
			tag = "shock"
		if not h.ring and encounter.hazards.size()>2 and not saved.has("graves"):
			tag = "graves"
	if encounter.stage==encounter.Stage.FINALE and not saved.has("fall"):
		tag = "fall"
	if tag!="" and not saved.has(tag):
		saved[tag] = true
		await snap(tag)

func tap_key(key: Key) -> void:
	keyboard(key,true)
	await ticks(2)
	keyboard(key,false)
	await ticks(2)

func archers() -> void:
	await press("settlement")
	await ticks(3)
	for i in current_scene.town_panel.rows.size()-current_scene.town_panel.BOARD:
		await tap_key(KEY_UP)
	await tap_key(KEY_ENTER)
	await ticks(6)
	await press("interact")
	await ticks(2)
	for i in 3:
		await tap_key(KEY_DOWN)
	expect(current_scene.town_panel.visible and current_scene.town_panel.selected==3,"board via map and keyboard")
	await snap("archer_offer" if not world.contracts.ready_count() else "archer_completed")
	await tap_key(KEY_ENTER)
	await press("pause")
	await ticks(5)

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	world = current_scene.world
	DirAccess.make_dir_recursive_absolute("res://captures")
	var prefix := "res://captures/journey_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
	var profile = current_scene.profile
	profile.setup(world,prefix)
	hero = world.player
	stats = hero.vitals
	fighter = hero.combat
	encounter = world.run
	encounter.rng.seed = 919
	fighter.rng.seed = 249
	hero.draft.rng.seed = 18
	isolate_combat()
	for action in action_names+["pause","interact","sprint","roll","zoom_view"]:
		Input.action_release(action)
		InputMap.action_erase_events(action)
	current_scene.play()
	await ticks(92)
	wear_starter()
	var contract := "--contract" in OS.get_cmdline_user_args()
	if contract:
		await archers()
		expect(world.contracts.progress.get(3)==0,"accepted archer contract")
		Input.action_press("move_right")
		await ticks(55)
		Input.action_release("move_right")
		await ticks(8)
		Input.action_press("move_up")
		await ticks(42)
		Input.action_release("move_up")
		await ticks(8)
	await snap("arrival")
	Input.action_press("move_up")
	await ticks(38)
	Input.action_release("move_up")
	await ticks(9)
	expect(world.arch.nearby and world.arena.safe,"north gate reachable")
	await snap("pass")
	await press("interact")
	await ticks(36)
	expect(encounter.stage==encounter.Stage.BREAK and hero.enabled,"expedition begins")
	await snap("necropolis")
	await press("ranged")
	await press("auto_aim")
	expect(fighter.auto and fighter.weapon.style==1,"auto bow")
	var peak := 0
	var last_wave := 0
	for i in 14400:
		if current_scene.choices.visible:
			if not saved.has("cards"):
				saved.cards = true
				await snap("cards")
			keyboard(KEY_1,true)
			await ticks(1)
			keyboard(KEY_1,false)
			await ticks(2)
			continue
		for key in ["swap_ranged","special","roll"]:
			Input.action_release(key)
		if encounter.stage==encounter.Stage.WON or encounter.stage==encounter.Stage.LOST:
			break
		if i%4==0:
			pilot()
			if video:
				observe()
		if encounter.wave!=last_wave:
			print("Wave ",encounter.wave," t=",roundi(encounter.elapsed)," HP ",stats.health," kills ",encounter.kills)
			last_wave = encounter.wave
		for enemy in encounter.field.units:
			visited[enemy.kind]=true
			if enemy.kind==5:
				peak = maxi(peak,enemy.phase)
		await ticks(1)
	move_to(Vector2.ZERO)
	print("Result ",encounter.stage," t=",encounter.elapsed," HP ",stats.health," kills ",encounter.kills," elites ",encounter.elites," boss ",encounter.attacks," peak ",encounter.high_water)
	expect(encounter.stage==encounter.Stage.WON,"victory by input only")
	expect(saved.has("cards") and hero.draft.level==1 and hero.draft.ranks.is_empty(),"orbs collected, selected, reset")
	expect(encounter.elites>=3 and visited.size()==6 and peak==2,"elites, all kinds and phases")
	expect(encounter.attacks.size()==4 and encounter.calls>0,"boss patterns")
	expect(encounter.births>encounter.pool.size(),"pooled reuse")
	var trophy: String = encounter.loot.trophy
	expect(trophy!="" and hero.bag.total(trophy)>0 and hero.bag.gold>=65,"boss reward")
	expect(encounter.loot.ground.is_empty() and hero.bag.unsecured.is_empty(),"secured winnings")
	await ticks(40)
	var win: Dictionary = profile.read_slot(prefix+str(profile.sequence%2)+".sav")
	expect(win.get("cleared",false) and win.bag.gold==hero.bag.gold,"boss victory autosaved before departure")
	await snap("result")
	await press("interact")
	await ticks(38)
	expect(world.arena.safe and encounter.stage==encounter.Stage.OFF and hero.enabled and world.arena.units.size()==4,"back at refuge")
	expect(not encounter.music.playing and encounter.hazards.is_empty(),"clean end")
	expect(hero.bag.total(trophy)>0 and hero.bag.gold>=65,"items returned")
	if contract:
		expect(world.contracts.ready_count()==1,"archer kills credited")
		var before: int = hero.bag.gold
		await archers()
		expect(world.contracts.ready_count()==0 and hero.bag.gold==before+world.contracts.GOLD[world.contracts.Job.ARCHERS],"collect reward")
	var bag: Dictionary = hero.bag.snapshot()
	var jobs: Dictionary = world.contracts.snapshot()
	var point := hero.position
	await ticks(130)
	expect(not profile.dirty and not profile.warning,"autosave complete")
	world.arena.sound.silence()
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	world = current_scene.world
	current_scene.profile.setup(world,prefix)
	expect(world.player.bag.snapshot()==bag and world.contracts.snapshot()==jobs,"reward and gear on restart")
	expect(world.cleared and world.player.position==point,"location and boss on restart")
	current_scene.profile.enabled = false
	for slot in 2:
		DirAccess.remove_absolute(prefix+str(slot)+".sav")
	world.arena.sound.silence()
	OS.delay_msec(130)
	print("Journey: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
