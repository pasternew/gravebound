extends RefCounted

# Display data shared by temporary blessings and permanent skills.
const LABELS := {
	"hp":"Здоровье","mana":"Мана","energy":"Выносливость","armor":"Броня",
	"power":"Урон","speed":"Скорость бега","crit":"Шанс крита","radius":"Радиус сбора",
	"luck":"Удача","drain":"ОЗ за убийство","haste":"Скорость атаки",
	"physical":"Физ. урон","magic":"Маг. урон","melee":"Урон вблизи",
	"ranged":"Дальний бой","crit_damage":"Урон крита","pierce":"Пробитие",
	"leech":"Вампиризм","regen":"ОЗ в секунду","dodge":"Уклонение",
	"cdr":"Перезарядка","experience":"Опыт","summon":"Урон слуг",
	"barrier":"Прочность щита","retaliate":"Ответный урон",
	"execution":"Враг < 35% ОЗ","berserk":"Свои ОЗ < 40%","cost":"Затраты",
	"duration":"Время эффектов","ability":"Урон умений",
	"fire":"Огонь","ice":"Лёд","lightning":"Молния","dark":"Тьма","blood":"Кровь",
	"light":"Свет","earth":"Земля","wind":"Ветер","poison":"Яд","void":"Пустота",
}
const FLAT := ["hp","mana","energy","armor","radius","luck","drain","regen","barrier","retaliate"]
const ELEMENTS := ["fire","ice","lightning","dark","blood","light","earth","wind","poison","void"]
const HUES := ["ff8856","8ccaff","fae682","c290ff","fc5472","ffeab2","c3aa89","6dffe4","acda67","f881e1","d1c8b3"]
const ICONS := {
	"hp":20,"mana":21,"energy":22,"armor":3,"power":10,"speed":5,"crit":6,"radius":8,
	"luck":27,"drain":24,"haste":18,"physical":19,"magic":12,"melee":10,"ranged":11,
	"crit_damage":13,"pierce":11,"leech":20,"regen":22,"dodge":2,"cdr":26,"experience":25,
	"summon":15,"barrier":3,"retaliate":13,"execution":10,"berserk":16,"cost":17,
	"duration":9,"ability":23,"fire":16,"ice":21,"lightning":14,"dark":7,"blood":20,
	"light":14,"earth":13,"wind":2,"poison":22,"void":25,
}

static func value(key: String, n: int) -> String:
	var amount := -n if key in ["cost","cdr"] else n
	return "%+d"%amount+("" if key in FLAT else "%")

static func merge(result: Dictionary, additions: Dictionary, levels := 1) -> void:
	for key in additions:
		result[key] = result.get(key,0)+additions[key]*levels
