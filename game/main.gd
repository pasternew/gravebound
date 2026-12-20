extends Node

@onready var world := $Court
@onready var hud := $Interface/Vitals
@onready var crest := $Intro/Crest
var started := false
var hint_time := 7.0

func _ready() -> void:
	world.player.enabled = false
	hud.bind(world.player.vitals)
	get_window().min_size = Vector2i(640,360)

func _process(dt: float) -> void:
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
	if get_tree().paused:
		return
	hint_time -= dt
	if world.near_shrine:
		var vitals: Node = world.player.vitals
		if vitals.health >= vitals.max_health:
			hud.set_help("Обелиск   ·   Здоровье восстановлено")
		elif vitals.mana < 25:
			hud.set_help("Обелиск   ·   Нужно 25 маны")
		else:
			hud.set_help("E    Исцеление    +35 здоровья    −25 маны")
	elif hint_time > 0:
		hud.set_help("WASD   Ходьба     Shift   Бег     Пробел   Перекат     Z   Масштаб")
	else:
		hud.set_help("")
