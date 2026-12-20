extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene := load("res://game/main.tscn") as PackedScene
	root.add_child(scene.instantiate())
	await process_frame
	await process_frame
	assert(root.get_visible_rect().size == Vector2(640,360))
	assert(root.canvas_item_default_texture_filter == Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		assert(frame.get_size() == Vector2i(640,360))
		DirAccess.make_dir_recursive_absolute("res://captures")
		assert(frame.save_png("res://captures/boot.png") == OK)
	print("PASS boot")
	quit()
