extends "res://tests/combat.gd"

const Art := preload("res://combat/summon_view.gd")

func check_atlas() -> void:
	var atlas := Image.new()
	expect(atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/summons.png"))==OK,"decode source atlas")
	var size := Vector2i(Art.CELL)
	expect(atlas.get_size()==size*Vector2i(40,Art.ROW.size()),"atlas dimensions")
	var distinct := {}
	for row in Art.ROW.values():
		for strip in 5:
			var seen := {}
			for i in 8:
				var cel := atlas.get_region(Rect2i(Vector2i(strip*8+i,row)*size,size))
				var rect := cel.get_used_rect()
				expect(rect.has_area() and Rect2i(Vector2i.ONE,size-Vector2i(2,2)).encloses(rect),"uncropped frame %d:%d:%d"%[row,strip,i])
				var key := hash(cel.get_data())
				seen[key] = true
				if strip==1 and i==0:
					distinct[key] = true
			expect(seen.size()>=5,"animated strip %d:%d"%[row,strip])
	expect(distinct.size()==7,"distinct summon silhouettes")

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
	scene.play()
	await ticks(90)
	await course()
	var spells: Node = hero.spells
	var center := hero.position
	hero.set_physics_process(false)
	for unit in field.units:
		unit.hide()
	field.units.clear()
	var positions: Array[Vector2] = []
	for index in 7:
		var id: int = Art.ROW.keys()[index]
		var pos := Vector2((index-1.5)*84,-48) if index<4 else Vector2((index-5)*94,62)
		positions.append(center+pos)
		spells.summon(center+pos-Vector2(14,0),1,id,0 if index<4 else 2)
	expect(spells.allies.size()==7,"seven invocations")
	spells.tick(0.12)
	await snap("summons_entry")
	spells.tick(0.42)
	for i in 4:
		var actor: Dictionary = spells.allies[i]
		expect(actor.walk and Art.frame(actor,false)/8==2,"pursuit animation")
		actor.pos = positions[i]
		actor.walk = false
		actor.left = i>1
	expect(live_bolts()==0,"idle totems do not fire")
	await snap("summons_lineup")
	for a in spells.allies:
		a.life = 0.01
	spells.tick(0.02)
	expect(spells.allies.is_empty() and spells.departures.size()==7,"expiry releases actors before the last frames")
	spells.tick(0.13)
	await snap("summons_fade")
	spells.tick(0.20)
	expect(spells.departures.is_empty(),"last visual clears even without any other tasks")
	await course()
	target.home = center+Vector2(70,0)
	target.restore()
	await ticks(2)
	for id in [20,35,49]:
		spells.summon(center-Vector2(14,0)+Vector2(-50,(id-35)*4),1,id,2)
	spells.tick(0.19)
	expect(live_bolts()==0,"entry cannot fire early")
	spells.tick(0.02)
	expect(live_bolts()==3,"one projectile per turret")
	for a in spells.allies:
		expect(Art.frame(a,false)==24 and a.shots==1,"flash on release")
	await snap("summons_fire")
	spells.tick(0.69)
	for a in spells.allies:
		expect(Art.frame(a,false)/8==2,"turrets charge only when aimed")
	await snap("summons_charge")
	spells.tick(0.12)
	spells.tick(0.02)
	expect(spells.allies.is_empty() and spells.departures.size()==3,"last shot has recovery")
	hero.set_physics_process(true)
	paused = true
	var saved := spells.departures.duplicate(true) as Array
	await ticks(5)
	expect(spells.departures==saved,"pause freezes departure")
	paused = false
	world.travel(true)
	expect(spells.departures.is_empty() and spells.allies.is_empty(),"travel cleanup")
	await course()
	hero.set_physics_process(false)
	field.effects.reduced = true
	target.restore()
	await ticks(2)
	spells.summon(target.position-Vector2(32,0),1,29)
	var ally: Dictionary = spells.allies[0]
	expect(Art.frame(ally,true)==8,"reduced mode skips entrance")
	var hp := float(target.vitals.health)
	spells.tick(0.21)
	expect(target.vitals.health<hp and Art.frame(ally,true)==24,"contact frame and melee damage together")
	ally.life = 0.01
	spells.tick(0.02)
	expect(spells.allies.is_empty() and spells.departures.is_empty(),"reduced mode skips fade")
	world.travel(true)
	field.sound.silence()
	OS.delay_msec(120)
	print("Summons: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
