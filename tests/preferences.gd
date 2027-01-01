extends "res://tests/pack.gd"

var prefs
const Prefs = preload("res://ui/preferences.gd")

func press_key(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	prefs.handle(event)

func select_at(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.pressed = true
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	prefs.handle(event)

func row(i: int, step := 1) -> void:
	var p: Vector2 = prefs.row_rect(i).get_center()
	p.x = 520 if step>0 else 370
	select_at(p)

func bound(action: String, key: Key) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode==key:
			return true
	return false

func pad(action: String) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton or event is InputEventJoypadMotion:
			return true
	return false

func run() -> void:
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	await ticks(55)
	prefs = scene.preferences
	click(scene.title.area(1).get_center())
	await ticks(6)
	expect(prefs.visible and prefs.tab==1 and not scene.title.visible,"controls via title")
	click(prefs.row_rect(0).get_center())
	await type_key(KEY_ESCAPE)
	expect(prefs.visible and not prefs.capturing and paused,"Esc cancels capture")
	await type_key(KEY_ESCAPE)
	expect(not prefs.visible and scene.title.visible and paused,"Esc returns to title")
	click(scene.title.area(2).get_center())
	await ticks(8)
	expect(prefs.visible and not scene.title.visible,"settings via title")
	expect(not prefs.path,"no user file under test")
	DirAccess.make_dir_recursive_absolute("res://captures")
	var path := "res://captures/preferences_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	prefs.path = path
	expect(not prefs.load_settings(),"fresh install")
	expect(prefs.volume==10 and prefs.minimap and prefs.tab==0,"defaults")
	expect(prefs.key_label("spell_0")=="Q" and prefs.key_label("interact")=="E","hud keys")
	row(0,-1)
	expect(prefs.volume==9 and AudioServer.get_bus_volume_db(0)<0,"master volume")
	for i in 12:
		row(1,-1)
	expect(AudioServer.is_bus_mute(AudioServer.get_bus_index(Prefs.MUSIC)),"music off")
	expect(world.run.music.bus==Prefs.MUSIC,"music routing")
	for i in 3:
		row(2,-1)
	expect(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(Prefs.EFFECTS))<0,"fx bus")
	expect(world.arena.sound.voices[0].bus==Prefs.EFFECTS and hero.combat.forms.voice.bus==Prefs.EFFECTS,"combat routing")
	expect(world.arena.sound.menu.bus==Prefs.EFFECTS and world.arena.sound.menu.process_mode==Node.PROCESS_MODE_ALWAYS,"menu sound while paused")
	if video:
		var old := root.mode
		row(3)
		await ticks(12)
		expect(root.mode==Window.MODE_FULLSCREEN,"fullscreen")
		row(3)
		await ticks(12)
		expect(root.mode==old,"window")
	row(4)
	expect(prefs.options[4]==0,"vsync")
	row(5,-1)
	expect(Engine.max_fps==240,"fps limit")
	row(6)
	expect(world.arena.effects.reduced,"low motion")
	row(7)
	expect(not prefs.minimap,"map off")
	await snap("prefs_settings")
	select_at(prefs.tab_rect(1).get_center())
	expect(prefs.tab==1,"mouse tab")
	row(0)
	press_key(KEY_D)
	expect(prefs.capturing and prefs.note and bound("move_up",KEY_W),"busy key")
	await snap("prefs_conflict")
	press_key(KEY_J)
	expect(prefs.capturing and bound("contracts",KEY_J),"menu reserved")
	press_key(KEY_H)
	expect(not prefs.capturing and bound("move_up",KEY_H) and not bound("move_up",KEY_W),"replace")
	expect(pad("move_up") and bound("move_up",KEY_UP),"keep pad and arrows")
	row(4)
	prefs.back()
	expect(prefs.visible and not prefs.capturing,"cancel")
	press_key(KEY_RIGHT)
	expect(prefs.selected==12,"page")
	row(0)
	press_key(KEY_Y)
	expect(bound("strike",KEY_Y) and pad("strike"),"attack extra key")
	row(0)
	press_key(KEY_DELETE)
	expect(not bound("strike",KEY_Y) and pad("strike"),"remove attack key")
	row(0)
	press_key(KEY_Y)
	select_at(Prefs.NEXT.get_center())
	row(0)
	press_key(KEY_Q)
	expect(not prefs.capturing,"same key")
	row(0)
	press_key(KEY_W)
	expect(prefs.key_label("spell_0")=="W","hud change")
	await snap("prefs_abilities")
	press_key(KEY_RIGHT)
	row(0)
	expect(prefs.capturing,"interaction editable")
	press_key(KEY_I)
	expect(bound("interact",KEY_I) and not bound("interact",KEY_E),"rebind interaction")
	row(1)
	press_key(KEY_O)
	expect(bound("inventory",KEY_O),"rebind inventory")
	prefs.selected = Prefs.COMMANDS.keys().find("menu_G")
	prefs._choose(1)
	press_key(KEY_U)
	var local := InputEventKey.new()
	local.physical_keycode = KEY_U
	expect(prefs.panel_event(local).physical_keycode==KEY_G,"menu remap")
	expect(prefs.key_label("menu_G")=="U","menu label")
	prefs.selected = Prefs.COMMANDS.keys().find("menu_draft_R")
	prefs._choose(1)
	press_key(KEY_N)
	local.physical_keycode = KEY_N
	expect(prefs.panel_event(local,"draft").physical_keycode==KEY_R,"reroll in draft")
	expect(prefs.panel_event(local,"bag").physical_keycode==KEY_N,"isolated context")
	prefs.selected = Prefs.COMMANDS.keys().find("pause")
	prefs._choose(1)
	press_key(KEY_F9)
	expect(bound("pause",KEY_F9),"pause editable")
	prefs.selected = Prefs.COMMANDS.keys().find("zoom_view")
	prefs._choose(1)
	var side := InputEventMouseButton.new()
	side.button_index = MOUSE_BUTTON_XBUTTON1
	side.pressed = true
	prefs.handle(side)
	expect(InputMap.event_is_action(side,"zoom_view"),"side mouse binding")
	await snap("prefs_fixed")
	var expected: Array = prefs.options.duplicate()
	expect(FileAccess.file_exists(path) and not FileAccess.file_exists(path+".tmp"),"save")
	prefs.path = ""
	select_at(Prefs.RESET.get_center())
	expect(prefs.confirm_reset and bound("move_up",KEY_H),"confirm")
	select_at(Prefs.RESET.get_center())
	expect(bound("move_up",KEY_W) and not bound("strike",KEY_Y),"reset keyboard")
	press_key(KEY_TAB)
	press_key(KEY_DELETE)
	press_key(KEY_DELETE)
	expect(prefs.options==Prefs.DEFAULTS and prefs.minimap and Engine.max_fps==0,"reset display")
	prefs.path = path
	expect(prefs.load_settings() and prefs.options==expected,"settings round trip")
	expect(prefs.keys.menu_G==KEY_U and prefs.keys.menu_draft_R==KEY_N and bound("pause",KEY_F9) and InputMap.event_is_action(side,"zoom_view"),"menu and mouse round trip")
	expect(bound("move_up",KEY_H) and bound("strike",KEY_Y) and bound("spell_0",KEY_W),"bindings round trip")
	prefs.path = ""
	prefs.back()
	scene.play()
	await ticks(4)
	var y: float = hero.position.y
	keyboard(KEY_H,true)
	await ticks(12)
	keyboard(KEY_H,false)
	await ticks(4)
	expect(hero.position.y<y-5,"actual movement via rebound key")
	world.arena.sound.silence()
	change_scene_to_file("res://game/main.tscn")
	await scene_changed
	scene = current_scene
	world = scene.world
	hero = world.player
	prefs = scene.preferences
	prefs.path = path
	expect(prefs.load_settings() and bound("move_up",KEY_H),"profile switch")
	prefs.open(1)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var legacy: Dictionary = data.duplicate(true)
	for action in Prefs.COMMANDS.keys().slice(24):
		legacy["keys"].erase(action)
	var legacy_file := FileAccess.open(path,FileAccess.WRITE)
	legacy_file.store_string(JSON.stringify(legacy))
	legacy_file.close()
	expect(prefs.load_settings() and prefs.keys.menu_G==KEY_G and bound("interact",KEY_E) and bound("move_up",KEY_H),"migrate old 24-key file")
	for bad in [data.merged({"version":3},true),data.merged({"options":[0,0]},true),data.merged({"keys":{"strike":KEY_E}},true),data.merged({"keys":data["keys"].merged({"move_right":KEY_H},true)},true)]:
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string(JSON.stringify(bad))
		file.close()
		expect(not prefs.load_settings() and prefs.options==expected and bound("move_up",KEY_H),"invalid file ignored")
	expect(DirAccess.remove_absolute(path)==OK,"fixture removed")
	prefs.path = ""
	for tab in 2:
		prefs.open(tab)
		press_key(KEY_DELETE)
		press_key(KEY_DELETE)
	prefs.back()
	expect(not prefs.visible,"exit")
	expect(bound("move_up",KEY_W) and not bound("move_up",KEY_H),"original defaults survive scene change")
	world.arena.sound.silence()
	OS.delay_msec(100)
	print("Preferences: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
