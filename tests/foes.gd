extends "res://tests/character.gd"

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	var run_world = world.run
	var seen := {}
	for forest in [false,true]:
		run_world.forest = forest
		for elite in [false,true]:
			for kind in 5:
				for crest in (5 if elite else 10):
					var mob = run_world.spawn(kind,hero.position+Vector2(70,0),elite,false,crest)
					expect(not seen.has(mob.epithet),"unique "+mob.epithet)
					seen[mob.epithet] = true
					var moves := {}
					for i in 3:
						mob._prepare(Vector2.LEFT)
						moves[mob.move] = true
						if mob.move in [mob.Move.SIGIL,mob.Move.FAN]:
							mob._execute()
							if mob.move==mob.Move.SIGIL:
								expect(run_world.hazards[0].status==mob.Broods.STATUS[int(forest)][crest],"regional rune")
							run_world.hazards.clear()
							world.arena.clear()
					expect(moves.size()==(3 if elite else 2),"pattern")
					if elite:
						mob.vitals.health = mob.vitals.max_health*0.49
						mob.tick(0.01,run_world.bounds)
						expect(mob.phase==1 and mob._next_move()==mob.Move.FAN,"second phase")
					mob.release()
	expect(seen.size()==150,"regional count")
	var reused = run_world.spawn(0,hero.position,false,true)
	expect(reused.crest==-1 and not reused.epithet and reused.phase==0 and not reused.box.conditions.boss,"pool reset")
	reused.release()
	world.arena.sound.silence()
	await ticks(3)
	OS.delay_msec(160)
	print("Broods: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
