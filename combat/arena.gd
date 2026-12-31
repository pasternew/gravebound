extends Node2D

const Hurtbox = preload("res://combat/hurtbox.gd")
const Strike = preload("res://combat/strike.gd")
const Bolt = preload("res://combat/bolt.gd")
const Effects = preload("res://combat/effects.gd")
const Sound = preload("res://combat/sound.gd")
const Hitbox = preload("res://combat/hitbox.gd")
const PLAYER := 8
const HOSTILE := 16
const GOLD := Color("ffcd62")
const MINT := Color("63ffdf")
var effects := Effects.new()
var sound := Sound.new()
var hitbox := Hitbox.new()
var pool: Array[Node2D] = []
var units: Array[Node2D] = []
var freeze := 0.0
var shake := 0.0
var hero: CharacterBody2D
var camera: Camera2D
var safe := true

func setup(actor: CharacterBody2D, lens: Camera2D) -> void:
	hero = actor
	camera = lens
	add_child(hitbox)
	add_child(effects)
	add_child(sound)
	effects.z_index = 5
	for i in 24:
		_allocate()

func _allocate() -> Node2D:
	var bolt := Bolt.new()
	bolt.z_index = 3
	bolt.visible = false
	add_child(bolt)
	pool.append(bolt)
	return bolt

func attach(actor: CharacterBody2D, friendly: bool) -> Area2D:
	var box := Hurtbox.new()
	box.field = self
	box.configure(actor,PLAYER if friendly else HOSTILE,8 if friendly else 12,0 if friendly else 4)
	box.resolved.connect(_impact.bind(actor))
	if not friendly:
		units.append(actor)
	return box

func shoot(at: Vector2, hit, mask: int, speed: float, distance: float, style: int) -> void:
	for bolt in pool:
		if not bolt.visible:
			bolt.launch(self,at,hit,mask,speed,distance,style)
			return
	_allocate().launch(self,at,hit,mask,speed,distance,style)

func explode(packet, at: Vector2) -> void:
	var blast := Strike.new(packet.source,packet.direction,packet.damage*0.65,95)
	blast.struck = packet.struck.duplicate()
	blast.targets = 12
	blast.element = packet.element
	blast.weapon_kind = packet.weapon_kind
	blast.ability = packet.ability
	blast.secondary = true
	blast.pierce = 1.0
	blast.radial = true
	blast.center = at
	hitbox.sweep(blast,HOSTILE,at,packet.splash,PI)
	var tint := Color(Hurtbox.TINT.get(packet.element,"63ffdf"))
	effects.wave(at,packet.splash,tint,packet.element)
	effects.burst(at,tint,5)

func _impact(hit, result: StringName, amount: float, target: Node2D) -> void:
	var point := target.global_position
	if result in [&"dodge",&"absorb"]:
		effects.number(point,"Уход" if result==&"dodge" else "Щит",MINT)
		return
	if result in [&"block",&"parry"]:
		var perfect := result == &"parry"
		sound.play(result)
		effects.wave(point,38 if perfect else 20,GOLD)
		var guard_point: Vector2 = point-hit.direction*21
		effects.contact(guard_point,&"gold",hit.direction,perfect)
		effects.burst(guard_point,GOLD,9 if perfect else 3)
		if perfect:
			stop(0.09)
			if is_instance_valid(hit.source) and hit.source.has_method("stun") and hit.incarnation==hit.source.get_meta("incarnation",0):
				hit.source.stun(1.45)
		return
	var color := Color("ff5f69") if target==hero else (MINT if hit.element==&"arcane" else Color("fff3d4"))
	if hit.element in Hurtbox.TINT:
		color = Color(Hurtbox.TINT[hit.element])
	if hit.critical:
		color = GOLD
	effects.number(point,str(int(amount))+("!" if hit.critical else ""),color,hit.critical,target)
	var direction: Vector2 = hit.center.direction_to(point) if hit.radial else hit.direction
	var school: StringName = hit.element
	if school==&"physical":
		school = &"gold" if hit.critical else &"steel"
	effects.contact(point,school,direction,hit.critical or hit.heavy)
	effects.burst(point,color,8 if hit.critical or hit.heavy else 3)
	sound.play(&"critical" if hit.critical else &"hit",randf_range(0.86,1.08))
	if hit.heavy or hit.critical:
		stop(0.066)
	elif target==hero:
		stop(0.034)

func stop(duration: float) -> void:
	if not effects.reduced:
		freeze = maxf(freeze,duration)
		shake = 0.13

func clear() -> void:
	hero.combat.forms.clear()
	for bolt in pool:
		bolt.retire()
	effects.clear()
	freeze = 0
	shake = 0
	camera.offset = Vector2.ZERO

func _physics_process(dt: float) -> void:
	if Input.is_action_just_pressed("reduce_fx"):
		effects.reduced = not effects.reduced
		shake = 0
		freeze = 0
	shake = maxf(0,shake-dt)
	camera.offset = Vector2(randi_range(-2,2),randi_range(-2,2)) if shake>0 else Vector2.ZERO
	if freeze>0:
		freeze = maxf(0,freeze-dt)
		return
	effects.advance(dt)
	if safe:
		return
	for bolt in pool:
		if bolt.visible:
			bolt.advance(dt)
