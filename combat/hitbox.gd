extends Node2D

# Use a synchronous query at the active frame. No stale overlap list from the previous tick.
func sweep(hit, mask: int, origin: Vector2, reach: float, half_angle: float) -> void:
	var shape := CircleShape2D.new()
	shape.radius = reach
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0,origin)
	query.collision_mask = mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var space := get_world_2d().direct_space_state
	for contact in space.intersect_shape(query,64):
		var target: Area2D = contact.collider
		var delta := target.global_position-origin
		if delta.length_squared()>4 and absf(hit.direction.angle_to(delta)) > half_angle:
			continue
		if not clear_path(origin,target.global_position):
			continue
		target.receive(hit)
		if not hit.remaining():
			break

func clear_path(a: Vector2, b: Vector2) -> bool:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(a,b,1)).is_empty()
