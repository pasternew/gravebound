extends Node2D

const Art = preload("res://world/threshold.gd")
const EXTENT := Vector2i(1024,640)
const SHRINES := [Vector2(385,262),Vector2(639,262)]
const THORNS := [Vector2(330,402),Vector2(694,402),Vector2(512,153)]
const PROPS := [
	preload("res://art/prop0.png"),preload("res://art/prop1.png"),
	preload("res://art/prop2.png"),preload("res://art/prop3.png"),
	preload("res://art/prop4.png"),preload("res://art/prop5.png")
]
const FOOTPRINTS := [Vector2(30,10),Vector2(34,14),Vector2(18,10),Vector2(33,18),Vector2(33,18),Vector2(62,19)]
@onready var player := $Actors/Warden
@onready var camera := $Camera
var glow: Texture2D
var lights: Array[Sprite2D] = []
var occluders: Array[Sprite2D] = []
var clock := 0.0
var ravens: Array[Vector2] = []
var flights: Array[float] = []
var near_shrine := false
const HAVEN := Vector2(1344,180)
const SEAL := Vector2(512,320)
var arena := preload("res://combat/arena.gd").new()
var gate := preload("res://world/gate.gd").new()
var arch := preload("res://world/gate.gd").new()
var run := preload("res://run/director.gd").new()
var contracts := preload("res://run/contracts.gd").new()
var town := preload("res://world/town.gd").new()
var village := preload("res://world/village.gd").new()
signal visit(index: int)
var sentries: Array[Node2D] = []
var travelling := false
const Regions = preload("res://world/regions.gd")
const TERRITORIES := ["haven","necropolis","training","forest"]+Regions.IDS
var victories := []
var chronicle := preload("res://progression/chronicle.gd").new()
var friend := preload("res://actors/companion.gd").new()
var landscape := preload("res://world/landscape.gd").new()
const FOREST_GATE := HAVEN+Vector2(75,-13)
var forest_cleared := false
var terrain := Sprite2D.new()
var sign := preload("res://world/trail_sign.gd").new()
var discovered := ["haven"]
var cleared := false
signal checkpoint

func haven_position(point: Vector2) -> Vector2:
	if not point.is_finite() or not Rect2(1109,111,471,354).has_point(point):
		return HAVEN
	# Physics queries aren't available yet when loading the scene in _ready.
	for wall in $Walls.get_children():
		var half_size: Vector2 = wall.shape.size*0.5
		var delta: Vector2 = (point-wall.position).abs()-half_size
		if delta.max(Vector2.ZERO).length_squared()<48.99:
			return HAVEN
	return point
var shrine_at := Vector2.ZERO

func _ready() -> void:
	preload("res://combat/bindings.gd").install()
	camera.track(player,EXTENT)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,0.12,0.48,1.0])
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.62),Color(1,1,1,0.17),Color(1,1,1,0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5,0.5)
	texture.fill_to = Vector2(1,0.5)
	texture.width = 192
	texture.height = 192
	glow = texture
	_solid(Vector2(512,68),Vector2(1024,40))
	_solid(Vector2(512,570),Vector2(1024,40))
	_solid(Vector2(69,320),Vector2(40,640))
	_solid(Vector2(955,320),Vector2(40,640))
	for point in SHRINES:
		_prop(1,point)
	for point in THORNS:
		_light(point,Color("fb194d"),0.54,0.44)
	for point in [Vector2(385,407),Vector2(639,407),Vector2(185,202),Vector2(842,192),
			Vector2(506,514),Vector2(143,449),Vector2(869,455)]:
		_prop(2,point)
	for point in [Vector2(311,223),Vector2(274,247),Vector2(746,260),Vector2(690,202),
			Vector2(467,121),Vector2(551,119),Vector2(174,282),Vector2(828,371),
			Vector2(206,507),Vector2(257,533),Vector2(768,514),Vector2(800,492),
			Vector2(347,489),Vector2(681,478),Vector2(400,137),Vector2(604,148)]:
		_prop(0,point)
	for point in [Vector2(291,365),Vector2(733,356),Vector2(177,152),
			Vector2(816,132),Vector2(360,523),Vector2(665,523)]:
		_prop(5,point)
	for point in [Vector2(141,126),Vector2(224,207),Vector2(289,164),Vector2(138,355),
			Vector2(236,463),Vector2(307,544),Vector2(446,555),Vector2(906,513)]:
		_prop(3,point)
	for point in [Vector2(865,149),Vector2(760,178),Vector2(806,228),Vector2(900,307),
			Vector2(780,465),Vector2(737,546),Vector2(572,557),Vector2(156,522)]:
		_prop(4,point)
	_light(Vector2(512,310),Color("3095c7"),1.9,0.27)
	player.vitals.died.connect(_return_to_seal)
	add_child(arena)
	arena.setup(player,camera)
	player.arm(arena)
	for spot in [Vector2(573,320),Vector2(686,280),Vector2(701,317),Vector2(406,211)]:
		var sentry := preload("res://actors/sentry.gd").new()
		$Actors.add_child(sentry)
		sentry.setup(arena,spot)
		sentries.append(sentry)
	_build_haven()
	gate.z_index = -1
	$Actors.add_child(gate)
	arch.z_index = -1
	arch.position = HAVEN+Vector2(0,-79)
	arch.expedition = true
	$Actors.add_child(arch)
	add_child(run)
	run.setup(self,get_parent().get_node("Interface"))
	chronicle.setup(player)
	add_child(friend)
	friend.setup(self)
	contracts.setup(self)
	town.setup(self)
	add_child(village)
	village.setup(self)
	_build_necropolis()
	travel(true)

func _build_necropolis() -> void:
	terrain.texture = preload("res://art/necropolis.png")
	terrain.position = run.ORIGIN
	terrain.centered = false
	terrain.z_index = -3
	add_child(terrain)
	landscape.position = run.ORIGIN
	add_child(landscape)
	$Actors.add_child(sign)
	sign.position = FOREST_GATE
	_light(FOREST_GATE-Vector2(0,20),Color("72ffbb"),0.97,0.5)
	var center: Vector2 = run.bounds.get_center()
	for s in [-1,1]:
		_solid(center+Vector2(s*362,0),Vector2(20,400))
		_solid(center+Vector2(0,s*179),Vector2(750,20))
	for x in [126,242,654,770]:
		for y in [106,465]:
			_light(run.ORIGIN+Vector2(x,y-9),Color("ff743b"),1.29,0.64)
	for x in [160,352,544,736]:
		_light(run.ORIGIN+Vector2(x,55),Color("c14aea"),1.56,0.55)
	_light(run.START,Color("7458ce"),2.9,0.33)

func _build_haven() -> void:
	var floor_sprite := Sprite2D.new()
	floor_sprite.texture = preload("res://art/haven.png")
	floor_sprite.position = HAVEN+Vector2(0,90)
	floor_sprite.z_index = -3
	add_child(floor_sprite)
	for side in [-1,1]:
		_solid(HAVEN+Vector2(250*side,90),Vector2(18,540))
		_solid(HAVEN+Vector2(154*side,261),Vector2(76,19))
		_solid(HAVEN+Vector2(208*side,253),Vector2(18,12))
		_solid(HAVEN+Vector2(224*side,259),Vector2(30,14))
		_solid(HAVEN+Vector2(68*side,-68),Vector2(18,11))
		_solid(HAVEN+Vector2(154*side,116),Vector2(150,48))
		_solid(HAVEN+Vector2(43*side,212),Vector2(16,12))
		for offset in [Vector2(136,124),Vector2(68,99),Vector2(208,-221),Vector2(224,-189),Vector2(43,-175)]:
			_light(HAVEN+Vector2(side*offset.x,-offset.y),Color("ff8638"),1.32,0.52)
	_solid(HAVEN+Vector2(0,-95),Vector2(640,40))
	_solid(HAVEN+Vector2(0,307),Vector2(640,34))
	_light(HAVEN+Vector2(0,-120),Color("86bdf8"),1.2,0.29)
	_light(HAVEN+Vector2(-216,-32),Color("ff9f4d"),0.92,0.32)

func destination(index: int) -> Vector2:
	if index==9:
		return FOREST_GATE
	if index==7:
		return arch.position
	if index==8:
		return gate.position
	return village.point(index)

func conquer(zone: int) -> void:
	if zone in range(Regions.IDS.size()) and Regions.IDS[zone] not in victories:
		victories.append(Regions.IDS[zone])
		player.progress_changed.emit()

func unlocked(zone: int) -> bool:
	return zone in range(Regions.IDS.size()) and player.level>=Regions.LEVEL[zone]

func navigate(index: int) -> void:
	if not arena.safe or travelling or index<0:
		return
	if index>=10:
		if unlocked(index-10):
			_transfer(false,true,false,index-10)
		return
	if index>=7:
		_transfer(false,index!=8,index==9)
		return
	player.position = destination(index)+Vector2(0,22)
	player.velocity = Vector2.ZERO
	player.facing = 6
	player.roll_buffer = 0
	camera.track(player,Vector2i(640,540),Vector2i(1024,0))
	arena.sound.play(&"gate")

func travel(to_haven: bool, expedition := false, forest := false, zone := -1) -> void:
	if to_haven or not expedition or forest:
		zone = -1
	if zone!= -1 and not unlocked(zone):
		return
	var region: String = TERRITORIES[4+zone] if zone>=0 else TERRITORIES[0 if to_haven else ((3 if forest else 1) if expedition else 2)]
	if region not in discovered:
		discovered.append(region)
		player.progress_changed.emit()
	village.nearby = -1
	run.finish()
	terrain.visible = zone<0
	landscape.setup(zone)
	for lamp in lights:
		if lamp.position.x>=run.ORIGIN.x:
			lamp.visible = zone<0
	arena.clear()
	arena.safe = to_haven
	player.combat.reset()
	player.spells.clear()
	player.spells.cooldowns.fill(0)
	player.velocity = Vector2.ZERO
	player.hurtbox.impulse = Vector2.ZERO
	player.hurtbox.conditions.clear()
	player.roll_time = 0
	player.roll_delay = 0
	player.roll_buffer = 0
	player.hit_time = 0
	player.aura_clock = 0
	player.state = 0
	player.facing = 2
	player.position = HAVEN if to_haven else SEAL
	gate.position = HAVEN+Vector2(-216,6) if to_haven else Vector2(512,102)
	gate.visible = not expedition
	arch.visible = to_haven
	arch.nearby = false
	gate.haven = to_haven
	gate.nearby = false
	near_shrine = false
	if to_haven:
		camera.track(player,Vector2i(640,540),Vector2i(1024,0))
		var stats: Node = player.vitals
		stats.health = stats.max_health
		stats.stamina = stats.max_stamina
		stats.mana = stats.max_mana
		stats.exhausted = false
		stats.invulnerable = 0
		stats.changed.emit()
	elif expedition:
		player.position = run.START
		camera.track(player,Vector2i(run.SIZE),Vector2i(run.ORIGIN))
		terrain.texture = preload("res://art/necropolis.png")
		terrain.modulate = Color.WHITE
		if zone>=0:
			terrain.texture = landscape.sprites.texture
		run.begin(forest,zone)
	else:
		camera.track(player,EXTENT)
	ravens.clear()
	flights.clear()
	if to_haven:
		ravens.append(HAVEN+Vector2(-53,-57))
	elif expedition and (forest or zone<0):
		ravens.assign([run.START+Vector2(-123,-21),run.START+Vector2(-151,14)])
	for perch in ravens:
		flights.append(-1.0)
	arena.units.clear()
	for unit in sentries:
		unit.restore()
		unit.visible = not expedition
		unit.set_physics_process(not expedition)
		if expedition:
			unit.box.collision_layer = 0
		else:
			arena.units.append(unit)

func _transfer(to_haven: bool, expedition := false, forest := false, zone := -1) -> void:
	travelling = true
	player.enabled = false
	arena.sound.play(&"gate")
	var tween := create_tween()
	tween.tween_property(self,"modulate",Color.BLACK,0.18)
	tween.tween_callback(travel.bind(to_haven,expedition,forest,zone))
	tween.tween_property(self,"modulate",Color.WHITE,0.22)
	tween.tween_callback(_arrive)

func _arrive() -> void:
	travelling = false
	player.enabled = true

func _solid(pos: Vector2, dimensions: Vector2) -> void:
	var shape := RectangleShape2D.new()
	shape.size = dimensions
	var collider := CollisionShape2D.new()
	collider.shape = shape
	collider.position = pos
	$Walls.add_child(collider)

func _prop(kind: int, pos: Vector2) -> void:
	var size: Vector2 = FOOTPRINTS[kind]
	_solid(pos-Vector2(0,size.y*0.25),size)
	var sprite := Sprite2D.new()
	sprite.texture = PROPS[kind]
	sprite.position = pos
	sprite.offset = Vector2(0,-60)
	$Actors.add_child(sprite)
	occluders.append(sprite)
	var shadow := Sprite2D.new()
	shadow.texture = glow
	shadow.position = pos
	shadow.scale = Vector2(size.x/65.0,0.18)
	shadow.modulate = Color(0.01,0.016,0.067,0.98)
	$Shadows.add_child(shadow)
	if kind == 2:
		_light(pos-Vector2(0,35),Color("ff782a"),1.24,0.76)
		_light(pos-Vector2(0,35),Color("ffbb50"),0.28,0.6)
	elif kind == 1:
		_light(pos-Vector2(0,66),Color("26f4c9"),1.1,0.62)
		_light(pos-Vector2(0,8),Color("23bbaa"),0.7,0.36)

func _light(pos: Vector2, tint: Color, radius: float, intensity: float) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = glow
	sprite.position = pos
	sprite.scale = Vector2.ONE*radius
	sprite.modulate = Color(tint,intensity)
	sprite.set_meta("energy",intensity)
	sprite.material = $Lights.material
	$Lights.add_child(sprite)
	lights.append(sprite)

func _process(dt: float) -> void:
	landscape.reduced = arena.effects.reduced
	arch.reduced = landscape.reduced
	gate.reduced = landscape.reduced
	sign.reduced = landscape.reduced
	if arch.nearby or gate.nearby or sign.nearby:
		arch.key = get_parent().preferences.key_label("interact")
		gate.key = arch.key
		sign.key = arch.key
	clock += dt
	for i in lights.size():
		var lamp := lights[i]
		var t := clock + lamp.position.x
		lamp.modulate.a = lamp.get_meta("energy")*(0.95+0.07*sin(t*4.2)+0.04*sin(t*13))
	for sprite in occluders:
		var rel: Vector2 = player.position-sprite.position
		var kind := PROPS.find(sprite.texture)
		var behind: bool = rel.y < 0 and rel.y > -[39,82,57,139,139,28][kind]
		var overlap: bool = absf(rel.x)<([23,24,15,73,73,38][kind])
		sprite.modulate.a = move_toward(sprite.modulate.a,0.34 if behind and overlap else 1.0,dt*7)
	for i in flights.size():
		if flights[i]<0 and player.position.distance_squared_to(ravens[i])<63*63:
			flights[i] = 0
		elif flights[i]>=0 and flights[i]<2.5:
			flights[i] += dt
	$Air.queue_redraw()

func _physics_process(_dt: float) -> void:
	if not player.enabled or run.stage!=run.Stage.OFF:
		return
	arch.nearby = arena.safe and player.position.distance_squared_to(arch.position)<52*52
	sign.nearby = arena.safe and player.position.distance_to(FOREST_GATE)<38
	if sign.nearby and Input.is_action_just_pressed("interact") and player.state!=player.M.ROLL:
		navigate(9)
		return
	if arch.nearby and Input.is_action_just_pressed("interact") and player.state!=player.M.ROLL:
		_transfer(false,true)
		return
	gate.nearby = player.position.distance_squared_to(gate.position)<44*44
	if gate.nearby and Input.is_action_just_pressed("interact") and player.state!=player.M.ROLL and player.combat.phase==player.combat.Phase.READY:
		_transfer(not arena.safe)
		return
	if arena.safe:
		village.nearby = -1
		for i in 7:
			if player.position.distance_squared_to(village.point(i))<=42*42:
				village.nearby = i
				if Input.is_action_just_pressed("interact") and player.state!=player.M.ROLL:
					visit.emit(i)
				break
		return
	near_shrine = false
	for pos in SHRINES:
		if player.position.distance_squared_to(pos) < 48*48:
			near_shrine = true
			shrine_at = pos
			if Input.is_action_just_pressed("interact") and player.vitals.health < player.vitals.max_health:
				if player.vitals.spend_mana(25):
					player.vitals.heal(35)
					var light: AnimatedSprite2D = player.view
					light.modulate = Color(0.4,2,1.35)
					light.create_tween().tween_property(light,"modulate",Color.WHITE,0.35)
	for pos in THORNS:
		var delta: Vector2 = player.position-pos
		if Vector2(delta.x,delta.y*1.6).length_squared() < 22*22:
			player.vitals.hurt(14)

func _return_to_seal() -> void:
	if run.stage!=run.Stage.OFF:
		run.lose()
	elif not travelling:
		_transfer(true)

func _draw() -> void:
	for center in THORNS:
		for i in range(-13,14):
			var w := roundi(sqrt(1.0-i*i/180.0)*22)
			draw_rect(Rect2(center+Vector2(-w,i),Vector2(2*w,1)),Color("1b0c23"))
		for i in 48:
			var a := i*TAU/48
			var q: Vector2 = center+Vector2(cos(a)*22,sin(a)*13).round()
			draw_rect(Rect2(q,Vector2(2,1)),Color("e63652"))
		for j in 3:
			for i in 5-j%2:
				var q: Vector2 = center+Vector2((i-2)*8+j%2*4,(j-1)*6)
				var peak := q+Vector2(i-2,-6-(i*7+j*3)%6)
				draw_colored_polygon([q+Vector2(-4,1),peak,q+Vector2(4,1),q+Vector2(0,3)],Color("4b122f"))
				draw_colored_polygon([q+Vector2(-3,0),peak,q+Vector2(0,2)],Color("ae1b40"))
				draw_line(q+Vector2(-2,-2),peak,Color("f13d54"))
				draw_rect(Rect2(peak,Vector2(1,2)),Color("ffc57a"))

func _on_air_draw() -> void:
	if near_shrine and player.vitals.health < player.vitals.max_health:
		var at := shrine_at-Vector2(4,89)
		$Air.draw_string_outline(ThemeDB.fallback_font,at,get_parent().preferences.key_label("interact"),HORIZONTAL_ALIGNMENT_LEFT,-1,12,4,Color("111020"))
		$Air.draw_string(ThemeDB.fallback_font,at,get_parent().preferences.key_label("interact"),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("79ffce") if player.vitals.mana>=25 else Color("ef6658"))
	if arena.effects.reduced or landscape.visible:
		return
	for i in ravens.size():
		if flights[i]<2.5:
			Art.raven($Air,ravens[i],clock+i*0.8,flights[i])
	if arena.safe:
		Art.drift($Air,Rect2(1024,0,640,540),Art.Air.LEAF,clock,23,player.position)
	elif run.stage==run.Stage.OFF:
		Art.drift($Air,Rect2(Vector2.ZERO,EXTENT),Art.Air.LEAF,clock,38,player.position)
	else:
		Art.drift($Air,Rect2(run.ORIGIN,run.SIZE),Art.Air.MOTH if run.forest else Art.Air.SOUL,
			clock,19 if run.forest else 14,player.position)
