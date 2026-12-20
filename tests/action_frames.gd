extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene: Node = load("res://game/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.get_node("Intro").hide()
	scene.get_node("Interface").hide()
	scene.world.travel(false)
	var hero: Node = scene.world.player
	scene.world.process_mode = Node.PROCESS_MODE_DISABLED
	hero.weapon_view.hide()
	var sheet := Image.create_empty(8*96,12*96,false,Image.FORMAT_RGBA8)
	for row in 66:
		for d in 8:
			hero.view.show_action(row,d)
			assert(hero.view.frame==row*8+d)
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			sheet.blit_rect(img,Rect2i(272,112,96,96),Vector2i(d,row%12)*96)
		if row%12==11 or row==65:
			assert(sheet.save_png("res://captures/action_%d.png"%floori(row/12.0))==OK)
			sheet.fill(Color.TRANSPARENT)
	print("PASS 528 runtime combat frames")
	quit()
