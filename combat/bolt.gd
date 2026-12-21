extends Node2D

var arena: Node
var hit
var mask: int
var speed: float
var distance: float
var style: int
var trail: PackedVector2Array

func launch(field: Node, origin: Vector2, packet, layer: int, velocity: float, reach: float, kind: int) -> void:
	arena = field
	global_position = origin
	hit = packet
	mask = layer
	speed = velocity
	style = kind
	distance = reach
	trail.clear()
	visible = true
	queue_redraw()

func advance(dt: float) -> void:
	var step := minf(speed*dt,distance)
	var finish: Vector2 = global_position+hit.direction*step
	var ray := PhysicsRayQueryParameters2D.create(global_position,finish,mask|1)
	ray.collide_with_areas = true
	ray.hit_from_inside = true
	var excluded: Array[RID] = []
	for area in hit.struck:
		if is_instance_valid(area):
			excluded.append(area.get_rid())
	while hit.remaining():
		ray.exclude = excluded
		var contact := get_world_2d().direct_space_state.intersect_ray(ray)
		if contact.is_empty():
			break
		if contact.collider is StaticBody2D:
			arena.effects.burst(contact.position,Color("c6a579"),5)
			retire()
			return
		var target: Area2D = contact.collider
		excluded.append(target.get_rid())
		target.receive(hit)
		# A lethal hit can end the run and retire the whole projectile pool.
		if not hit:
			return
		if hit.splash>0:
			arena.explode(hit,contact.position)
			retire()
			return
		if not hit.remaining():
			retire()
			return
	trail.append(global_position)
	if trail.size()>7:
		trail.remove_at(0)
	global_position = finish
	distance -= step
	if distance <= 0.001:
		retire()
	queue_redraw()

func retire() -> void:
	visible = false
	hit = null
	trail.clear()

func _draw() -> void:
	if not hit:
		return
	var dir: Vector2 = hit.direction
	var n := dir.orthogonal()
	var tip := Vector2(0,-16)
	var color: Color = [Color("ff574a"),Color("ffcd75"),Color("62ffdc"),Color("fc4d41")][style]
	if hit.element in arena.Hurtbox.TINT:
		color = Color(arena.Hurtbox.TINT[hit.element])
	for i in trail.size():
		var a := tip+trail[i]-global_position
		draw_line(a,a+dir*6,Color(color,0.07*(i+1)),1+i/3.0)
	if hit.weapon_kind in [20,21,22]:
		var length_px := 5 if hit.weapon_kind==21 else 13
		draw_line(tip,tip-dir*length_px,Color(color,0.3),4)
		draw_line(tip,tip-dir*length_px,color,2)
		draw_circle(tip,1.5,Color.WHITE)
	elif hit.weapon_kind==27:
		draw_colored_polygon([tip+dir*6,tip+n*3-dir*3,tip-n*3-dir*3],Color("c5fff3"))
		draw_line(tip-dir*3,tip-dir*8,color,2)
	elif style in [1,3]:
		draw_line(tip,tip-dir*16,Color("341d2e"),3)
		draw_line(tip,tip-dir*16,color)
		draw_colored_polygon([tip+dir*2,tip-dir*4+n*2,tip-dir*4-n*2],Color("fff4d8"))
		for side in [-1,1]:
			draw_line(tip-dir*12,tip-dir*16+n*side*2,Color("ff7a56"),2)
	else:
		draw_circle(tip,12,Color(color,0.16))
		draw_circle(tip,7,Color(color,0.5))
		draw_circle(tip,5,color)
		draw_circle(tip,3,Color("fff8d8"))
		draw_line(tip-n*8,tip+n*8,Color.WHITE)
