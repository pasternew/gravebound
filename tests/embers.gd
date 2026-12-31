extends "res://tests/combat.gd"

const Art = preload("res://combat/embers.gd")
const Effects = preload("res://combat/effects.gd")
const Conditions = preload("res://combat/conditions.gd")

func check_atlas() -> void:
	var atlas := Image.new()
	expect(atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/embers.png"))==OK,"decode source atlas")
	expect(atlas.get_size()==Vector2i(640,40*Art.ROWS.size()),"effect atlas dimensions")
	for row in Art.ROWS.values():
		for bank in 2:
			var seen := {}
			for frame in 8:
				var cel := atlas.get_region(Rect2i((bank*8+frame)*40,row*40,40,40))
				var rect := cel.get_used_rect()
				expect(rect.has_area() and Rect2i(1,1,38,38).encloses(rect),"uncropped cel %d:%d:%d"%[row,bank,frame])
				seen[hash(cel.get_data())] = true
			expect(seen.size()>=5,"animated row %d bank %d"%[row,bank])
	for key in Conditions.COLORS:
		expect(Conditions.ICONS.has(key) and Conditions.ICONS[key].size()==5,key+" icon")

func run() -> void:
	check_atlas()
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	field = world.arena
	hero = world.player
	stats = hero.vitals
	fighter = hero.combat
	target = field.units[0]
	other = field.units[1]
	isolate_combat()
	physics_frame.connect(_physics_process_mouse)
	pin_mouse = true
	scene.play()
	await ticks(92)
	await course()
	var fx: Node = field.effects
	var start: Vector2 = hero.position
	var saved := target.home as Vector2
	var second := other.home as Vector2
	target.home = start+Vector2(92,0)
	other.home = start-Vector2(67,0)
	var recording := video and "--frames" in OS.get_cmdline_user_args()
	var serial := 0
	for id in [3,7,12,16,51,54,32]:
		await course()
		target.restore()
		other.restore()
		hero.vitals.invulnerable = 6
		hero.vitals.mana = hero.vitals.max_mana
		await ticks(2)
		expect(hero.spells.cast(id),"start spell %d"%id)
		for i in 5:
			if recording and i%2==0:
				await snap("magic_%03d"%serial)
				serial += 1
			await ticks(1)
		expect(target.vitals.health==target.vitals.max_health,"windup %d"%id)
		await ticks(2)
		if id==3:
			expect(target.vitals.health<target.vitals.max_health and other.vitals.health==other.vitals.max_health,"only forward target hit")
			var cones: Array = fx.items.filter(func(e): return e.type==Effects.FX.WAVE)
			expect(cones.size()==1 and cones[0].half==1.08 and cones[0].radius==126,"cone matches damage sector")
			expect(fx.ground.waves.size()==1 and fx.ground.z_index<0 and not fx.ground.z_as_relative,"wave under actors")
			expect(fx.labels.size()==1 and fx.labels[0].p.y<target.position.y-66,"label above status row")
		for i in 42:
			if recording and i%2==0:
				await snap("magic_%03d"%serial)
				serial += 1
			if i==5 or i==17:
				await snap("embers_%02d_%02d"%[id,i])
			await ticks(1)
	await course()
	hero.hurtbox.conditions.apply("shield",4,35)
	hero.hurtbox.conditions.apply("silence",2)
	hero.hurtbox.conditions.apply("poison",3)
	hero.hurtbox.conditions.apply("poison",3)
	for key in ["burn","freeze","poison","weak","bleed"]:
		target.box.conditions.apply(key,1.2)
	await ticks(8)
	await snap("embers_status")
	hero.gain_xp(hero.career.required(hero.level))
	await ticks(17)
	await snap("embers_level")
	fx.clear()
	for i in 70:
		fx.contact(start,&"fire",Vector2.RIGHT,true)
		fx.number(start,str(i),Color.WHITE)
	fx.number(start,"98!",Color.GOLD,true)
	expect(fx.impacts==Effects.IMPACT_LIMIT and fx.labels.size()==Effects.TEXT_LIMIT,"bounded crowd effects")
	expect(fx.labels.back().text=="98!" and fx.labels[0].p!=fx.labels[1].p,"critical priority and stacking")
	fx.advance(1)
	expect(fx.items.is_empty() and not fx.impacts and not fx.labels,"release work budget")
	fx.reduced = true
	fx.contact(start,&"ice",Vector2.UP,false)
	fx.burst(start,Color.RED,8)
	fx.rise(start,Color.WHITE,true)
	expect(fx.items.is_empty(),"reduced motion skips decorations")
	hero.spells.burst(3,start,Vector2.RIGHT,126,1.08)
	expect(fx.items.any(func(e): return e.type==Effects.FX.WAVE and e.half==1.08),"reduced motion keeps sector")
	await snap("embers_quiet")
	target.home = saved
	other.home = second
	world.travel(true)
	expect(fx.items.is_empty() and fx.labels.is_empty() and fx.ground.waves.is_empty(),"travel clears visual state")
	field.sound.silence()
	OS.delay_msec(120)
	print("Embers: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
