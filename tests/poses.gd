extends SceneTree

const Pose = preload("res://actors/poses.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene: Node = load("res://game/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.get_node("Intro").hide()
	scene.get_node("Interface").hide()
	scene.world.travel(false)
	scene.world.player.weapon_view.hide()
	var player: Node = scene.world.player
	scene.world.process_mode = Node.PROCESS_MODE_DISABLED
	player.enabled = false
	var sheet := Image.create_empty(512,38*64,false,Image.FORMAT_RGBA8)
	for motion in Pose.COUNTS.size():
		for i in Pose.COUNTS[motion]:
			for d in 8:
				var fraction: float = (i+0.25)/Pose.COUNTS[motion]
				player.view.motion = motion
				player.view.cycle = fraction
				player.view.update_pose(motion,d,0,0,fraction)
				var row: int = Pose.START[motion]+i
				assert(player.view.frame == row*8+d)
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				sheet.blit_rect(img,Rect2i(288,128,64,64),Vector2i(d,row)*64)
	DirAccess.make_dir_recursive_absolute("res://captures")
	assert(sheet.save_png("res://captures/poses.png")==OK)
	print("PASS 304 runtime poses")
	quit()
