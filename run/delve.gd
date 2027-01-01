extends Node2D

const Art = preload("res://world/threshold.gd")
const LootView = preload("res://items/loot_view.gd")
const STALL := preload("res://art/bazaar.png")
const Book = preload("res://progression/chronicle.gd")
const NAMES := ["Экспедиция","Легендарный спуск","Вечная башня","Гонка со временем"]
const NEXT := Vector2(0,-95)
const EXIT := Vector2(0,105)
const TRADE := Vector2(132,0)
const CACHE := Vector2(-140,5)
const PASS := Vector2(-119,-86)
const MINT := Color("78f5ce")
const GOLD := Color("ffe28a")
const INK := Color("120d23")
var run: Node
var requested := 0
var mode := 0
var rules := 0
var extra := 0
var rank := 0
var reward := 1.0
var depth := 0
var saved_floor := 0
var base_hp := 1.0
var base_zone := 0
var deck := []
var zones := []
var camp := false
var bought := false
var found := false
var secret := false
var passage := false
var second := false
var hint := ""
var timer := 0.0
var traps: Array[Vector2] = []
var remainder := 0.0
const TIME_LIMIT := 150
var rng := RandomNumberGenerator.new()
var sentinel: Node
var pulse := 0.0

func begin() -> void:
	mode = requested if run.zone>=0 else 0
	requested = 0
	var data: Dictionary = run.world.chronicle.data
	rank = data.rank
	rules = data.rules if mode else 0
	extra = 0
	for i in 6:
		extra += (rules>>i)&1
	depth = 0
	saved_floor = 0
	second = false
	secret = false
	passage = false
	remainder = 0
	timer = 0
	traps.clear()
	reward = Book.PAY[rank]*(1+extra*0.12)
	run.field.hero.vitals.healing_factor = 0.5 if rules&4 else 1.0
	base_hp = run.health_scale*Book.HEALTH[rank]
	run.health_scale = base_hp
	base_zone = run.zone
	zones.clear()
	if mode in [1,2]:
		for i in 5:
			if run.world.unlocked(i):
				zones.append(i)
		rng.seed = run.rng.randi()
	visible = mode!=0

func reset() -> void:
	sentinel = null
	camp = false
	mode = 0
	extra = 0
	reward = 1.0
	rules = 0
	hint = ""
	hide()
	run.field.hero.vitals.healing_factor = 1.0

func scaled(amount: int) -> int:
	var exact := amount*reward+remainder
	var result := floori(exact+0.00001)
	remainder = exact-result
	return result

func prepare() -> bool:
	if not second:
		depth += 1
	if mode==3:
		return true
	var final := depth%5==0 if mode==2 else depth==(6 if secret else 5)
	var z := base_zone
	if not second:
		if depth>1 and (mode==2 or not final):
			z = zones[rng.randi_range(0,zones.size()-1)]
			if z==run.zone and zones.size()>1:
				z = zones[(zones.find(z)+1)%zones.size()]
		run.zone = z
		run.frontier.begin()
		run.world.landscape.setup(z)
		run.world.terrain.texture = run.world.landscape.sprites.texture
		if run.world.TERRITORIES[4+z] not in run.world.discovered:
			run.world.discovered.append(run.world.TERRITORIES[4+z])
		run.field.hero.position = run.START
	run.health_scale = base_hp*(1.0+depth*(0.075 if mode==2 else 0.12))
	reward = Book.PAY[rank]*(1.0+extra*0.12+minf(4,depth*0.08))
	traps.clear()
	timer = 0
	for i in rng.randi_range(2,5):
		traps.append(Vector2(rng.randi_range(-240,240),rng.randi_range(-110,110)))
	if final:
		return true
	deck.clear()
	for i in rng.randi_range(5,8)+mini(5,depth/3):
		deck.append(rng.randi_range(0,4))
	if depth%2==0:
		deck[-1] = run.K.WARDEN
	run.stage = run.Stage.WAVE
	run.planned = deck.size()
	run.frontier.wave_start()
	return false

func guard_room(unit: Node) -> void:
	sentinel = unit
	pulse = 1.2
	unit.epithet = "Хранитель печати"
	unit.vitals.max_health *= 1.75
	unit.vitals.health = unit.vitals.max_health
	unit.sprite.scale = Vector2.ONE*1.4

func rest() -> void:
	sentinel = null
	camp = true
	run.frontier.rest()
	run.loot.gather_all()
	run.field.clear()
	run.hazards.clear()
	run.field.camera.focus = null
	run.field.camera.zoom = run.original_zoom
	run.music.stop()
	run.field.hero.vitals.heal(24)
	run.field.hero.vitals.mana = run.field.hero.vitals.max_mana
	run.field.hero.vitals.changed.emit()
	bought = false
	found = false
	passage = mode==1 and depth==2
	if mode==2:
		var book = run.world.chronicle
		book.data.depth = maxi(book.data.depth,depth)
		if depth%5==0:
			book.data.seals += 2+extra+rank
		run.field.hero.progress_changed.emit()
	if depth%2==0 or depth%5==0:
		run.field.hero.bag.settle(false)
		saved_floor = depth
		run.world.checkpoint.emit()
	run.stage = run.Stage.BREAK
	run.delay = 1.3
	traps.clear()
	queue_redraw()

func boss_fell() -> bool:
	if not mode:
		return false
	if rules&32 and not second:
		second = true
		run.stage = run.Stage.BREAK
		run.delay = 2.0
		run.hazards.clear()
		hint = "Второй страж"
		return true
	second = false
	if mode==2:
		for unit in run.pool:
			if unit!=run.boss and unit.state!=unit.State.OUT:
				unit.release()
		rest()
		return true
	return false

func tick(dt: float) -> void:
	var hero: Node = run.field.hero
	var p: Vector2 = hero.position-position
	if mode==3 and run.elapsed>=TIME_LIMIT:
		run.lose()
		return
	if camp:
		queue_redraw()
		hint = ("Запасы защищены" if saved_floor==depth else "Материалы под риском")+"   ·   "+run.world.get_parent().preferences.key_label("interact")+" у метки"
		if run.delay>0 or not Input.is_action_just_pressed("interact"):
			return
		if p.distance_to(EXIT)<37:
			hero.bag.settle(false)
			run.world.checkpoint.emit()
			run.world._transfer(true)
		elif p.distance_to(NEXT)<37 or (passage and p.distance_to(PASS)<37):
			secret = secret or p.distance_to(PASS)<37
			camp = false
			hint = ""
			run.delay = 0.25
		elif p.distance_to(TRADE)<37 and not bought:
			if hero.bag.gold>=24:
				hero.bag.gold -= 24
				hero.bag.collect("elixir",1)
				bought = true
			else:
				hero.bag.notice.emit("Нужно 24 золота",0)
		elif p.distance_to(CACHE)<37 and not found:
			found = true
			hero.bag.collect(run.loot.equipment(2,2),1)
		queue_redraw()
		return
	if run.stage not in [run.Stage.WAVE,run.Stage.BOSS]:
		return
	hint = ""
	if sentinel and sentinel.vitals.health>0:
		hint = "Хранитель печати   ·   %d"%ceili(sentinel.vitals.health)
		pulse -= dt
		if pulse<=0:
			pulse = 3.6
			run.rune(sentinel,hero.position,39,1.1,14+depth,&"slow")
			run.shock(sentinel,sentinel.position,0)
	timer += dt
	if timer>=3.8:
		timer = 0
		for trap in traps:
			run.field.effects.wave(position+trap,26,Color("fa6157"))
			if p.distance_to(trap)<26:
				var damage: float = hero.vitals.hurt(10+depth)
				if damage>0 and rules&16:
					hero.hurtbox.conditions.apply(["burn","slow","poison"][rng.randi_range(0,2)],2,3)
				if hero.vitals.health<=0:
					return
		if rules&16:
			traps.assign([p])
	queue_redraw()

func _point(at: Vector2,title: String,c: Color) -> void:
	var pos := at+Vector2(-65,-25)
	var tick := Art.frame(run.elapsed,run.field.effects.reduced)
	if at==TRADE:
		var size := STALL.get_size()/Vector2(7,8)
		draw_texture_rect_region(STALL,Rect2(at-size/2-Vector2(0,29),size),Rect2(size*Vector2(2,0 if run.field.effects.reduced else int(run.elapsed*6)%8),size))
		pos.y += 45
	elif at==CACHE:
		LootView.coffer(self,at,false,false,run.elapsed,0,run.field.effects.reduced)
		pos.y -= 10
	else:
		var theme := Art.Way.FORWARD if at==NEXT else (Art.Way.HOME if at==EXIT else Art.Way.HIDDEN)
		Art.way(self,at,theme,tick)
	draw_string_outline(ThemeDB.fallback_font,pos,title,1,130,11,3,INK)
	draw_string(ThemeDB.fallback_font,pos,title,1,130,11,c)

func _draw() -> void:
	if camp:
		_point(NEXT,"Дальше",MINT)
		_point(EXIT,"Забрать добычу",GOLD)
		if not bought:
			_point(TRADE,"Эликсир · 24 зол.",GOLD)
		if not found:
			_point(CACHE,"Тайник",GOLD)
		if passage:
			_point(PASS,"Тайный ход",Color("d792ff"))
	elif timer>2.25:
		for trap in traps:
			draw_circle(trap,26,Color("ff472532"))
			draw_arc(trap,26,-PI/2,-PI/2+TAU*(timer-2.25)/1.55,32,Color("ff754f"),2)
