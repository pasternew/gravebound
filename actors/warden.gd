extends CharacterBody2D

const Pose = preload("res://actors/poses.gd")
const M = Pose.Motion
const WALK := 106.0
const SPRINT := 177.0
const ROLL_DURATION := 0.35
const ROLL_COST := 26.0
const ROLL_DISTANCE := 91.0

@onready var vitals := $Vitals
@onready var view := $View
@onready var dust := $Dust
var state := M.IDLE
var facing := 2
var roll_time := 0.0
var roll_delay := 0.0
var roll_buffer := 0.0
var trail_time := 0.0
var enabled := true
var combat := preload("res://combat/fighter.gd").new()
var bag := preload("res://items/inventory.gd").new()
var tree := preload("res://progression/tree.gd").new()
var draft := preload("res://progression/draft.gd").new()
var career := preload("res://progression/career.gd").new()
var spells := preload("res://combat/spells.gd").new()
var regen_time := 0.0
var weapon_view := preload("res://actors/weapon_view.gd").new()
var hurtbox: Area2D
var level := 1
var xp := 0
var hit_time := 0.0
signal progress_changed

func bonus(key: String) -> int:
	var value: int = career.bonuses.get(key,0)
	if key in ["power","haste"] and hurtbox and hurtbox.conditions.has("fury"):
		value += 25
	if key in ["cost","cdr","haste","speed","luck"]:
		return mini(60,value)
	return value

func recalculate() -> void:
	career.recalculate()

func mastery(kind: int) -> int:
	return career.mastery(kind)

func arm(field: Node) -> void:
	add_child(combat)
	combat.setup(self,field)
	hurtbox = field.attach(self,true)
	hurtbox.fighter = combat
	tree.setup(self)
	career.setup(self)
	tree.changed.connect(recalculate)
	draft.changed.connect(recalculate)
	hurtbox.weapon_contact.connect(career.train_weapon)
	bag.setup(self)
	field.add_child(spells)
	spells.setup(self)
	recalculate()
	weapon_view.hero = self
	weapon_view.fighter = combat
	add_child(weapon_view)

func gain_xp(amount: int) -> void:
	career.award(amount)

func _ready() -> void:
	vitals.damaged.connect(_on_damage)
	_make_dust()

func _physics_process(dt: float) -> void:
	if not enabled or vitals.health <= 0 or not hurtbox:
		dust.emitting = false
		return
	if combat.field.freeze>0 and not combat.field.safe:
		combat.read_inputs()
		if Input.is_action_just_pressed("roll"):
			roll_buffer = 0.14
		return
	vitals.tick(dt)
	hurtbox.conditions.tick(dt,hurtbox)
	regen_time += dt
	if regen_time>=1:
		regen_time -= 1
		vitals.heal(bonus("regen"))
	if vitals.health<=0:
		return
	bag.lock = maxf(0,bag.lock-dt)
	for slot in 4:
		if Input.is_action_just_pressed("quick_"+str(slot)):
			bag.use(bag.cells[bag.QUICK+slot])
	hit_time = maxf(0,hit_time-dt)
	roll_delay = maxf(0.0,roll_delay-dt)
	roll_buffer = maxf(0.0,roll_buffer-dt)
	var wish := Input.get_vector("move_left","move_right","move_up","move_down")
	var direction := Pose.direction(wish) if wish else facing
	if Input.is_action_just_pressed("roll"):
		roll_buffer = 0.14
	var prepared := spells.cast_pose<=spells.CAST_TIME-spells.RELEASE
	if roll_buffer > 0 and prepared and roll_delay <= 0 and combat.can_roll() and vitals.spend_stamina(ROLL_COST,0.62):
		combat.cancel_for_roll()
		state = M.ROLL
		facing = direction
		roll_buffer = 0
		roll_time = 0
		trail_time = 0
		roll_delay = 0.55
		vitals.invulnerable = maxf(vitals.invulnerable,0.235)
	spells.tick(dt)
	combat.tick(dt,state==M.ROLL or spells.cast_pose>0)
	var running := false
	if state == M.ROLL:
		# Integrate the speed curve over the tick to preserve distance.
		var t0 := roll_time/ROLL_DURATION
		roll_time = minf(roll_time+dt,ROLL_DURATION)
		var t1 := roll_time/ROLL_DURATION
		velocity = Pose.heading(facing) * ROLL_DISTANCE * (_curve(t1)-_curve(t0)) / dt
	else:
		running = wish != Vector2.ZERO and combat.phase==combat.Phase.READY and Input.is_action_pressed("sprint") and not vitals.exhausted and vitals.stamina >= 19.0*dt
		var goal: Vector2 = wish * (SPRINT if running else WALK)*combat.pace()*(1.0+bonus("speed")*0.01)*hurtbox.conditions.pace()
		velocity = velocity.move_toward(goal,(1290 if wish else 1640)*dt)
		if wish:
			facing = direction
	var kick: Vector2 = hurtbox.take_motion(dt)
	if state==M.ROLL:
		kick = Vector2.ZERO
	var base_speed := velocity
	velocity += kick
	move_and_slide()
	if kick.length_squared()>0.01:
		velocity = base_speed
	var moved := get_position_delta().length()
	if state != M.ROLL:
		state = M.IDLE
		if moved > 0.04:
			state = M.RUN if running and vitals.spend_stamina(19.0*dt,0.42) else M.WALK
	dust.emitting = moved > 0.3
	view.update_pose(state,facing,dt,moved,roll_time/ROLL_DURATION)
	weapon_view.queue_redraw()
	var pose := combat.pose_index()
	if state!=M.ROLL and pose>=0:
		view.show_action(pose,Pose.direction(combat.direction))
	elif state!=M.ROLL and spells.cast_pose>0:
		view.show_action(24+clampi(int((spells.CAST_TIME-spells.cast_pose)*12/spells.CAST_TIME),0,11),Pose.direction(combat.direction))
	elif state!=M.ROLL and hit_time>0:
		view.show_action(44+clampi(int((0.24-hit_time)*25),0,5),facing)
	if state == M.ROLL:
		trail_time -= dt
		if trail_time <= 0 and moved > 1:
			view.trail()
			trail_time = 0.055
		if roll_time >= ROLL_DURATION:
			state = M.IDLE
			velocity = Vector2.ZERO
			if tree.Trait.GHOST in tree.learned:
				hurtbox.conditions.apply("haste",1.0)

func _curve(t: float) -> float:
	return t + 0.46*sin(PI*t)/PI

func _on_damage(_amount: float) -> void:
	if bonus("fury")>0:
		hurtbox.conditions.apply("fury",bonus("fury"))
	hit_time = 0.24
	if combat.field and combat.field.effects.reduced:
		return
	view.modulate = Color(2.4,0.5,0.45)
	view.create_tween().tween_property(view,"modulate",Color.WHITE,0.22)

func _make_dust() -> void:
	var mat := ParticleProcessMaterial.new()
	mat.particle_flag_disable_z = true
	mat.direction = Vector3(0,-1,0)
	mat.spread = 65
	mat.gravity = Vector3(0,40,0)
	mat.initial_velocity_min = 10
	mat.initial_velocity_max = 32
	mat.scale_min = 1
	mat.scale_max = 2
	mat.color = Color("7e96a4a8")
	var ramp := GradientTexture1D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	mat.color_ramp = ramp
	dust.process_material = mat
