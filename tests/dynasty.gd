extends "res://tests/character.gd"

const Book = preload("res://run/dynasty.gd")
var director: Node
var images := {}
var shapes := {}

func original(file: String) -> Image:
	if not images.has(file):
		var img := Image.new()
		expect(img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://art/"+file+".png"))==OK,file)
		images[file] = img
	return images[file]

func sample(a: Node, sheet: Image, index: int, major: bool) -> void:
	var tex: Texture2D = a.sprite.texture
	var cols := 24
	var size := Vector2i(96,96)
	var row: int = a.sprite.frame/48
	if a.aspect.visible:
		tex = a.aspect.SHEET
		cols = 16
		size = Vector2i(128,112)
		row = a.zone
	elif a.successor>=0:
		size = Vector2i(128,112)
	var image := original(tex.resource_path.get_file().get_basename())
	for bank in 6:
		var variants := {}
		for frame in 8:
			var cell := row*48+bank*8+frame
			var rect := Rect2i(Vector2i(cell%cols,cell/cols)*size,size)
			var cel := image.get_region(rect)
			expect(cel.get_used_rect().has_area(),"missing frame %d"%cell)
			var key := hash(cel.get_data())
			variants[key] = true
			if bank==0 and frame==1:
				expect(not shapes.has(key),"duplicate model")
				shapes[key] = true
			if (bank==0 and frame==1) or (bank==3 and frame==0):
				var step := Vector2i(132,116) if major else Vector2i(104,92)
				var origin := Vector2i(index%5,index/5)*step
				origin.x += (step.x-size.x)/2
				origin.y += step.y-(96 if size.x==128 else 80)-12
				if bank==3:
					origin.x += step.x*5
				sheet.blend_rect(cel,Rect2i(Vector2i.ZERO,size),origin)
		expect(variants.size()>=2,"static animation %s bank %d"%[a.epithet,bank])

func save_sheet(sheet: Image, name: String) -> void:
	DirAccess.make_dir_recursive_absolute("res://captures")
	for i in 2:
		var half := sheet.get_region(Rect2i(i*sheet.get_width()/2,0,sheet.get_width()/2,sheet.get_height()))
		half.resize(half.get_width()*2,half.get_height()*2,Image.INTERPOLATE_NEAREST)
		expect(half.save_png("res://captures/"+name+["","_attack"][i]+".png")==OK,name)

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	isolate_combat()
	scene.play()
	await ticks(70)
	world.travel(false,true)
	director = world.run
	director.set_physics_process(false)
	hero.visible = false
	scene.get_node("Interface").hide()
	world.get_node("Air").hide()
	var minor := Image.create_empty(1040,552,false,Image.FORMAT_RGBA8)
	var major := Image.create_empty(1320,464,false,Image.FORMAT_RGBA8)
	minor.fill(Color("252338"))
	major.fill(Color("222338"))
	for i in 30:
		director.forest = i in range(10,20)
		director.zone = (i-20)/2 if i>=20 else -1
		var a: Node = director.spawn(i/2%5,director.START+Vector2((i%5-2)*113,(i%10/5)*134-40),true,false,i%2)
		a._enter(a.State.SEEK)
		a._render()
		expect(a.champion==i and a.sprite.visible and not a.aspect.visible,"champion %d"%i)
		sample(a,minor,i,false)
		if i%10==9:
			await ticks(3)
			await snap("champions_%d"%(i/10))
			for actor in director.pool:
				if actor.visible:
					actor.release()
	var kills: Dictionary = world.chronicle.data.beasts
	for route in 7:
		director.zone = route-2 if route>=2 else -1
		director.forest = route==1
		for turn in (2 if route==6 else 3):
			var a: Node = director.spawn(5,director.START)
			a._enter(a.State.SEEK)
			a._render()
			var form := -1 if turn==0 else route*2+turn-1
			expect(a.successor==form,"rotation %d"%route)
			sample(a,major,route if turn==0 else 7+form,true)
			if turn==1:
				director.boss = a
				director.stage = director.Stage.BOSS
				scene.get_node("Interface").show()
				director.hud.queue_redraw()
				a._enter(a.State.ATTACK,0.28)
				a._render()
				expect(a.sprite.frame==form*48+24 and a.epithet==Book.TITLES[form],"first attack frame")
				await ticks(2)
				await snap("successor_%d"%route)
				director.boss = null
				director.stage = director.Stage.BREAK
			world.chronicle.killed(a)
			a.release()
		expect(Book.successor(route,kills)==-1,"rotation wraps")
	expect(shapes.size()==50 and world.chronicle.valid(world.chronicle.data),"complete bestiary")
	director.zone = -1
	var ordinary: Node = director.spawn(0,director.START)
	expect(ordinary.champion<0 and ordinary.successor<0 and ordinary.sprite.vframes==12 and ordinary.sprite.offset.y== -32,"reused ordinary")
	save_sheet(minor,"mini_bosses")
	save_sheet(major,"main_bosses")
	print("Dynasty ",checks," checks, ",failures," failures")
	quit(int(failures>0))
