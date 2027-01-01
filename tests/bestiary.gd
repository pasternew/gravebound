extends "res://tests/character.gd"

func run() -> void:
	for name in ["horde","grove","lords"]:
		var atlas := Image.new()
		expect(atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/"+name+".png"))==OK,name)
		var regional: bool = name=="lords"
		var size := Vector2i(128,112) if regional else Vector2i(96,96)
		var cols := 16 if regional else 24
		for i in (240 if regional else 288):
			var rect := Rect2i(Vector2i(i%cols,i/cols)*size,size)
			expect(atlas.get_region(rect).get_used_rect().has_area(),"%s frame %d"%[name,i])
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	isolate_combat()
	scene.play()
	await ticks(72)
	world.travel(false,true)
	var d: Node = world.run
	d.set_physics_process(false)
	hero.visible = false
	scene.get_node("Interface").hide()
	world.ravens.clear()
	world.flights.clear()
	world.get_node("Air").hide()
	var cast := []
	for row in 3:
		for i in (5 if row==2 else 6):
			d.forest = row==1
			d.zone = i if row==2 else -1
			var pos := Vector2(64+100*i,91+98*row) if row<2 else Vector2(73+122*i,306)
			var a: Node = d.spawn(5 if row==2 else i,d.START+pos-Vector2(320,180))
			cast.append(a)
	for state in [0,2,3]:
		for a in cast:
			a._enter([a.State.SEEK,a.State.SEEK,a.State.WIND,a.State.ATTACK][state],1)
			a.warning_layer.hide()
			a.age = 0.86 if state==2 else 0.02
			a._render()
			expect(a.sprite.frame%48/8==state,"pose")
		await ticks(3)
		await snap("bestiary_%d"%state)
	for a in cast:
		a.release()
	cast.clear()
	for row in 3:
		for i in 5:
			d.forest = row==1
			d.zone = i if row==2 else -1
			var a: Node = d.spawn(i,d.START+Vector2((i-2)*116,(row-1)*108+16),true,false,i)
			a._enter(a.State.SEEK)
			a._render()
			expect(a.sprite.visible and not a.aspect.visible and a.sprite.texture==a.Dynasty.MINI[row] and a.sprite.frame/48==i*2+i%2,"elite after reuse")
	await ticks(3)
	await snap("bestiary_elite")
	print("Bestiary ",checks," checks, ",failures," failures")
	quit(int(failures>0))
