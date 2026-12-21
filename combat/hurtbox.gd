extends Area2D

signal resolved(strike, result: StringName, amount: float)
signal weapon_contact(kind: int)
const Conditions = preload("res://combat/conditions.gd")
const Strike = preload("res://combat/strike.gd")
const TINT := {"fire":"ff733d","ice":"87eaff","lightning":"c2aaff","poison":"8bef66","dark":"b277ee","light":"fff598","blood":"f64056","void":"cc65bd","wind":"69e1cd","earth":"e9ab76"}
var conditions := Conditions.new()
var field: Node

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
	if vitals.invulnerable > 0 or conditions.has("immune"):
		return false
	var result := &"hit"
	if fighter:
		result = fighter.defend(hit)
	if result == &"parry" or result == &"block":
		resolved.emit(hit,result,0.0)
		return true
	var hero: Node = field.hero
	if fighter and hero.bonus("dodge")>0 and randf()<minf(0.55,hero.bonus("dodge")*0.01):
		resolved.emit(hit,&"dodge",0)
		return true
	var resistance: float = 0.0 if broken>0 else armor*(1.0-clampf(hit.pierce,0,1))
	if conditions.has("weak"):
		resistance *= 0.4
	var raw: float = hit.damage
	if not fighter and hit.source==hero and not hit.secondary:
		raw = scale_damage(hit)
	elif fighter and is_instance_valid(hit.source) and hit.source.get("box") and hit.source.get_meta("incarnation",0)==hit.incarnation:
		if hit.source.box.conditions.has("weak"):
			raw *= 0.7
	if conditions.has("curse"):
		raw *= 1.25
	var net := conditions.absorb(maxf(1,roundf(raw-resistance)))
	if net<=0:
		resolved.emit(hit,&"absorb",0)
		return true
	var damage: float = vitals.hurt(net)
	if damage <= 0:
		return false
	broken = maxf(broken,hit.sunder)
	var direction: Vector2 = hit.direction
	if hit.radial:
		direction = hit.center.direction_to(global_position)
	var force: float = hit.push*(1.0 if fighter else 1.0+hero.bonus("push")*0.01)
	impulse = (impulse+direction*force*(1.8 if hit.element==&"wind" else 1.0)).limit_length(500)
	resolved.emit(hit,result,damage)
	if fighter:
		if vitals.health>0 and hero.bonus("retaliate")>0 and is_instance_valid(hit.source) and hit.source.get_meta("incarnation",0)==hit.incarnation and hit.source.get("box"):
			var retaliation := Strike.new(hero,-direction,hero.bonus("retaliate"),60)
			retaliation.secondary = true
			hit.source.box.receive(retaliation)
	elif hit.source==hero and not hit.secondary:
		if hit.weapon_kind>=0 and not hit.ability and get_parent().has_method("activate") and not get_parent().summoned:
			hero.hurtbox.weapon_contact.emit(hit.weapon_kind)
		var leech: float = hero.bonus("leech")+hit.vamp+(8 if hit.element==&"blood" else 0)
		if leech>0:
			hero.vitals.heal(damage*minf(0.45,leech*0.01))
		if hit.element==&"lightning":
			_discharge(raw,conditions.has("freeze"))
	if vitals.health>0:
		_inflict(hit,raw)
	return true

func scale_damage(hit) -> float:
	var h: Node = field.hero
	var pct: int = h.bonus("power")
	if hit.element in TINT:
		pct += h.bonus(str(hit.element))
	pct += h.bonus("physical" if hit.element==&"physical" else "magic")
	if hit.ability:
		pct += h.bonus("ability")
	if hit.minion:
		pct += h.bonus("summon")
	if hit.weapon_kind>=0 and not hit.ability:
		pct += h.bonus("melee" if hit.weapon_kind<18 or hit.weapon_kind==29 else "ranged")
	if h.vitals.health<h.vitals.max_health*0.4:
		pct += h.bonus("berserk")
	var amount: float = hit.damage*(1+pct*0.01)
	if vitals.health<vitals.max_health*0.35:
		amount *= 1+h.bonus("execution")*0.01
	if hit.element==&"light" and get_parent().has_method("activate"):
		amount *= 1.25
	return amount

func _inflict(hit, raw: float) -> void:
	var duration: float = hit.duration*(1.0 if fighter else 1.0+field.hero.bonus("duration")*0.01)
	var elem: String = Conditions.ELEMENTS.get(hit.element,"")
	for key in [elem,str(hit.status) if str(hit.status)!=elem else ""]:
		if not key:
			continue
		if key=="stun" and get_parent().has_method("stun"):
			get_parent().stun(minf(duration,0.65))
		elif key=="burn" and conditions.has("freeze"):
			conditions.effects.erase("freeze")
			field.effects.wave(global_position,44,Color("d8eaff"))
			conditions.apply("weak",2.0)
		else:
			conditions.apply(key,duration,maxf(1,roundf(raw*0.095)))

func _discharge(raw: float, shatter: bool) -> void:
	var previous: Vector2 = global_position
	var count := 0
	if shatter:
		conditions.effects.erase("freeze")
		field.effects.wave(previous,98,Color("72eaff"))
	for other in field.units.duplicate():
		if other==get_parent() or other.vitals.health<=0 or previous.distance_to(other.position)>98 or not field.hitbox.clear_path(previous,other.position):
			continue
		var arc := Strike.new(field.hero,previous.direction_to(other.position),raw*(0.9 if shatter else 0.45),45)
		arc.secondary = true
		arc.element = &"lightning"
		field.effects.bolt(previous,other.position,Color("bfb2ff"))
		other.box.receive(arc)
		if not shatter:
			previous = other.position
		count += 1
		if count>= (12 if shatter else 3):
			break

func take_motion(dt: float) -> Vector2:
	broken = maxf(0,broken-dt)
	var kick := impulse
	impulse *= exp(-11*dt)
	return kick
