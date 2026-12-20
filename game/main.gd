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

func _ready() -> void:
	world.player.enabled = false
	hud.bind(world.player.vitals)
	get_window().min_size = Vector2i(640,360)
	$Interface.add_child(pockets)
	$Intro.add_child(pack)
	$Intro.add_child(journal)
	$Intro.add_child(title)
	pack.setup(world.player)
	pack.closed.connect(play)
	journal.setup(world.player)
	pockets.setup(world,journal)
	title.setup(self)
	get_tree().paused = true

func play() -> void:
	started = true
	crest.hide()
	pack.hide()
	title.hide()
	journal.dismiss()
	resume_delay = 1
	if not world.travelling and world.run.stage not in [world.run.Stage.LOST,world.run.Stage.WON,world.run.Stage.FINALE]:
		world.player.enabled = true

func _input(event: InputEvent) -> void:
	if title.visible:
		title.handle(event)
	elif pack.visible:
		pack.handle(event)
	elif journal.visible:
		journal.handle(event)

func _process(_dt: float) -> void:
	if resume_delay>0:
		resume_delay -= 1
		if resume_delay==0:
			get_tree().paused = false
			hud.paused = false
		return
	var pause := Input.is_action_just_pressed("pause")
	var inventory := Input.is_action_just_pressed("inventory")
	var chat := Input.is_action_just_pressed("chat")
	if title.visible:
		if pause:
			title.back()
	elif not started:
		if crest.elapsed>=0.66 or chat or pause:
			crest.hide()
			title.open()
	elif journal.visible:
		if pause or (chat and journal.editor.text.strip_edges().is_empty()):
			play()
		elif chat:
			journal.submit()
	elif pack.visible:
		if pause or inventory:
			play()
	elif pause or ((inventory or chat) and world.player.enabled and not world.travelling):
		hud.paused = true
		get_tree().paused = true
		if pause:
			title.open()
		elif inventory:
			pack.open()
		else:
			journal.open()
