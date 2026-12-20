extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	var court: Node = current_scene.world
	for action in InputMap.get_actions():
		if not action.begins_with("ui_"):
			Input.action_release(action)
			InputMap.action_erase_events(action)
	current_scene.play()
	while paused:
		await process_frame
	var run_state: Node = court.run
	court.travel(false,true)
	run_state.delay = 500
	run_state.rng.seed = 35
	court.player.vitals.invulnerable = 100
	for i in run_state.LIMIT:
		run_state.spawn(i%5,run_state._spawn_point(),i%9==0)
	# Real wall time including presentation. VSync stays off in this benchmark.
	await create_timer(2.0).timeout
	var samples := PackedFloat64Array()
	var start := Time.get_ticks_usec()
	var prev := start
	while prev-start<5000000:
		await process_frame
		var now := Time.get_ticks_usec()
		samples.append((now-prev)/1000.0)
		prev = now
	samples.sort()
	print("BENCH ",DisplayServer.window_get_size()," actors=",court.arena.units.size()," frames=",samples.size()," fps=",snappedf(samples.size()*1000000.0/(prev-start),0.1)," p95_ms=",samples[int(samples.size()*0.95)]," max_ms=",samples[-1])
	court.travel(true)
	court.arena.sound.silence()
	OS.delay_msec(150)
	quit()
