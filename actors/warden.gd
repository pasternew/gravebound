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

func _ready() -> void:
	vitals.damaged.connect(_on_damage)
	_make_dust()

func _physics_process(dt: float) -> void:
	if not enabled or vitals.health <= 0:
		dust.emitting = false
		return
	vitals.tick(dt)
	roll_delay = maxf(0.0,roll_delay-dt)
	roll_buffer = maxf(0.0,roll_buffer-dt)
	var wish := Input.get_vector("move_left","move_right","move_up","move_down")
	var direction := Pose.direction(wish) if wish else facing
	if Input.is_action_just_pressed("roll"):
		roll_buffer = 0.1
	if roll_buffer > 0 and roll_delay <= 0 and vitals.spend_stamina(ROLL_COST,0.62):
		state = M.ROLL
		facing = direction
		roll_buffer = 0
		roll_time = 0
		trail_time = 0
		roll_delay = 0.55
		vitals.invulnerable = maxf(vitals.invulnerable,0.235)
	var running := false
	if state == M.ROLL:
		# Integrate the speed curve over the tick to preserve distance.
		var t0 := roll_time/ROLL_DURATION
		roll_time = minf(roll_time+dt,ROLL_DURATION)
		var t1 := roll_time/ROLL_DURATION
		velocity = Pose.heading(facing) * ROLL_DISTANCE * (_curve(t1)-_curve(t0)) / dt
	else:
		running = wish != Vector2.ZERO and Input.is_action_pressed("sprint") and not vitals.exhausted and vitals.stamina >= 19.0*dt
		var goal := wish * (SPRINT if running else WALK)
		velocity = velocity.move_toward(goal,(1290 if wish else 1640)*dt)
		if wish:
			facing = direction
	move_and_slide()
	var moved := get_position_delta().length()
	if state != M.ROLL:
		state = M.IDLE
		if moved > 0.04:
			state = M.RUN if running and vitals.spend_stamina(19.0*dt,0.42) else M.WALK
	dust.emitting = moved > 0.3
	view.update_pose(state,facing,dt,moved,roll_time/ROLL_DURATION)
	if state == M.ROLL:
		trail_time -= dt
		if trail_time <= 0 and moved > 1:
			view.trail()
			trail_time = 0.055
		if roll_time >= ROLL_DURATION:
			state = M.IDLE
			velocity = Vector2.ZERO

func _curve(t: float) -> float:
	return t + 0.46*sin(PI*t)/PI

func _on_damage(_amount: float) -> void:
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
