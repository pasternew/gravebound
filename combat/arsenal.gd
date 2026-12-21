extends RefCounted

const Weapon = preload("res://combat/weapon.gd")
const BASE := {0:preload("res://combat/sword.tres"),18:preload("res://combat/bow.tres"),23:preload("res://combat/staff.tres")}
enum Type {SWORD, GREAT, KATANA, DAGGER, TWIN, RAPIER, AXE, POLEAXE, MACE, HAMMER, SPEAR, HALBERD, SCYTHE, WHIP, CHAIN, FIST, CLAW, SHIELD, BOW, CROSSBOW, PISTOL, SHOTGUN, RIFLE, STAFF, WAND, BOOK, ORB, KNIFE, BOOMERANG, RUNE}
const TITLES := [
	"Меч","Двуручный меч","Катана","Кинжал","Парные клинки","Рапира","Боевой топор","Секира",
	"Булава","Боевой молот","Копьё","Алебарда","Коса","Кнут","Боевая цепь","Кастет","Когти","Щит",
	"Лук","Арбалет","Пистолет","Дробовик","Винтовка","Посох","Жезл","Гримуар","Сфера","Ножи","Бумеранг","Рунный клинок"
]
const ACTS := [
	"Круговой удар","Раскол земли","Кровавая луна","Удар в сердце","Хоровод","Тройной выпад","Разлом доспеха","Колесо казни",
	"Громовой звон","Землетрясение","Пронзание","Захват крюком","Жатва","Огненный хлыст","Стальная орбита","Шквал кулаков","Растерзание","Таран",
	"Веер стрел","Рельсовый болт","Беглый огонь","Двойной залп","Выстрел в сердце","Нова","Вилка молний","Зов мёртвых","Планетарий","Кольцо ножей","Три серпа","Рунная печать"
]
const PASSIVES := [
	"Третий удар усилен","Удар по площади впереди","Кровотечение серией","Крит по раненым","Два удара за взмах","Укол игнорирует броню","Ломает броню","Широкая дуга",
	"Оглушает тяжёлым ударом","Волна за ударом","Бонус на острие","Замедляет группу","Похищает здоровье","Удар по дальней зоне","Круговой охват","Возврат сил при ударе","Кровь на третьем ударе","Дешёвый блок и ответ",
	"Полный натяг пробивает","Сквозной залп","Стрельба на бегу","Дробь бьёт в упор","Прицел при зарядке","Взрыв при попадании","Искра в конце серии","Проклятие тьмы","Орбита вокруг героя","Парный бросок","Обратный полёт","Импульс после взмаха"
]
# Power, preparation, active window, recovery, reach, speed, targets, push, crit, pierce, mana, cost, cooldown, element.
const DATA := [
	[], [40,.26,.16,.34,73,0,9,175,.12,.25,0,34,2.7,"physical"],
	[18,.08,.08,.14,58,0,4,50,.21,.15,0,25,2.1,"blood"],[17,.055,.07,.095,39,0,1,25,.33,.2,0,17,1.8,"physical"],
	[15,.10,.19,.15,48,0,3,36,.17,.1,0,30,2.6,"physical"],[22,.115,.09,.16,81,0,2,80,.23,1,0,24,1.9,"physical"],
	[32,.17,.11,.21,49,0,3,130,.13,.65,0,22,2.3,"physical"],[34,.20,.16,.24,69,0,9,115,.14,.15,0,31,2.7,"physical"],
	[28,.15,.13,.22,46,0,3,135,.10,.25,0,25,3.8,"physical"],[36,.24,.14,.33,62,0,5,160,.12,.25,0,33,3.2,"physical"],
	[25,.13,.115,.20,98,0,4,95,.17,.2,0,22,2.2,"physical"],[29,.175,.12,.23,85,0,6,104,.14,.18,0,26,2.5,"ice"],
	[25,.165,.13,.25,71,0,7,48,.15,.10,0,28,2.9,"physical"],[25,.145,.12,.17,113,0,4,60,.13,.20,0,20,2.4,"physical"],
	[21,.17,.19,.20,62,0,10,95,.09,.18,0,28,3.4,"physical"],[15,.055,.07,.085,37,0,2,80,.14,0,0,21,1.9,"physical"],
	[18,.075,.08,.125,43,0,3,38,.22,.07,0,24,2.2,"physical"],[23,.13,.135,.21,47,0,4,185,.09,.15,0,21,2.7,"physical"],
	[],[42,.25,.125,.36,455,545,4,154,.15,.8,0,29,3.0,"physical"],
	[15,.055,.08,.12,285,520,1,32,.20,.10,0,19,1.9,"physical"],[11,.15,.135,.43,163,490,1,52,.14,.10,0,30,3.3,"physical"],
	[42,.27,.11,.32,590,930,2,135,.25,.5,0,28,3.4,"physical"],[],
	[16,.085,.075,.095,308,397,1,45,.20,.25,4,20,2.3,"arcane"],[28,.23,.14,.25,295,256,2,36,.13,.32,9,33,6.0,"dark"],
	[20,.18,.13,.22,78,0,8,56,.15,.4,7,28,3.6,"arcane"],[11,.065,.09,.16,254,422,1,25,.24,.12,0,17,1.8,"physical"],
	[16,.165,.12,.225,208,391,6,44,.16,.25,0,22,2.6,"physical"],[20,.13,.11,.19,63,315,4,77,.18,.2,0,23,2.7,"physical"]
]
const HUES := [
	"8fffff","ffca73","ff465c","c2eeff","75dffe","eaf7ff","e69552","ffa55e","c7a6ff","ff9339","ffe9aa","69cfff","aa7dff","ffe792","ebce9a",
	"ffaa43","f85378","72e4fc","ffdc67","ffcc53","ffedb9","ff9c65","fff1a0","6affdf","94caff","c271ff","40c7ff","5efebf","f6a963","73ffdb"
]

static func make(index: int) -> Weapon:
	if BASE.has(index):
		return BASE[index].duplicate()
	if index<0 or index>=DATA.size():
		return null
	var w := Weapon.new()
	var row: Array = DATA[index]
	w.kind = index
	w.title = TITLES[index]
	w.id = StringName(Type.keys()[index].to_lower())
	w.passive = w.id
	w.style = Weapon.Style.BLADE if index<18 or index==29 else (Weapon.Style.STAFF if index in [24,25,26] else Weapon.Style.BOW)
	w.damage = row[0]
	w.windup = row[1]
	w.active = row[2]
	w.recovery = row[3]
	w.reach = row[4]
	w.speed = row[5]
	w.targets = row[6]
	w.push = row[7]
	w.critical = row[8]
	w.penetration = row[9]
	w.mana = row[10]
	w.special_cost = row[11]
	w.cooldown = row[12]
	w.element = StringName(row[13])
	if index==Type.DAGGER:
		w.multiplier = 2.45
	if index==Type.SCYTHE:
		w.vamp = 8.0
	return w

const ICON_ATLAS = preload("res://art/arsenal_icons.png")

static func icon(canvas: CanvasItem, index: int, center: Vector2, size := 32) -> void:
	var icons = ICON_ATLAS
	canvas.draw_texture_rect_region(icons,Rect2((center-Vector2.ONE*size/2).round(),Vector2.ONE*size),Rect2(index%6*32,index/6*32,32,32))
