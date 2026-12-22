extends Node

@onready var world := $Court
@onready var hud := $Interface/Vitals
@onready var crest := $Intro/Crest
var started := false
var title := preload("res://ui/title.gd").new()
var pack := preload("res://ui/backpack.gd").new()
var journal := preload("res://ui/journal.gd").new()
var pockets := preload("res://ui/pockets.gd").new()
var resume_delay := 0
var profile := preload("res://progression/profile.gd").new()
var skills := preload("res://ui/skills.gd").new()
var choices := preload("res://ui/choices.gd").new()
var growth := preload("res://ui/growth.gd").new()
var town_panel := preload("res://ui/settlement.gd").new()

func _ready() -> void:
	world.player.enabled = false
	# Test runners own a scripted SceneTree and use isolated fixture saves.
	if not get_tree().get_script():
		profile.setup(world)
	hud.bind(world.player.vitals)
	get_window().min_size = Vector2i(640,360)
	$Interface.add_child(pockets)
	$Intro.add_child(pack)
	$Intro.add_child(town_panel)
	town_panel.setup(world)
	town_panel.closed.connect(play)
	town_panel.route.connect(_route)
	town_panel.workshop.connect(_workshop)
	world.visit.connect(_visit)
	for panel in [skills,choices,growth]:
		$Intro.add_child(panel)
		panel.setup(world.player)
		panel.closed.connect(play)
	$Intro.add_child(journal)
	$Intro.add_child(title)
	pack.setup(world.player)
	pack.closed.connect(play)
	journal.setup(world.player)
	pockets.setup(world,journal)
	title.setup(self)
	get_tree().paused = true

func _visit(index: int, read_only := false) -> void:
	if not started or world.travelling or not world.player.enabled or world.player.state==world.player.M.ROLL:
		return
	if not world.arena.safe and not read_only:
		return
	get_tree().paused = true
	hud.paused = true
	town_panel.open(index,read_only)

func _route(index: int) -> void:
	play()
	world.navigate(index)

func _workshop(index: int) -> void:
	town_panel.hide()
	pack.open()
	if index==0:
		pack.smith.show_item(world.player.bag,world.player.bag.slot_for(world.player.combat.weapon.kind))
	else:
		pack.open_fitting()

func play() -> void:
	started = true
	crest.hide()
	pack.hide()
	town_panel.hide()
	skills.hide()
	growth.hide()
	choices.hide()
	title.hide()
	journal.dismiss()
	resume_delay = 1
	if not world.travelling and world.run.stage not in [world.run.Stage.LOST,world.run.Stage.WON,world.run.Stage.FINALE]:
		world.player.enabled = true

func _input(event: InputEvent) -> void:
	if title.visible:
		title.handle(event)
	elif town_panel.visible:
		town_panel.handle(event)
		get_viewport().set_input_as_handled()
	elif pack.visible:
		pack.handle(event)
	elif skills.visible:
		skills.handle(event)
	elif growth.visible:
		growth.handle(event)
	elif choices.visible:
		choices.handle(event)
	elif journal.visible:
		journal.handle(event)
	elif started and not get_tree().paused and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var button := pockets.shortcut_at(event.position)
		if button>=3:
			_visit(town_panel.MAP if button==3 else town_panel.BOARD,button==4)
			get_viewport().set_input_as_handled()
		elif button>=0:
			get_tree().paused = true
			hud.paused = true
			[growth,skills,pack][button].open()
			get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if profile.enabled and profile.dirty:
		profile.save()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and profile.enabled and profile.dirty:
		profile.save()

func _process(_dt: float) -> void:
	profile.tick(_dt)
	if resume_delay>0:
		resume_delay -= 1
		if resume_delay==0:
			get_tree().paused = false
			hud.paused = false
		return
	var pause := Input.is_action_just_pressed("pause")
	var inventory := Input.is_action_just_pressed("inventory")
	var chat := Input.is_action_just_pressed("chat")
	var tree_key := Input.is_action_just_pressed("skills")
	var stats_key := Input.is_action_just_pressed("growth")
	var map_key := Input.is_action_just_pressed("settlement")
	var jobs_key := Input.is_action_just_pressed("contracts")
	if title.visible:
		if pause:
			title.back()
	elif not started:
		if crest.elapsed>=0.66 or chat or pause:
			crest.hide()
			title.open()
	elif town_panel.visible:
		if pause or map_key or jobs_key:
			play()
	elif journal.visible:
		if pause or (chat and journal.editor.text.strip_edges().is_empty()):
			play()
		elif chat:
			journal.submit()
	elif pack.visible:
		if pause or inventory:
			play()
	elif skills.visible:
		if pause or tree_key:
			play()
		elif stats_key:
			skills.hide()
			growth.open()
	elif growth.visible:
		if pause or stats_key:
			play()
		elif tree_key:
			growth.hide()
			skills.open()
	elif choices.visible:
		return
	elif world.player.draft.pending>0 and world.player.enabled and not world.travelling:
		hud.paused = true
		get_tree().paused = true
		choices.open()
	elif jobs_key or (map_key and world.arena.safe):
		_visit(town_panel.BOARD if jobs_key else town_panel.MAP,jobs_key)
	elif pause or ((inventory or chat or tree_key or stats_key) and world.player.enabled and not world.travelling):
		hud.paused = true
		get_tree().paused = true
		if pause:
			title.open()
		elif inventory:
			pack.open()
		elif tree_key:
			skills.open()
		elif stats_key:
			growth.open()
		else:
			journal.open()
