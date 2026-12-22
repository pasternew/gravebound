extends "res://tests/combat.gd"

func tap(key: Key) -> void:
	keyboard(key,true)
	await ticks(2)
	keyboard(key,false)
	await ticks(2)

func unlock(id: int) -> void:
	if hero.tree.learned.has(id):
		return
	for parent in hero.tree.needs(id):
		unlock(parent)
	expect(hero.tree.learn(id),"unlock prerequisite "+str(id))

func traits() -> void:
	world.travel(true)
	hero.enabled = true
	hero.gain_xp(10000000)
	for id in hero.tree.TRIGGERS:
		unlock(id)
	var tree = hero.tree
	expect(tree.spent()<=tree.budget(),"hybrid build")
	scene.skills.open()
	scene.skills._switch(4)
	scene.skills.selected = tree.Trait.LICH
	await snap("lich")
	scene.skills.hide()
	fighter.select_class(0)
	hero.career.practice[0] = hero.career.threshold(100)
	world.travel(false,true)
	var run_model: Node = world.run
	run_model.delay = 500
	await ticks(3)
	var full: float = stats.mana
	var price: int = hero.spells.mana(0)
	expect(hero.spells.cast(0) and stats.mana==full-price+4,"embers")
	await ticks(24)
	for i in 3:
		var foe: Node = run_model.spawn(0,hero.position+Vector2.RIGHT*180)
		foe.tick(1.0,run_model.bounds)
		foe.box.receive(Strike.new(hero,Vector2.RIGHT,200,0))
	expect(hero.spells.allies.size()==1,"third kill summon")
	await press("roll")
	await ticks(22)
	expect(hero.hurtbox.conditions.has("haste"),"ghost roll")
	await ticks(22)
	await press("ranged")
	expect(fighter._strike(Vector2.RIGHT).targets==2,"extra piercing")
	await press("blade")
	for i in 4:
		await press("strike")
		await until_active()
		if i==2:
			expect(hero.hurtbox.conditions.has("fury"),"steel")
		if i==3:
			expect(fighter.master_move and fighter.combo==4 and not fighter.forms.waves.is_empty(),"master echo")
		await ticks(22)
	Input.action_press("guard")
	await ticks(4)
	hero.hurtbox.receive(Strike.new(target,-fighter.direction,20,0))
	Input.action_release("guard")
	expect(hero.hurtbox.conditions.barrier>=18 and fighter.riposte_left>0,"bastion parry")
	await press("strike")
	await until_active()
	expect(fighter.master_move and fighter.counter,"master counter")
	await ticks(25)
	await press("roll")
	await ticks(21)
	await press("strike")
	await until_active()
	expect(fighter.master_move and fighter.rush,"master dash")
	world.travel(true)

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	field = world.arena
	hero = world.player
	stats = hero.vitals
	fighter = hero.combat
	target = field.units[0]
	isolate_combat()
	physics_frame.connect(_physics_process_mouse)
	pin_mouse = true
	scene.play()
	await ticks(65)
	wear_starter()
	var spells = hero.spells
	expect(not spells.cast(0),"sanctuary")
	hero.gain_xp(2350)
	hero.bag.add("gold",500)
	await snap("sanctuary")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(531,28)
	click.pressed = true
	root.push_input(click,true)
	await ticks(2)
	click.pressed = false
	root.push_input(click,true)
	await ticks(2)
	expect(scene.growth.visible and paused,"hero menu")
	await tap(KEY_ENTER)
	expect(hero.career.attributes[0]==1,"allocate from menu")
	expect(is_equal_approx(hero.career.weapon_power(fighter.weapon),fighter.weapon.damage*1.02),"strength in damage preview")
	await snap("growth")
	await tap(KEY_2)
	await tap(KEY_RIGHT)
	await tap(KEY_SPACE)
	expect(fighter.weapon.kind==1,"rearm from menu")
	await snap("arms")
	await tap(KEY_3)
	await tap(KEY_RIGHT)
	await tap(KEY_Q)
	await tap(KEY_ENTER)
	expect(hero.career.loadout[0]==6 and hero.career.ranks[6]==2,"bind and study")
	await snap("spells")
	await tap(KEY_K)
	await tap(KEY_SPACE)
	await tap(KEY_DOWN)
	await tap(KEY_SPACE)
	expect(hero.tree.learned==[0,6] and hero.bonus("haste")>=2,"tree menus")
	await snap("skills")
	await tap(KEY_R)
	await tap(KEY_R)
	expect(hero.tree.learned.is_empty(),"tree respec")
	await tap(KEY_K)
	expect(not paused,"resume")
	await tap(KEY_P)
	expect(paused and scene.growth.visible,"hotkey")
	await tap(KEY_P)
	world.travel(false)
	field.effects.reduced = true
	stats.mana = 1
	expect(not spells.cast(0) and spells.cooldowns[0]==0,"no mana")
	stats.mana = stats.max_mana
	hero.hurtbox.conditions.apply("silence",1)
	expect(not spells.cast(0),"silenced")
	hero.hurtbox.conditions.clear()
	await press("spell_0")
	expect(spells.cooldowns[6]>0 and not spells.cast(6),"cast hotkey")
	target.vitals.max_health = 1000
	for id in 60:
		world.travel(true)
		world.travel(false)
		stats.invulnerable = 5
		var mode: String = spells.BOOK[id][1]
		var distance: int = spells.BOOK[id][5] if mode=="dash" else (80 if mode=="orbit" else 40)
		target.home = hero.position+Vector2.RIGHT*distance
		target.restore()
		await ticks(3)
		aim_at = hero.get_canvas_transform()*(target.position-Vector2(0,16))
		await ticks(2)
		expect(spells.cast(id) and spells.cooldowns[id]>0 and stats.mana<stats.max_mana,"cast %d"%id)
		expect(not spells.cast(id),"repeat %d"%id)
		await ticks(6)
		expect(target.vitals.health==1000 and not spells.tasks.is_empty(),"anticipation %d"%id)
		await ticks(1)
		expect(hero.view.frame/8==28 and (spells.tasks.is_empty() or spells.tasks[0].mode!="cast"),"cast pose %d"%id)
		if mode in ["call","turret"]:
			expect(spells.allies.size()>0,"allies %d"%id)
		if mode=="guard":
			expect(hero.hurtbox.conditions.barrier>0,"shield %d"%id)
		if mode=="ward":
			expect(hero.hurtbox.conditions.has(spells.BOOK[id][6]),"ward %d"%id)
		await ticks(55)
		expect(target.vitals.health<1000,"damage %d"%id)
		expect(spells.cast_pose==0,"recovery %d"%id)
		if id in [16,18,30]:
			await snap("cast"+str(id))
	world.travel(true)
	world.travel(false,true)
	var director = world.run
	director.delay = 500
	var perm: int = hero.xp
	hero.draft.gain(40)
	await ticks(4)
	expect(paused and scene.choices.visible and hero.draft.pending==2,"multiple levels")
	var frozen: float = director.elapsed
	await ticks(12)
	expect(director.elapsed==frozen,"paused run")
	await snap("draft")
	await tap(KEY_B)
	await tap(KEY_1)
	await tap(KEY_R)
	expect(hero.draft.bans==2 and hero.draft.rerolls==1 and hero.draft.pending==2,"ban + reroll")
	await tap(KEY_2)
	await tap(KEY_3)
	expect(hero.draft.pending==0 and not paused and hero.xp==perm,"independent XP")
	hero.draft.ranks = {0:2,1:1}
	hero.recalculate()
	expect(spells.cast(0) and spells.tasks.size()==2,"evolved school echo")
	stats.invulnerable = 0
	stats.hurt(9999)
	await ticks(3)
	expect(director.stage==director.Stage.LOST and hero.xp==perm and hero.draft.level==1 and spells.tasks.is_empty(),"death cleanup")
	world.travel(true)
	world.travel(false,true)
	expect(hero.draft.ranks.is_empty() and hero.draft.xp==0 and hero.draft.rerolls==2 and hero.career.ranks[6]==2,"fresh run")
	await traits()
	field.sound.silence()
	OS.delay_msec(120)
	print("Invocations: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
