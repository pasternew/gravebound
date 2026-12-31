extends CharacterBody2D

const Strike = preload("res://combat/strike.gd")
const Stats = preload("res://components/vitals.gd")
const MASK := [
	"...b...........b...",
	"..bg.....g.....gb..",
	"..bg....glg....gb..",
	"..bgg.bbbgbbb.ggb..",
	"...bggssslsssggb...",
	"....bgwsslsswgb....",
	"....bswhslswhsb....",
	"...bsshhhhhhhssb...",
	"...bsgggglggggsb...",
	"...bhbbbbbbbbbhb...",
	"....bbrrororrbb....",
	"....bshbrbrbhsb....",
	"....bhhsbbbshhb....",
	".....bhhsgshhb.....",
	"......bbsgsbb......",
	"........bbb........"
]
const PALETTE := {"b":"100e20","h":"30263c","s":"5c6079","w":"a5b1bd","g":"be7142","l":"ffe5a0","r":"ff3b32","o":"ffe37d"}
var home: Vector2
var field: Node
var vitals := Stats.new()
var box: Area2D
var active := false
var cooldown := 0.0
var windup := 0.0
var disabled := 0.0
var revive := 0.0
var lock := Vector2.ZERO
var flash := 0.0
var clock := 0.0
var recoil := 0.0

func setup(arena: Node, point: Vector2) -> void:
	field = arena
	home = point
	position = point
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	shape.shape.radius = 9
	add_child(shape)
	vitals.max_health = 135
	vitals.hit_grace = 0
	add_child(vitals)
	box = field.attach(self,false)
	vitals.damaged.connect(_hit)
	vitals.died.connect(_down)

func _hit(_damage: float) -> void:
	flash = 0.12
	if not active:
		active = true
		cooldown = 0.28

func stun(duration: float) -> void:
	if not box.conditions.apply("stun",duration):
		return
	disabled = duration
	windup = 0
	cooldown = 0.35

func _down() -> void:
	active = false
	windup = 0
	revive = 3.5
	box.collision_layer = 0
	field.effects.burst(position,field.GOLD,19)
	field.sound.play(&"break")
	field.hero.career.train(field.units.find(self))

func restore() -> void:
	box.conditions.clear()
	position = home
	vitals.health = vitals.max_health
	box.collision_layer = field.HOSTILE
	box.impulse = Vector2.ZERO
	box.broken = 0
	revive = 0
	disabled = 0
	windup = 0
	flash = 0
	active = false
	queue_redraw()

func _physics_process(dt: float) -> void:
	if field.safe or field.freeze>0:
		return
	clock += dt
	queue_redraw()
	if revive>0:
		revive -= dt
		if revive<=0:
			restore()
		return
	flash = maxf(0,flash-dt)
	recoil = maxf(0,recoil-dt)
	vitals.tick(dt)
	box.conditions.tick(dt,box)
	if vitals.health<=0 or box.conditions.has("freeze"):
		return
	dt *= box.conditions.pace() if disabled<=0 else 1.0
	velocity = box.take_motion(dt)+(home-position)*1.7
	move_and_slide()
	if disabled>0:
		disabled -= dt
		return
	if not active or not field.hero.enabled or box.conditions.has("silence"):
		return
	var diff: Vector2 = field.hero.position-position
	if diff.length()>450:
		active = false
		windup = 0
		return
	if windup>0:
		windup -= dt
		if windup<=0:
			var hit := Strike.new(self,lock,17,132)
			field.shoot(position,hit,field.PLAYER,214,445,0)
			recoil = 0.22
			cooldown = 1.65
			field.sound.play(&"staff",0.58)
	elif cooldown>0:
		cooldown -= dt
	elif field.hitbox.clear_path(position,field.hero.position):
		lock = diff.normalized() if diff else Vector2.DOWN
		windup = 0.65
		field.sound.play(&"warning")

func bar_height() -> int:
	return 48

func _draw() -> void:
	box.conditions.paint(self,-bar_height()-13)
	var ink := Color("100e20")
	var gold := Color("c48350")
	var ember := Color("ff5c3b") if active else Color("f6c563")
	draw_set_transform(Vector2.ZERO,0,Vector2(1,0.29))
	draw_circle(Vector2.ZERO,16,Color("090a1ab5"))
	draw_set_transform(Vector2.ZERO)
	if revive>0:
		draw_arc(Vector2.ZERO,11,0,TAU*(1-revive/3.5),28,gold,2)
		return
	var lift := roundi(sin(clock*3)*2-recoil*16)
	var center := Vector2(0,-17+lift)
	if windup>0:
		draw_line(center,center+lock*445,Color("fc515641"),3)
		draw_line(center,center+lock*445,Color("ff966799"))
		draw_arc(center,15,0,TAU*(1-windup/0.65),32,ember,2)
	for side in [-1,1]:
		var hand := center+Vector2(side*(13+roundf(sin(clock*3))),3-8*minf(1,windup*4))
		for pair in [[8,ink],[6,Color("41435a")],[4,gold],[2,ink]]:
			var size: int = pair[0]
			draw_colored_polygon([hand+Vector2.UP*size,hand+Vector2.RIGHT*size*0.67,hand+Vector2.DOWN*size,hand+Vector2.LEFT*size*0.67],pair[1])
		draw_rect(Rect2(hand+Vector2(-1,-1),Vector2(2,2)),ember)
		var foot := center+Vector2(side*5,9)
		draw_line(center,foot,ink,8)
		draw_line(center,foot,gold,4)
	draw_circle(center,11,ink)
	draw_circle(center,9,Color("4c4051"))
	draw_arc(center,7,0,TAU,16,gold,2)
	draw_circle(center,5,ink)
	draw_circle(center,4,Color("fff1a7") if windup>0 else ember)
	draw_circle(center,2,Color("fff4bf"))
	var top := center+Vector2(-9,-22+(4 if disabled>0 else 0))
	for j in MASK.size():
		for i in MASK[j].length():
			var symbol: String = MASK[j][i]
			if PALETTE.has(symbol):
				var color := Color(PALETTE[symbol])
				if flash>0 and not field.effects.reduced:
					color = color.lerp(Color.WHITE,flash*6)
				draw_rect(Rect2(top+Vector2(i,j),Vector2.ONE),color)
	if disabled>0:
		for i in 3:
			draw_circle(top+Vector2(9+9*sin(clock*7+i*2),-4+2*cos(clock*7+i*2)),1.5,Color("ffe480"))
	if active or vitals.health<vitals.max_health:
		draw_rect(Rect2(-17,-51,34,5),ink)
		draw_rect(Rect2(-16,-50,round(32*vitals.health/vitals.max_health),3),Color("ef5159"))
		if box.broken>0:
			draw_rect(Rect2(-16,-46,round(32*box.broken/2.5),1),gold)
