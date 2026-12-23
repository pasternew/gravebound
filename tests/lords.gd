extends "res://tests/character.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	var director = world.run
	var names := {}
	var forms := {}
	var skills := {}
	for zone in 5:
		director.zone = zone
		for kind in 6:
			var mob = director.spawn(kind,director.START+Vector2(80,0),false,false,2)
			expect(not names.has(mob.epithet),"unique name")
			names[mob.epithet] = true
			mob.tick(1.1,director.bounds)
			if kind<5:
				mob.pattern = 1
				mob._prepare(Vector2.LEFT)
				expect(mob.move==mob.Move.SIGIL and not mob.attack_plan.is_empty(),"regional movement")
				skills[hash(mob.attack_plan)] = true
				mob._execute()
			else:
				director.boss = mob
				for phase in 3:
					if phase:
						mob.vitals.health = mob.vitals.max_health*(0.6 if phase==1 else 0.3)
						mob.tick(0.1,director.bounds)
						expect(mob.phase==phase,"phase transition")
						mob.tick(1.2,director.bounds)
					var variants := {}
					for i in 3:
						mob._prepare(Vector2.LEFT)
						var plan: Dictionary = mob.attack_plan
						variants[hash(plan)] = true
						forms[hash(plan)] = true
						mob._render()
						await ticks(2)
						mob._execute()
						expect(not plan.traps.is_empty() or not plan.rays.is_empty(),"attack")
						for extra in director.pool:
							if extra!=mob and extra.summoned:
								extra.release()
					expect(variants.size()==3,"three unique attacks")
			director.hazards.clear()
			world.arena.clear()
			mob.release()
	expect(forms.size()>=15,"regional attacks")
	expect(skills.size()==25,"distinct troop techniques")
	director.zone = -1
	var old = director.spawn(5,director.START)
	expect(old.sprite.visible and not old.aspect.visible and old.attack_plan.is_empty(),"recycled")
	old.release()
	world.arena.sound.silence()
	OS.delay_msec(140)
	print("Lords: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
