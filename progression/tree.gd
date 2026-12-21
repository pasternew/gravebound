extends RefCounted

const Boons = preload("res://progression/boons.gd")
const SCHOOLS := ["Воин","Маг","Убийца","Стрелок","Призыватель","Защитник"]
const WIDTH := 6
const PER_SCHOOL := WIDTH*6
const PRICES := [1,1,1,2,2,3]
enum Trait { STEEL=30, EMBERS=68, GHOST=103, VOLLEY=138, LICH=175, BASTION=214 }
const TRIGGERS := {
	Trait.STEEL:"Серия III даёт ярость на 2 с",
	Trait.EMBERS:"Огонь возвращает 4 маны",
	Trait.GHOST:"После переката бег +32% на 1 с",
	Trait.VOLLEY:"Снаряд пробивает ещё одну цель",
	Trait.LICH:"Каждая 3-я жертва даёт слугу",
	Trait.BASTION:"Парирование даёт щит на 4 с"
}

# Stable IDs run left to right, then top to bottom inside each school.
# A keystone also grants [source, per units, target, amount]. Only the
# unconditional tree totals feed these conversions; no recursive bonuses.
const NODES := [
	# Воин
	["Выпад",{"melee":4}],
	["Крепкая рука",{"physical":3}],
	["Дыхание",{"energy":6}],
	["Кровная клятва",{"blood":6}],
	["Яростный рёв",{"berserk":6}],
	["Сила воли",{"hp":6}],
	["Быстрый замах",{"haste":2}],
	["Зубило",{"pierce":3}],
	["Стальной шаг",{"speed":2,"energy":2}],
	["Зацеп",{"duration":3,"blood":3}],
	["Боевой запал",{"melee":2,"berserk":4}],
	["Плотная кожа",{"retaliate":2}],
	["Длинная дуга",{"melee":5}],
	["Рубящий удар",{"physical":4}],
	["Привал",{"cost":2,"energy":3}],
	["Рассечение",{"crit_damage":5,"blood":3}],
	["Второй натиск",{"berserk":8}],
	["Подготовка",{"hp":5,"armor":1}],
	["Шаг к победе",{"melee":5,"speed":3}],
	["Сила плеч",{"physical":6,"pierce":5}],
	["Борцовский пояс",{"energy":10,"hp":8}],
	["Железный вкус",{"leech":1,"blood":5}],
	["Смертная ярость",{"berserk":10,"crit":2}],
	["Тяжёлые латы",{"armor":1,"retaliate":4}],
	["Жатва",{"melee":7,"execution":5}],
	["Таран",{"earth":10,"physical":5}],
	["Упорство",{"cost":4,"haste":4}],
	["Алый след",{"blood":10,"duration":7}],
	["Клинок войны",{"berserk":12,"haste":3}],
	["Доспех вождя",{"hp":16,"armor":1}],
	["Шквал стали",{"melee":8},["melee",6,"haste",1]],
	["Разрушитель",{"pierce":8},["physical",5,"earth",3]],
	["Вечный поход",{"energy":14},["energy",8,"physical",1]],
	["Багряный пир",{"blood":12},["blood",18,"leech",1]],
	["Последний бой",{"berserk":15},["berserk",10,"crit_damage",3]],
	["Воля к жизни",{"hp":18},["hp",18,"retaliate",2]],
	# Маг
	["Ручей",{"mana":8}],
	["Чтение рун",{"magic":3}],
	["Фитиль",{"fire":7}],
	["Снежинка",{"ice":7}],
	["Малая искра",{"lightning":7}],
	["Обряд",{"ability":4}],
	["Простая форма",{"cost":3}],
	["Ясный ум",{"experience":3}],
	["Сухой трут",{"duration":3,"fire":4}],
	["Холодная броня",{"barrier":5,"ice":3}],
	["Разряд",{"haste":2,"lightning":3}],
	["Память слов",{"cdr":3}],
	["Резерв",{"mana":10}],
	["Знак колдуна",{"magic":4}],
	["Солнечный свет",{"light":4,"fire":5}],
	["Метель",{"ice":5,"wind":5}],
	["Белая дуга",{"crit_damage":4,"lightning":5}],
	["Знахарь",{"ability":5}],
	["Глубокий источник",{"mana":14,"cost":4}],
	["Печать стихий",{"magic":6,"duration":6}],
	["Огненный шар",{"fire":11,"ability":4}],
	["Осколки льда",{"ice":12,"pierce":4}],
	["Сухая гроза",{"lightning":9,"crit":2}],
	["Быстрая речь",{"cdr":4,"speed":3}],
	["Эфирная плоть",{"barrier":12,"mana":10}],
	["Чёрный гримуар",{"magic":7,"dark":8}],
	["Жар пустыни",{"fire":13,"duration":6}],
	["Ледяная стена",{"barrier":10,"ice":9}],
	["Хоровод искр",{"lightning":12,"haste":3}],
	["Глиф силы",{"ability":8,"crit_damage":6}],
	["Океан маны",{"mana":20},["mana",10,"barrier",2]],
	["Голос древних",{"magic":9},["magic",6,"ability",2]],
	["Неугасимый",{"fire":15},["fire",8,"duration",3]],
	["Вечный лёд",{"ice":15},["ice",9,"armor",1]],
	["Небесный ток",{"lightning":15},["lightning",8,"cdr",1]],
	["Чистый разум",{"ability":10},["ability",5,"cost",1]],
	# Убийца
	["В яблочко",{"crit":2}],
	["Теневая походка",{"speed":3}],
	["Клык гадюки",{"poison":7}],
	["Шило",{"pierce":4}],
	["Завеса",{"dark":7}],
	["Приговор",{"execution":7}],
	["Глубокая рана",{"crit_damage":6}],
	["Уворот",{"dodge":2}],
	["Медленный яд",{"poison":4,"duration":4}],
	["Поиск бреши",{"crit":1,"pierce":2}],
	["Мрак ночи",{"dark":5,"dodge":1}],
	["Укус",{"execution":5,"melee":2}],
	["Удар в спину",{"crit_damage":7}],
	["Проворство",{"haste":3}],
	["Бледная жила",{"poison":6,"blood":4}],
	["Тонкий клинок",{"melee":4,"pierce":2}],
	["Бесшумный шаг",{"speed":2,"dark":4}],
	["Двойное дно",{"luck":2}],
	["Хирургия",{"crit":3,"crit_damage":6}],
	["Бег по стенам",{"speed":4,"dodge":2}],
	["Тайная лаборатория",{"duration":9,"poison":8}],
	["Обход защиты",{"pierce":7,"physical":4}],
	["За гранью",{"void":9,"dark":9}],
	["Охотник за головами",{"execution":10,"luck":3}],
	["Стилет",{"crit_damage":10,"melee":4}],
	["Игра теней",{"dodge":3,"haste":3}],
	["Токсин",{"poison":14,"crit":2}],
	["Бритва",{"pierce":8,"blood":6}],
	["Ночной дозор",{"dark":12,"ranged":5}],
	["Петля",{"execution":12,"crit_damage":7}],
	["Смертельная точность",{"crit":4},["crit",3,"crit_damage",3]],
	["Бестелесность",{"dodge":4},["dodge",3,"speed",2]],
	["Змеиный культ",{"poison":15},["poison",10,"execution",3]],
	["Клинок-призрак",{"pierce":10},["pierce",7,"crit",1]],
	["Шёпот бездны",{"dark":15},["dark",9,"void",4]],
	["Палач",{"execution":15},["execution",20,"drain",1]],
	# Стрелок
	["Первый выстрел",{"ranged":4}],
	["Выдержка",{"crit_damage":5}],
	["Сквозняк",{"wind":7}],
	["Сбор стрел",{"radius":9}],
	["Ритм",{"haste":3}],
	["Путь следопыта",{"luck":2}],
	["Тренировка",{"ranged":3,"physical":2}],
	["Верная мушка",{"crit":2,"ranged":1}],
	["Встречный ветер",{"wind":6,"speed":1}],
	["Добытчик",{"experience":3,"radius":4}],
	["Гибкий лук",{"energy":5,"haste":1}],
	["Охотничья тропа",{"speed":2,"luck":1}],
	["Плотный залп",{"ranged":5}],
	["Бронебойность",{"pierce":4}],
	["Ураганный порыв",{"wind":8}],
	["Сумка за плечами",{"radius":12}],
	["Пристрелка",{"haste":2,"crit_damage":3}],
	["Капкан",{"earth":5,"poison":5}],
	["Ливень стрел",{"ranged":6,"haste":3}],
	["Пуля навылет",{"crit_damage":9,"pierce":5}],
	["Разведчик",{"wind":10,"speed":3}],
	["Зоркий взгляд",{"radius":16,"crit":2}],
	["Мгновенный взвод",{"cdr":4,"haste":3}],
	["Погоня",{"luck":3,"execution":7}],
	["Наконечник",{"ranged":6,"poison":9}],
	["Серебряная пуля",{"light":10,"crit":3}],
	["Певчая стрела",{"wind":12,"ranged":5}],
	["Охотничий опыт",{"experience":7,"luck":3}],
	["Натяжение",{"haste":4,"physical":5}],
	["Охотник в ночи",{"luck":4,"dodge":2}],
	["Смерч стрел",{"ranged":10},["ranged",7,"pierce",2]],
	["Один выстрел",{"crit_damage":15},["crit_damage",12,"crit",1]],
	["Сын ветра",{"wind":16},["wind",8,"ranged",2]],
	["Третий глаз",{"radius":24},["radius",12,"luck",1]],
	["Град металла",{"haste":6},["haste",5,"physical",2]],
	["Награда охотника",{"luck":6},["luck",4,"execution",3]],
	# Призыватель
	["Хозяин",{"summon":7}],
	["Костяной зов",{"dark":6,"summon":2}],
	["Молитва",{"mana":7}],
	["Пепел",{"void":7}],
	["Собиратель душ",{"experience":4}],
	["Покровитель",{"barrier":6}],
	["Звериное чутьё",{"summon":5,"luck":1}],
	["Кости павших",{"armor":1}],
	["Голос в ночи",{"ability":3,"mana":3}],
	["Пожиратель",{"void":5,"execution":4}],
	["Дозорный",{"radius":7,"speed":1}],
	["Слияние",{"hp":4,"summon":4}],
	["Наставник",{"summon":8}],
	["Чёрная кость",{"dark":8}],
	["Призыв к бою",{"mana":8,"cdr":1}],
	["Порча",{"void":5,"duration":5}],
	["Голод духа",{"experience":4,"magic":1}],
	["Живой щит",{"barrier":5,"retaliate":2}],
	["Дух стаи",{"summon":10,"haste":3}],
	["Вестник смерти",{"dark":10,"summon":6}],
	["Потусторонний глас",{"mana":12,"ability":5}],
	["Слабое место",{"void":10,"pierce":4}],
	["Пир духов",{"drain":1,"experience":4}],
	["Тёмная завеса",{"barrier":10,"dark":6}],
	["Присяга",{"summon":11,"cost":3}],
	["Могильный холод",{"dark":11,"ice":9}],
	["Вечный зов",{"cdr":4,"mana":12}],
	["Изгнанник",{"void":12,"magic":5}],
	["Коллекционер",{"experience":6,"radius":16}],
	["Связь жизней",{"barrier":10,"hp":12}],
	["Вожак стаи",{"summon":16},["summon",10,"power",1]],
	["Лич",{"dark":14},["dark",8,"summon",4]],
	["Дух предков",{"mana":20},["mana",12,"summon",3]],
	["Пустотник",{"void":15},["void",9,"pierce",2]],
	["Жнец",{"experience":9},["experience",6,"summon",3]],
	["Бессмертная армия",{"barrier":14},["barrier",8,"summon",3]],
	# Защитник
	["Сильное сердце",{"hp":8}],
	["Тяжёлый шлем",{"armor":1}],
	["Терновник",{"retaliate":3}],
	["Чистота",{"light":7}],
	["Верный щит",{"barrier":7}],
	["Несокрушимость",{"earth":7}],
	["Ветеран",{"hp":6,"energy":3}],
	["Пластина",{"hp":4,"earth":4}],
	["Острый кант",{"retaliate":2,"physical":2}],
	["Светлый путь",{"light":5,"speed":1}],
	["Покров",{"barrier":5,"mana":3}],
	["Крепкая стойка",{"earth":5,"energy":4}],
	["Запас сил",{"hp":9}],
	["Стена",{"armor":1,"hp":2}],
	["Контрудар",{"retaliate":3,"melee":2}],
	["Праведность",{"light":8}],
	["Преграда",{"barrier":8}],
	["Каменная кожа",{"earth":6,"hp":4}],
	["Заживление",{"regen":1}],
	["Стальной обруч",{"armor":1,"barrier":6}],
	["Месть",{"retaliate":5,"berserk":8}],
	["Луч надежды",{"light":9,"hp":10}],
	["Последний рубеж",{"barrier":10,"berserk":7}],
	["Громовая поступь",{"earth":10,"lightning":9}],
	["Долголетие",{"hp":18}],
	["Страж ворот",{"armor":1,"melee":6}],
	["Шипы",{"retaliate":6,"pierce":4}],
	["Непоколебимая вера",{"light":13,"ability":5}],
	["Золотой купол",{"barrier":12,"cdr":3}],
	["Воля гор",{"earth":12,"retaliate":4}],
	["Стойкость",{"hp":22},["hp",40,"regen",1]],
	["Крепость",{"armor":2},["armor",2,"hp",5]],
	["Гнев терновника",{"retaliate":8},["retaliate",5,"melee",2]],
	["Паладин",{"light":16},["light",10,"barrier",3]],
	["Оплот",{"barrier":16},["barrier",12,"armor",1]],
	["Каменный титан",{"earth":15},["earth",9,"retaliate",2]],
]
signal changed
var hero: Node
var learned: Array[int] = []

func setup(actor: Node) -> void:
	hero = actor

func price(id: int) -> int:
	return PRICES[id%PER_SCHOOL/WIDTH]

func budget(level: int = hero.level) -> int:
	return clampi(level-1,0,99)*2

func spent() -> int:
	var total := 0
	for id in learned:
		total += price(id)
	return total

func available() -> int:
	return budget()-spent()

func needs(id: int) -> Array[int]:
	var row := id%PER_SCHOOL/WIDTH
	var col := id%WIDTH
	var parents: Array[int] = []
	if row==0:
		return parents
	parents.append(id-WIDTH)
	if row==3:
		parents.append((id-WIDTH)^1)
	elif row==5 and col in [1,2,3,4]:
		parents.append(id-WIDTH+(1 if col%2==1 else -1))
	return parents

func can_learn(id: int) -> bool:
	if id<0 or id>=NODES.size() or learned.has(id) or available()<price(id):
		return false
	for other in needs(id):
		if not learned.has(other):
			return false
	return true

func learn(id: int) -> bool:
	if not can_learn(id):
		return false
	learned.append(id)
	changed.emit()
	return true

func reset() -> void:
	if not learned.is_empty():
		learned.clear()
		changed.emit()

func export_data() -> Array:
	return learned.duplicate()

func valid(data: Array, level: int) -> bool:
	if data.size()>NODES.size():
		return false
	var next: Array[int] = []
	var remaining := budget(level)
	for raw in data:
		if typeof(raw) not in [TYPE_INT,TYPE_FLOAT] or raw<0 or raw>=NODES.size() or int(raw)!=raw:
			return false
		var id := int(raw)
		if next.has(id):
			return false
		remaining -= price(id)
		if remaining<0:
			return false
		next.append(id)
	for id in next:
		for parent in needs(id):
			if not next.has(parent):
				return false
	return true

func restore(data: Array) -> bool:
	if not valid(data,hero.level):
		return false
	learned.assign(data)
	changed.emit()
	return true

func bonuses() -> Dictionary:
	var base := {}
	for id in learned:
		Boons.merge(base,NODES[id][1])
	var result := base.duplicate()
	for id in learned:
		if NODES[id].size()==3:
			var scale: Array = NODES[id][2]
			var source: int = base.get(scale[0],0)
			var key: String = scale[2]
			result[key] = result.get(key,0)+(source/int(scale[1]))*scale[3]
	return result
