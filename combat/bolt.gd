extends Node2D

const Embers = preload("res://combat/embers.gd")
var age := 0.0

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
	age = 0.0
	distance = reach
	trail.clear()
	visible = true
	queue_redraw()

func advance(dt: float) -> void:
	age += dt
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
	if arena.effects.reduced:
		trail.clear()
	else:
		trail.append(global_position)
	if trail.size()>6:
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
	var enemy: bool = mask==arena.PLAYER
	if not enemy and hit.element in arena.Hurtbox.TINT:
		color = Color(arena.Hurtbox.TINT[hit.element])
	if not arena.effects.reduced:
		var last := tip
		for i in range(trail.size()-1,-1,-1):
			var a := (tip+trail[i]-global_position).round()
			var t := float(i+1)/trail.size()
			draw_line(last,a,Color(color,0.58*t*t),1+floori(t*3))
			if style==2 and i%2==0:
				var mote := a+n*sin(i+age*23)*4
				draw_rect(Rect2(mote.round(),Vector2.ONE*2),Color(color,t))
			last = a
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
		var frame := 0 if arena.effects.reduced else int(age*21)%8
		Embers.draw(self,tip,hit.element,frame,dir.angle())
		if enemy:
			# The red forward edge identifies a hostile shot even if it shares a school.
			var edge := PackedVector2Array([tip+n*8,tip+dir*10,tip-n*8])
			draw_polyline(edge,Color("431322"),4)
			draw_polyline(edge,Color("ff5846"),2)
			draw_line(tip+dir*8,tip+dir*11,Color("fff1b4"),2)
