extends SceneTree

var last := 0
var times := PackedFloat64Array()

func trace() -> void:
	var now := Time.get_ticks_usec()
	if last:
		times.append((now-last)/1000.0)
	last = now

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
	var count: int = 500 if "--horde" in OS.get_cmdline_user_args() else run_state.LIMIT
	for i in count:
		if i>=run_state.pool.size():
			var enemy := preload("res://run/enemy.gd").new()
			court.get_node("Actors").add_child(enemy)
			enemy.setup(run_state,i)
			run_state.pool.append(enemy)
		var point: Vector2 = run_state.bounds.position+Vector2(20+i%25*27,12+i/25*16) if count==500 else run_state._spawn_point()
		run_state.pool[i].activate(i%5,point,i%9==0,false)
	# Real wall time including presentation. VSync stays off in this benchmark.
	await create_timer(2.0).timeout
	if court.arena.units.size()!=count:
		printerr("Incomplete pool")
		quit(1)
		return
	var samples := PackedFloat64Array()
	physics_frame.connect(trace)
	var start := Time.get_ticks_usec()
	var prev := start
	while prev-start<5000000:
		await process_frame
		var now := Time.get_ticks_usec()
		samples.append((now-prev)/1000.0)
		prev = now
	samples.sort()
	times.sort()
	print("Physics intervals ",times.size()," median ",times[times.size()/2]," p95 ",times[int(times.size()*0.95)]," physics ms ",Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0," process ms ",Performance.get_monitor(Performance.TIME_PROCESS)*1000.0)
	print("BENCH ",DisplayServer.window_get_size()," actors=",court.arena.units.size()," frames=",samples.size()," fps=",snappedf(samples.size()*1000000.0/(prev-start),0.1)," p95_ms=",samples[int(samples.size()*0.95)]," max_ms=",samples[-1])
	court.travel(true)
	court.arena.sound.silence()
	OS.delay_msec(150)
	quit()
