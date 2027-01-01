extends Node2D

const Art = preload("res://world/threshold.gd")
enum Kind { MOON, INVASION, TRADER, METEORS, PORTAL, HUNTER, SIEGE, VAULT }
const TITLES := ["Кровавая луна","Вторжение нежити","Лавка странника","Звёздный дождь",
	"Тайный склеп","Жнец миров","Осада убежища","Сокровищница"]
const ACTIONS := ["Охота за кровью","Отразить натиск","Эликсир и пыль • 15 зол.","Выжить 12 секунд",
	"Войти в портал","Бросить вызов","Защитить маяк","Собрать три ключа"]
const HUES := ["ff5676","98e4bd","ffd26f","8ae0ff","c397ff","ff9464","fedea0","ffd151"]
const ICONS := [[12,8,24,29,14,0],[14,31,21,31,10,31],[14,10,31,17,31,14],[1,2,12,28,28,0],[14,17,21,21,17,14],[17,27,31,21,14,4],[21,31,14,14,10,27],[14,17,14,4,6,7]]
var run: Node
var kind := -1
var hint := ""
var tint := Color.WHITE
var marker := Vector2.ZERO
var active := false
var elapsed := 0.0
var left := 0
var pulse := 0.0
var targets := {}
var impacts: Array[Vector2] = []
var keys: Array[Vector2] = []
var entry := Vector2.ZERO
var saved_texture: Texture2D

func reset() -> void:
	if saved_texture:
		run.world.terrain.texture = saved_texture
		run.world.landscape.sprites.texture = saved_texture
		saved_texture = null
	kind = -1
	hint = ""
	active = false
	elapsed = 0
	left = 0
	pulse = 0
	targets.clear()
	impacts.clear()
	keys.clear()
	hide()

func begin(choice := -1) -> void:
	reset()
	if run.zone<0:
		return
	kind = hash([run.rng.state,run.zone,"omen"])%8 if choice<0 else choice
	tint = Color(HUES[kind])
	marker = run.START+Vector2(-216,-44)
	show()

func icon_point() -> Vector2:
	if kind<0 or run.stage!=run.Stage.WAVE:
		return Vector2.ZERO
	if keys:
		return keys[0]
	return marker if not active or kind==Kind.SIEGE else Vector2.ZERO

func _activate() -> void:
	if active or kind<0:
		return
	var bag = run.field.hero.bag
	if kind==Kind.TRADER and bag.gold<15:
		hint = "Нужно 15 золота"
		return
	active = true
	elapsed = 0
	run.field.sound.play(&"gate")
	match kind:
		Kind.TRADER:
			bag.gold -= 15
			_finish(true)
		Kind.MOON:
			_raise([1,1,1],false)
			for enemy in targets:
				enemy.box.conditions.apply("haste",16)
		Kind.INVASION:
			left = 2
			_raise([0,2,0],false)
		Kind.PORTAL:
			entry = run.field.hero.position
			saved_texture = run.world.terrain.texture
			var room: Texture2D = preload("res://world/landscape.gd").backdrop(4 if run.zone==1 else 1)
			run.world.landscape.sprites.texture = room
			run.world.terrain.texture = room
			run.field.hero.position = run.START
			left = 1
			_raise([3,4],false)
		Kind.HUNTER:
			_raise([2],true)
		Kind.SIEGE:
			left = 3
			_raise([0,1,3,1],false)
		Kind.VAULT:
			for v in [Vector2(-22,94),Vector2(207,15),Vector2(54,-112)]:
				keys.append(run.START+v)

func _raise(kinds: Array, leader: bool) -> void:
	for id in kinds:
		var foe = run.spawn(id,run._spawn_point(),leader,true,2)
		if not foe:
			_finish(false)
			return
		targets[foe] = foe.generation
		if leader:
			foe.epithet = "Жнец миров" if kind==Kind.HUNTER else "Страж склепа"
			foe.vitals.max_health *= 2.4 if kind==Kind.HUNTER else 1.4
			foe.vitals.health = foe.vitals.max_health

func _finish(won: bool) -> void:
	if not active:
		return
	var completed := kind
	if kind==Kind.PORTAL:
		run.field.hero.position = entry
	reset()
	var hero = run.field.hero
	if not won:
		hero.bag.notice.emit("Событие упущено",0)
		return
	match completed:
		Kind.MOON:
			hero.bag.collect("soul",5)
			hero.hurtbox.conditions.apply("fury",30)
		Kind.INVASION:
			hero.bag.collect("bone",10)
			hero.bag.collect("ore",4)
		Kind.TRADER:
			hero.bag.collect("elixir",1)
			hero.bag.collect("dust",3)
		Kind.METEORS:
			hero.bag.collect("shard",4)
		Kind.PORTAL:
			hero.bag.collect(run.loot.equipment(3,3),1)
			hero.bag.collect("soul",3)
		Kind.HUNTER:
			hero.bag.collect("relic",2)
			hero.bag.collect(run.loot.equipment(3,4),1)
		Kind.SIEGE:
			hero.bag.collect("gold",55)
			hero.hurtbox.conditions.apply("shield",180,38)
		Kind.VAULT:
			hero.bag.collect("gold",75)
			hero.bag.collect("dust",5)
	run.field.effects.wave(hero.position,48,tint)
	run.field.sound.play(&"level")

func tick(dt: float) -> void:
	if kind<0:
		return
	if not active and run.wave>2:
		reset()
		return
	elapsed += dt
	queue_redraw()
	var player: Vector2 = run.field.hero.position
	if not active:
		if marker.distance_to(player)<36:
			hint = run.world.get_parent().preferences.key_label("interact")+"   "+ACTIONS[kind]
			if Input.is_action_just_pressed("interact"):
				_activate()
		else:
			hint = "Событие   ·   "+TITLES[kind]
		if not active:
			return
	if run.total_active==0 and run.spawned>=run.planned:
		run.total_active = 1
	pulse -= dt
	for foe in targets.keys():
		if foe.generation!=targets[foe] or foe.vitals.health<=0:
			targets.erase(foe)
	match kind:
		Kind.METEORS:
			hint = "Метеоры   ·   %d с"%ceili(12-elapsed)
			if pulse<=0:
				for v in impacts:
					run.field.effects.wave(v,31,tint)
					if v.distance_to(player)<31:
						run.field.hero.vitals.hurt(14)
						if not active:
							return
				impacts.clear()
				for i in 3:
					impacts.append(player+Vector2.from_angle(elapsed+i*2.1)*i*51)
				pulse = 1.1
			if elapsed>=12:
				_finish(true)
			return
		Kind.VAULT:
			for v in keys:
				if v.distance_to(player)<28:
					keys.erase(v)
					run.field.sound.play(&"gate")
					break
			hint = "Ключи %d/3   ·   %d с"%[3-keys.size(),ceili(20-elapsed)]
			if not keys or elapsed>=20:
				_finish(keys.is_empty())
			return
		Kind.SIEGE:
			hint = "Оборона маяка   ·   %d/3"%left
			for foe in targets:
				if pulse<=0 and foe.position.distance_to(marker)<53:
					pulse = 1.8
					left -= 1
					run.field.effects.wave(marker,53,Color.RED)
					if left<=0:
						_finish(false)
						return
		Kind.HUNTER:
			hint = "Жнец миров"
			if pulse<=0 and targets:
				var leader = targets.keys()[0]
				run.shock(leader,leader.position,leader.phase)
				pulse = 4.5
		_:
			hint = TITLES[kind]+"   ·   %d"%targets.size()
	if not targets:
		if kind==Kind.INVASION and left>0:
			left -= 1
			_raise([0,1,4],false)
		elif kind==Kind.PORTAL and left>0:
			left -= 1
			_raise([2],true)
		else:
			_finish(true)

func _draw() -> void:
	if kind<0 or run.stage!=run.Stage.WAVE:
		return
	for v in impacts:
		draw_arc(v,31,0,TAU,24,tint,2)
		draw_circle(v,31,Color(tint,0.2))
		draw_line(v+Vector2(20,-110)*pulse,v+Vector2(20,-110)*pulse+Vector2(6,-32),tint,4)
	for v in keys:
		_glyph(v)
	if not active or kind==Kind.SIEGE:
		if kind==Kind.PORTAL:
			Art.way(self,marker,Art.Way.HIDDEN,Art.frame(elapsed,run.field.effects.reduced))
		else:
			_glyph(marker)
	if active and kind==Kind.SIEGE:
		draw_arc(marker,53,0,TAU,32,tint)
	for foe in targets:
		draw_arc(foe.position,19,0,TAU,16,tint,2)

func _glyph(at: Vector2) -> void:
	var t := 0.0 if run.field.effects.reduced else elapsed
	draw_circle(at,16,Color("140f22e6"))
	draw_arc(at,16,0,TAU,16,tint,2)
	for i in 4:
		var d := Vector2.from_angle(i*PI/2+t)
		draw_line(at+d*19,at+d*23,tint,2)
	var p := at.round()+Vector2(-7,-10+round(2*sin(3*t)))
	for y in 6:
		for x in 5:
			if ICONS[kind][y]&(16>>x):
				var q := p+Vector2(3*x,3*y)
				draw_rect(Rect2(q,Vector2(3,3)),tint.darkened(y*0.055))
				if y==0 or (ICONS[kind][y-1]&(16>>x))==0:
					draw_rect(Rect2(q,Vector2(3,1)),Color.WHITE)
