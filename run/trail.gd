extends Node2D

const DB = preload("res://items/catalog.gd")
const GREEN := Color("78f5bd")
const GOLD := Color("ffce79")
const BLUE := Color("73eeff")
const RED := Color("ff6049")
const INK := Color("100f20")
const ROOMS := ["Терновый зал","Гнездо стаи","Дозорная","Логово травниц"]
const GROUPS := [[0,0,4,0,3],[1,1,1,0,4],[3,0,3,2,0],[4,0,4,1,0]]
const EVENTS := ["Дар родника","Забытый обоз","Звёздный дождь"]
const NORTH := Vector2(0,-143)
const SOUTH := Vector2(0,122)
const TRADE := Vector2(123,0)
const SHRINE := Vector2(-125,0)
const FLOORS := [preload("res://art/forest.png"),preload("res://art/roots.png"),
	preload("res://art/hollow.png"),preload("res://art/heartwood.png")]
var run: Node
var deck := []
var traps: Array[Vector2] = []
var rest := false
var secret := false
var thicket := false
var passage := Vector2.ZERO
var event := 0
var used := false
var bought := false
var room := 0
var nameplate := ""
var cycle := 0.0
var meteor := Vector2.ZERO
var hint := ""
var clock := 0.0

func begin() -> void:
	position = run.START
	event = run.rng.randi_range(0,2)
	room = run.rng.randi_range(0,3)
	passage = Vector2(245 if run.rng.randi_range(0,1) else -245,run.rng.randi_range(-70,70))
	secret = false
	thicket = false
	bought = false
	used = false
	clock = 0
	show()
	_prepare(1)

func _prepare(depth: int) -> void:
	rest = false
	meteor = Vector2.ZERO
	cycle = 0
	traps.clear()
	hint = ""
	var rng: RandomNumberGenerator = run.rng
	run.world.terrain.texture = FLOORS[depth-1]
	run.world.terrain.modulate = Color.WHITE
	if secret and depth==2:
		run.world.terrain.modulate = Color("acbcff")
	run.health_scale = run.difficulty*(0.78+0.07*(depth-1))*(1.0+minf(0.25,(run.level_base-1)*0.024))
	if depth==1:
		deck = [0,1,0,3,0,1,4]
		nameplate = "Забытый лес"
		if thicket:
			run.world.terrain.texture = preload("res://art/thicket.png")
			nameplate = "Глухая чаща"
			deck = [1,3,0,1,4,0,1,3,1]
	elif depth==4:
		nameplate = "Сердце дубравы"
	else:
		room = (room+rng.randi_range(1,3))%ROOMS.size()
		nameplate = "Тайный склеп" if secret and depth==2 else ("Корни %s  ·  "%("I" if depth==2 else "II"))+ROOMS[room]
		deck = GROUPS[room].duplicate()
		for i in (2 if depth==2 else 4):
			deck.insert(rng.randi_range(0,deck.size()),rng.randi_range(0,4))
		deck.append(2 if depth==3 else (4 if secret else 3))
		# Distinct formations leave an open lane through the spawn point.
		var turn := rng.randf_range(-0.45,0.45)
		var count := depth+1+int(room==0)
		for j in count:
			var a := turn+TAU*j/count
			traps.append(Vector2(cos(a)*rng.randf_range(105,235),sin(a)*rng.randf_range(65,105)).round())
	queue_redraw()

func camp() -> void:
	rest = true
	run.loot.gather_all()
	run.loot.place_chest()
	traps.clear()
	meteor = Vector2.ZERO
	if secret and run.wave==2:
		run.world.contracts.advance(run.world.contracts.Job.SECRET)
		run.field.hero.bag.collect("shard",3)
	if run.wave==1:
		if thicket:
			run.field.hero.bag.collect("soul",3)
		elif event==2:
			run.field.hero.bag.collect("dust",4)
	run.hud.queue_redraw()
	queue_redraw()

func _advance(hidden: bool) -> void:
	var hero: Node = run.field.hero
	run.loot.gather_all()
	run.loot.chest = Vector2.ZERO
	run.loot.opened = false
	run.loot.near = false
	run.loot.queue_redraw()
	for orb in run.orbs:
		orb.pos = hero.position
	run._gather(0.0)
	for enemy in run.pool:
		enemy.release()
	hero.spells.clear()
	var auto: bool = hero.combat.auto
	hero.combat.reset()
	hero.combat.auto = auto
	hero.hurtbox.impulse = Vector2.ZERO
	run.field.clear()
	hero.velocity = Vector2.ZERO
	hero.position = position
	hero.roll_buffer = 0
	run.field.camera.track(hero,Vector2i(run.SIZE),Vector2i(run.ORIGIN))
	run.field.effects.wave(position,83,BLUE)
	run.field.sound.play(&"gate")
	if hidden:
		if run.wave==1:
			thicket = true
		else:
			secret = true
		run.wave -= 1
	_prepare(run.wave+1)
	run.delay = 1.65

func _interact() -> void:
	var hero: Node = run.field.hero
	var p: Vector2 = hero.position-position
	var bag = hero.bag
	var pressed: bool = Input.is_action_just_pressed("interact") and hero.state!=hero.M.ROLL
	hint = ""
	if run.loot.near:
		hint = "E   Сундук  ·  Защитить материалы"
	elif p.distance_to(NORTH)<40:
		hint = "E   "+next_title()
		if pressed:
			_advance(false)
	elif p.distance_to(SOUTH)<39:
		hint = "E   В поселение с добычей"
		if pressed:
			run.loot.gather_all()
			bag.settle(false)
			run.world.checkpoint.emit()
			run.world._transfer(true)
	elif run.wave==2 and not secret and p.distance_to(passage)<45:
		hint = "E   За огоньком"
		if pressed:
			_advance(true)
	elif run.wave==1 and not thicket and p.distance_to(TRADE)<42:
		hint = "E   Чаща  ·  Бой за души"
		if pressed:
			_advance(true)
	elif run.wave==1 and not thicket and event!=2 and not used and p.distance_to(SHRINE)<41:
		hint = "E   "+EVENTS[event]
		if pressed:
			used = true
			if event==0:
				hero.vitals.heal(60)
				hero.hurtbox.conditions.apply("shield",180,20)
				bag.notice.emit("Родник • Щит +20",2)
			else:
				bag.collect("gold",25)
				bag.collect("leather",4)
			run.field.effects.wave(position+SHRINE,38,GREEN)
	elif run.wave==2 and not bought and p.distance_to(TRADE)<42:
		hint = "E   Эликсир · 12 зол." if bag.gold>=12 else "Нужно 12 зол."
		if pressed and bag.gold>=12:
			bought = true
			bag.gold -= 12
			bag.collect("elixir",1)
			run.field.sound.play(&"level")

func next_title() -> String:
	return ["","Спуск к корням","Второй ярус","К Древню"][run.wave]

func tick(dt: float) -> void:
	clock += dt
	if rest:
		_interact()
	elif run.stage==run.Stage.WAVE:
		var hero: Node = run.field.hero
		var p: Vector2 = hero.position-position
		cycle += dt
		if run.wave==1 and not thicket and event==2:
			if not meteor and cycle>=1.8:
				meteor = p+Vector2(0,1)
			if cycle>=2.95:
				_strike(meteor,38,p)
				meteor = Vector2.ZERO
				cycle = 0
		elif cycle>=3.3:
			cycle = 0
			for trap in traps:
				_strike(trap,26,p)
	queue_redraw()

func _strike(target: Vector2, radius: int, player: Vector2) -> void:
	run.field.effects.wave(position+target,radius,RED)
	if target.distance_to(player)<radius:
		run.field.hero.vitals.hurt(8+run.wave*2)

func _caption(p: Vector2, text: String, tint: Color) -> void:
	if run.field.hero.position.distance_to(position+p+Vector2(0,20))<39:
		return
	var font := ThemeDB.fallback_font
	var at := p-Vector2(roundf(font.get_string_size(text,0,-1,11).x/2),0)
	draw_string_outline(font,at,text,0,-1,11,4,INK)
	draw_string(font,at,text,0,-1,11,tint)

func _seal(p: Vector2, tint: Color, direction: int) -> void:
	draw_circle(p,21,Color("100f20aa"))
	draw_arc(p,20,0,TAU,32,tint,1)
	for i in 8:
		var a := clock*0.4+i*PI/4
		var v := Vector2.from_angle(a)
		draw_line(p+v*16,p+v*21,tint,2)
	for j in 2:
		var q := p+Vector2(0,direction*(3-j*7)+roundf(sin(clock*4)*2))
		draw_polyline([q+Vector2(-7,0),q+Vector2(0,6*direction),q+Vector2(7,0)],tint,3)

func _draw() -> void:
	if not run.forest:
		return
	if not run.field.effects.reduced:
		var tint := GOLD if run.wave in [0,1,4] else GREEN
		for i in 48:
			var q := Vector2(i*113%690-345+sin(clock+i)*7,158-fposmod(i*43+clock*11,325))
			draw_rect(Rect2(q.round(),Vector2(2,1)),Color(tint,0.42+sin(clock*2+i)*0.38))
	if rest:
		_seal(NORTH,GREEN,-1)
		_seal(SOUTH,GOLD,1)
		_caption(NORTH+Vector2(0,36),next_title(),GREEN)
		_caption(SOUTH-Vector2(0,27),"В поселение",GOLD)
		if run.wave==1 and not thicket:
			_seal(TRADE,RED,1)
			DB.icon(self,DB.ITEMS.soul.icon,TRADE,24)
			_caption(TRADE-Vector2(0,28),"Глухая чаща",RED)
		if run.wave==1 and not thicket and event!=2 and not used:
			_seal(SHRINE,BLUE,-1)
			DB.icon(self,DB.ITEMS["blue" if event==0 else "gold"].icon,SHRINE,24)
			_caption(SHRINE-Vector2(0,28),EVENTS[event],BLUE)
		if run.wave==2:
			if not bought:
				var frame := int(clock*6)%8
				var tex := preload("res://art/bazaar.png")
				var size := tex.get_size()/Vector2(7,8)
				draw_texture_rect_region(tex,Rect2(TRADE-size*0.5-Vector2(0,29),size),Rect2(size*Vector2(4,frame),size))
				_caption(TRADE+Vector2(0,17),"Торговец",GOLD)
			if not secret:
				for i in 18:
					var v := Vector2.from_angle(i*2.4+clock)*((i%5)*3+2)
					draw_rect(Rect2((passage+v-Vector2(0,fposmod(clock*18+i*5,30))).round(),Vector2(2,2)),BLUE)
				draw_circle(passage,15,Color("64dcff33"))
		return
	for p in traps:
		draw_circle(p,26,Color("1e102766"))
		draw_arc(p,26,0,TAU,24,RED if cycle>2.2 else Color("896b71"))
		for i in 6:
			var v := Vector2.from_angle(i*TAU/6)
			draw_line(p+v*14,p+v*23,RED if cycle>2.2 else Color("b18d7d"),2)
		if cycle>2.2:
			draw_circle(p,26*(cycle-2.2)/1.1,Color("ff492566"))
	if meteor:
		draw_circle(meteor,38,Color("ff4e3560"))
		draw_arc(meteor,38,0,TAU,32,RED,2)
		draw_line(meteor+Vector2(0,-100*(2.95-cycle)),meteor+Vector2(0,-100*(2.95-cycle)-30),GOLD,4)
