extends "res://tests/character.gd"

const Enemy = preload("res://run/enemy.gd")
const K = Enemy.Kind
const Mv = Enemy.Move
var run_state
var arena
var center: Vector2

func bolts() -> int:
	var n := 0
	for bolt in arena.pool:
		if bolt.visible:
			n += 1
	return n

func cast(enemy: Node, move: int) -> void:
	enemy._prepare(enemy.position.direction_to(hero.position))
	enemy.move = move
	enemy._execute()

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	arena = world.arena
	run_state = world.run
	isolate_combat()
	scene.play()
	await ticks(70)
	world.travel(false,true,true)
	run_state.set_physics_process(false)
	run_state.wave = 4
	run_state.stage = run_state.Stage.BOSS
	run_state.hud.hide()
	center = hero.position
	var enemies := []
	for i in 6:
		var mob = run_state.spawn(i,center+Vector2(-204+i*76,-69),i==K.WARDEN)
		mob.tick(1.1,run_state.bounds)
		var expected := Enemy.Dynasty.MINI[1] if i==K.WARDEN else Enemy.GROVE
		expect(mob.sprite.texture==expected and mob.forest and mob.state==Enemy.State.SEEK,"forest skin "+str(i))
		enemies.append(mob)
		for state in [Enemy.State.RISE,Enemy.State.WIND,Enemy.State.ATTACK,Enemy.State.FALL,Enemy.State.SEEK]:
			mob._enter(state,1)
			for n in 8:
				mob.age = n/7.0
				mob._render()
				expect(mob.sprite.frame/48==(4 if i==K.WARDEN else i),"frame belongs to correct actor")
	var king = enemies[K.KING]
	run_state.boss = king
	await ticks(2)
	await snap("grove_lineup")
	enemies[K.BONE].position = center+Vector2.LEFT*22
	cast(enemies[K.BONE],Mv.CUT)
	expect(hero.hurtbox.conditions.has("poison"),"spore poison")
	hero.hurtbox.conditions.clear()
	cast(enemies[K.HOUND],Mv.CHARGE)
	expect(run_state.hazards.size()==3 and run_state.hazards[0].status==&"bleed","thorn trail")
	run_state.hazards.clear()
	cast(enemies[K.WARDEN],Mv.SMASH)
	expect(run_state.hazards.size()==5 and enemies[K.WARDEN].box.conditions.barrier>0,"root guardian shield")
	run_state.hazards.clear()
	cast(enemies[K.ARCHER],Mv.SHOT)
	expect(bolts()==3,"wasp spread")
	arena.clear()
	king.vitals.health -= 25
	var hp: float = king.vitals.health
	cast(enemies[K.HEXER],Mv.HEX)
	expect(king.vitals.health==hp+8 and run_state.hazards[0].status==&"poison","lily heals and poisons")
	run_state.hazards.clear()
	for i in 5:
		enemies[i].release()
	for phase in 3:
		if phase:
			king._enter(Enemy.State.SEEK)
			king.vitals.health = king.vitals.max_health*(0.6 if phase==1 else 0.3)
			king.tick(0.01,run_state.bounds)
			expect(king.phase==phase and king.state==Enemy.State.SHIFT,"phase")
		var seen := {}
		for n in Enemy.WOODLAND[phase].size():
			king._prepare(king.position.direction_to(hero.position))
			seen[king.move] = true
			king.age = king.duration*0.8
			king._render()
			if phase==0:
				king.queue_redraw()
				await ticks(2)
				await snap("grove_move_"+str(king.move))
			king._execute()
			match king.move:
				Mv.ROOTS: expect(run_state.hazards.size()==5+phase,"roots")
				Mv.BLOOM: expect(run_state.hazards.size()==7 and run_state.hazards[-1].radius==50,"bloom")
				Mv.THORNS: expect(bolts()==10+phase*2,"thorns")
				Mv.CALL:
					expect(run_state.calls==phase+1,"summon")
					for actor in run_state.pool:
						if actor!=king:
							actor.release()
			run_state.hazards.clear()
			arena.clear()
		expect(seen.size()==4,"all attacks")
	world.travel(true)
	world.travel(false,true)
	var bone = run_state.spawn(0,center)
	expect(not bone.forest and bone.sprite.texture==Enemy.SHEET and bone.vitals.health==34,"recycle into cemetery")
	world.travel(true)
	arena.sound.silence()
	OS.delay_msec(100)
	print("Grove: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
