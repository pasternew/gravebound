extends SceneTree

const Pose = preload("res://actors/poses.gd")
const M = Pose.Motion
const START := Vector2(512,320)
var scene: Node
var world: Node
var hero: CharacterBody2D
var stats: Node
var failures := 0
var checks := 0
var video := false

func _initialize() -> void:
	video = DisplayServer.get_name() != "headless"
	if video:
		root.title = "Gravebound | Автоматическая проверка"
	run.call_deferred()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",label)
		failures += 1

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func snap(label: String) -> void:
	if not video:
		return
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("res://captures")
	expect(frame.save_png("res://captures/"+label+".png")==OK,label)

func press(action: String) -> void:
	await process_frame
	Input.action_press(action)
	await ticks(2)
	Input.action_release(action)

func reset_at(pos: Vector2) -> void:
	hero.position = pos
	hero.velocity = Vector2.ZERO

func wear_starter() -> void:
	if "--dressed" in OS.get_cmdline_user_args():
		for id in ["hood","linen","pants","pack"]:
			expect(hero.bag.activate(hero.bag.cells.find(id)),"wear "+id)
		expect(hero.view.dressed,"starter outfit")

func keyboard(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)

func stick(x: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = x
	Input.parse_input_event(event)

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	stats = hero.vitals
	isolate_combat()
	scene.play()
	await ticks(92)
	expect(world.arena.safe and hero.position==world.HAVEN,"safe start")
	await snap("haven")
	reset_at(world.gate.position)
	await press("interact")
	await ticks(35)
	expect(not world.arena.safe and hero.position==START,"gate to court")
	expect(scene.started and hero.enabled,"intro")
	expect(hero.view.sprite_frames.get_frame_count("default")==304,"atlas")
	expect(InputMap.action_get_events("sprint")[0].physical_keycode==KEY_SHIFT,"Shift")
	expect(InputMap.action_get_events("move_up")[1].physical_keycode==KEY_UP,"arrow keys")
	expect(InputMap.action_get_events("pause")[0].physical_keycode==KEY_ESCAPE,"Escape")
	await snap("court")
	keyboard(KEY_D,true)
	keyboard(KEY_SHIFT,true)
	await ticks(14)
	expect(hero.state==M.RUN and hero.position.x>START.x+23,"physical D and Shift")
	keyboard(KEY_SHIFT,false)
	keyboard(KEY_D,false)
	await ticks(10)
	stick(-1)
	await ticks(12)
	expect(hero.state==M.WALK and hero.velocity.x<0,"stick left")
	stick(0.1)
	await ticks(12)
	expect(hero.state==M.IDLE,"stick dead zone")
	stick(0)
	reset_at(START)
	await ticks(30)
	# After exercising real bindings, isolate scripted actions from desktop input.
	# This only changes InputMap in the current test process.
	for action in [&"move_left",&"move_right",&"move_up",&"move_down",&"roll",&"sprint",&"pause",&"interact",&"zoom_view"]:
		Input.action_release(action)
		InputMap.action_erase_events(action)
	await press("zoom_view")
	expect(world.camera.zoom.x==2,"zoom")
	await snap("close")
	await press("zoom_view")
	for d in 8:
		reset_at(START)
		var heading := Pose.heading(d)
		var actions: Array[String] = []
		if heading.x:
			actions.append("move_right" if heading.x>0 else "move_left")
		if heading.y:
			actions.append("move_down" if heading.y>0 else "move_up")
		for action in actions:
			Input.action_press(action)
		await ticks(18)
		var offset := hero.position-START
		expect(heading.dot(offset.normalized())>0.999 and hero.facing==d,"heading "+str(d))
		expect(absf(offset.length()-28.3)<1.0,"walk speed "+str(offset))
		expect(hero.state==M.WALK,"walk animation")
		if d==1:
			await snap("walk")
		for action in actions:
			Input.action_release(action)
		await ticks(6)
		expect(hero.state==M.IDLE and hero.velocity==Vector2.ZERO,"stop")
	reset_at(START)
	Input.action_press("move_right")
	Input.action_press("sprint")
	await ticks(22)
	expect(hero.state==M.RUN and hero.velocity.x>175 and stats.stamina<95,"sprint")
	await snap("sprint")
	Input.action_release("sprint")
	Input.action_release("move_right")
	await ticks(9)
	expect(hero.velocity==Vector2.ZERO and hero.facing==0,"rest facing east before roll")
	var before := hero.position
	await press("roll")
	await ticks(7)
	expect(hero.state==M.ROLL and stats.hurt(20)==0,"roll grace")
	await snap("roll")
	await ticks(15)
	expect(hero.position.distance_to(before+Vector2.RIGHT*91)<0.2,"east roll displacement "+str(hero.position-before))
	expect(stats.stamina<70 and stats.stamina>64,"roll cost")
	await press("roll")
	expect(hero.state!=M.ROLL,"cooldown")
	await ticks(94)
	expect(stats.stamina==100,"rest")
	reset_at(Vector2(512,285))
	Input.action_press("move_up")
	await ticks(149)
	Input.action_release("move_up")
	expect(hero.position.y>=95 and hero.position.y<131 and hero.state==M.IDLE,"north collision")
	expect(world.camera.position.y==180,"camera clamp")
	await snap("north")
	reset_at(Vector2(899,400))
	Input.action_press("move_right")
	await press("roll")
	await ticks(25)
	Input.action_release("move_right")
	expect(hero.position.x<=928.1 and hero.position.x>927,"east roll collision")
	reset_at(Vector2(385,319))
	Input.action_press("move_up")
	await ticks(36)
	expect(hero.position.y>272 and hero.position.y<274 and hero.state==M.IDLE,"obelisk feet")
	Input.action_release("move_up")
	reset_at(Vector2(224,175))
	await ticks(38)
	await snap("behind")
	reset_at(world.THORNS[0])
	var health: float = stats.health
	await ticks(8)
	expect(stats.health==health-14 and stats.hurt(14)==0,"thorns + grace")
	await snap("hurt")
	reset_at(world.SHRINES[0]+Vector2(0,23))
	await ticks(20)
	await snap("shrine")
	await press("interact")
	expect(stats.health==100 and stats.mana<76,"shrine")
	expect(not stats.spend_mana(90),"insufficient mana")
	await ticks(255)
	expect(stats.mana==100,"mana regen")
	reset_at(START)
	await ticks(65)
	expect(hero.position==START,"no movement before seal capture")
	await snap("seal")
	for i in 3:
		var danger: Vector2 = world.THORNS[i]
		reset_at(danger+Vector2(-45,0))
		hero.facing = 0
		await press("roll")
		await ticks(24)
		expect(stats.health==100,"roll through thorns "+str(i))
		await ticks(65)
	reset_at(Vector2(536,490))
	Input.action_press("move_down")
	await ticks(50)
	Input.action_release("move_down")
	expect(absf(hero.position.y-543)<0.2,"south collision")
	reset_at(Vector2(132,231))
	Input.action_press("move_left")
	await ticks(50)
	Input.action_release("move_left")
	expect(absf(hero.position.x-96)<0.2,"west collision")
	await ticks(65)
	stats.spend_stamina(100,0.2)
	reset_at(START)
	await press("roll")
	expect(hero.state!=M.ROLL,"exhaustion")
	await ticks(64)
	expect(not stats.exhausted and stats.stamina>25,"recover from exhaustion")
	await press("pause")
	await process_frame
	expect(paused,"pause")
	var resting: float = stats.stamina
	await ticks(12)
	expect(stats.stamina==resting,"freeze regeneration")
	await snap("pause")
	await press("pause")
	await process_frame
	expect(not paused,"unpause")
	stats.hurt(200)
	expect(stats.health==0 and stats.heal(40)==0,"lethal damage")
	await ticks(110)
	expect(is_instance_valid(current_scene) and current_scene.world.player.vitals.health==100 and current_scene.world.player.position==world.HAVEN and world.arena.safe,"respawn")
	world.arena.sound.silence()
	OS.delay_msec(100)
	await ticks(8)
	print("Character: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func isolate_combat() -> void:
	for action in [&"strike",&"special",&"guard",&"blade",&"ranged",&"swap_ranged",&"auto_aim",&"reduce_fx"]:
		Input.action_release(action)
		InputMap.action_erase_events(action)
