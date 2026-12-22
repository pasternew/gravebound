extends "res://tests/combat.gd"

const CELL := Vector2i(126,108)
var page: Image

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	field = world.arena
	hero = world.player
	stats = hero.vitals
	fighter = hero.combat
	isolate_combat()
	for action in ["heavy","move_left","move_right","move_up","move_down","sprint","pause","interact","zoom_view","roll"]:
		InputMap.action_erase_events(action)
	physics_frame.connect(_physics_process_mouse)
	pin_mouse = true
	scene.play()
	await ticks(60)
	for id in ["hood","vest","cloak","mail","pants","shoes","gloves","veil","quiver","ring"]:
		if not hero.bag.cells.has(id):
			expect(hero.bag.add(id),"add "+id)
		expect(hero.bag.activate(hero.bag.cells.find(id)),"wear "+id)
	DirAccess.make_dir_recursive_absolute("res://captures")
	for kind in 30:
		for d in 8:
			world.travel(true)
			expect(fighter.select_class(kind),"class "+str(kind))
			world.travel(false)
			field.effects.reduced = true
			await ticks(3)
			aim_at = hero.get_canvas_transform()*(hero.position-Vector2(0,16)+Pose.heading(d)*95)
			await press("strike")
			await until_active()
			var view: AnimatedSprite2D = hero.view
			var label := "%d / %d"%[kind,d]
			expect(view.frame%8==d and Pose.direction(fighter.direction)==d,"heading "+label)
			expect((hero.weapon_view.get_index()<view.get_index())==(d in [5,6,7]),"depth "+label)
			expect(view.grip()!=view.grip(true),"two hands "+label)
			expect(view.sprite_frames.get_frame_texture(view.animation,view.frame) is ImageTexture,"composition "+label)
			if d==3:
				var previous := view.frame
				var clip := view.animation
				var elapsed: float = fighter.elapsed
				var old: Vector2 = view.grip()
				for n in 2:
					expect(hero.bag.activate(hero.bag.cells.find("hood")),"change while attacking")
					expect(view.frame==previous and view.animation==clip and old==view.grip(),"retain frame "+label)
					expect(fighter.phase==P.ACTIVE and fighter.elapsed==elapsed,"retain hit "+label)
			if video:
				await capture(kind,d)
	world.travel(true)
	field.sound.silence()
	OS.delay_msec(100)
	print("Directions: 240 attacks, ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func capture(kind: int, d: int) -> void:
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var pos := Vector2i(hero.get_global_transform_with_canvas().origin)-Vector2i(63,68)
	if d==0 and kind%6==0:
		page = Image.create_empty(CELL.x*8,CELL.y*6,false,pic.get_format())
	page.blit_rect(pic,Rect2i(pos,CELL),Vector2i(d,kind%6)*CELL)
	if d==7 and kind%6==5:
		expect(page.save_png("res://captures/wardrobe_directions_%d.png"%(kind/6))==OK,"save")
