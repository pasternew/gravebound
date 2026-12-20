extends Area2D

signal resolved(strike, result: StringName, amount: float)

var vitals: Node
var fighter: Node
var armor := 0.0
var broken := 0.0
var impulse := Vector2.ZERO

func configure(actor: Node2D, layer: int, radius: float, defense: float) -> void:
	collision_layer = layer
	collision_mask = 0
	monitoring = false
	vitals = actor.vitals
	armor = defense
	var circle := CircleShape2D.new()
	circle.radius = radius
	var shape := CollisionShape2D.new()
	shape.shape = circle
	add_child(shape)
	actor.add_child(self)

func receive(hit) -> bool:
	if fighter and fighter.field.safe:
		return false
	if not hit.remaining() or hit.struck.has(self) or vitals.health <= 0 or hit.source == get_parent():
		return false
	hit.struck[self] = true
	if vitals.invulnerable > 0:
		return false
	var result := &"hit"
	if fighter:
		result = fighter.defend(hit)
	if result == &"parry" or result == &"block":
		resolved.emit(hit,result,0.0)
		return true
	var resistance: float = 0.0 if broken>0 else armor*(1.0-hit.pierce)
	var damage: float = vitals.hurt(maxf(1,roundf(hit.damage-resistance)))
	if damage <= 0:
		return false
	broken = maxf(broken,hit.sunder)
	var direction: Vector2 = hit.direction
	if hit.radial:
		direction = hit.center.direction_to(global_position)
	impulse += direction*hit.push
	resolved.emit(hit,result,damage)
	return true

func take_motion(dt: float) -> Vector2:
	broken = maxf(0,broken-dt)
	var kick := impulse
	impulse *= exp(-11*dt)
	return kick
