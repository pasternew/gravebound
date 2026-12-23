extends Node2D

const Strike = preload("res://combat/strike.gd")
const MAX_LEVEL := 20
const TYPES := ["Волк","Ворон","Дух","Скелет","Голем","Дракон","Мотылёк"]
# Name, palette, attack, element, secondary condition, base power, interval.
const PACK := [
	["Иней","81dbff","Леденящий укус","ice","",13,1.8],
	["Шрам","ff9264","Рваная рана","blood","bleed",12,1.6],
	["Бурелом","b2d16d","Оглушающий вой","earth","",15,2.4],
	["Воронок","b799ec","Карканье порчи","dark","",9,1.8],
	["Стриж","82f3df","Перья грозы","lightning","",12,2.1],
	["Клюв","ffbc68","Пробой брони","void","",10,1.7],
	["Ладан","ffdf97","Исцеление +4 HP","light","",8,3.8],
	["Тишь","93b5ff","Морозная печать","ice","silence",11,2.0],
	["Сумрак","ef81ff","Отравляющий туман","poison","curse",9,2.3],
	["Бритва","e6d3bc","Костяной шип","physical","bleed",16,1.9],
	["Искра","ff816a","Пламенный череп","fire","",13,2.0],
	["Мрак","8de0c9","Знак смерти","dark","weak",9,2.4],
	["Базальт","d4a074","Каменный таран","earth","weak",20,3.2],
	["Кварц","dbb7fa","Кристалл маны +6","light","",8,3.0],
	["Слиток","ffda57","Раскалённая броня","fire","weak",14,2.7],
	["Гром","aad7ff","Цепная молния","lightning","slow",11,2.6],
	["Уголёк","ff6940","Огненная рана","fire","bleed",15,2.3],
	["Гадюка","c3ff78","Ядовитый клык","poison","",13,1.7],
	["Заря","ffd672","Прилив сил +8","wind","slow",8,3.0],
	["Луна","f08beb","Усыпляющая пыль","dark","stun",9,2.4]
]
const MASKS := [
	["1.......1","12.....21","122222221",".2322232.",".1412141.","..23332..","...313...","....1...."],
	["...122...","...2423..","11.122.11","121.3.121",".2121212.","..12221..","...111...","...1.1..."],
	["....2....","...231...","..23322..",".2333221.",".2411141.",".2111111.","..21212..",".2..1..2."],
	["..23322..",".2333221.",".2112111.",".2412141.","..22122..","...313...","..22122..",".1..1..1."],
	["..11211..",".1322221.","123311221","111444111","121111121","12.232.21","11.121.11","..21.12.."],
	["21.....12",".21.2.12.","122333221",".1312131.","..41214..",".1222221.","..13131..","...111..."],
	["33.....33","232.3.232","123141321",".1214121.","..21412..",".3314133.",".12.1.21.",".1.....1."]
]
var court: Node
var active := -1
var points: Array = []
var paths: Array = []
var cooldown := 0.0
var pulse := 0.0
var clock := 0.0

func setup(world: Node) -> void:
	court = world
	z_index = 1
	restore({})

static func threshold(rank: int) -> int:
	return rank*(rank-1)*3

static func rank_of(amount: int) -> int:
	var rank := 1
	while rank<MAX_LEVEL and amount>=threshold(rank+1):
		rank += 1
	return rank

func level(i: int) -> int:
	return rank_of(points[i])

func snapshot() -> Dictionary:
	return {"active":active,"points":points.duplicate(),"paths":paths.duplicate()}

func valid(data) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if not data.get("active") is int or data.active< -1 or data.active>=PACK.size():
		return false
	for key in ["points","paths"]:
		if not data.get(key) is Array or data[key].size()!=PACK.size():
			return false
	for i in PACK.size():
		if not data.points[i] is int or data.points[i]<0 or data.points[i]>threshold(MAX_LEVEL):
			return false
		if not data.paths[i] is int or data.paths[i] not in [0,1,2]:
			return false
		if data.paths[i] and rank_of(data.points[i])<3:
			return false
	return true

func restore(data: Dictionary) -> bool:
	if not valid(data):
		return false
	if data.is_empty():
		active = -1
		points.resize(PACK.size())
		points.fill(0)
		paths.resize(PACK.size())
		paths.fill(0)
	else:
		active = data.active
		points = data.points.duplicate()
		paths = data.paths.duplicate()
	_reset()
	return true

func _reset() -> void:
	visible = active>=0
	set_physics_process(visible)
	cooldown = 0.45
	pulse = 0
	position = court.player.position+Vector2(-24,4)
	queue_redraw()

func recruit(index: int, branch: int) -> bool:
	if not court.arena.safe or court.travelling or index< -1 or index>=PACK.size():
		return false
	if index>=0:
		if branch not in [0,1,2] or (branch and level(index)<3):
			return false
		paths[index] = branch
	active = index
	_reset()
	court.player.progress_changed.emit()
	return true

func on_kill() -> void:
	if active<0 or points[active]>=threshold(MAX_LEVEL):
		return
	var old := level(active)
	points[active] += 1
	if level(active)!=old:
		court.player.bag.notice.emit("%s   ·   Уровень %d"%[PACK[active][0],level(active)],2)
	court.player.progress_changed.emit()

func _physics_process(dt: float) -> void:
	if active<0 or not court.player.enabled or court.travelling or court.arena.freeze>0:
		return
	clock += dt
	pulse = maxf(0,pulse-dt)
	var goal: Vector2 = court.player.position+Vector2(-26,5)
	if position.distance_to(goal)>240:
		position = goal
	position = position.move_toward(goal,dt*205)
	queue_redraw()
	if court.arena.safe or court.run.stage not in [court.run.Stage.WAVE,court.run.Stage.BOSS]:
		return
	cooldown -= dt
	if cooldown>0:
		return
	cooldown = 0.15
	var target: Node
	var best := 182.0
	for unit in court.arena.units:
		var distance := position.distance_to(unit.position)
		if distance<best and unit.vitals.health>0 and court.arena.hitbox.clear_path(position,unit.position):
			best = distance
			target = unit
	if target:
		_attack(target)

func _attack(target: Node) -> void:
	var hero: Node = court.player
	var data: Array = PACK[active]
	var rank := level(active)
	var branch: int = paths[active]
	var power: float = (data[5]+rank-1)*(1.35 if branch==1 else 1.0)
	var hit := Strike.new(hero,position.direction_to(target.position),power,160 if active==12 else 30)
	hit.element = data[3]
	hit.status = data[4]
	hit.minion = true
	if active==5:
		hit.sunder = 1.2
		hit.pierce = 0.65
	if not target.box.receive(hit):
		return
	pulse = 0.16
	cooldown = data[6]
	court.arena.effects.bolt(position-Vector2(0,14),target.position-Vector2(0,14),Color(data[1]))
	if branch==2:
		hero.hurtbox.conditions.apply("shield",2,3+rank/3)
	if active==6:
		hero.vitals.heal(4)
	elif active==13:
		hero.vitals.mana = minf(hero.vitals.max_mana,hero.vitals.mana+6)
		hero.vitals.changed.emit()
	elif active==18:
		hero.vitals.stamina = minf(hero.vitals.max_stamina,hero.vitals.stamina+8)
		hero.vitals.changed.emit()

static func portrait(canvas: CanvasItem, index: int, center: Vector2, scale_px: int) -> void:
	var tint := Color(PACK[index][1])
	var colors := {"1":tint.darkened(0.65),"2":tint,"3":tint.lightened(0.55),"4":Color.WHITE}
	var mask: Array = MASKS[index/3]
	for y in mask.size():
		for x in 9:
			var key: String = mask[y][x]
			if key!=".":
				var p := (center+Vector2(x-4.5,y-4)*scale_px).round()
				canvas.draw_rect(Rect2(p,Vector2.ONE*scale_px),colors[key])
	for i in index%3+1:
		var p := center+Vector2(i*2-index%3,-5)*scale_px
		canvas.draw_rect(Rect2(p.round(),Vector2.ONE*scale_px),tint.lightened(0.5))

func _draw() -> void:
	if active<0:
		return
	var lift := 0 if court.arena.effects.reduced else roundi(sin(clock*4)*2+pulse*20)
	draw_rect(Rect2(-8,-2,16,3),Color("120d2088"))
	portrait(self,active,Vector2(0,-14-lift),2)
