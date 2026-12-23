extends SceneTree

const Land = preload("res://world/landscape.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var land := Land.new()
	root.add_child(land)
	land.position = Vector2(-128,-96)
	var seen := {}
	for i in 5:
		land.setup(i)
		await process_frame
		await process_frame
		assert(land.visible and land.is_processing() and land.time>0)
		var bg := Land.backdrop(i)
		assert(bg.get_size()==Vector2(896,544))
		var sample := bg.get_image().get_pixel(235,272)
		assert(not seen.has(sample) and sample.a==1.0)
		seen[sample] = true
		land.reduced = true
		await process_frame
		await process_frame
		assert(land.time==0)
		land.reduced = false
		land.setup(-1)
		assert(not land.visible and not land.is_processing())
	print("Landscape: 25 checks passed")
	quit()
