extends RefCounted

const MINI := [
	preload("res://art/crypt_minis.png"), preload("res://art/wood_minis.png"),
	preload("res://art/wild_minis.png")
]
const MAJOR := preload("res://art/sovereigns.png")
const NAMES := [
	"Палач с плахи","Белая вдова","Секач склепа","Крылатый аспид","Гробоносец",
	"Ходячий горн","Воронья дева","Арбалетчик костницы","Мёртвый патриарх","Мать черепов",
	"Багряный трутовик","Серпокрыл","Рогач пепла","Железный секач","Страж корней",
	"Бродячая часовня","Вороний егерь","Матка шершней","Царица дурмана","Сыч-прорицатель",
	"Соломенный жнец","Чумной викарий","Голодный саркофаг","Костяной змей","Рогач метели",
	"Полярная медуза","Колесо казни","Саламандра горна","Ночной скат","Астролябия душ"
]
const TITLES := [
	"Рыцарь раскола","Плакальщица лун","Венценосный олень","Гидра трясины",
	"Шагающий костёр","Ворон виселиц","Змей костницы","Мотылёк тлена",
	"Клыки ледника","Оракул метели","Дракон шлака","Кузнец колеса","Пожиратель звёзд"
]
const FIRST := ["Король костей","Древень"] + preload("res://run/lords.gd").NAMES

static func region(forest: bool, zone: int) -> int:
	return zone+2 if zone>=0 else int(forest)

# The first visit retains the story encounter. Rotate by recorded kills, not
# global RNG, so failed attempts and reloads don't change the encounter.
static func successor(route: int, kills: Dictionary) -> int:
	var least: int = kills.get(FIRST[route],0)
	var choice := -1
	for i in range(route*2,mini(route*2+2,TITLES.size())):
		var n: int = kills.get(TITLES[i],0)
		if n<least:
			least = n
			choice = i
	return choice

static func champion(forest: bool, zone: int, kind: int, crest: int) -> int:
	var pair := 10+zone if zone>=0 else int(forest)*5+kind
	return pair*2+maxi(crest,0)%2
