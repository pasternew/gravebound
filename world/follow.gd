extends Camera2D

var target: CharacterBody2D
var follow_point: Vector2
var look := Vector2.ZERO

func track(body: CharacterBody2D, extent: Vector2i) -> void:
	target = body
	limit_left = 0
	limit_top = 0
	limit_right = extent.x
	limit_bottom = extent.y
	follow_point = target.position
	position = follow_point
	force_update_scroll()

func _physics_process(dt: float) -> void:
	if Input.is_action_just_pressed("zoom_view"):
		zoom = Vector2.ONE if zoom.x > 1 else Vector2.ONE*2
	var lead := target.velocity.limit_length(180)*0.135
	look = look.lerp(lead,1.0-exp(-5*dt))
	follow_point = follow_point.lerp(target.position + look,1.0-exp(-11*dt))
	var half := get_viewport_rect().size/zoom*0.5
	follow_point = follow_point.clamp(half,Vector2(limit_right,limit_bottom)-half)
	position = follow_point.round()
