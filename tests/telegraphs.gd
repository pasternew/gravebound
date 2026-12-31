extends "res://tests/character.gd"

const Enemy = preload("res://run/enemy.gd")
var director: Node

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	director = world.run
	isolate_combat()
	scene.play()
	await ticks(92)
	world.travel(false,true)
	director.delay = 500
	director.hud.hide()
	await ticks(3)
	# Step attacks explicitly so screenshots sample the same subframes with or
	# without a display, and never advance a timer during a capture.
	director.set_physics_process(false)
	var start: Vector2 = hero.position
	for kind in 5:
		var foe: Enemy = director.spawn(kind,start+Vector2(30+kind*34,12))
		foe.tick(0.6,director.bounds)
		foe._prepare(foe.position.direction_to(start))
		foe.tick(foe.duration*0.72,director.bounds)
		expect(foe.warning_layer.visible and foe.warning_layer.z_index<0,"floor warning")
		await snap("telegraph_"+str(kind))
		if foe.move==Enemy.Move.CHARGE:
			var full := Enemy.CHARGE_SPEED*Enemy.CHARGE_TIME
			expect(is_equal_approx(foe.charge_path()[-1].length(),full),"full charge range")
			foe.box.conditions.apply("slow",2)
			expect(is_equal_approx(foe.charge_path()[-1].length(),full*0.58),"slow shortens charge")
			foe.box.conditions.clear()
			foe.position.x = director.bounds.end.x-foe.radius-9
			foe.aim = Vector2(1,1).normalized()
			var path := foe.charge_path()
			expect(path.size()==3 and is_equal_approx(path[1].x,9) and is_equal_approx(path[2].x,9),"slide along wall")
		foe.stun(0.4)
		expect(not foe.warning_layer.visible,"cancelled attack")
		foe.release()
	for crest in 10:
		var caster: Enemy = director.spawn(4,start+Vector2(123,-24),false,false,crest)
		caster.pattern = 1
		caster._prepare(caster.position.direction_to(start))
		var shape := Enemy.Broods.footprints(caster)
		reset_at(start+Vector2(-65,50))
		caster._execute()
		expect(not caster.warning_layer.visible and director.hazards.size()==shape.offsets.size(),"release")
		for i in director.hazards.size():
			var hazard: Dictionary = director.hazards[i]
			expect(hazard.point==start+shape.offsets[i] and hazard.radius==shape.radius,"locked footprint")
			expect(is_equal_approx(hazard.life,0.62+i*(0.46 if crest==9 else 0.13)),"rune fuse")
		director.hazards.clear()
		caster.release()
		reset_at(start)
	var boss: Enemy = director.spawn(5,start+Vector2(-136,-12))
	boss.tick(1.1,director.bounds)
	boss.phase = 2
	boss.pattern = 2
	boss._prepare(Vector2.RIGHT)
	expect(boss.move==Enemy.Move.GRAVES,"phase three graves")
	boss.tick(boss.duration*0.8,director.bounds)
	await snap("telegraph_graves")
	boss._execute()
	boss._render()
	expect(director.hazards.size()==7,"graves on release")
	director._tick_hazards(0.52)
	await snap("telegraph_armed")
	world.arena.effects.reduced = true
	director.queue_redraw()
	await snap("telegraph_reduced")
	world.arena.effects.reduced = false
	director.hazards.clear()
	director.shock(boss,boss.position,boss.phase)
	director._tick_hazards(0.88)
	await snap("telegraph_shock")
	boss._prepare(Vector2.RIGHT)
	boss.release()
	expect(not boss.warning_layer.visible,"no stale warning in pool")
	world.travel(true)
	while hero.level<world.Regions.LEVEL[3]:
		hero.gain_xp(hero.career.required(hero.level))
	world.travel(false,true,false,3)
	expect(director.zone==3,"enter foundry")
	director.stage = director.Stage.WAVE
	director.hud.hide()
	var vents = director.frontier
	vents.wave_start()
	vents.tick(2.4)
	await ticks(3)
	await snap("telegraph_vents")
	var hp: float = hero.vitals.health
	vents.tick(0.88)
	expect(hero.vitals.health==hp-15,"lava only hits on release")
	await snap("telegraph_lava")
	world.travel(true)
	world.arena.sound.silence()
	OS.delay_msec(140)
	print("Telegraphs: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
