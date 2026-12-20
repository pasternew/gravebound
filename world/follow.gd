extends Camera2D

var target: CharacterBody2D
var follow_point: Vector2
var look := Vector2.ZERO

func track(body: CharacterBody2D, extent: Vector2i, origin := Vector2i.ZERO) -> void:
	target = body
	limit_left = origin.x
	limit_top = origin.y
	limit_right = extent.x+origin.x
	limit_bottom = extent.y+origin.y
	look = Vector2.ZERO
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
	follow_point = follow_point.clamp(Vector2(limit_left,limit_top)+half,Vector2(limit_right,limit_bottom)-half)
	if zoom.x>1:
		follow_point = (follow_point*zoom).round()/zoom
	position = follow_point.round()
