extends Node2D

const Strike = preload("res://combat/strike.gd")
const Box = preload("res://combat/hurtbox.gd")
const SummonView := preload("res://combat/summon_view.gd")
const ELEMENTS := ["fire","ice","lightning","dark","blood","light","earth","wind","poison","void"]
const SCHOOLS := ["Пламя","Иней","Гроза","Некромантия","Кровь","Защита","Земля","Ветер","Призыв","Пустота"]
const SIGNS := ["Поджигает","Копит холод","Цепной разряд","Проклинает","Крадёт здоровье","Карает нежить","Оглушает","Отбрасывает","Отравляет","Ослабляет"]
const KEYS := ["Q","R","F","C"]
const CAST_TIME := 0.32
const RELEASE := CAST_TIME*4.0/12.0
# Name, delivery, damage, mana, recovery, magnitude (radius, count or distance), additional condition.
const BOOK := [
	["Огненный вихрь","storm",13,22,6,81,""],["Пепельная стрела","shot",30,10,1.3,1,""],
	["Звездопад","rain",31,30,7,56,""],["Дыхание печи","cone",42,20,4,126,"weak"],
	["Огнецвет","fan",18,24,5,7,""],["Печать углей","trap",68,29,6,93,"stun"],
	["Стеклянный град","fan",16,18,3,5,""],["Ледяная тюрьма","mark",20,21,5,78,"freeze"],
	["Белая мгла","storm",9,25,7,108,""],["Ледоход","dash",24,18,4,105,"freeze"],
	["Снежное копьё","lance",34,14,2,4,""],["Зимний панцирь","guard",12,24,9,38,"slow"],
	["Цепная молния","shot",32,18,2.4,1,""],["Громовой столп","mark",45,27,6,54,"stun"],
	["Искровой шаг","dash",23,20,4,121,""],["Разряд","cone",19,23,4,106,"silence"],
	["Шаровая молния","orbit",14,28,6,3,""],["Грозовой фронт","rain",15,31,9,43,""],
	["Костяной зов","call",11,26,8,2,""],["Коса теней","cone",42,17,3,105,"fear"],
	["Мёртвый дозор","turret",18,23,7,6,""],["Ночь могил","storm",12,30,7,119,"weak"],
	["Тень погоста","dash",34,17,4,90,"fear"],["Свиток праха","ring",16,25,5,11,""],
	["Кровавый щит","guard",25,22,8,26,"bleed"],["Кровопускание","lance",28,16,2,6,""],
	["Багровая луна","storm",15,27,7,72,""],["Шипы сердца","ring",14,21,4,9,""],
	["Венозный разрыв","trap",51,24,4,70,"weak"],["Пир стервятников","call",14,32,8,3,""],
	["Щит рассвета","guard",17,19,6,46,""],["Оберег","ward",11,28,10,2,"immune"],
	["Живой источник","ward",18,25,9,5,"regen"],["Суд небес","rain",37,33,8,55,""],
	["Солнечная игла","lance",42,16,3,8,""],["Маяк","turret",24,24,8,5,""],
	["Землетрясение","pulse",42,22,5,115,""],["Лавина","cone",55,26,5,152,"weak"],
	["Обвал","trap",78,30,6,85,""],["Разлом","lance",38,20,3,9,""],
	["Каменный пояс","orbit",32,30,6,4,""],["Гранитный шаг","dash",45,22,5,80,""],
	["Скачок","dash",12,12,2,145,""],["Попутный ветер","ward",20,21,6,4,"haste"],
	["Ураган","storm",12,25,6,99,""],["Шквал","fan",17,18,3,6,""],
	["Кольцо бурь","pulse",33,19,4,133,""],["Глаз бури","orbit",21,24,6,5,""],
	["Чумной отряд","call",9,27,7,3,""],["Жало","turret",11,18,5,9,""],
	["Ядовитый рой","orbit",16,21,6,6,""],["Моровая лужа","zone",10,24,6,92,"slow"],
	["Укус змеи","shot",26,11,1.6,1,"weak"],["Ловушка ловчего","trap",44,18,5,68,"fear"],
	["Колодец бездны","zone",16,30,8,110,"silence"],["Немая печать","mark",34,20,4,96,"silence"],
	["Голос ужаса","pulse",28,23,6,111,"fear"],["Трещина","fan",19,21,4,4,"curse"],
	["Длань ничто","cone",41,23,4,142,"slow"],["Врата","call",21,35,10,2,""]
]
const DESCRIPTIONS := {"storm":"Аура • 5 волн","shot":"Прицельный заряд","rain":"Три удара по метке","cone":"Широкий сектор","fan":"Веер снарядов","trap":"Взрыв через 0,7 с","mark":"Удар по метке","dash":"Рывок со взрывом","lance":"Сквозной выстрел","guard":"Барьер и удар","orbit":"Боевые орбиты","call":"Призыв на 9 с","turret":"Стреляющий тотем","ring":"Круговой залп","ward":"Защита и вспышка","pulse":"Удар вокруг героя","zone":"Область • 5 волн"}
var hero: Node
var field: Node
var cooldowns := PackedFloat32Array()
var tasks: Array[Dictionary] = []
var allies: Array[Dictionary] = []
var departures: Array[Dictionary] = []
var clock := 0.0
var cast_pose := 0.0
var buffered := -1
var buffer_time := 0.0

func setup(actor: Node) -> void:
	hero = actor
	field = hero.combat.field
	cooldowns.resize(60)
	z_index = 2

func clear() -> void:
	tasks.clear()
	allies.clear()
	departures.clear()
	cast_pose = 0
	buffered = -1
	queue_redraw()

func mana(id: int) -> int:
	return ceili(BOOK[id][3]*(1-hero.bonus("cost")*0.01))

func cooldown(id: int) -> float:
	return BOOK[id][4]*(1-hero.bonus("cdr")*0.01)

func power(id: int) -> int:
	return roundi(BOOK[id][2]*(1+(hero.career.ranks[id]-1)*0.25))

func cast(id: int) -> bool:
	if cast_pose>0 or hero.vitals.health<=0:
		return false
	if id<0 or id>=60 or not hero.enabled or field.safe or cooldowns[id]>0 or hero.hurtbox.conditions.has("silence") or hero.combat.phase!=0 or hero.state==hero.M.ROLL:
		return false
	if not hero.vitals.spend_mana(mana(id)):
		return false
	if id<6 and hero.tree.Trait.EMBERS in hero.tree.learned:
		hero.vitals.mana = minf(hero.vitals.max_mana,hero.vitals.mana+minf(4,mana(id)-1))
		hero.vitals.changed.emit()
	cooldowns[id] = cooldown(id)
	var direction: Vector2 = hero.combat.aim()
	var point: Vector2 = hero.position+direction*128
	var nearest := 208.0
	for enemy in field.units:
		var offset: Vector2 = enemy.position-hero.position
		var distance := offset.length()
		if enemy.vitals.health>0 and distance<nearest and (hero.combat.auto or direction.dot(offset.normalized())>0.72) and field.hitbox.clear_path(hero.position,enemy.position):
			point = enemy.position
			nearest = distance
	if not field.hitbox.clear_path(hero.position,point):
		point = hero.position
	hero.combat.direction = direction
	cast_pose = CAST_TIME
	field.effects.sigil(id,hero.position-Vector2(0,16),direction,Color(Box.TINT[ELEMENTS[id/6]]),false,RELEASE)
	schedule(id,RELEASE,point,direction,"cast")
	if hero.draft.evolved(ELEMENTS[id/6]):
		schedule(id,RELEASE+0.38,point,direction,"echo")
	field.sound.play(&"staff",0.76+id%10*0.066)
	return true

func schedule(id: int, delay: float, pos: Vector2, d: Vector2, mode: String) -> void:
	tasks.append({"id":id,"wait":delay,"pos":pos,"dir":d,"mode":mode})

func packet(id: int, d: Vector2):
	var hit := Strike.new(hero,d,power(id),75)
	hit.ability = true
	hit.targets = 32
	hit.element = ELEMENTS[id/6]
	if BOOK[id][1]!="ward":
		hit.status = BOOK[id][6]
	hit.duration = 2.0
	hit.pierce = minf(1,hero.bonus("pierce")*0.01)
	return hit

func burst(id: int, pos: Vector2, d: Vector2, radius: float, half := PI) -> void:
	var hit = packet(id,d)
	hit.radial = true
	hit.center = pos
	var color := Color(Box.TINT[hit.element])
	field.hitbox.sweep(hit,field.HOSTILE,pos,radius,half)
	field.effects.wave(pos,radius,color,hit.element,d.angle(),half)
	if half==PI:
		field.effects.burst(pos,color,5)

func deliver(t: Dictionary) -> void:
	var id: int = t.id
	var d: Vector2 = t.dir
	var start: Vector2 = hero.position
	var pos: Vector2 = t.pos
	var row: Array = BOOK[id]
	var amount: int = row[5]
	var status = hero.hurtbox.conditions
	if t.mode=="blast":
		burst(id,pos,d,amount)
		return
	if t.mode=="follow":
		burst(id,start,d,amount)
		return
	var origin := pos if row[1] in ["turret","trap","zone","rain","mark"] else start
	field.effects.sigil(id,origin-Vector2(0,16),d,Color(Box.TINT[ELEMENTS[id/6]]),true,0.32)
	match row[1]:
		"shot","fan","lance","ring":
			var count := amount if row[1] in ["fan","ring"] else 1
			for i in count:
				var ray = packet(id,d.rotated((i-0.5*(count-1))*(TAU/count if row[1]=="ring" else 0.22)))
				ray.targets = amount if row[1]=="lance" else 1
				field.shoot(start,ray,field.HOSTILE,330,390,2)
		"pulse": burst(id,start,d,amount)
		"cone": burst(id,start,d,amount,1.08)
		"mark": burst(id,pos,d,amount)
		"trap": schedule(id,0.7,pos,d,"blast")
		"rain","zone","storm":
			for i in (3 if row[1]=="rain" else 5):
				var center := pos
				if row[1]=="rain":
					center += d.orthogonal()*(i-1)*32
				schedule(id,i*0.42,center,d,"follow" if row[1]=="storm" else "blast")
		"guard","ward":
			if row[1]=="ward":
				status.apply(row[6],amount,4+hero.career.ranks[id])
			else:
				status.apply("shield",6,amount+hero.bonus("barrier")+hero.career.ranks[id]*4)
			burst(id,start,d,78)
		"dash":
			if t.mode=="cast":
				hero.move_and_collide(d*amount)
				hero.vitals.invulnerable = maxf(hero.vitals.invulnerable,0.23)
				field.effects.bolt(start,hero.position,Color(Box.TINT[ELEMENTS[id/6]]))
			burst(id,hero.position,d,69)
		"orbit":
			for i in amount:
				var hit = packet(id,d.rotated(TAU*i/amount))
				hit.weapon_kind = 26
				hero.combat.forms.add_wave(hit,"orbit",85,2.1,14)
		"call": summon(start,amount,id)
		"turret": summon(pos,1,id,amount)

func summon(point: Vector2, amount: int, id := 18, shots := 0) -> void:
	for i in mini(9-allies.size(),amount+ (3 if hero.bonus("army") and not shots else 0)):
		var pos := point+Vector2.from_angle(i*2.4)*14
		allies.append({"pos":pos,"life":9.0,"delay":0.2,"id":id,"shots":shots,"turret":shots>0,
			"walk":false,"left":false,"offset":allies.size()*3,"aimed":false})
		field.effects.burst(pos,Color(Box.TINT[ELEMENTS[id/6]]),3)
	queue_redraw()

func ally_tick(dt: float) -> void:
	for j in range(departures.size()-1,-1,-1):
		var echo := departures[j]
		echo.age += dt
		if echo.age>=SummonView.FADE or field.effects.reduced:
			departures.remove_at(j)
	for j in range(allies.size()-1,-1,-1):
		var a := allies[j]
		a.life -= dt
		a.delay -= dt
		if a.life<=0:
			if not field.effects.reduced:
				# Finish the last muzzle flash after releasing the gameplay slot.
				var age := minf(0,0.8-a.delay-SummonView.RECOVER)
				departures.append({"id":a.id,"pos":a.pos,"left":a.left,"age":age})
			allies.remove_at(j)
			continue
		var best: Node2D
		var range_left := 280.0
		for enemy in field.units:
			var dist: float = a.pos.distance_to(enemy.position)
			if enemy.vitals.health>0 and dist<range_left and field.hitbox.clear_path(a.pos,enemy.position):
				best = enemy
				range_left = dist
		a.walk = false
		a.aimed = best!=null
		if not best:
			if not a.turret and a.pos.distance_to(hero.position)>36:
				a.left = hero.position.x<a.pos.x
				a.pos = a.pos.move_toward(hero.position,dt*94)
				a.walk = true
			continue
		var d: Vector2 = a.pos.direction_to(best.position)
		a.left = d.x<0
		if not a.turret and range_left>26:
			a.pos += d*dt*113
			a.walk = true
		elif a.delay<=0:
			var hit = packet(a.id,d)
			hit.minion = true
			hit.targets = 1
			hit.push = 30
			a.delay = 0.8
			if a.turret:
				field.shoot(a.pos,hit,field.HOSTILE,280,300,2)
				a.shots -= 1
				if a.shots==0:
					a.life = 0
			else:
				best.box.receive(hit)

func tick(dt: float) -> void:
	clock += dt
	cast_pose = maxf(0,cast_pose-dt)
	for id in cooldowns.size():
		if cooldowns[id]>0:
			cooldowns[id] = maxf(0,cooldowns[id]-dt)
	if field.safe:
		return
	if not tasks.is_empty() or not allies.is_empty() or not departures.is_empty():
		for i in range(tasks.size()-1,-1,-1):
			var t := tasks[i]
			t.wait -= dt
			if t.wait<=0:
				tasks.remove_at(i)
				deliver(t)
		ally_tick(dt)
		queue_redraw()
	for i in 4:
		if Input.is_action_just_pressed("spell_"+str(i)):
			buffered = hero.career.loadout[i]
			buffer_time = 0.24
			break
	if buffered>=0:
		buffer_time -= dt
		if buffer_time<=0 or cast(buffered):
			buffered = -1

func _draw() -> void:
	var shown := {}
	for t in tasks:
		if t.mode!="blast":
			continue
		var key := Vector3(t.pos.x,t.pos.y,t.id)
		if shown.has(key):
			continue
		shown[key] = true
		var r: float = BOOK[t.id][5]
		var tint := Color(Box.TINT[ELEMENTS[t.id/6]])
		draw_arc(t.pos,r,0,TAU,56,Color(tint,0.38))
		if not field.effects.reduced:
			var fraction := 1.0-clampf(t.wait/0.7,0,1)
			for j in 4:
				var a := j*PI/2
				draw_arc(t.pos,r-2,a-0.74*fraction,a+0.74*fraction,12,Color(tint,0.78),2)
	for echo in departures:
		var duration := SummonView.RECOVER if echo.age<0 else SummonView.FADE
		SummonView.paint(self,echo,32+floori(8*echo.age/duration),hero.position)
	for a in allies:
		SummonView.paint(self,a,SummonView.frame(a,field.effects.reduced),hero.position)
