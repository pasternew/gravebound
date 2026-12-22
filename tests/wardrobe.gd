extends "res://tests/character.gd"

const BOOK = preload("res://art/wardrobe.res")
const Forge = preload("res://items/tempering.gd")
const Profile = preload("res://progression/profile.gd")
const Hand = preload("res://combat/arsenal_grips.gd")
const DB = preload("res://items/catalog.gd")
var bag
var view: AnimatedSprite2D
var count := 0

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	bag = hero.bag
	view = hero.view
	isolate_combat()
	scene.play()
	await ticks(60)
	DirAccess.make_dir_recursive_absolute("res://captures")
	var empty: Dictionary = bag.snapshot()
	check_layers()
	var sets := Image.create_empty(8*64,9*64,false,Image.FORMAT_RGBA8)
	sets.fill(Color("27233b"))
	var line := 0
	for title in Forge.SETS:
		expect(bag.restore(empty),"reset inventory")
		var ids: Array[String] = []
		ids.resize(10)
		for id in Forge.SETS[title]:
			if not bag.cells.has(id):
				expect(bag.add(id),"add "+id)
			expect(bag.activate(bag.cells.find(id)),"dress "+id)
			ids[DB.ITEMS[id].slot] = id
		expect(ids==view.appearance and view.dressed,title)
		var kit: PackedInt32Array = BOOK.variants(ids)
		for pose in [0,21,32]:
			for d in 8:
				sets.blend_rect(BOOK.compose(kit,pose,d),Rect2i(0,0,64,64),Vector2i(d,line)*64)
			line += 1
		await ticks(3)
		await snap("warden_"+str(line/3))
		check_animation(kit)
	save_sheet(sets,"wardrobe_sets",2)
	expect(bag.restore(empty) and not view.dressed and view.originals.is_empty(),"undress")
	check_save()
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Wardrobe: ",count," clothing frames, ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func save_sheet(pic: Image, label: String, scale_factor: int) -> void:
	pic.resize(pic.get_width()*scale_factor,pic.get_height()*scale_factor,Image.INTERPOLATE_NEAREST)
	expect(pic.save_png("res://captures/"+label+".png")==OK,label)

func check_layers() -> void:
	expect(BOOK.layers.size()==704 and BOOK.weapons.size()==528,"all frames")
	expect(BOOK.primary.size()==704 and BOOK.secondary.size()==704,"grip count")
	var ids: Array[String] = []
	ids.resize(10)
	var blank: PackedInt32Array = BOOK.variants(ids)
	var base := PackedInt64Array()
	var columns := 0
	for variants in BOOK.PIECES:
		columns = maxi(columns,variants.size()*3)
	var samples := Image.create_empty(columns*64,10*64,false,Image.FORMAT_RGBA8)
	samples.fill(Color("27233b"))
	for index in 704:
		var pieces: PackedInt32Array = BOOK.layers[index]
		var slots := {}
		var offset := 0
		while offset<pieces.size():
			var slot := pieces[offset]
			var length: int = 4+(2*BOOK.PIECES[slot].size() if slot>=0 else 0)
			if pieces[offset+1]!=length:
				break
			slots[slot] = true
			offset += length
		expect(offset==pieces.size(),"layer alignment")
		expect(slots.size()==11,"ten slots and body")
		if index>=304 and index<656:
			expect(BOOK.primary[index]==Hand.HAND[index/8-38][index%8],"original grip "+str(index))
	for i in 1232:
		base.append(hash(image_at(blank,i).get_data()))
	for slot in 10:
		var unique := {}
		for variant in BOOK.PIECES[slot].size():
			var id: String = BOOK.PIECES[slot][variant]
			expect(DB.ITEMS[id].slot==slot,"slot "+id)
			ids[slot] = id
			var kit: PackedInt32Array = BOOK.variants(ids)
			var changes := PackedInt64Array()
			for i in 1232:
				var img := image_at(kit,i)
				var bounds := img.get_used_rect()
				expect(bounds.has_area() and bounds.position.x>0 and bounds.position.y>0 and bounds.end.x<img.get_width() and bounds.end.y<img.get_height(),"bounds "+id+" "+str(i))
				var value := hash(img.get_data())
				if value!=base[i]:
					changes.append(value)
				count += 1
			expect(changes.size()>0 and not unique.has(hash(changes)),"distinct "+id)
			unique[hash(changes)] = true
			for i in 3:
				samples.blend_rect(BOOK.compose(kit,0,[2,0,6][i]),Rect2i(0,0,64,64),Vector2i(variant*3+i,slot)*64)
			ids[slot] = ""
	save_sheet(samples,"wardrobe_parts",2)

func image_at(kit: PackedInt32Array, i: int) -> Image:
	return BOOK.compose(kit,i/8 if i<704 else (i-704)/8,i%8,i>=704)

func check_animation(kit: PackedInt32Array) -> void:
	for m in 4:
		for i in Pose.COUNTS[m]:
			for d in 8:
				view.motion = m
				view.cycle = (i+0.5)/Pose.COUNTS[m]
				view.update_pose(m,d,0,0,view.cycle)
				check_frame(kit,Pose.START[m]+i,d,false)
	for kind in [0,1]:
		expect(hero.combat.select_class(kind),"switch weapon")
		for row in 66:
			for d in 8:
				view.show_action(row,d)
				var armed: bool = kind==0 or row in range(44,50)
				var body_row: int = 38+(row if row<50 else 36+(row-50)%8)
				check_frame(kit,row if armed else body_row,d,armed)

func check_frame(kit: PackedInt32Array, row: int,d: int,armed: bool) -> void:
	var tex := view.sprite_frames.get_frame_texture(view.animation,view.frame)
	expect(tex is ImageTexture and view.frame%8==d,"dressed frame")
	if video:
		var actual := tex.get_image()
		expect(actual.get_data()==BOOK.compose(kit,row,d,armed).get_data(),"runtime pixels "+str(row))

func check_save() -> void:
	expect(not hero.change_look(0,"hood"),"empty slot")
	expect(bag.activate(bag.cells.find("hood")),"equip hood")
	expect(not hero.change_look(0,"helm") and not hero.change_look(0,"pack"),"invalid sources")
	expect(bag.add("helm"),"obtain helm")
	var before: Dictionary = bag.snapshot()
	var mana: float = stats.max_mana
	var path := "res://captures/style_"+str(Time.get_ticks_usec())+"_"
	var profile := Profile.new()
	profile.setup(world,path)
	expect(hero.change_look(0,"helm") and profile.dirty,"save trigger")
	expect(stats.max_mana==mana and bag.snapshot()==before,"no stat or inventory changes")
	expect(profile.save(),"save appearance")
	world.travel(false)
	expect(not hero.change_look(0,""),"cannot change outside haven")
	world.travel(true)
	expect(bag.salvage(bag.cells.find("helm")) and hero.outfit(0)=="hood","source gone")
	var loaded := Profile.new()
	loaded.setup(world,path)
	expect(loaded.sequence==1 and hero.outfit(0)=="helm" and view.appearance[0]=="helm","restore look")
	var data := loaded.read_slot(path+"1.sav")
	data.looks[0] = "pack"
	expect(loaded.restore(data) and hero.outfit(0)=="hood","bad slot ignored")
	hero.change_look(0,"helm")
	data.erase("looks")
	expect(loaded.restore(data) and hero.outfit(0)=="hood","legacy save")
	expect(DirAccess.remove_absolute(path+"1.sav")==OK,"cleanup")
