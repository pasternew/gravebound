extends RefCounted

# A pair of adjacent blessings unlocks a bond. An extra rank evolves that bond.
# Stable order groups the first hundred by elemental school. Never serialize a run.
const Boons = preload("res://progression/boons.gd")
const RARITY_WEIGHT := [18,13,9,5,2]
const BONDS := [
	{"fire":12},{"ice":12},{"lightning":12},{"dark":12},{"blood":12},
	{"light":12},{"earth":12},{"wind":12},{"poison":12},{"void":12},
	{"experience":10},{"physical":9},{"ability":9},{"hp":15}
]
const CARDS := [
	# Огонь
	["Пламя свечи",0,{"fire":18}],
	["Масляный след",1,{"duration":12,"speed":5}],
	["Ржавая искра",1,{"fire":12,"pierce":6}],
	["Багровая сталь",2,{"physical":13,"berserk":15}],
	["Печать кузни",2,{"fire":18,"armor":2}],
	["Красное каление",1,{"melee":12,"crit_damage":12}],
	["Искры из глаз",2,{"fire":16,"crit":5}],
	["Горячая кровь",3,{"berserk":26,"leech":2}],
	["Факел на ветру",0,{"fire":10,"wind":10}],
	["Падающая звезда",4,{"ability":20,"fire":28}],
	# Лёд
	["Иней",0,{"ice":18}],
	["Северная река",1,{"mana":14,"cost":6}],
	["Доспех зимы",2,{"armor":2,"ice":16}],
	["Хрустальный щит",1,{"barrier":12,"retaliate":4}],
	["Белый шквал",2,{"ice":18,"speed":8}],
	["Пробуждение",0,{"cdr":8}],
	["Меткий осколок",2,{"ranged":14,"ice":15}],
	["Полярная звезда",3,{"pierce":12,"crit":8}],
	["Стылое сердце",1,{"ice":14,"hp":12}],
	["Вечная мерзлота",4,{"duration":30,"ice":23}],
	# Молния
	["Громоотвод",0,{"lightning":18}],
	["Лейденская банка",1,{"mana":12,"cdr":6}],
	["Рубящий разряд",1,{"melee":12,"lightning":12}],
	["Ярость",3,{"power":15}],
	["Путь в грозе",2,{"lightning":17,"dodge":4}],
	["Стремительность",1,{"speed":10}],
	["Штормовой фронт",2,{"ranged":14,"lightning":14}],
	["Резонанс",2,{"crit_damage":20,"haste":7}],
	["Заря над морем",0,{"lightning":10,"light":10}],
	["Разлом небес",4,{"magic":24,"lightning":24}],
	# Тьма
	["Угольная пыль",0,{"dark":18}],
	["Нечистый обет",2,{"summon":20,"leech":2}],
	["Погребальный звон",1,{"dark":14,"duration":10}],
	["Чёрный договор",2,{"summon":22,"mana":20}],
	["Холод могилы",0,{"dark":10,"ice":10}],
	["Костяной рог",1,{"summon":14,"radius":20}],
	["Тёмное зеркало",1,{"dark":12,"retaliate":5}],
	["Смертный час",3,{"execution":30,"haste":8}],
	["Сумеречный лук",2,{"dark":16,"ranged":13}],
	["Полночный легион",4,{"summon":32,"dark":22}],
	# Кровь
	["Надрез",0,{"blood":18}],
	["Вампиризм",2,{"leech":3}],
	["Вкус железа",1,{"blood":12,"melee":12}],
	["Пульс",0,{"energy":18}],
	["Красная луна",3,{"blood":22,"drain":2}],
	["Братство",2,{"summon":18,"hp":24}],
	["Кровная месть",1,{"blood":12,"berserk":12}],
	["Агония",2,{"execution":18,"crit_damage":16}],
	["Кровавый росчерк",1,{"blood":12,"haste":7}],
	["Вторая жизнь",4,{"regen":2,"leech":3}],
	# Свет
	["Сияние",0,{"light":18}],
	["Нить жизни",1,{"hp":20}],
	["Лучи покоя",2,{"light":18,"regen":1}],
	["Клятва хранителя",1,{"barrier":14,"hp":8}],
	["Фонарь пилигрима",0,{"radius":36}],
	["Сияющая пыль",2,{"light":16,"luck":6}],
	["Луч суда",1,{"light":14,"execution":13}],
	["Клинок истины",2,{"melee":14,"crit":4}],
	["Святой источник",3,{"light":22,"barrier":18}],
	["Хор небес",4,{"ability":22,"cdr":15}],
	# Земля
	["Гранит",0,{"earth":18}],
	["Закалка",1,{"armor":2}],
	["Каменный кулак",1,{"earth":14,"physical":10}],
	["Гул удара",0,{"retaliate":6}],
	["Кварцевый жезл",2,{"earth":14,"magic":15}],
	["Подземный ключ",2,{"mana":20,"regen":1}],
	["Бастион",3,{"earth":20,"armor":3}],
	["Удержать строй",1,{"energy":16,"hp":10}],
	["Зубы скалы",2,{"pierce":9,"earth":17}],
	["Тело титана",4,{"hp":44,"armor":3}],
	# Ветер
	["Лёгкое касание",0,{"wind":18}],
	["Упругий шаг",1,{"speed":5,"dodge":3}],
	["Натянутая тетива",1,{"wind":12,"ranged":12}],
	["Соколиный глаз",2,{"crit":6,"radius":25}],
	["Песчаная буря",0,{"wind":10,"earth":10}],
	["Мелкий калибр",1,{"haste":10}],
	["Воздушный клинок",2,{"wind":16,"melee":14}],
	["Попутный ветер",2,{"cost":9,"speed":7}],
	["Дальний перелёт",3,{"wind":18,"pierce":14}],
	["Око урагана",4,{"ranged":24,"crit_damage":30}],
	# Яд
	["Белена",0,{"poison":18}],
	["Шёлковая сеть",1,{"duration":17}],
	["Ядовитая сталь",1,{"poison":14,"physical":9}],
	["Ослабление",2,{"pierce":12}],
	["Укус гадюки",2,{"poison":16,"crit_damage":18}],
	["Ускользание",0,{"dodge":4}],
	["Едкие пары",0,{"poison":10,"fire":10}],
	["Пир падальщиков",3,{"summon":24,"drain":2}],
	["Болотный дух",2,{"poison":18,"summon":18}],
	["Последняя капля",4,{"execution":36,"poison":25}],
	# Пустота
	["Воронка",0,{"void":18}],
	["Ключ от бездны",1,{"magic":13}],
	["След за гранью",1,{"void":14,"dodge":3}],
	["Тихий убийца",2,{"crit":5,"execution":17}],
	["Печать разрыва",2,{"void":17,"pierce":10}],
	["Пустой колчан",1,{"ranged":11,"cost":5}],
	["Щупальца тьмы",0,{"void":10,"dark":10}],
	["Потусторонний дар",2,{"summon":16,"ability":13}],
	["Точка распада",3,{"void":20,"ability":16}],
	["Забытое имя",4,{"crit_damage":40,"crit":7}],
	# Общие
	["Архивариус",1,{"experience":12}],
	["Золотая жила",0,{"luck":6}],
	["Крепкая хватка",0,{"melee":12}],
	["Оружейник",2,{"ranged":13,"physical":12}],
	["Наследие",1,{"ability":11}],
	["Опытный воин",2,{"experience":12,"armor":1}],
	["Живая вода",3,{"hp":20,"mana":20,"energy":20}],
	["Шестое чувство",3,{"luck":8,"dodge":5}],
]
const MAX_RANK := 3
signal changed
var rng := RandomNumberGenerator.new()
var level := 1
var xp := 0
var pending := 0
var rerolls := 2
var bans := 3
var ranks := {}
var excluded := {}
var offers: Array[int] = []

func reset() -> void:
	level = 1
	xp = 0
	pending = 0
	rerolls = 2
	bans = 3
	ranks.clear()
	excluded.clear()
	offers.clear()
	changed.emit()

func required() -> int:
	return 12+level*5

func gain(amount: int) -> void:
	if amount<=0:
		return
	xp += amount
	var remaining := (CARDS.size()-excluded.size())*MAX_RANK
	for id in ranks:
		if not excluded.has(id):
			remaining -= ranks[id]
	while xp>=required() and pending<remaining:
		xp -= required()
		level += 1
		pending += 1
	if remaining==pending:
		xp = 0
	if pending and offers.is_empty():
		_deal()

func rank(id: int) -> int:
	return ranks.get(id,0)

func bond(id: int) -> Dictionary:
	return BONDS[id/10 if id<100 else 10+(id-100)/2]

func evolved(element: String) -> bool:
	var start := Boons.ELEMENTS.find(element)*10
	if start<0:
		return false
	for i in range(start,start+10,2):
		if rank(i)>0 and rank(i+1)>0 and rank(i)+rank(i+1)>=3:
			return true
	return false

func bonuses() -> Dictionary:
	var result := {}
	for id in ranks:
		Boons.merge(result,CARDS[id][2],rank(id))
		if id%2==0 and rank(id+1)>0:
			Boons.merge(result,bond(id))
	return result

func _eligible(skip: Array) -> Array[int]:
	var pool: Array[int] = []
	for id in CARDS.size():
		if rank(id)<MAX_RANK and not excluded.has(id) and not skip.has(id):
			pool.append(id)
	return pool

func _deal() -> void:
	var pool := _eligible(offers)
	if pool.size()<3:
		pool = _eligible([])
	offers.clear()
	# Surface a relevant partner or rank often enough to finish a build in four waves.
	var related: Array[int] = []
	for id in pool:
		if rank(id)>0 or rank(id^1)>0:
			related.append(id)
	for i in mini(3,pool.size()):
		var options := related if i==0 and not related.is_empty() and rng.randf()<0.83 else pool
		var weights := PackedFloat32Array()
		for id in options:
			var weight: float = RARITY_WEIGHT[CARDS[id][1]]
			if rank(id)+rank(id^1)==2 and rank(id^1)>0:
				weight *= 2.0
			weights.append(weight)
		var choice := options[rng.rand_weighted(weights)]
		offers.append(choice)
		pool.erase(choice)

func reroll() -> bool:
	if pending==0 or rerolls==0 or _eligible(offers).size()<3:
		return false
	rerolls -= 1
	_deal()
	return true

func ban(index: int) -> bool:
	if bans==0 or index<0 or index>=offers.size():
		return false
	var pool := _eligible(offers)
	if pool.is_empty():
		return false
	var id := offers[index]
	var capacity := 0
	for other in _eligible([id]):
		capacity += MAX_RANK-rank(other)
	if capacity<pending:
		return false
	excluded[id] = true
	bans -= 1
	offers[index] = pool[rng.randi_range(0,pool.size()-1)]
	return true

func pick(index: int) -> bool:
	if pending<=0 or index<0 or index>=offers.size():
		return false
	var id := offers[index]
	if excluded.has(id) or rank(id)>=MAX_RANK:
		return false
	ranks[id] = rank(id)+1
	pending -= 1
	offers.clear()
	if pending:
		_deal()
	changed.emit()
	return true
