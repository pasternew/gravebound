extends "res://tests/character.gd"

# Cardinal walking routes through the square, the market and around the vault.
const ROUTES := [
	[[174,180]],[[466,180]],[[320,350],[235,350],[235,388],[166,388]],
	[[320,350],[405,350],[405,388],[474,388]],[[320,249],[532,249]],
	[[320,350],[405,350],[405,427],[318,427]],[[320,254],[223,254]]
]
func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	isolate_combat()
	scene.play()
	await ticks(65)
	for i in ROUTES.size():
		world.travel(true)
		await ticks(5)
		for point in ROUTES[i]:
			var goal := Vector2(1024+point[0],point[1])
			var delta := goal-hero.position
			var axis := delta.abs().max_axis_index()
			var sign_axis := signf(delta[axis])
			var key := ("move_left" if sign_axis<0 else "move_right") if axis==0 else ("move_up" if sign_axis<0 else "move_down")
			Input.action_press(key)
			for j in 145:
				if (goal[axis]-hero.position[axis])*sign_axis<4.5:
					break
				await ticks(1)
			Input.action_release(key)
			await ticks(8)
			expect(hero.position.distance_to(goal)<6,"street %d target %s feet %s"%[i,goal,hero.position])
		expect(world.village.nearby==i,"walked to %d"%i)
		await press("interact")
		await ticks(2)
		expect(scene.town_panel.visible and scene.town_panel.station==i,"talk %d"%i)
		if paused:
			await press("pause")
			await ticks(4)
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Streets: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
