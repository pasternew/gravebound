extends Node

@onready var world := $Court
@onready var hud := $Interface/Vitals
@onready var crest := $Intro/Crest
var started := false

func _ready() -> void:
	world.player.enabled = false
	hud.bind(world.player.vitals)
	get_window().min_size = Vector2i(640,360)

func _process(_dt: float) -> void:
	if not started:
		if crest.elapsed >= 1.0 or Input.get_vector("move_left","move_right","move_up","move_down") or Input.is_action_just_pressed("roll"):
			started = true
			world.player.enabled = true
			var fade := crest.create_tween()
			fade.tween_property(crest,"modulate:a",0.0,0.24)
			fade.tween_callback(crest.queue_free)
		return
	if Input.is_action_just_pressed("pause"):
		get_tree().paused = not get_tree().paused
		hud.paused = get_tree().paused
		hud.queue_redraw()
