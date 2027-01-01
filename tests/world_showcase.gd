extends "res://tests/invocations.gd"

# Record the actual viewport at 30 fps from a 60 Hz simulation, including
# paused menus. Without --frames this remains an ordinary integration test.
const Threshold = preload("res://world/threshold.gd")
var frames := 0
var recording := false

func take(count: int) -> void:
	for i in count:
		await process_frame
		await process_frame
		if recording:
			await snap("world_%04d"%frames)
		frames += 1

func inspect_art() -> void:
	var glyphs := {}
	var runes := preload("res://ui/sigils.gd").RUNES
	for rune in runes:
		var rows: PackedStringArray = rune.split(" ")
		expect(rows.size()==9,"glyph height")
		var glyph := ""
		for line in rows:
			expect(line.length()==rows[0].length() and line.length() in [5,9],"glyph stride")
			glyph += line+line.left(4).reverse() if line.length()==5 else line
		glyphs[glyph] = true
	expect(glyphs.size()==preload("res://combat/spells.gd").BOOK.size(),"distinct spell silhouettes")
	var sheet := Image.new()
	expect(sheet.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/threshold.png"))==OK,"decode portals")
	for row in 6:
		var size := Vector2i(72,84) if row<3 else Vector2i(52,52)
		var top := row*84 if row<3 else 252+52*(row-3)
		var distinct := {}
		for index in 24:
			var cel := sheet.get_region(Rect2i(Vector2i(index*size.x,top),size))
			expect(cel.get_used_rect().has_area(),"empty waystone")
			distinct[hash(cel.get_data())] = true
		expect(distinct.size()>=16,"portal motion %d"%row)
	expect(Threshold.frame(1.25,true)==0 and Threshold.frame(2.0,false)==0,"F8 and loop")

func run() -> void:
	inspect_art()
	recording = video and "--frames" in OS.get_cmdline_user_args()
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
	scene.play()
	await ticks(90)
	wear_starter()
	field.effects.reduced = false
	var director: Node = world.run
	director.rng.seed = 2049
	await take(36)
	Input.action_press("move_up")
	await take(11)
	Input.action_release("move_up")
	await take(22)
	expect(world.flights[0]>=0,"raven took off when approached")
	expect(world.arch.nearby,"north gate in reach")
	Input.action_press("interact")
	await take(2)
	Input.action_release("interact")
	await take(26)
	expect(not field.safe and director.stage==director.Stage.BREAK,"cross threshold")
	director.delay = 5
	var loot: Node = director.loot
	loot.rng.seed = 512
	world.camera.zoom = Vector2(2,2)
	reset_at(director.START-Vector2(44,0))
	loot.place_chest()
	await ticks(20)
	await take(28)
	Input.action_press("interact")
	await take(2)
	Input.action_release("interact")
	await take(32)
	expect(loot.opened,"opened necropolis coffer")
	loot.scatter("hartmask",director.START+Vector2(74,11))
	loot.scatter("gold",director.START+Vector2(92,28),12)
	await take(21)
	Input.action_press("move_right")
	await take(32)
	Input.action_release("move_right")
	await take(18)
	expect(loot.ground.is_empty(),"pickup reached hero")
	await summons()
	await woodland()
	await menus()
	field.effects.reduced = true
	await ticks(3)
	expect(world.arch.reduced and world.landscape.reduced,"reduced world")
	print("World showcase ",frames," frames, ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func summons() -> void:
	await course()
	world.camera.zoom = Vector2(2,2)
	stats.invulnerable = 30
	var center := hero.position
	for i in 4:
		var sentry: Node = field.units[i]
		sentry.home = center+Vector2(87 if i%2 else -87,-20 if i<2 else 42)
		sentry.vitals.max_health = 1200
		sentry.restore()
	await ticks(18)
	for i in 4:
		var point := center+Vector2(32 if i%2 else -32,-20 if i<2 else 40)
		hero.spells.summon(point-Vector2(14,0),1,[18,29,48,59][i])
	await take(93)
	expect(hero.spells.allies.size()==4 and target.vitals.health<1200,"four allies fight")
	await course()
	stats.invulnerable = 20
	world.camera.zoom = Vector2(2,2)
	for i in 4:
		var sentry: Node = field.units[i]
		sentry.home = center+Vector2(84,-25+30*i)
		sentry.restore()
	await ticks(12)
	for i in 3:
		hero.spells.summon(center+Vector2(-80,-32+45*i),1,[20,35,49][i],4)
		await take(8)
	await take(92)
	expect(hero.spells.allies.is_empty() and hero.spells.departures.is_empty(),"last volley and dissolve")

func woodland() -> void:
	var director: Node = world.run
	world.camera.zoom = Vector2.ONE
	world.travel(false,true,true)
	director.delay = 6
	director.wave = 2
	director.trail.camp()
	reset_at(director.START-Vector2(42,0))
	await ticks(18)
	await take(35)
	Input.action_press("interact")
	await take(2)
	Input.action_release("interact")
	await take(38)
	expect(director.loot.opened,"opened forest coffer")
	Input.action_press("move_left")
	await take(27)
	Input.action_release("move_left")
	await take(18)
	expect(world.flights[0]>0 and world.flights[1]>0,"forest birds took off")
	hero.draft.rng.seed = 36
	hero.draft.gain(hero.draft.required())
	await take(42)
	expect(scene.choices.visible and paused,"draft open")
	scene.choices._shuffle()
	scene.choices.queue_redraw()
	await take(40)
	scene.choices._take(1)
	await ticks(3)
	expect(not paused and not scene.choices.visible,"resume")

func menus() -> void:
	world.travel(true)
	hero.gain_xp(500000)
	unlock(hero.tree.Trait.LICH)
	await ticks(75)
	world.run.delve.requested = 1
	world.travel(false,true,false,2)
	world.run.delve.depth = 2
	world.run.delve.rest()
	await ticks(4)
	await take(64)
	expect(world.run.delve.passage and world.landscape.zone==2,"glacial camp with hidden path")
	world.travel(true)
	await ticks(8)
	await press("growth")
	await take(48)
	expect(scene.growth.visible,"character page")
	for page in [1,2]:
		scene.growth._switch(page)
		await take(39)
	await press("skills")
	scene.skills._switch(4)
	scene.skills.selected = hero.tree.Trait.LICH
	scene.skills.queue_redraw()
	await take(64)
	expect(scene.skills.visible,"lich tree")
	scene.skills.hide()
	for id in ["ore","gold","bone","shard","soul"]:
		hero.bag.add(id,100)
	scene._workshop(0)
	var smith: Node = scene.pack.smith
	await take(29)
	smith.confirm()
	await take(44)
	expect(smith.visible and hero.bag.upgrades[smith.slot].plus==1,"forge feedback")
	scene.play()
